//
//  PlayService.swift
//  Outsmart
//
//  Every Firestore read/write the "Play" system needs:
//  quizzes, category suggestions, lobbies (matchmaking + live game), solo scores and XP.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

// Errors the play system can show to the player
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

    // Firestore collection names (kept in one place so they are easy to change)
    private let quizzesCollection = "quizzes"
    private let suggestionsCollection = "SuggestedCategories"
    private let lobbiesCollection = "lobbies"
    private let playersCollection = "players"
    private let soloScoresCollection = "soloScores"

    // How long a public lobby waits for players before giving up
    static let matchmakingDuration: TimeInterval = 60

    private var lobbies: CollectionReference {
        db.collection(lobbiesCollection)
    }


    // MARK: - Quizzes

    // ⭐️ Loads every quiz that belongs to one category (e.g. "General Knowledge")
    func fetchQuizzes(categoryTitle: String) async throws -> [AdminQuizItem] {
        let wantedCategory = Self.normalizedCategory(categoryTitle)

        return try await fetchAllQuizzes().filter {
            Self.normalizedCategory($0.category) == wantedCategory
        }
    }
    /*
     HOW IT WORKS:
     Quizzes store their category as plain text picked from the "Create a Quiz" menu,
     while the category cards come from the "Categories" collection. Those two texts
     can differ slightly ("General Knowledge" vs "General knowledge " ), and a Firestore
     `isEqualTo` query is exact and case-sensitive, so it would return nothing.
     Instead, all quizzes are loaded and compared ignoring capital letters, accents and
     extra spaces, so a quiz always shows up under its category.
     */

    // "  General  knowledge " → "general knowledge"
    private static func normalizedCategory(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    // Loads every quiz (used by "Join a random Game" to pick a random quiz)
    func fetchAllQuizzes() async throws -> [AdminQuizItem] {
        let snapshot = try await db.collection(quizzesCollection).getDocuments()
        return decodeQuizzes(snapshot)
    }

    // Loads a single quiz (used when joining a lobby that someone else created)
    func fetchQuiz(id: String) async throws -> AdminQuizItem {
        let document = try await db.collection(quizzesCollection).document(id).getDocument()

        guard document.exists else { throw PlayError.quizNotFound }
        return try document.data(as: AdminQuizItem.self)
    }

    // Converts documents into quizzes, skipping broken ones and quizzes with no questions
    private func decodeQuizzes(_ snapshot: QuerySnapshot) -> [AdminQuizItem] {
        snapshot.documents
            .compactMap { document in
                do {
                    return try document.data(as: AdminQuizItem.self)
                } catch {
                    // Shows in the Xcode console which quiz has a broken structure and why
                    print("❌ PlayService – quiz \(document.documentID) could not be read: \(error)")
                    return nil
                }
            }
            .filter { !$0.questions.isEmpty }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }
    /*
     HOW IT WORKS:
     Uses the same `AdminQuizItem` model the admin and "Create a Quiz" screens save with,
     so a quiz is read back in exactly the structure it was written in. `try?` skips a
     single malformed document instead of failing the whole list.
     */


    // MARK: - Category Suggestions

    // Saves a category suggestion and notifies the admin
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
    /*
     HOW IT WORKS:
     Writes to "SuggestedCategories" with the exact fields the admin's
     CategorySuggestionsView (AdminCategory.swift) reads: `title` and `username`.
     When an admin taps "Add", it becomes a real category in "Categories".
     */


    // MARK: - Matchmaking (Play Now)

    // ⭐️ Finds an open public lobby for this quiz and joins it, or creates a new one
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

        // Try the fullest lobby first so players get matched as fast as possible
        for lobby in openLobbies {
            if let joined = try? await joinLobby(id: lobby.id, player: player) {
                return joined
            }
        }

        return try await createLobby(quiz: quiz, host: player, isPrivate: false)
    }
    /*
     HOW IT WORKS:
     1. Ask Firestore for public lobbies of the SAME quiz that are still "waiting".
     2. Drop lobbies whose 1 minute window already ended or that are full.
     3. Try to join the fullest one first (fills lobbies up quickly).
        Joining runs in a transaction, so if two players race for the last seat
        only one gets it and the other just tries the next lobby.
     4. If nothing could be joined, this player creates a brand new lobby and becomes
        its host; the next players who pick the same quiz will find it in step 1.
     */


    // MARK: - Random Game

    // ⭐️ Joins any open public lobby, or makes one for a random quiz if none exist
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

        // No lobby is running → pick a random quiz and start matchmaking for it
        guard let randomQuiz = try await fetchAllQuizzes().randomElement() else {
            throw PlayError.noQuizzesAvailable
        }
        return try await findOrCreatePublicLobby(quiz: randomQuiz, player: player)
    }
    /*
     HOW IT WORKS:
     Same idea as Play Now, but the quiz doesn't matter: any waiting public lobby
     of ANY quiz is a candidate, picked at random (`shuffled`). If no lobby is going on
     right now, a random quiz is chosen and the normal matchmaking path takes over.
     */


    // MARK: - Lobby Creation & Joining

    // Creates a lobby with this player as host. Also used for custom and private lobbies.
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
            // Private lobbies wait for the host instead of a timer
            matchmakingEndsAt: isPrivate ? .distantFuture : now.addingTimeInterval(Self.matchmakingDuration),
            players: [host.id: host]
        )

        let lobbyData = try Firestore.Encoder().encode(lobby)
        try await lobbies.document(lobby.id).setData(lobbyData)
        return lobby
    }
    /*
     HOW IT WORKS:
     Public lobbies get a `matchmakingEndsAt` one minute in the future; every phone in
     the lobby counts down to that same moment. Private lobbies get an invitation code
     and never time out: the host decides when to start (see `startLobby`).
     `maxPlayers` lets a player create a custom-sized lobby.
     */

    // ⭐️ PRIVATE LOBBY HOOK: joins a private lobby using its invitation code
    func joinPrivateLobby(code: String, player: MatchPlayer) async throws -> MatchLobby {
        let snapshot = try await lobbies
            .whereField("joinCode", isEqualTo: code.uppercased())
            .whereField("status", isEqualTo: LobbyStatus.waiting.rawValue)
            .getDocuments()

        guard let document = snapshot.documents.first else { throw PlayError.lobbyNotFound }
        return try await joinLobby(id: document.documentID, player: player)
    }
    /*
     HOW IT WORKS:
     Ready for the Private Game feature: the host creates a lobby with
     `createLobby(quiz:host:isPrivate: true)`, shares `joinCode`, friends call this
     function, and the host calls `startLobby` when everyone is in. The game itself
     then runs through the exact same GameSessionView as public games.
     */

    // ⭐️ Joins a lobby by ID inside a transaction (safe when many players join at once)
    func joinLobby(id: String, player: MatchPlayer) async throws -> MatchLobby {
        let reference = lobbies.document(id)
        let playerData = try Firestore.Encoder().encode(player)

        let result = try await db.runTransaction { @Sendable transaction, errorPointer -> Any? in
            do {
                var lobby = try transaction.getDocument(reference).data(as: MatchLobby.self)

                // Already inside (e.g. re-opened the app) → nothing to change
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
    /*
     HOW IT WORKS:
     A Firestore transaction reads the lobby, checks it is still waiting / not full /
     still inside its time window, then adds this player under `players.{uid}`.
     If another phone changed the lobby at the same moment, Firestore automatically
     re-runs the block with the fresh data, so a lobby can never go over `maxPlayers`.
     The block is `@Sendable` because Firestore runs transactions off the main thread.
     */


    // MARK: - Lobby Game Flow

    // Moves a waiting lobby to "inProgress" (called at the end of matchmaking or by a private host).
    // Returns true when the lobby is in progress after the call.
    // Starts a multiplayer quiz and records it in the statistics
    @discardableResult
    func startLobby(id: String) async throws -> Bool {

        let reference = lobbies.document(id)

        // Permanent record of the hosted quiz
        let hostedReference = db.collection("hostedQuizzes")
            .document(id)

        let result = try await db.runTransaction {
            @Sendable transaction, errorPointer -> Any? in

            do {

                let lobby = try transaction
                    .getDocument(reference)
                    .data(as: MatchLobby.self)

                // Prevents starting and counting the same game twice
                if lobby.status == .inProgress {
                    return true
                }

                // Checks whether enough players have joined. A private host can start
                // whenever they like; public and tournament lobbies need `minPlayers`.
                let hostDecides = lobby.isPrivate && !lobby.isTournament
                let enoughPlayers =
                    hostDecides ||
                    lobby.players.count >= lobby.minPlayers

                guard lobby.status == .waiting,
                      enoughPlayers else {
                    return false
                }

                // Starts the multiplayer game
                transaction.updateData(
                    ["status": LobbyStatus.inProgress.rawValue],
                    forDocument: reference
                )

                // Records the hosted quiz permanently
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
    /*
     HOW IT WORKS:
     Every phone in the lobby may call this when its countdown hits zero. The
     transaction makes it safe: the first call flips the status, every other call
     sees "inProgress" already and just returns true. If a player left at the last
     second and the lobby dropped under 3 players, it returns false so the phone can
     offer the solo game instead of waiting forever. The status change also reaches
     every phone through the lobby listener, which starts the quiz everywhere.
     */

    // ⭐️ Saves this player's live progress after each answer
    func recordAnswer(lobbyID: String, playerID: String, score: Int, correctAnswers: Int, answeredCount: Int) async throws {
        try await lobbies.document(lobbyID).updateData([
            "players.\(playerID).score": score,
            "players.\(playerID).correctAnswers": correctAnswers,
            "players.\(playerID).answeredCount": answeredCount
        ])
    }
    /*
     HOW IT WORKS:
     Only this player's own fields are touched (dot paths into the `players` map), so
     players answering at the same time never overwrite each other. Totals (not +1s)
     are written, so sending the same update twice can't double count anything.
     The other phones receive the change instantly through their listener; that is how
     they know when everyone has answered and the next question can be shown.
     */

    // Marks the game as finished once every player completed every question
    func finishLobby(id: String) async throws {
        try await lobbies.document(id).updateData(["status": LobbyStatus.finished.rawValue])
    }

    // Removes a player from a lobby; the last player out deletes the lobby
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
    /*
     HOW IT WORKS:
     - Normal case: deletes only `players.{uid}`, so the remaining players keep playing
       (their "has everyone answered?" check simply stops waiting for this player).
     - Last player leaving: the lobby document is deleted so dead lobbies don't stay
       in matchmaking results.
     - Private host leaving the waiting room: the lobby is closed for everyone,
       matching how the existing private game system behaves.
     */

    // ⭐️ Live updates for one lobby (nil means the lobby was deleted)
    func listenToLobby(id: String, onChange: @escaping (MatchLobby?) -> Void) -> ListenerRegistration {
        lobbies.document(id).addSnapshotListener { snapshot, _ in
            guard let snapshot, snapshot.exists else {
                onChange(nil)
                return
            }
            onChange(try? snapshot.data(as: MatchLobby.self))
        }
    }
    /*
     HOW IT WORKS:
     Firestore pushes the full lobby document every time anything in it changes
     (a player joins/leaves, answers a question, or the status changes). The
     GameSessionViewModel reacts to each update: start the quiz, move to the next
     question, or refresh the standings.
     */


    // MARK: - Solo Scores

    // Saves a solo result, keeping only the player's best score for that quiz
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
    /*
     HOW IT WORKS:
     Stored under the quiz itself (quizzes/{quizID}/soloScores/{uid}) so all players
     who played that quiz solo are grouped together. The transaction only overwrites
     the document when the new score beats the player's previous best.
     */

    // Top solo scores for a quiz, highest first
    func fetchSoloLeaderboard(quizID: String, limit: Int = 10) async throws -> [SoloScore] {
        let snapshot = try await db.collection(quizzesCollection).document(quizID)
            .collection(soloScoresCollection)
            .order(by: "score", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: SoloScore.self) }
    }


    // MARK: - Player XP

    // ⭐️ Adds the score earned in a game to the player's XP total
    func addXP(playerID: String, amount: Int) async throws {
        guard amount > 0 else { return }

        try await db.collection(playersCollection).document(playerID).updateData([
            "xp": FieldValue.increment(Int64(amount))
        ])
    }
    /*
     HOW IT WORKS:
     `FieldValue.increment` adds to the value on the server, so the XP is correct even
     if two games finish at the same time on different devices (no read-modify-write).
     */


    // MARK: - Helpers

    // 6 character invitation code without look-alike characters (O/0, I/1)
    static func generateJoinCode() -> String {
        let characters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).compactMap { _ in characters.randomElement() })
    }
}
