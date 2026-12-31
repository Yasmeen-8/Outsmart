//
//  GameSessionViewModel.swift
//  Outsmart
//
//  The "game engine": runs matchmaking, the questions, the timer, scoring and results
//  for solo games and live multiplayer games.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
final class GameSessionViewModel {

    // MARK: - Phase

    // Which screen GameSessionView should show
    enum Phase: Equatable {
        case loading        // "Starting Quiz..." screen (solo, or while finding a lobby)
        case matchmaking    // Inside a lobby, waiting for players
        case noMatch        // Matchmaking ended with fewer than 3 players → offer solo
        case playing        // Answering questions
        case results        // Final score screen
        case failed(String) // Something went wrong (message shown in a popup)
    }
    /*
     HOW IT WORKS:
     GameSessionView is a single screen that switches on `phase`. Keeping the whole
     game in one view model (instead of pushing new screens) means the lobby listener,
     the timer and the score all live in one place and can never get out of sync.
     */


    // MARK: - State Read by the Views

    private(set) var mode: PlayMode
    private(set) var quiz: AdminQuizItem?
    private(set) var lobby: MatchLobby?
    private(set) var phase: Phase = .loading

    // Matchmaking
    private(set) var matchmakingSecondsLeft = Int(PlayService.matchmakingDuration)

    // Current question
    private(set) var currentIndex = 0
    private(set) var selectedIndexes: Set<Int> = []
    var typedAnswer = ""
    private(set) var hasAnswered = false
    private(set) var lastAnswerCorrect = false
    private(set) var lastPointsEarned = 0
    private(set) var timeRemaining: Int?

    // Game totals
    private(set) var score = 0
    private(set) var correctCount = 0

    // Results
    private(set) var finalStandings: [MatchPlayer] = []
    private(set) var soloLeaderboard: [SoloScore] = []
    private(set) var isLoadingLeaderboard = false
    private(set) var earnedTournamentReward = false


    // MARK: - Private State

    @ObservationIgnored private let service = PlayService()
    @ObservationIgnored private let historyService = HistoryService()
    @ObservationIgnored private weak var auth: AuthViewModel?
    @ObservationIgnored private var me: MatchPlayer?
    @ObservationIgnored private var presetLobby: MatchLobby?
    @ObservationIgnored private(set) var tournament: Tournament?
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var questionStartedAt = Date()

    // Background work that must be cancelled when the game ends
    @ObservationIgnored private var lobbyListener: ListenerRegistration?
    @ObservationIgnored private var countdownTask: Task<Void, Never>?
    @ObservationIgnored private var questionTimerTask: Task<Void, Never>?
    @ObservationIgnored private var advanceTask: Task<Void, Never>?

    // How long the right/wrong colours stay on screen before the next multiplayer question
    private let revealDuration: Duration = .seconds(1.5)


    // MARK: - Derived Values

    var isMultiplayer: Bool { lobby != nil }

    var totalQuestions: Int { quiz?.questions.count ?? 0 }

    var currentQuestion: QuizQuestion? {
        guard let quiz, quiz.questions.indices.contains(currentIndex) else { return nil }
        return quiz.questions[currentIndex]
    }

    var isLastQuestion: Bool { currentIndex + 1 >= totalQuestions }

    var playersInLobby: Int { lobby?.players.count ?? 0 }

    var minPlayers: Int { lobby?.minPlayers ?? 3 }

    var myPlayerID: String? { me?.id }

    // 1 = first place (multiplayer only)
    var placement: Int? {
        guard isMultiplayer, let me else { return nil }
        return finalStandings.firstIndex { $0.id == me.id }.map { $0 + 1 }
    }


    // MARK: - Init

    // Play Now / Solo (quiz already chosen) or Random (quiz is nil)
    init(mode: PlayMode, quiz: AdminQuizItem?) {
        self.mode = mode
        self.quiz = quiz
    }

    // ⭐️ PRIVATE LOBBY HOOK: play inside a lobby that was already created/joined
    init(privateLobby: MatchLobby, quiz: AdminQuizItem?) {
        self.mode = .privateGame
        self.quiz = quiz
        self.presetLobby = privateLobby
    }
    /*
     HOW IT WORKS:
     The Private Game screens only need to create/join a lobby through PlayService
     (`createLobby(isPrivate: true)` / `joinPrivateLobby(code:)`) and then show
     `GameSessionView(privateLobby:)`. The private lobby has no 1 minute timer, so the
     players wait until the host calls `startPrivateLobby()`, and from then on the game
     runs exactly like a public multiplayer game.
     */

