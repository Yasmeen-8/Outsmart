//
//  AchievementService.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation
import FirebaseFirestore

class AchievementService {

    private let db = Firestore.firestore()

    // Calculate progress towards an achievement
    func progress(for achievement: Achievement, player: Player, records: [GameRecord]) -> Int {

        switch achievement.requirement {

        case .gamesPlayed:
            return records.count

        case .perfectGames:
            return records.filter { $0.accuracy == 1.0 }.count

        case .multiplayerWins:
            return records.filter { $0.isWin }.count

        case .friends:
            return player.friends.count
        }
    }

    // Unlock achievements and synchronize public profile badges
    func unlockAchievements(player: Player, records: [GameRecord]) async throws -> [String] {

        let newlyUnlocked = Achievement.all.filter { achievement in
            !player.achievements.contains(achievement.id) &&
            progress(for: achievement, player: player, records: records) >= achievement.target
        }.map { $0.id }

        let allUnlocked = player.achievements + newlyUnlocked

        guard !allUnlocked.isEmpty else { return [] }

        let playerRef = db.collection("players").document(player.id)
        let publicProfileRef = db.collection("publicProfiles").document(player.id)

        let batch = db.batch()

        if !newlyUnlocked.isEmpty {
            batch.updateData([
                "achievements": FieldValue.arrayUnion(newlyUnlocked)
            ], forDocument: playerRef)
        }

        batch.updateData([
            "achievements": allUnlocked
        ], forDocument: publicProfileRef)
        try await batch.commit()
        return newlyUnlocked
    }
}
