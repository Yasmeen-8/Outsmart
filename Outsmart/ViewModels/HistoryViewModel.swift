//
//  HistoryViewModel.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  Loads the game history and calculates the statistics.
//  Used by both HistoryView and StatisticsView.
//

import Foundation
import Observation

@MainActor
@Observable
class HistoryViewModel {

    private let historyService = HistoryService()

    var records: [GameRecord] = []
    var isLoading = false
    var errorMessage = ""

    func loadHistory(userID: String?) async {

        guard let userID else {
            errorMessage = "Player not found."
            return
        }

        isLoading = true
        errorMessage = ""

        do {
            records = try await historyService.fetchHistory(userID: userID)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Statistics

    var gamesPlayed: Int {
        records.count
    }

    var totalPoints: Int {
        records.reduce(0) { total, record in total + record.score }
    }

    var bestScore: Int {
        records.map { $0.score }.max() ?? 0
    }

    var averageAccuracy: Double {
        guard !records.isEmpty else { return 0 }
        let total = records.reduce(0.0) { sum, record in sum + record.accuracy }
        return total / Double(records.count)
    }

    var wins: Int {
        records.filter { $0.isWin }.count
    }

    var winRate: Double {
        let multiplayerGames = records.filter { $0.playerCount > 1 }.count
        guard multiplayerGames > 0 else { return 0 }
        return Double(wins) / Double(multiplayerGames)
    }

    // Category the player has played the most
    var favoriteCategory: String {
        let grouped = Dictionary(grouping: records) { $0.category }
        return grouped.max { $0.value.count < $1.value.count }?.key ?? "-"
    }

    // Last 10 games, oldest first (for the chart)
    var recentGames: [GameRecord] {
        Array(records.prefix(10).reversed())
    }

    func gamesCount(for mode: GameMode) -> Int {
        records.filter { $0.mode == mode }.count
    }
}