    // ⭐️ TOURNAMENT HOOK: play inside a tournament's scheduled lobby (already started)
    init(tournament: Tournament, lobby: MatchLobby, quiz: AdminQuizItem) {
        self.mode = .tournament
        self.quiz = quiz
        self.presetLobby = lobby
        self.tournament = tournament
    }
    /*
     HOW IT WORKS:
     TournamentsView waits in the lobby until the start time, then shows
     `GameSessionView(tournament:lobby:quiz:)`. The quiz passed in already has the
     tournament timer applied. When the game finishes, the result is also saved under
     tournaments/{id}/results and the rewards are given (see finishGame).
     */


    // MARK: - Starting a Game

    // ⭐️ Entry point, called once when GameSessionView appears
    func start(auth: AuthViewModel) async {
        guard !hasStarted else { return }
        hasStarted = true
        self.auth = auth

        guard let player = auth.player else {
            phase = .failed(PlayError.notLoggedIn.localizedDescription)
            return
        }
        let matchPlayer = MatchPlayer(id: player.id, username: player.username, profileImage: player.profileImage)
        me = matchPlayer

        do {
            if let presetLobby {
                try await enterLobby(presetLobby)
                return
            }

            switch mode {
            case .solo:
                await startSolo()

            case .playNow:
                guard let quiz else { throw PlayError.quizNotFound }
                let lobby = try await service.findOrCreatePublicLobby(quiz: quiz, player: matchPlayer)
                try await enterLobby(lobby)

            case .random:
                let lobby = try await service.joinRandomLobby(player: matchPlayer)
                try await enterLobby(lobby)

            case .privateGame, .tournament:
                // Private games and tournaments always arrive with their lobby (handled above)
                throw PlayError.lobbyNotFound
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
    /*
     HOW IT WORKS:
     1. Builds this player's `MatchPlayer` from the logged-in account (AuthViewModel).
     2. Solo   → shows the "Starting Quiz..." screen briefly, then the first question.
        PlayNow → joins/creates a lobby for the chosen quiz.
        Random  → joins any open lobby (or a random quiz's lobby).
     3. Multiplayer modes continue in `enterLobby`, which starts listening for live
        updates and the 1 minute matchmaking countdown.
     */

    private func startSolo() async {
        phase = .loading
        try? await Task.sleep(for: .seconds(1.5))
        beginQuiz()
    }

    // Starts listening to the lobby and counting down the matchmaking window
    private func enterLobby(_ lobby: MatchLobby) async throws {
        // Random games (or lobbies made by others) need the quiz loaded first
        if quiz?.id != lobby.quizID {
            quiz = try await service.fetchQuiz(id: lobby.quizID)
        }

        self.lobby = lobby
        phase = .matchmaking

        lobbyListener = service.listenToLobby(id: lobby.id) { [weak self] updatedLobby in
            Task { @MainActor in
                self?.handleLobbyUpdate(updatedLobby)
            }
        }

        startMatchmakingCountdown()
    }


    // MARK: - Matchmaking

    // ⭐️ Ticks every second until the lobby's 1 minute window ends (or it fills up)
    private func startMatchmakingCountdown() {
        countdownTask?.cancel()

        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let lobby = self.lobby, self.phase == .matchmaking else { return }

                // Private lobbies have no timer: the host starts them
                if lobby.isPrivate { return }

                let secondsLeft = Int(lobby.matchmakingEndsAt.timeIntervalSinceNow.rounded(.up))
                self.matchmakingSecondsLeft = max(0, secondsLeft)

                if lobby.isFull || secondsLeft <= 0 {
                    await self.matchmakingWindowEnded()
                    return
                }

                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
    /*
     HOW IT WORKS:
     Every phone counts down to the SAME `matchmakingEndsAt` saved in the lobby, so
     all players reach zero together (a player who joins after 40s only waits 20s).
     A full lobby doesn't need to wait, so it starts right away.
     */

    // ⭐️ Decides between starting the multiplayer quiz or offering a solo game
    private func matchmakingWindowEnded() async {
        guard let lobby, phase == .matchmaking else { return }

        if lobby.players.count >= lobby.minPlayers,
           (try? await service.startLobby(id: lobby.id)) == true {
            beginQuiz()
            return
        }

        // Not enough players: leave the lobby and ask "play solo?"
        await leaveLobby()
        phase = .noMatch
    }
    /*
     HOW IT WORKS:
     - 3 or more players → `startLobby` flips the lobby to "inProgress" (safely, even
       if every phone calls it), and the quiz begins for everyone.
     - Fewer than 3 → this player leaves the lobby and the view shows the popup
       "There's no match, want to play solo?". The last player to leave deletes
       the lobby, so it disappears from matchmaking.
     */

    // Host of a private lobby taps "Start"
    func startPrivateLobby() async {
        guard let lobby, lobby.isPrivate, lobby.hostID == me?.id else { return }
        _ = try? await service.startLobby(id: lobby.id)
    }

    // "Confirm" on the no-match popup: same quiz, played alone
    func playSoloInstead() async {
        mode = .solo
        lobby = nil
        await startSolo()
    }


    // MARK: - Live Lobby Updates

    // ⭐️ Called by Firestore every time the lobby document changes
    private func handleLobbyUpdate(_ updatedLobby: MatchLobby?) {
        guard let updatedLobby else {
            // The lobby was deleted while waiting (e.g. a private host closed it)
            if phase == .matchmaking {
                lobbyListener?.remove()
                lobby = nil
                phase = .failed("This game was closed.")
            }
            return
        }

        lobby = updatedLobby

        switch phase {
        case .matchmaking where updatedLobby.status == .inProgress:
            beginQuiz()
        case .playing:
            checkIfRoundIsComplete()
        default:
            break
        }
    }
    /*
     HOW IT WORKS:
     - While matchmaking: the player count on the loading screen updates live, and
       as soon as ANY phone starts the lobby, everyone's quiz begins.
     - While playing: each answer from any player arrives here, and we check whether
       the whole lobby has answered the current question (see below).
     - Results are frozen once the game ends, so later updates are ignored there.
     */


    // MARK: - Questions

    private func beginQuiz() {
        guard phase == .loading || phase == .matchmaking else { return }

        countdownTask?.cancel()
        currentIndex = 0
        score = 0
        correctCount = 0
        phase = .playing
        startQuestion()
    }

    // Resets the answer state and starts the timer for the current question
    private func startQuestion() {
        advanceTask?.cancel()
        advanceTask = nil
        selectedIndexes = []
        typedAnswer = ""
        hasAnswered = false
        lastAnswerCorrect = false
        lastPointsEarned = 0
        questionStartedAt = Date()
        startQuestionTimer()
    }

    // ⭐️ Counts down `timerValue` seconds; running out counts as a wrong answer
    private func startQuestionTimer() {
        questionTimerTask?.cancel()

        guard let quiz, quiz.timerEnabled, quiz.timerValue > 0 else {
            timeRemaining = nil
            return
        }

        timeRemaining = quiz.timerValue
        let questionIndex = currentIndex

        questionTimerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))

                guard let self, !Task.isCancelled,
                      self.currentIndex == questionIndex, !self.hasAnswered else { return }

                let remaining = max(0, (self.timeRemaining ?? 0) - 1)
                self.timeRemaining = remaining

                if remaining == 0 {
                    self.submit(isCorrect: false)
                    self.autoAdvanceAfterTimeout(from: questionIndex)
                    return
                }
            }
        }
    }
    /*
     HOW IT WORKS:
     Uses the quiz's `timerEnabled` and `timerValue` fields from Firestore. The task
     remembers which question it belongs to, so a timer from an old question can never
     submit an answer for a new one. Untimed quizzes simply have no countdown.
     */

