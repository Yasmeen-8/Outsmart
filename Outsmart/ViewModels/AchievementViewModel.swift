//
//  AchievementViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
class AchievementViewModel {

    private let achievementService = AchievementService()
    private let historyService = HistoryService()
    private let userService = UserService()

    private var player: Player?
    private var records: [GameRecord] = []

    var isLoading = false
    var errorMessage = ""

    // Load and unlock achievements
    func loadAchievements(auth: AuthViewModel) async {

        guard let userID = auth.player?.id else {
            errorMessage = "Player not found."
            return
        }

        isLoading = true
        errorMessage = ""

        defer { isLoading = false }

        do {
            var currentPlayer = try await userService.getPlayer(userID: userID)

            let history = try await historyService.fetchHistory(userID: userID)

            try Task.checkCancellation()

            guard auth.player?.id == userID else { return }

            let newlyUnlocked = try await achievementService.unlockAchievements(player: currentPlayer, records: history)

            guard auth.player?.id == userID else { return }

            currentPlayer.achievements.append(contentsOf: newlyUnlocked)

            player = currentPlayer
            records = history

            // Update the current player's unlocked achievements
            auth.player?.achievements = currentPlayer.achievements

        } catch is CancellationError {
            // Loading cancelled
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Check whether an achievement is unlocked
    func isUnlocked(_ achievement: Achievement) -> Bool {

        return player?.achievements.contains(achievement.id) ?? false
    }

    // Calculate achievement progress
    func progress(for achievement: Achievement) -> Int {

        guard let player else { return 0 }

        if isUnlocked(achievement) {
            return achievement.target
        }

        let progress = achievementService.progress(for: achievement, player: player, records: records)

        return min(progress, achievement.target)
    }

    // All unlocked achievements
    var unlockedAchievements: [Achievement] {

        Achievement.all.filter { isUnlocked($0) }
    }

    // Number of unlocked achievements
    var unlockedCount: Int {

        unlockedAchievements.count
    }
}
