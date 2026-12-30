//
//  GameRecord.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  One finished game in a player's history.
//  Saved in Firestore at: players/{playerID}/history/{gameID}
//

import Foundation

struct GameRecord: Identifiable, Codable, Hashable {

    var id: String = UUID().uuidString
    var quizTitle: String
    var category: String
    var mode: GameMode
    var score: Int
    var correctAnswers: Int
    var totalQuestions: Int
    var placement: Int? = nil      // 1 = first place (multiplayer games only)
    var playerCount: Int = 1
    var playedAt: Date = Date()

    // Percentage of questions answered correctly (0.0 - 1.0)
    var accuracy: Double {
        totalQuestions == 0 ? 0 : Double(correctAnswers) / Double(totalQuestions)
    }

    // A win only counts in games with more than one player
    var isWin: Bool {
        placement == 1 && playerCount > 1
    }
}

enum GameMode: String, Codable, CaseIterable, Identifiable {
    case solo = "Solo"
    case random = "Random"
    case privateGame = "Private"
    case tournament = "Tournament"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .solo: return "🎮"
        case .random: return "🎲"
        case .privateGame: return "👥"
        case .tournament: return "🏅"
        }
    }
}

// Sample data used only for Xcode previews
extension GameRecord {
    static let samples: [GameRecord] = [
        GameRecord(quizTitle: "World Capitals", category: "Geography", mode: .privateGame, score: 850, correctAnswers: 9, totalQuestions: 10, placement: 1, playerCount: 4, playedAt: Date().addingTimeInterval(-3_600)),
        GameRecord(quizTitle: "Space Facts", category: "Science", mode: .solo, score: 600, correctAnswers: 6, totalQuestions: 10, playedAt: Date().addingTimeInterval(-86_400)),
        GameRecord(quizTitle: "90s Movies", category: "Entertainment", mode: .random, score: 420, correctAnswers: 5, totalQuestions: 10, placement: 3, playerCount: 5, playedAt: Date().addingTimeInterval(-172_800)),
        GameRecord(quizTitle: "Swift Basics", category: "Technology", mode: .tournament, score: 980, correctAnswers: 10, totalQuestions: 10, placement: 1, playerCount: 8, playedAt: Date().addingTimeInterval(-259_200)),
        GameRecord(quizTitle: "Bahrain History", category: "History", mode: .privateGame, score: 700, correctAnswers: 7, totalQuestions: 10, placement: 2, playerCount: 3, playedAt: Date().addingTimeInterval(-345_600))
    ]
}