    // Solo: when time runs out, briefly show the result and then move on automatically
    private func autoAdvanceAfterTimeout(from questionIndex: Int) {
        // Multiplayer already moves on once everyone has answered (see checkIfRoundIsComplete)
        guard !isMultiplayer, phase == .playing else { return }

        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: self?.revealDuration ?? .seconds(1.5))

            guard let self, !Task.isCancelled,
                  self.phase == .playing, self.currentIndex == questionIndex else { return }
            self.advanceTask = nil
            await self.goToNextQuestion()
        }
    }
    /*
     HOW IT WORKS:
     The timed-out answer counts as wrong (+0 Score), stays on screen for
     `revealDuration`, then the next question (or the results) appears without the
     player needing to tap "Next". Tapping "Next" early still works and cancels this.
     */


    // MARK: - Answering

    // MCQ: tapping an option answers immediately
    func selectSingleAnswer(_ index: Int) {
        guard !hasAnswered, let question = currentQuestion else { return }

        selectedIndexes = [index]
        submit(isCorrect: AnswerChecker.isCorrect(question: question, selectedIndex: index))
    }

    // MAQ: tapping toggles an option, nothing is submitted until "Confirm"
    func toggleMultipleAnswer(_ index: Int) {
        guard !hasAnswered else { return }

        if selectedIndexes.contains(index) {
            selectedIndexes.remove(index)
        } else {
            selectedIndexes.insert(index)
        }
    }

    func confirmMultipleAnswers() {
        guard !hasAnswered, !selectedIndexes.isEmpty, let question = currentQuestion else { return }
        submit(isCorrect: AnswerChecker.isCorrect(question: question, selectedIndexes: selectedIndexes))
    }

    // Input: checks the typed text when "Confirm" is tapped
    func confirmTypedAnswer() {
        let trimmed = typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !hasAnswered, !trimmed.isEmpty, let question = currentQuestion else { return }

        submit(isCorrect: AnswerChecker.isCorrect(question: question, typedAnswer: trimmed))
    }

    // ⭐️ Scores the answer and (in multiplayer) shares it with the lobby
    private func submit(isCorrect: Bool) {
        guard !hasAnswered, let quiz else { return }
        questionTimerTask?.cancel()

        let secondsTaken = Date().timeIntervalSince(questionStartedAt)
        let points = ScoreCalculator.points(
            isCorrect: isCorrect,
            secondsTaken: secondsTaken,
            timeLimit: quiz.timerEnabled ? quiz.timerValue : nil
        )

        hasAnswered = true
        lastAnswerCorrect = isCorrect
        lastPointsEarned = points
        score += points
        if isCorrect { correctCount += 1 }

        guard let lobby, let me else { return }

        let answeredCount = currentIndex + 1
        let totalScore = score
        let totalCorrect = correctCount

        Task {
            try? await service.recordAnswer(
                lobbyID: lobby.id,
                playerID: me.id,
                score: totalScore,
                correctAnswers: totalCorrect,
                answeredCount: answeredCount
            )
        }
    }
    /*
     HOW IT WORKS:
     1. Points come from ScoreCalculator (30 + speed bonus, 0 when wrong).
     2. The local totals update instantly so the "+X Score" label shows right away.
     3. Multiplayer: the new totals are written to `players.{myID}` in the lobby.
        Firestore applies local writes to the listener immediately, so
        `handleLobbyUpdate` → `checkIfRoundIsComplete` runs straight after, and again
        each time another player answers.
     Solo: nothing is written per question; the "Next" button moves on.
     */

    // ⭐️ Multiplayer: moves on only when every player in the lobby has answered
    private func checkIfRoundIsComplete() {
        guard phase == .playing, hasAnswered, advanceTask == nil, let lobby else { return }

        let everyoneAnswered = lobby.players.values.allSatisfy { $0.answeredCount > currentIndex }
        guard everyoneAnswered else { return }

        let finishedIndex = currentIndex
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: self?.revealDuration ?? .seconds(1.5))

            guard let self, !Task.isCancelled, self.currentIndex == finishedIndex else { return }
            self.advanceTask = nil
            await self.goToNextQuestion()
        }
    }
    /*
     HOW IT WORKS:
     While `hasAnswered` is true the screen shows "Waiting for other players..".
     Each player's `answeredCount` tells us how far they are; once ALL of them are past
     the current question, every phone waits 1.5s (so players see if they were right)
     and moves on together. Players who leave are removed from the lobby, so the game
     never waits for someone who is gone. Timers make sure nobody can stall a timed quiz.
     */

    // Solo: the "Next" button
    func nextQuestion() async {
        guard hasAnswered, !isMultiplayer else { return }
        advanceTask?.cancel()
        advanceTask = nil
        await goToNextQuestion()
    }

    private func goToNextQuestion() async {
        if isLastQuestion {
            await finishGame()
        } else {
            currentIndex += 1
            startQuestion()
        }
    }


    // MARK: - Finishing

    // ⭐️ Shows the results and saves XP, history and (solo) the leaderboard score
    private func finishGame() async {
        guard phase == .playing, let quiz, let me else { return }

        questionTimerTask?.cancel()
        finalStandings = lobby?.standings ?? []
        phase = .results

        // XP: the score from this game is added to the player's XP total
        try? await service.addXP(playerID: me.id, amount: score)
        auth?.player?.xp += score

        // History (shown in HistoryView / StatisticsView)
        let record = GameRecord(
            quizTitle: quiz.title,
            category: quiz.category,
            mode: historyMode,
            score: score,
            correctAnswers: correctCount,
            totalQuestions: totalQuestions,
            placement: placement,
            playerCount: lobby?.players.count ?? 1
        )
        do {
            try await historyService.saveGame(record, userID: me.id)
        } catch {
            print("❌ History could not be saved: \(error)")
        }

        if let tournament {
            await saveTournamentResult(tournament: tournament, me: me)
        }

        if let lobby {
            try? await service.finishLobby(id: lobby.id)
        } else {
            let soloScore = SoloScore(
                id: me.id,
                username: me.username,
                profileImage: me.profileImage,
                score: score,
                correctAnswers: correctCount,
                totalQuestions: totalQuestions
            )
            isLoadingLeaderboard = true
            try? await service.saveSoloScore(quizID: quiz.id, score: soloScore)
            soloLeaderboard = (try? await service.fetchSoloLeaderboard(quizID: quiz.id)) ?? []
            isLoadingLeaderboard = false
        }
    }
    /*
     HOW IT WORKS:
     1. The results screen appears immediately; saving happens in the background.
     2. Multiplayer standings are frozen at this moment (everyone has just answered the
        last question, so every score is final), which also stops players who leave
        the results screen from disappearing from everyone else's standings.
     3. XP uses a server-side increment on players/{uid}.xp, and the local
        AuthViewModel player is updated too so the profile shows the new XP instantly.
     4. A GameRecord is saved with the existing HistoryService.
     5. Solo games save the best score under the quiz and load the top 10.
     6. Tournaments also save a TournamentResult and hand out the badge / picture.
     */

    private var historyMode: GameMode {
        if mode == .tournament { return .tournament }
        return lobby?.isPrivate == true ? .privateGame : mode.historyMode
    }

    // ⭐️ Tournament: saves the final result and gives the rewards to the top players
    private func saveTournamentResult(tournament: Tournament, me: MatchPlayer) async {
        let earned = tournament.earnsReward(placement: placement)

        let result = TournamentResult(
            id: me.id,
            username: me.username,
            profileImage: me.profileImage,
            score: score,
            correctAnswers: correctCount,
            totalQuestions: totalQuestions,
            placement: placement,
            playerCount: lobby?.players.count ?? 1,
            earnedReward: earned
        )

        do {
            try await TournamentService().saveResult(tournament: tournament, result: result)
            earnedTournamentReward = earned

            // Update the logged-in player right away so the profile shows the new rewards
            if earned {
                if let badge = tournament.rewardBadgeID, !badge.isEmpty,
                   auth?.player?.achievements.contains(badge) == false {
                    auth?.player?.achievements.append(badge)
                }
                if let image = tournament.rewardProfileImage, !image.isEmpty,
                   auth?.player?.unlockedProfileImages.contains(image) == false {
                    auth?.player?.unlockedProfileImages.append(image)
                }
            }
        } catch {
            print("❌ Tournament result could not be saved: \(error)")
        }
    }


    // MARK: - Leaving & Cleanup

    // Leaves the lobby (if any) and stops all background work
    func leaveGame() async {
        stopBackgroundWork()
        await leaveLobby()
    }

    // Called when the screen disappears
    func stop() {
        stopBackgroundWork()

        if lobby != nil {
            Task { await leaveLobby() }
        }
    }

    private func leaveLobby() async {
        lobbyListener?.remove()
        lobbyListener = nil
        countdownTask?.cancel()

        guard let lobby, let me else { return }
        self.lobby = nil
        try? await service.leaveLobby(id: lobby.id, playerID: me.id)
    }
    /*
     HOW IT WORKS:
     `lobby` is cleared BEFORE the network call so leaving can't run twice (e.g. the
     X button and onDisappear both firing). After results, leaving just removes this
     player; the last player out deletes the finished lobby document.
     */

    private func stopBackgroundWork() {
        countdownTask?.cancel()
        questionTimerTask?.cancel()
        advanceTask?.cancel()
        advanceTask = nil
    }
}
