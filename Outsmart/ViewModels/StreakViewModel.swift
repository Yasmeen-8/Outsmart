//
//  StreakViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
class StreakViewModel {

    private let historyService = HistoryService()
    private let streakService = StreakService()

    var streak: Streak = .empty
    var isLoading = false
    var errorMessage = ""

    // Load the player's streak
    func loadStreak(userID: String?) async {

        guard let userID else {
            streak = .empty
            errorMessage = "Player not found."
            return
        }

        isLoading = true
        errorMessage = ""

        defer { isLoading = false }

        do {
            let records = try await historyService.fetchHistory(userID: userID)

            try Task.checkCancellation()

            streak = streakService.calculateStreak(records: records)

        } catch is CancellationError {
            // Loading cancelled
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
