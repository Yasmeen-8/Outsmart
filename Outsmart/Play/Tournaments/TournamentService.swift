//
//  TournamentService.swift
//  Outsmart
//
//  Every Firestore read/write the Tournaments feature needs:
//  tournaments list, registration, the shared scheduled lobby, results and rewards.
//

import Foundation
import FirebaseFirestore

// Errors a tournament can show to the player
nonisolated enum TournamentError: LocalizedError {
    case comingSoon
    case lobbyNotOpenYet(Date)
    case alreadyStarted
    case full
    case notEnoughPlayers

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
        }
    }
}

class TournamentService {

    private let db = Firestore.firestore()
    private let playService = PlayService()

    // Firestore collection names
    private let tournamentsCollection = "tournaments"
    private let participantsCollection = "participants"
    private let resultsCollection = "results"
    private let lobbiesCollection = "lobbies"
    private let playersCollection = "players"

    // Tournament lobbies have no real host; this keeps PlayService from closing the
    // lobby for everyone when the first player leaves (that only happens to private hosts)
    static let lobbyHostID = "tournament"

    private var tournaments: CollectionReference {
        db.collection(tournamentsCollection)
    }


    // MARK: - Tournaments List

    // ⭐️ Live list of every active tournament that hasn't ended yet, soonest first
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
                        // Shows in the Xcode console which tournament is missing a required field
                        print("❌ TournamentService – tournament \(document.documentID) could not be read: \(error)")
                        return nil
                    }
                }
                .filter { $0.isActive && $0.status() != .ended }
                .sorted { $0.startsAt < $1.startsAt }

            onChange(list)
        }
    }
    /*
     HOW IT WORKS:
     The listener keeps the Tournaments page live: when an admin adds, edits or hides a
     tournament in Firestore, the cards update without reopening the screen. Only
     `title`, `quizID`, `registrationOpensAt` and `startsAt` are required; every other
     field has a default (see Tournament.init(from:)). The document ID is used as the
     tournament ID, so it doesn't need an "id" field.
     */

    // The tournament's quiz with the tournament timer applied (e.g. 10 seconds per question)
    func fetchQuiz(for tournament: Tournament) async throws -> AdminQuizItem {
        var quiz = try await playService.fetchQuiz(id: tournament.quizID)
        quiz.timerEnabled = true
        quiz.timerValue = max(1, tournament.secondsPerQuestion)
        return quiz
    }


    // MARK: - Registration

    private func participantReference(tournamentID: String, playerID: String) -> DocumentReference {
        tournaments.document(tournamentID).collection(participantsCollection).document(playerID)
    }

    func isRegistered(tournamentID: String, playerID: String) async throws -> Bool {
        try await participantReference(tournamentID: tournamentID, playerID: playerID)
            .getDocument()
            .exists
    }

    // ⭐️ "Participate": saves the player under tournaments/{id}/participants/{uid}
    func register(tournament: Tournament, player: MatchPlayer) async throws {
        guard tournament.status() == .open else {
            throw tournament.status() == .comingSoon ? TournamentError.comingSoon : TournamentError.alreadyStarted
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

    func unregister(tournamentID: String, playerID: String) async throws {
        try await participantReference(tournamentID: tournamentID, playerID: playerID).delete()
    }

    // How many players have registered (Firestore count query, no documents downloaded)
    func participantCount(tournamentID: String) async throws -> Int {
        let snapshot = try await tournaments.document(tournamentID)
            .collection(participantsCollection)
            .count
            .getAggregation(source: .server)
        return snapshot.count.intValue
    }


    // MARK: - Scheduled Lobby

    // ⭐️ Joins the tournament's shared lobby, creating it if this player is the first one in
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
            isPrivate: true,                         // hidden from Play Now / Random matchmaking
            joinCode: nil,
            minPlayers: max(1, tournament.minPlayers),
            maxPlayers: max(2, tournament.maxPlayers),
            createdAt: now,
            matchmakingEndsAt: tournament.startsAt,  // the lobby "timer" is the tournament start
            players: [player.id: player],
            tournamentID: tournament.id
        )

        let lobbyData = try Firestore.Encoder().encode(newLobby)
        let playerData = try Firestore.Encoder().encode(player)

        let result = try await db.runTransaction { @Sendable transaction, errorPointer -> Any? in
            do {
                let snapshot = try transaction.getDocument(reference)

                // First player in → create the lobby
                guard snapshot.exists else {
                    transaction.setData(lobbyData, forDocument: reference)
                    return newLobby
                }

                var lobby = try snapshot.data(as: MatchLobby.self)

                // Already inside (e.g. came back to the screen) → nothing to change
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
    /*
     HOW IT WORKS:
     1. Every tournament has ONE lobby with a fixed ID: lobbies/tournament_{tournamentID}.
        A fixed ID means there is no "who creates it?" race: the transaction creates it
        if it doesn't exist, or adds the player under `players.{uid}` if it does.
     2. The lobby is marked private (so Play Now / Random never put strangers in it) and
        carries `tournamentID`, so PlayService only starts it with `minPlayers`.
     3. The lobby can only be joined inside the window [lobbyOpensAt, startsAt).
        After the start, `status` is "inProgress" and late players are turned away.
     */

    // ⭐️ Called by every phone in the lobby when the start time arrives
    func startLobby(tournament: Tournament) async throws -> Bool {
        try await playService.startLobby(id: tournament.lobbyID)
    }
    /*
     HOW IT WORKS:
     PlayService.startLobby runs a transaction, so even if 50 phones call it at the same
     second only the first one flips the status to "inProgress"; the rest just see it
     already started. It returns false when fewer than `minPlayers` joined.
     */

    func leaveLobby(tournament: Tournament, playerID: String) async throws {
        try await playService.leaveLobby(id: tournament.lobbyID, playerID: playerID)
    }

    func listenToLobby(tournament: Tournament, onChange: @escaping (MatchLobby?) -> Void) -> ListenerRegistration {
        playService.listenToLobby(id: tournament.lobbyID, onChange: onChange)
    }


    // MARK: - Results & Rewards

    // ⭐️ Saves the player's final result and gives them the tournament rewards if they earned them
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
    /*
     HOW IT WORKS:
     One batch writes both documents, so the result and the reward are saved together:
     - tournaments/{id}/results/{uid} → used for a tournament leaderboard.
     - players/{uid}.achievements / unlockedProfileImages → `arrayUnion` only adds the
       badge/picture if the player doesn't already have it.
     */

    // Final standings of a tournament, highest score first
    func fetchResults(tournamentID: String, limit: Int = 50) async throws -> [TournamentResult] {
        let snapshot = try await tournaments.document(tournamentID)
            .collection(resultsCollection)
            .order(by: "score", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: TournamentResult.self) }
    }
}
