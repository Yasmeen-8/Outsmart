//
//  PrivateGameService.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  Creates, joins, starts and listens to private games in Firestore.
//

import Foundation
import FirebaseFirestore

enum PrivateGameError: LocalizedError {
    case notFound
    case full

    var errorDescription: String? {
        switch self {
        case .notFound: return "No open game found with that code."
        case .full: return "This game is full."
        }
    }
}

class PrivateGameService {

    private let db = Firestore.firestore()

    private var games: CollectionReference {
        db.collection("privateGames")
    }

    // MARK: - Create

    func createGame(host: Player, quizTitle: String, maxPlayers: Int) async throws -> PrivateGame {

        // Keep generating until no open game is using the code
        var code = generateCode()
        while try await isCodeInUse(code) {
            code = generateCode()
        }

        let hostPlayer = PrivateGamePlayer(id: host.id, username: host.username, profileImage: host.profileImage)

        let game = PrivateGame(
            code: code,
            hostID: host.id,
            quizTitle: quizTitle,
            maxPlayers: maxPlayers,
            players: [hostPlayer]
        )

        let data = try Firestore.Encoder().encode(game)
        try await games.document(game.id).setData(data)

        return game
    }

    // MARK: - Join

    func joinGame(code: String, player: Player) async throws -> PrivateGame {

        let snapshot = try await games
            .whereField("code", isEqualTo: code.uppercased())
            .whereField("status", isEqualTo: PrivateGameStatus.waiting.rawValue)
            .getDocuments()

        guard let document = snapshot.documents.first else {
            throw PrivateGameError.notFound
        }

        var game = try document.data(as: PrivateGame.self)

        // Already in this lobby
        if game.players.contains(where: { $0.id == player.id }) {
            return game
        }

        guard !game.isFull else {
            throw PrivateGameError.full
        }

        let lobbyPlayer = PrivateGamePlayer(id: player.id, username: player.username, profileImage: player.profileImage)
        let playerData = try Firestore.Encoder().encode(lobbyPlayer)

        try await games.document(game.id).updateData([
            "players": FieldValue.arrayUnion([playerData])
        ])

        game.players.append(lobbyPlayer)
        return game
    }

    // MARK: - Start / Leave

    func startGame(gameID: String) async throws {
        try await games.document(gameID).updateData([
            "status": PrivateGameStatus.started.rawValue
        ])
    }

    // If the host leaves, the whole game is deleted
    func leaveGame(_ game: PrivateGame, playerID: String) async throws {

        if game.hostID == playerID {
            try await games.document(game.id).delete()

        } else if let lobbyPlayer = game.players.first(where: { $0.id == playerID }) {
            let playerData = try Firestore.Encoder().encode(lobbyPlayer)

            try await games.document(game.id).updateData([
                "players": FieldValue.arrayRemove([playerData])
            ])
        }
    }

    // MARK: - Live updates

    // Calls onChange every time the game changes (nil = game was deleted)
    func listenToGame(gameID: String, onChange: @escaping (PrivateGame?) -> Void) -> ListenerRegistration {
        games.document(gameID).addSnapshotListener { snapshot, _ in
            guard let snapshot, snapshot.exists else {
                onChange(nil)
                return
            }
            onChange(try? snapshot.data(as: PrivateGame.self))
        }
    }

    // MARK: - Helpers

    // 6 characters, without letters that look alike (O/0, I/1)
    private func generateCode() -> String {
        let characters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).map { _ in characters.randomElement()! })
    }

    private func isCodeInUse(_ code: String) async throws -> Bool {
        let snapshot = try await games
            .whereField("code", isEqualTo: code)
            .whereField("status", isEqualTo: PrivateGameStatus.waiting.rawValue)
            .getDocuments()

        return !snapshot.isEmpty
    }
}
