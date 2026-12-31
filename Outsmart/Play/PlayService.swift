//
//  PlayService.swift
//  Outsmart
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

nonisolated enum PlayError: LocalizedError {
    case notLoggedIn
    case noQuizzesAvailable
    case quizNotFound
    case lobbyNotFound
    case lobbyUnavailable

    var errorDescription: String? {
        switch self {
        case .notLoggedIn: return "Please log in before playing."
        case .noQuizzesAvailable: return "There are no quizzes available right now."
        case .quizNotFound: return "This quiz could not be found."
        case .lobbyNotFound: return "No open game was found with that code."
        case .lobbyUnavailable: return "This game is full or has already started."
        }
    }
}

class PlayService {

    private let db = Firestore.firestore()
    private let notificationService = NotificationService()

    private let quizzesCollection = "quizzes"
    private let suggestionsCollection = "SuggestedCategories"
    private let lobbiesCollection = "lobbies"
    private let playersCollection = "players"
    private let soloScoresCollection = "soloScores"

    static let matchmakingDuration: TimeInterval = 60

    private var lobbies: CollectionReference {
        db.collection(lobbiesCollection)
    }

    func fetchQuizzes(categoryTitle: String) async throws -> [AdminQuizItem] {
        let wantedCategory = Self.normalizedCategory(categoryTitle)

        return try await fetchAllQuizzes().filter {
            Self.normalizedCategory($0.category) == wantedCategory
        }
    }

