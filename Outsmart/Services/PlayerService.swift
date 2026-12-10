//
//  PlayerService.swift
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
        
            print("Player data:", data)

            try await db.collection("players")
                .document(player.id)
                .setData(data)
        }

    func playerExists(userID: String) async throws -> Bool {
        let document = try await db.collection("players")
            .document(userID)
            .getDocument(source: .server)

        return document.exists
    }
    
    
}
