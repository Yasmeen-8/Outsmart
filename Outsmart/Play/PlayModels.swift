//
//  PlayModels.swift
//  Outsmart
//

import Foundation

enum PlayMode: String, Identifiable {
    case playNow
    case solo
    case random
    case privateGame
    case tournament

    var id: String { rawValue }

    var playButtonTitle: String {
        self == .solo ? "Play Solo" : "Play Now"
    }

    var historyMode: GameMode {
        switch self {
        case .solo: return .solo
        case .privateGame: return .privateGame
        case .tournament: return .tournament
        case .playNow, .random: return .random
        }
    }
}

nonisolated enum LobbyStatus: String, Codable {
    case waiting
    case inProgress
    case finished
}

nonisolated struct MatchPlayer: Identifiable, Codable, Hashable {
    var id: String
    var username: String
    var profileImage: String
    var score: Int = 0
    var correctAnswers: Int = 0
    var answeredCount: Int = 0
    var joinedAt: Date = Date()
}

nonisolated struct MatchLobby: Identifiable, Codable {
    var id: String = UUID().uuidString
    var quizID: String
    var quizTitle: String
    var category: String
    var hostID: String
    var status: LobbyStatus = .waiting
    var isPrivate: Bool = false
    var joinCode: String? = nil
    var minPlayers: Int = 3
    var maxPlayers: Int = 8
    var createdAt: Date = Date()
    var matchmakingEndsAt: Date
    var players: [String: MatchPlayer] = [:]
    var tournamentID: String? = nil

    var isTournament: Bool { tournamentID != nil }

    var standings: [MatchPlayer] {
        players.values.sorted {
            $0.score == $1.score ? $0.joinedAt < $1.joinedAt : $0.score > $1.score
        }
    }

    var isFull: Bool {
        players.count >= maxPlayers
    }

    var isOpenForMatchmaking: Bool {
        status == .waiting && !isFull && !isPrivate && Date() < matchmakingEndsAt
    }
}

nonisolated struct SoloScore: Identifiable, Codable {
    var id: String
    var username: String
    var profileImage: String? = nil
    var score: Int
    var correctAnswers: Int
    var totalQuestions: Int
    var playedAt: Date = Date()
}

enum ScoreCalculator {

    static let basePoints = 30
    static let maxSpeedBonus = 20

    static let untimedReferenceSeconds: Double = 30

    static func points(isCorrect: Bool, secondsTaken: Double, timeLimit: Int?) -> Int {
        guard isCorrect else { return 0 }

        let window = timeLimit.map(Double.init) ?? untimedReferenceSeconds
        let speedFraction = max(0, 1 - secondsTaken / max(window, 1))

        return basePoints + Int((Double(maxSpeedBonus) * speedFraction).rounded())
    }
}

enum AnswerChecker {

    static func isCorrect(question: QuizQuestion, selectedIndex: Int) -> Bool {
        question.correctAnswer == selectedIndex
    }

    static func isCorrect(question: QuizQuestion, selectedIndexes: Set<Int>) -> Bool {
        !selectedIndexes.isEmpty && selectedIndexes == question.correctAnswers
    }

    static func isCorrect(question: QuizQuestion, typedAnswer: String) -> Bool {
        let typed = normalize(typedAnswer)
        guard !typed.isEmpty else { return false }

        if question.openAnswer { return true }
        return typed == normalize(question.correctText)
    }

    private static func normalize(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