    private static func normalizedCategory(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    func fetchAllQuizzes() async throws -> [AdminQuizItem] {
        let snapshot = try await db.collection(quizzesCollection).getDocuments()
        return decodeQuizzes(snapshot)
    }

    func fetchQuiz(id: String) async throws -> AdminQuizItem {
        let document = try await db.collection(quizzesCollection).document(id).getDocument()

        guard document.exists else { throw PlayError.quizNotFound }
        return try document.data(as: AdminQuizItem.self)
    }

    private func decodeQuizzes(_ snapshot: QuerySnapshot) -> [AdminQuizItem] {
        snapshot.documents
            .compactMap { document in
                do {
                    return try document.data(as: AdminQuizItem.self)
                } catch {
                    print("❌ PlayService – quiz \(document.documentID) could not be read: \(error)")
                    return nil
                }
            }
            .filter { !$0.questions.isEmpty }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func suggestCategory(title: String, username: String) async throws {
        guard let userID = Auth.auth().currentUser?.uid else {
            throw PlayError.notLoggedIn
        }

        let reference = db.collection(suggestionsCollection).document()

        let notification = try notificationService.prepareNotification(
            recipientID: NotificationService.adminID,
            senderID: userID,
            type: .categorySuggestion,
            title: "New Category Suggestion",
            message: "A player suggested a new category.",
            relatedID: reference.documentID
        )

        let batch = db.batch()

        batch.setData([
            "title": title,
            "username": username,
            "playerID": userID
        ], forDocument: reference)

        batch.setData(notification.data, forDocument: notification.reference)

        try await batch.commit()
    }

    func findOrCreatePublicLobby(quiz: AdminQuizItem, player: MatchPlayer) async throws -> MatchLobby {
        let snapshot = try await lobbies
            .whereField("quizID", isEqualTo: quiz.id)
            .whereField("status", isEqualTo: LobbyStatus.waiting.rawValue)
            .whereField("isPrivate", isEqualTo: false)
            .getDocuments()

        let openLobbies = snapshot.documents
            .compactMap { try? $0.data(as: MatchLobby.self) }
            .filter { $0.isOpenForMatchmaking || $0.players[player.id] != nil }
            .sorted { $0.players.count > $1.players.count }

        for lobby in openLobbies {
            if let joined = try? await joinLobby(id: lobby.id, player: player) {
                return joined
            }
        }

        return try await createLobby(quiz: quiz, host: player, isPrivate: false)
    }

    func joinRandomLobby(player: MatchPlayer) async throws -> MatchLobby {
        let snapshot = try await lobbies
            .whereField("status", isEqualTo: LobbyStatus.waiting.rawValue)
            .whereField("isPrivate", isEqualTo: false)
            .getDocuments()

        let openLobbies = snapshot.documents
            .compactMap { try? $0.data(as: MatchLobby.self) }
            .filter(\.isOpenForMatchmaking)
            .shuffled()

        for lobby in openLobbies {
            if let joined = try? await joinLobby(id: lobby.id, player: player) {
                return joined
            }
        }

        guard let randomQuiz = try await fetchAllQuizzes().randomElement() else {
            throw PlayError.noQuizzesAvailable
        }
        return try await findOrCreatePublicLobby(quiz: randomQuiz, player: player)
    }

    func createLobby(quiz: AdminQuizItem, host: MatchPlayer, isPrivate: Bool, maxPlayers: Int = 8) async throws -> MatchLobby {
        let now = Date()

        let lobby = MatchLobby(
            quizID: quiz.id,
            quizTitle: quiz.title,
            category: quiz.category,
            hostID: host.id,
            isPrivate: isPrivate,
            joinCode: isPrivate ? Self.generateJoinCode() : nil,
            maxPlayers: maxPlayers,
            createdAt: now,
            matchmakingEndsAt: isPrivate ? .distantFuture : now.addingTimeInterval(Self.matchmakingDuration),
            players: [host.id: host]
        )

        let lobbyData = try Firestore.Encoder().encode(lobby)
        try await lobbies.document(lobby.id).setData(lobbyData)
        return lobby
    }

    func joinPrivateLobby(code: String, player: MatchPlayer) async throws -> MatchLobby {
        let snapshot = try await lobbies
            .whereField("joinCode", isEqualTo: code.uppercased())
            .whereField("status", isEqualTo: LobbyStatus.waiting.rawValue)
            .getDocuments()

        guard let document = snapshot.documents.first else { throw PlayError.lobbyNotFound }
        return try await joinLobby(id: document.documentID, player: player)
    }

    func joinLobby(id: String, player: MatchPlayer) async throws -> MatchLobby {
        let reference = lobbies.document(id)
        let playerData = try Firestore.Encoder().encode(player)

        let result = try await db.runTransaction { @Sendable transaction, errorPointer -> Any? in
            do {
                var lobby = try transaction.getDocument(reference).data(as: MatchLobby.self)

                if lobby.players[player.id] != nil { return lobby }

                let windowOpen = lobby.isPrivate || Date() < lobby.matchmakingEndsAt
                guard lobby.status == .waiting, !lobby.isFull, windowOpen else {
                    throw PlayError.lobbyUnavailable
                }

                transaction.updateData(["players.\(player.id)": playerData], forDocument: reference)
                lobby.players[player.id] = player
                return lobby
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }

        guard let lobby = result as? MatchLobby else { throw PlayError.lobbyUnavailable }
        return lobby
    }

    @discardableResult
    func startLobby(id: String) async throws -> Bool {

        let reference = lobbies.document(id)

        let hostedReference = db.collection("hostedQuizzes")
            .document(id)

        let result = try await db.runTransaction {
            @Sendable transaction, errorPointer -> Any? in

            do {

                let lobby = try transaction
                    .getDocument(reference)
                    .data(as: MatchLobby.self)

                if lobby.status == .inProgress {
                    return true
                }

                let hostDecides = lobby.isPrivate && !lobby.isTournament
                let enoughPlayers =
                    hostDecides ||
                    lobby.players.count >= lobby.minPlayers

                guard lobby.status == .waiting,
                      enoughPlayers else {
                    return false
                }

                transaction.updateData(
                    ["status": LobbyStatus.inProgress.rawValue],
                    forDocument: reference
                )

                transaction.setData(
                    [
                        "hostID": lobby.hostID,
                        "quizID": lobby.quizID,
                        "startedAt": FieldValue.serverTimestamp()
                    ],
                    forDocument: hostedReference
                )

                return true

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }
        }

        return result as? Bool ?? false
    }

    func recordAnswer(lobbyID: String, playerID: String, score: Int, correctAnswers: Int, answeredCount: Int) async throws {
        try await lobbies.document(lobbyID).updateData([
            "players.\(playerID).score": score,
            "players.\(playerID).correctAnswers": correctAnswers,
            "players.\(playerID).answeredCount": answeredCount
        ])
    }

    func finishLobby(id: String) async throws {
        try await lobbies.document(id).updateData(["status": LobbyStatus.finished.rawValue])
    }

    func leaveLobby(id: String, playerID: String) async throws {
        let reference = lobbies.document(id)

        _ = try await db.runTransaction { @Sendable transaction, errorPointer -> Any? in
            do {
                let snapshot = try transaction.getDocument(reference)
                guard snapshot.exists else { return nil }

                let lobby = try snapshot.data(as: MatchLobby.self)
                let isLastPlayer = lobby.players.count <= 1
                let privateHostLeftLobby = lobby.isPrivate && lobby.hostID == playerID && lobby.status == .waiting

                if isLastPlayer || privateHostLeftLobby {
                    transaction.deleteDocument(reference)
                } else {
                    transaction.updateData(["players.\(playerID)": FieldValue.delete()], forDocument: reference)
                }
            } catch {
                errorPointer?.pointee = error as NSError
            }
            return nil
        }
    }

    func listenToLobby(id: String, onChange: @escaping (MatchLobby?) -> Void) -> ListenerRegistration {
        lobbies.document(id).addSnapshotListener { snapshot, _ in
            guard let snapshot, snapshot.exists else {
                onChange(nil)
                return
            }
            onChange(try? snapshot.data(as: MatchLobby.self))
        }
    }

    func saveSoloScore(quizID: String, score: SoloScore) async throws {
        let reference = db.collection(quizzesCollection).document(quizID)
            .collection(soloScoresCollection).document(score.id)
        let scoreData = try Firestore.Encoder().encode(score)

        _ = try await db.runTransaction { @Sendable transaction, errorPointer -> Any? in
            do {
                let existing = try transaction.getDocument(reference)
                let previousBest = existing.data()?["score"] as? Int ?? -1

                if score.score > previousBest {
                    transaction.setData(scoreData, forDocument: reference)
                }
            } catch {
                errorPointer?.pointee = error as NSError
            }
            return nil
        }
    }

    func fetchSoloLeaderboard(quizID: String, limit: Int = 10) async throws -> [SoloScore] {
        let snapshot = try await db.collection(quizzesCollection).document(quizID)
            .collection(soloScoresCollection)
            .order(by: "score", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: SoloScore.self) }
    }

    func addXP(playerID: String, amount: Int) async throws {
        guard amount > 0 else { return }

        try await db.collection(playersCollection).document(playerID).updateData([
            "xp": FieldValue.increment(Int64(amount))
        ])
    }

    static func generateJoinCode() -> String {
        let characters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).compactMap { _ in characters.randomElement() })
    }
}
