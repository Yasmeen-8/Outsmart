//
//  Tournament.swift
//  Outsmart
//

import Foundation

nonisolated struct Tournament: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString

    var title: String
    var description: String
    var icon: String? = nil
    var cardColor: String? = nil

    var quizID: String
    var category: String
    var secondsPerQuestion: Int = 10

    var registrationOpensAt: Date
    var startsAt: Date
    var endsAt: Date? = nil
    var lobbyOpensMinutesBefore: Int = 10

    var minPlayers: Int = 2
    var maxPlayers: Int = 50

    var rules: [String] = Tournament.defaultRules
    var rewardText: String = "Earn special badges and limited time profile picture"
    var rewardBadgeID: String? = nil
    var rewardProfileImage: String? = nil
    var rewardTopPlaces: Int = 3

    var isActive: Bool = true

    static let defaultRules = [
        "Each question has a 10-second time limit.",
        "Correct answers earn points.",
        "Faster correct answers earn bonus points.",
        "Unanswered questions receive zero points.",
        "The highest-scoring players win."
    ]

    init(
        id: String = UUID().uuidString,
        title: String,
        description: String,
        quizID: String,
        category: String,
        registrationOpensAt: Date,
        startsAt: Date
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.quizID = quizID
        self.category = category
        self.registrationOpensAt = registrationOpensAt
        self.startsAt = startsAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        title = try c.decode(String.self, forKey: .title)
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        icon = try c.decodeIfPresent(String.self, forKey: .icon)
        cardColor = try c.decodeIfPresent(String.self, forKey: .cardColor)
        quizID = try c.decode(String.self, forKey: .quizID)
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? ""
        secondsPerQuestion = Self.flexibleInt(c, .secondsPerQuestion) ?? 10
        registrationOpensAt = try c.decode(Date.self, forKey: .registrationOpensAt)
        startsAt = try c.decode(Date.self, forKey: .startsAt)
        endsAt = (try? c.decodeIfPresent(Date.self, forKey: .endsAt)).flatMap { $0 > startsAt ? $0 : nil }
        lobbyOpensMinutesBefore = Self.flexibleInt(c, .lobbyOpensMinutesBefore) ?? 10
        minPlayers = Self.flexibleInt(c, .minPlayers) ?? 2
        maxPlayers = Self.flexibleInt(c, .maxPlayers) ?? 50
        rules = try c.decodeIfPresent([String].self, forKey: .rules) ?? Tournament.defaultRules
        rewardText = try c.decodeIfPresent(String.self, forKey: .rewardText)
            ?? "Earn special badges and limited time profile picture"
        rewardBadgeID = try c.decodeIfPresent(String.self, forKey: .rewardBadgeID)
        rewardProfileImage = try c.decodeIfPresent(String.self, forKey: .rewardProfileImage)
        rewardTopPlaces = Self.flexibleInt(c, .rewardTopPlaces) ?? 3
        isActive = try c.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
    }

    private static func flexibleInt<Key: CodingKey>(_ c: KeyedDecodingContainer<Key>, _ key: Key) -> Int? {
        if let number = try? c.decodeIfPresent(Int.self, forKey: key) { return number }
        if let text = try? c.decodeIfPresent(String.self, forKey: key) {
            return Int(text.trimmingCharacters(in: .whitespaces))
        }
        return nil
    }

    var cardHexColor: String? {
        guard let cardColor else { return nil }
        let hex = cardColor.hasPrefix("#") ? String(cardColor.dropFirst()) : cardColor
        guard hex.count == 6, hex.allSatisfy(\.isHexDigit) else { return nil }
        return cardColor
    }
}

nonisolated enum TournamentStatus: Equatable {
    case comingSoon
    case open
    case started
    case ended
}

extension Tournament {

    var effectiveEndsAt: Date {
        endsAt ?? startsAt.addingTimeInterval(60 * 60)
    }

    var lobbyOpensAt: Date {
        startsAt.addingTimeInterval(-Double(max(0, lobbyOpensMinutesBefore)) * 60)
    }

    var lobbyID: String {
        "tournament_\(id)"
    }

    func status(at date: Date = Date()) -> TournamentStatus {
        if date < registrationOpensAt { return .comingSoon }
        if date < startsAt { return .open }
        if date < effectiveEndsAt { return .started }
        return .ended
    }

    func isLobbyOpen(at date: Date = Date()) -> Bool {
        date >= lobbyOpensAt && date < startsAt
    }

    /// Players can still join after the start time, as long as the tournament hasn't ended.
    /// Late joiners play the tournament quiz on their own and are ranked against the saved results.
    func canJoinLate(at date: Date = Date()) -> Bool {
        status(at: date) == .started
    }

    func earnsReward(placement: Int?) -> Bool {
        guard rewardBadgeID != nil || rewardProfileImage != nil else { return false }
        guard rewardTopPlaces > 0 else { return true }
        guard let placement else { return false }
        return placement <= rewardTopPlaces
    }

    static func countdownText(until target: Date, from now: Date = Date()) -> String {
        let total = max(0, Int(target.timeIntervalSince(now)))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60
        let clock = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        return days > 0 ? "\(days)d \(clock)" : clock
    }
}

nonisolated struct TournamentParticipant: Identifiable, Codable {
    var id: String
    var username: String
    var profileImage: String
    var registeredAt: Date = Date()
}

nonisolated struct TournamentResult: Identifiable, Codable {
    var id: String
    var username: String
    var profileImage: String
    var score: Int
    var correctAnswers: Int
    var totalQuestions: Int
    var placement: Int?
    var playerCount: Int
    var earnedReward: Bool
    var finishedAt: Date = Date()
}
