//
//  UserService.swift
//  Outsmart
//
//  Created by Zahraa on 06/12/2026.
//

import Foundation
import FirebaseFirestore

class UserService {

    private let db = Firestore.firestore()
    
    //Player
    func createPlayer(player: Player) async throws {
            let data = try Firestore.Encoder().encode(player)
        
            print("Player data:", data)

            try await db.collection("players")
                .document(player.id)
                .setData(data)
        }
    
    // get players information using their UID
    func getPlayer(userID: String) async throws -> Player {
        let document = try await db.collection("players")
            .document(userID)
            .getDocument()

        // Convert & return the Firestore document into a Player object
        return try document.data(as: Player.self)
    }

    func playerExists(userID: String) async throws -> Bool {
        let document = try await db.collection("players")
            .document(userID)
            .getDocument(source: .server)

        return document.exists
    }
    
    //Edit user
    func updatePlayer(userID: String, firstName: String, lastName: String, username: String, bio: String, profileImage: String) async throws {

        try await db.collection("players").document(userID).updateData([
            "firstName": firstName,
            "lastName": lastName,
            "username": username,
            "bio": bio,
            "profileImage": profileImage
        ])
    }
    
    
    //Admin
    // Retrieves an admin's information using their UID
    func getAdmin(userID: String) async throws -> Admin {

        let document = try await db.collection("admins")
            .document(userID)
            .getDocument()

        return try document.data(as: Admin.self)
    }

    // Checks whether an admin document exists
    func adminExists(userID: String) async throws -> Bool {

        let document = try await db.collection("admins")
            .document(userID)
            .getDocument(source: .server)

        return document.exists
    }
    
    // Update player email
    func updateEmail(userID: String, newEmail: String) async throws {
        try await Firestore.firestore().collection("players").document(userID).updateData([
            "email": newEmail
        ])
    }
    
    // Delete player document
    func deletePlayer(userID: String) async throws {
        try await Firestore.firestore().collection("players").document(userID).delete()
    }
}
