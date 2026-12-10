//
//  PlayerServise.swift
//  Outsmart
//
//  Created by Zahraa on 06/12/2026.
//

import Foundation
import FirebaseFirestore

class PlayerService {

    private let db = Firestore.firestore()
    
    func createPlayer(player: Player) async throws {
            let data = try Firestore.Encoder().encode(player)

            try await db.collection("players")
                .document(player.id)
                .setData(data)
        }
}
