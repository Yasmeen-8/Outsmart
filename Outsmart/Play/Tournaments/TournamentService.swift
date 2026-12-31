//
//  TournamentService.swift
//  Outsmart
//

import Foundation
import FirebaseFirestore

nonisolated enum TournamentError: LocalizedError {
    case comingSoon
    case lobbyNotOpenYet(Date)
    case alreadyStarted
    case full
    case notEnoughPlayers
    case ended
    case alreadyPlayed

    var errorDescription: String? {
        switch self {
        case .comingSoon:
            return "This tournament isn't open yet."
        case .lobbyNotOpenYet(let date):
            return "The lobby opens at \(date.formatted(date: .omitted, time: .shortened)). You're registered, come back then!"
        case .alreadyStarted:
            return "This tournament has already started."
        case .full:
            return "This tournament is full."
        case .notEnoughPlayers:
            return "Not enough players joined, so the tournament was cancelled."
        case .ended:
            return "This tournament has ended."
        case .alreadyPlayed:
            return "You've already played in this tournament."
        }
    }
}

class TournamentService {

    private let db = Firestore.firestore()
    private let playService = PlayService()

    private let tournamentsCollection = "tournaments"
    private let participantsCollection = "participants"
    private let resultsCollection = "results"
    private let lobbiesCollection = "lobbies"
    private let playersCollection = "players"

    static let lobbyHostID = "tournament"

    private var tournaments: CollectionReference {
        db.collection(tournamentsCollection)
    }

    func listenToTournaments(onChange: @escaping ([Tournament]) -> Void) -> ListenerRegistration {
        tournaments.addSnapshotListener { snapshot, error in
            if let error {
                print("❌ TournamentService – listening failed: \(error)")
            }

            let list = (snapshot?.documents ?? [])
                .compactMap { document -> Tournament? in
                    do {
                        var tournament = try document.data(as: Tournament.self)
                        tournament.id = document.documentID
                        return tournament
                    } catch {
                        print("❌ TournamentService – tournament \(document.documentID) could not be read: \(error)")
                        return nil
                    }
                }
                .filter { $0.isActive && $0.status() != .ended }
                .sorted { $0.startsAt < $1.startsAt }

            onChange(list)
        }
    }

    func fetchQuiz(for tournament: Tournament) async throws -> AdminQuizItem {
        var quiz = try await playService.fetchQuiz(id: tournament.quizID)
        quiz.timerEnabled = true
        quiz.timerValue = max(1, tournament.secondsPerQuestion)
        return quiz
    }

    private func participantReference(tournamentID: String, playerID: String) -> DocumentReference {
        tournaments.document(tournamentID).collection(participantsCollection).document(playerID)
    }

    func isRegistered(tournamentID: String, playerID: String) async throws -> Bool {
        try await participantReference(tournamentID: tournamentID, playerID: playerID)
            .getDocument()
            .exists
    }

    func register(tournament: Tournament, player: MatchPlayer) async throws {
        switch tournament.status() {
        case .open, .started:
            break
        case .comingSoon:
            throw TournamentError.comingSoon
        case .ended:
            throw TournamentError.ended
        }

        let participant = TournamentParticipant(
            id: player.id,
            username: player.username,
            profileImage: player.profileImage
        )
        let data = try Firestore.Encoder().encode(participant)

        try await participantReference(tournamentID: tournament.id, playerID: player.id)
            .setData(data, merge: true)
    }

    func hasResult(tournamentID: String, playerID: String) async throws -> Bool {
        try await tournaments.document(tournamentID)
            .collection(resultsCollection).document(playerID)
            .getDocument()
            .exists
    }

    /// Placement a score would get among the results saved so far (1 = best).
    func placement(for score: Int, tournamentID: String, excluding playerID: String) async throws -> Int {
        let snapshot = try await tournaments.document(tournamentID)
            .collection(resultsCollection)
            .whereField("score", isGreaterThan: score)
            .getDocuments()
        let better = snapshot.documents.filter { $0.documentID != playerID }.count
        return better + 1
    }

