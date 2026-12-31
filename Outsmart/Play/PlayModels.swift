//
//  PlayModels.swift
//  Outsmart
//
//  Data types shared by every screen of the "Play" system
//  (Play Now, Play Solo, Join a Random Game and, later, Private Games).
//

import Foundation

// MARK: - Play Mode

// The ways a player can start a game from the Home page.
enum PlayMode: String, Identifiable {
    case playNow      // Pick category → quiz → preview → matchmaking lobby with other players
    case solo         // Pick category → quiz → preview → play alone
    case random       // Skip all pickers → join any open lobby (or a random quiz's lobby)
    case privateGame  // Pick category → quiz → invite friends → private lobby (or join with a code)
    case tournament   // Tournaments list → details → scheduled shared lobby → live game

    var id: String { rawValue }

    // Title shown on the quiz preview "play" button
    var playButtonTitle: String {
        self == .solo ? "Play Solo" : "Play Now"
    }

    // Converts to the GameMode used by the existing history system (GameRecord.swift)
    var historyMode: GameMode {
        switch self {
        case .solo: return .solo
        case .privateGame: return .privateGame
        case .tournament: return .tournament
        case .playNow, .random: return .random
        }
    }
}
/*
 HOW IT WORKS:
 HomePage stores a `PlayMode?`. Setting it opens `PlayFlowView` as a full screen cover
 (that is why it is `Identifiable`). The mode then travels through every screen
 (categories → quiz list → preview → GameSessionView) so each screen knows whether
 to matchmake with other players or start a solo game.
 */


// MARK: - Lobby Status

// The life cycle of a lobby document in Firestore.
nonisolated enum LobbyStatus: String, Codable {
    case waiting      // Matchmaking: players can still join
    case inProgress   // Quiz started: nobody else can join
    case finished     // Everyone answered the last question
}
/*
 HOW IT WORKS:
 waiting ──(≥3 players when the 1 minute window ends, or the lobby is full, or the private host taps Start)──▶ inProgress
 inProgress ──(every player answered every question)──▶ finished
 If a waiting lobby never gets 3 players, every player leaves it and the last one
 to leave deletes the document, so empty lobbies don't pile up.
 */


// MARK: - Match Player

// One player inside a lobby, including their live score for the current game.
nonisolated struct MatchPlayer: Identifiable, Codable, Hashable {
    var id: String               // The player's Firebase Auth UID
    var username: String
    var profileImage: String
    var score: Int = 0           // Total points earned so far in this game
    var correctAnswers: Int = 0  // How many questions they got right so far
    var answeredCount: Int = 0   // How many questions they have answered (used to sync rounds)
    var joinedAt: Date = Date()
}
/*
 HOW IT WORKS:
 ⭐️ `answeredCount` is what keeps every phone in the same round. When a player answers
 question #i they write `answeredCount = i + 1`. Every phone listens to the lobby, and
 only moves on to the next question once EVERY player's answeredCount is above i.
 This means no single phone (not even the host) has to control the game, so the game
 keeps going even if somebody leaves in the middle.
 */


// MARK: - Match Lobby

// A live game room stored in Firestore at: lobbies/{lobbyID}
nonisolated struct MatchLobby: Identifiable, Codable {
    var id: String = UUID().uuidString
    var quizID: String
    var quizTitle: String
    var category: String
    var hostID: String                  // The player who created the lobby
    var status: LobbyStatus = .waiting
    var isPrivate: Bool = false         // Private lobbies are hidden from matchmaking/random
    var joinCode: String? = nil         // Only private lobbies have an invitation code
    var minPlayers: Int = 3
    var maxPlayers: Int = 8
    var createdAt: Date = Date()
    var matchmakingEndsAt: Date         // When the 1 minute matchmaking window closes
    var players: [String: MatchPlayer] = [:]   // Keyed by player UID
    var tournamentID: String? = nil     // Set only for tournament lobbies (tournaments/{id})

    var isTournament: Bool { tournamentID != nil }

    // Players sorted from the highest score to the lowest (used by the results page)
    var standings: [MatchPlayer] {
        players.values.sorted {
            $0.score == $1.score ? $0.joinedAt < $1.joinedAt : $0.score > $1.score
        }
    }

    var isFull: Bool {
        players.count >= maxPlayers
    }

    // A public lobby can be joined while it is waiting, not full and its window is still open
    var isOpenForMatchmaking: Bool {
        status == .waiting && !isFull && !isPrivate && Date() < matchmakingEndsAt
    }
}
/*
 HOW IT WORKS:
 ⭐️ Players are stored as a MAP (`players.{uid}`) instead of an array. This lets each
 player update ONLY their own entry (e.g. `players.abc123.score`) without overwriting
 anyone else's data, which is what makes live multiplayer scoring safe.
 The whole lobby is a single document, so one snapshot listener gives every phone the
 full live state: who joined, who answered, everybody's score and the game status.
 */


