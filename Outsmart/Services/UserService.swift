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
    
    //create Player
    func createPlayer(player: Player) async throws {

        let publicProfile = PublicProfile(player: player)

        // Create document references
        let playerRef = db.collection("players").document(player.id)
        let publicProfileRef = db.collection("publicProfiles").document(player.id)

        // Encode both objects
        let playerData = try Firestore.Encoder().encode(player)
        let publicProfileData = try Firestore.Encoder().encode(publicProfile)

        // Create a write batch
        let batch = db.batch()

        // Prepare both documents
        batch.setData(playerData, forDocument: playerRef)
        batch.setData(publicProfileData, forDocument: publicProfileRef)

        // Save both documents together
        try await batch.commit()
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
    
    // Update player profile
    func updatePlayer(userID: String, firstName: String, lastName: String, username: String, bio: String, profileImage: String) async throws {

        // Create document references
        let playerRef = db.collection("players").document(userID)
        let publicProfileRef = db.collection("publicProfiles").document(userID)

        // Prepare the updated information
        let updatedData: [String: Any] = [
            "firstName": firstName,
            "lastName": lastName,
            "username": username,
            "bio": bio,
            "profileImage": profileImage
        ]

        // Create a write batch
        let batch = db.batch()

        // Update both documents
        batch.updateData(updatedData, forDocument: playerRef)
        batch.updateData(updatedData, forDocument: publicProfileRef)

        // Save both updates together
        try await batch.commit()
    }
    
    // Update account privacy
    func updatePrivacy(userID: String, isPrivate: Bool) async throws {

        // Create document references
        let playerRef = db.collection("players").document(userID)
        let publicProfileRef = db.collection("publicProfiles").document(userID)

        // Prepare the updated privacy setting
        let updatedData: [String: Any] = [
            "isPrivate": isPrivate
        ]

        // Create a write batch
        let batch = db.batch()

        // Update both documents
        batch.updateData(updatedData, forDocument: playerRef)
        batch.updateData(updatedData, forDocument: publicProfileRef)

        // Save both updates together
        try await batch.commit()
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
