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

    // Recalculates the player's points, level and XP from their game history and saves them.
    // Total points = sum of every game's score (same number the Statistics page shows),
    // and every point earned counts as 1 XP towards the next level.
    // Calculates progress from history without saving anything (same source as Statistics).
    func calculateProgress(userID: String) async throws -> PlayerProgress {
        let records = try await fetchHistory(userID: userID)
        let totalPoints = records.reduce(0) { total, record in total + record.score }
        return PlayerProgress(totalPoints: totalPoints)
    }

    // Saves already-calculated progress to Firestore.
    func saveProgress(_ progress: PlayerProgress, userID: String) async throws {
        // 1. The player's main document (players/{userID}) — this is the source of truth.
        try await db.collection("players").document(userID).updateData([
            "points": progress.points,
            "level": progress.level,
            "xp": progress.xp
        ])

        // 2. Public copy for friends' leaderboards. Saved separately so a problem here
        //    never stops the player's own document from updating.
        do {
            try await db.collection("publicProfiles").document(userID).setData([
                "points": progress.points,
                "level": progress.level
            ], merge: true)
        } catch {
            print("❌ Public profile points could not be updated: \(error)")
        }
    }
}