// MARK: - Solo Score

// A player's best solo result for one quiz.
// Stored in Firestore at: quizzes/{quizID}/soloScores/{playerID}
nonisolated struct SoloScore: Identifiable, Codable {
    var id: String               // The player's UID (one document per player per quiz)
    var username: String
    var profileImage: String? = nil  // Optional so scores saved before this field existed still load
    var score: Int
    var correctAnswers: Int
    var totalQuestions: Int
    var playedAt: Date = Date()
}
/*
 HOW IT WORKS:
 Every player who finishes a quiz solo gets one document under that quiz. Only the
 player's BEST score is kept, so the leaderboard on the results page shows each
 player once, ordered by score.
 */


// MARK: - Scoring

// All scoring rules live here so they are easy to find and tweak.
enum ScoreCalculator {

    // ⭐️ Points for a correct answer = basePoints + a speed bonus that shrinks over time
    static let basePoints = 30
    static let maxSpeedBonus = 20

    // Quizzes without a timer still reward speed, measured against this many seconds
    static let untimedReferenceSeconds: Double = 30

    static func points(isCorrect: Bool, secondsTaken: Double, timeLimit: Int?) -> Int {
        guard isCorrect else { return 0 }

        let window = timeLimit.map(Double.init) ?? untimedReferenceSeconds
        let speedFraction = max(0, 1 - secondsTaken / max(window, 1))

        return basePoints + Int((Double(maxSpeedBonus) * speedFraction).rounded())
    }
}
/*
 HOW IT WORKS:
 - Wrong (or timed out) answer → 0 points (the score simply doesn't go up).
 - Correct answer → always at least 30 points, plus up to 20 bonus points.
 - The bonus drops linearly: answering instantly gives the full +20, answering at the
   very end of the timer gives +0. Untimed quizzes use a 30 second reference window.
 Example: 10s timer, answered after 4s → 30 + 20 × (1 − 4/10) = 30 + 12 = 42 points.
 */


// MARK: - Answer Checking

// Decides whether a player's answer is correct for each of the 3 question types.
enum AnswerChecker {

    // MCQ: exactly one correct option (stored in `correctAnswer`)
    static func isCorrect(question: QuizQuestion, selectedIndex: Int) -> Bool {
        question.correctAnswer == selectedIndex
    }

    // MAQ: the selected options must match ALL correct options (stored in `correctAnswers`)
    static func isCorrect(question: QuizQuestion, selectedIndexes: Set<Int>) -> Bool {
        !selectedIndexes.isEmpty && selectedIndexes == question.correctAnswers
    }

    // Input: compare the typed text with `correctText` (open answers accept any text)
    static func isCorrect(question: QuizQuestion, typedAnswer: String) -> Bool {
        let typed = normalize(typedAnswer)
        guard !typed.isEmpty else { return false }

        if question.openAnswer { return true }
        return typed == normalize(question.correctText)
    }

    // Ignores capital letters, accents and extra spaces so "  paris " matches "Paris"
    private static func normalize(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
/*
 HOW IT WORKS:
 These match the Firestore structure of a question:
 - type "mcq"   → `correctAnswer` (Int) is the index of the right option.
 - type "maq"   → `correctAnswers` ([Int]) are the indexes of all right options.
 - type "input" → `correctText` is the expected text, or `openAnswer == true` means
                  any non-empty answer counts (there is no single right answer).
 */
