//
//  PrivateGame.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  A private game lobby that a host creates and friends join with a code.
//  Saved in Firestore at: privateGames/{gameID}
//

import Foundation

struct PrivateGamePlayer: Identifiable, Codable, Hashable {
    let id: String
    var username: String
    var profileImage: String
}

enum PrivateGameStatus: String, Codable {
    case waiting      // in the lobby, players can join
    case started      // host pressed start
    case finished
}

struct PrivateGame: Identifiable, Codable {
    var id: String = UUID().uuidString
    var code: String
    var hostID: String
    var quizTitle: String
    var maxPlayers: Int = 8
    var status: PrivateGameStatus = .waiting
    var players: [PrivateGamePlayer] = []
    var createdAt: Date = Date()

    var isFull: Bool {
        players.count >= maxPlayers
    }
}
