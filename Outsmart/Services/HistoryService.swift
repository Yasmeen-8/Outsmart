//
//  HistoryService.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  Saves and loads a player's game history from Firestore.
//

import Foundation
import FirebaseFirestore

class HistoryService {

    private let db = Firestore.firestore()

    // players/{userID}/history
    private func historyCollection(userID: String) -> CollectionReference {
        db.collection("players").document(userID).collection("history")
    }

    // Call this from the Results page when a game ends
    func saveGame(_ record: GameRecord, userID: String) async throws {
        let data = try Firestore.Encoder().encode(record)

        try await historyCollection(userID: userID)
            .document(record.id)
            .setData(data)
    }

    // Get all games for a player, newest first
    func fetchHistory(userID: String) async throws -> [GameRecord] {
        let snapshot = try await historyCollection(userID: userID)
            .order(by: "playedAt", descending: true)
            .getDocuments()

        // Skip any document that cannot be converted into a GameRecord
        return snapshot.documents.compactMap { document in
            try? document.data(as: GameRecord.self)
        }
    }
}
