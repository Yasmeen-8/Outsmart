//
//  Tournament.swift
//  Outsmart
//
//  A scheduled quiz event. Admins create it in Firestore at: tournaments/{tournamentID}
//  Players register, wait in a shared lobby, and the quiz starts for everyone at `startsAt`.
//

import Foundation

// MARK: - Tournament

nonisolated struct Tournament: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString

    // What players see
    var title: String                       // "Speed Rush"
    var description: String                 // Text under the title on the details page
    var icon: String? = nil                 // SF Symbol for the card (default: "timer")
    var cardColor: String? = nil            // Hex colour of the live card, e.g. "#CFE8FB"

    // The quiz that is played
    var quizID: String                      // Document ID in "quizzes"
    var category: String                    // Shown on the details page
    var secondsPerQuestion: Int = 10        // Overrides the quiz's own timer

    // Schedule
    var registrationOpensAt: Date           // Before this the card is locked ("Coming Soon")
    var startsAt: Date                      // The moment the quiz starts for everyone
    var endsAt: Date? = nil                 // Hidden from the list after this (default: 1 hour after start)
    var lobbyOpensMinutesBefore: Int = 10   // Players can enter the lobby this many minutes before the start

    // Players
    var minPlayers: Int = 2                 // Fewer players at start time → tournament is cancelled
    var maxPlayers: Int = 50

    // Rules page + rewards
    var rules: [String] = Tournament.defaultRules
    var rewardText: String = "Earn special badges and limited time profile picture"
    var rewardBadgeID: String? = nil        // Added to players/{uid}.achievements
    var rewardProfileImage: String? = nil   // Added to players/{uid}.unlockedProfileImages
    var rewardTopPlaces: Int = 3            // Top N players get the rewards (0 = everyone who finishes)

    var isActive: Bool = true               // Admin switch to hide a tournament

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

    // Tournaments are typed into the Firebase console by hand, so every optional
    // setting falls back to its default instead of failing the whole document.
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
        // An end date that isn't after the start (typo in the console) is ignored → 1 hour default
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

    // Accepts a number saved either as a number (10) or as text ("10") in the console
    private static func flexibleInt<Key: CodingKey>(_ c: KeyedDecodingContainer<Key>, _ key: Key) -> Int? {
        if let number = try? c.decodeIfPresent(Int.self, forKey: key) { return number }
        if let text = try? c.decodeIfPresent(String.self, forKey: key) {
            return Int(text.trimmingCharacters(in: .whitespaces))
        }
        return nil
    }

    // The card colour only when it is a real hex code like "#CFE8FB" (names like "lightBlue" are ignored)
    var cardHexColor: String? {
        guard let cardColor else { return nil }
        let hex = cardColor.hasPrefix("#") ? String(cardColor.dropFirst()) : cardColor
        guard hex.count == 6, hex.allSatisfy(\.isHexDigit) else { return nil }
        return cardColor
    }
}


// MARK: - Schedule helpers

nonisolated enum TournamentStatus: Equatable {
    case comingSoon   // now < registrationOpensAt
    case open         // registration open, waiting for startsAt
    case started      // quiz is running (nobody can join anymore)
    case ended        // after endsAt
}

extension Tournament {

    var effectiveEndsAt: Date {
        endsAt ?? startsAt.addingTimeInterval(60 * 60)
    }

    var lobbyOpensAt: Date {
        startsAt.addingTimeInterval(-Double(max(0, lobbyOpensMinutesBefore)) * 60)
    }

    // The shared lobby for this tournament always has the same ID, so every phone finds it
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

    // A player in this place gets the badge / profile picture
    func earnsReward(placement: Int?) -> Bool {
        guard rewardBadgeID != nil || rewardProfileImage != nil else { return false }
        guard rewardTopPlaces > 0 else { return true }
        guard let placement else { return false }
        return placement <= rewardTopPlaces
    }

    // 21:23:34 (or "2d 04:10:00" when more than a day away)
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
/*
 HOW IT WORKS:
 Everything about a tournament's timing comes from three dates in Firestore:

   registrationOpensAt ──────── lobbyOpensAt ──────── startsAt ──────── endsAt
   │  "Coming Soon" (locked)  │  Participate = register │ lobby open │ playing │ hidden

 Players who tap Participate before the lobby opens are registered and can come back
 later; inside the lobby window they go straight into the "Joining Tournament..." lobby.
 At `startsAt` every phone in the lobby tries to start it; whoever is first flips the
 lobby to "inProgress" and the quiz begins on every phone at the same moment.
 */


// MARK: - Participant & Result

// tournaments/{tournamentID}/participants/{playerID}
nonisolated struct TournamentParticipant: Identifiable, Codable {
    var id: String               // Player UID
    var username: String
    var profileImage: String
    var registeredAt: Date = Date()
}

// tournaments/{tournamentID}/results/{playerID}
nonisolated struct TournamentResult: Identifiable, Codable {
    var id: String               // Player UID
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