    func unregister(tournamentID: String, playerID: String) async throws {
        try await participantReference(tournamentID: tournamentID, playerID: playerID).delete()
    }

    func participantCount(tournamentID: String) async throws -> Int {
        let snapshot = try await tournaments.document(tournamentID)
            .collection(participantsCollection)
            .count
            .getAggregation(source: .server)
        return snapshot.count.intValue
    }

    func joinLobby(tournament: Tournament, quiz: AdminQuizItem, player: MatchPlayer) async throws -> MatchLobby {
        let now = Date()
        guard now < tournament.startsAt else { throw TournamentError.alreadyStarted }
        guard tournament.isLobbyOpen(at: now) else { throw TournamentError.lobbyNotOpenYet(tournament.lobbyOpensAt) }

        let reference = db.collection(lobbiesCollection).document(tournament.lobbyID)

        let newLobby = MatchLobby(
            id: tournament.lobbyID,
            quizID: quiz.id,
            quizTitle: quiz.title,
            category: tournament.category.isEmpty ? quiz.category : tournament.category,
            hostID: Self.lobbyHostID,
            isPrivate: true,
            joinCode: nil,
            minPlayers: max(1, tournament.minPlayers),
            maxPlayers: max(2, tournament.maxPlayers),
            createdAt: now,
            matchmakingEndsAt: tournament.startsAt,
            players: [player.id: player],
            tournamentID: tournament.id
        )

        let lobbyData = try Firestore.Encoder().encode(newLobby)
        let playerData = try Firestore.Encoder().encode(player)

        let result = try await db.runTransaction { @Sendable transaction, errorPointer -> Any? in
            do {
                let snapshot = try transaction.getDocument(reference)

                guard snapshot.exists else {
                    transaction.setData(lobbyData, forDocument: reference)
                    return newLobby
                }

                var lobby = try snapshot.data(as: MatchLobby.self)

                if lobby.players[player.id] != nil { return lobby }

                guard lobby.status == .waiting else { throw TournamentError.alreadyStarted }
                guard !lobby.isFull else { throw TournamentError.full }

                transaction.updateData(["players.\(player.id)": playerData], forDocument: reference)
                lobby.players[player.id] = player
                return lobby
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }

        guard let lobby = result as? MatchLobby else { throw TournamentError.alreadyStarted }
        return lobby
    }

    func startLobby(tournament: Tournament) async throws -> Bool {
        try await playService.startLobby(id: tournament.lobbyID)
    }

    func leaveLobby(tournament: Tournament, playerID: String) async throws {
        try await playService.leaveLobby(id: tournament.lobbyID, playerID: playerID)
    }

    func listenToLobby(tournament: Tournament, onChange: @escaping (MatchLobby?) -> Void) -> ListenerRegistration {
        playService.listenToLobby(id: tournament.lobbyID, onChange: onChange)
    }

    func saveResult(tournament: Tournament, result: TournamentResult) async throws {
        let batch = db.batch()

        let resultReference = tournaments.document(tournament.id)
            .collection(resultsCollection).document(result.id)
        batch.setData(try Firestore.Encoder().encode(result), forDocument: resultReference)

        if result.earnedReward {
            var rewards: [String: Any] = [:]
            if let badgeID = tournament.rewardBadgeID, !badgeID.isEmpty {
                rewards["achievements"] = FieldValue.arrayUnion([badgeID])
            }
            if let image = tournament.rewardProfileImage, !image.isEmpty {
                rewards["unlockedProfileImages"] = FieldValue.arrayUnion([image])
            }
            if !rewards.isEmpty {
                batch.updateData(rewards, forDocument: db.collection(playersCollection).document(result.id))
            }
        }

        try await batch.commit()
    }

    func fetchResults(tournamentID: String, limit: Int = 50) async throws -> [TournamentResult] {
        let snapshot = try await tournaments.document(tournamentID)
            .collection(resultsCollection)
            .order(by: "score", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: TournamentResult.self) }
    }
}
