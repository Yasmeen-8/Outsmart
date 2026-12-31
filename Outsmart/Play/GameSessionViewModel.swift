//
//  GameSessionViewModel.swift
//  Outsmart
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
final class GameSessionViewModel {

    enum Phase: Equatable {
        case loading
        case matchmaking
        case noMatch
        case playing
        case results
        case failed(String)
    }

    private(set) var mode: PlayMode
    private(set) var quiz: AdminQuizItem?
    private(set) var lobby: MatchLobby?
    private(set) var phase: Phase = .loading

    private(set) var matchmakingSecondsLeft = Int(PlayService.matchmakingDuration)

    private(set) var currentIndex = 0
    private(set) var selectedIndexes: Set<Int> = []
    var typedAnswer = ""
    private(set) var hasAnswered = false
    private(set) var lastAnswerCorrect = false
    private(set) var lastPointsEarned = 0
    private(set) var timeRemaining: Int?

    private(set) var score = 0
    private(set) var correctCount = 0

    private(set) var finalStandings: [MatchPlayer] = []
    private(set) var soloLeaderboard: [SoloScore] = []
    private(set) var isLoadingLeaderboard = false
    private(set) var earnedTournamentReward = false
    private(set) var isLateTournamentEntry = false
    private(set) var latePlacement: Int?

    @ObservationIgnored private let service = PlayService()
    @ObservationIgnored private let historyService = HistoryService()
    @ObservationIgnored private weak var auth: AuthViewModel?
    @ObservationIgnored private var me: MatchPlayer?
    @ObservationIgnored private var presetLobby: MatchLobby?
    @ObservationIgnored private(set) var tournament: Tournament?
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var questionStartedAt = Date()

    @ObservationIgnored private var lobbyListener: ListenerRegistration?
    @ObservationIgnored private var countdownTask: Task<Void, Never>?
    @ObservationIgnored private var questionTimerTask: Task<Void, Never>?
    @ObservationIgnored private var advanceTask: Task<Void, Never>?

    private let revealDuration: Duration = .seconds(1.5)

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

    var placement: Int? {
        if isLateTournamentEntry { return latePlacement }
        guard isMultiplayer, let me else { return nil }
        return finalStandings.firstIndex { $0.id == me.id }.map { $0 + 1 }
    }

    init(mode: PlayMode, quiz: AdminQuizItem?) {
        self.mode = mode
        self.quiz = quiz
    }

    init(privateLobby: MatchLobby, quiz: AdminQuizItem?) {
        self.mode = .privateGame
        self.quiz = quiz
        self.presetLobby = privateLobby
    }

    init(tournament: Tournament, lobby: MatchLobby, quiz: AdminQuizItem) {
        self.mode = .tournament
        self.quiz = quiz
        self.presetLobby = lobby
        self.tournament = tournament
    }

    /// Joining a tournament that's already running: the player plays the quiz on their own
    /// (no shared lobby) and is ranked against the tournament's saved results.
    init(lateTournament tournament: Tournament, quiz: AdminQuizItem) {
        self.mode = .tournament
        self.quiz = quiz
        self.tournament = tournament
        self.isLateTournamentEntry = true
    }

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

            case .tournament where isLateTournamentEntry:
                await startSolo()

            case .privateGame, .tournament:
                throw PlayError.lobbyNotFound
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func startSolo() async {
        phase = .loading
        try? await Task.sleep(for: .seconds(1.5))
        beginQuiz()
    }

    private func enterLobby(_ lobby: MatchLobby) async throws {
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

    private func startMatchmakingCountdown() {
        countdownTask?.cancel()

        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let lobby = self.lobby, self.phase == .matchmaking else { return }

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

    private func matchmakingWindowEnded() async {
        guard let lobby, phase == .matchmaking else { return }

        if lobby.players.count >= lobby.minPlayers,
           (try? await service.startLobby(id: lobby.id)) == true {
            beginQuiz()
            return
        }

        await leaveLobby()
        phase = .noMatch
    }

    func startPrivateLobby() async {
        guard let lobby, lobby.isPrivate, lobby.hostID == me?.id else { return }
        _ = try? await service.startLobby(id: lobby.id)
    }

    func playSoloInstead() async {
        mode = .solo
        lobby = nil
        await startSolo()
    }

    private func handleLobbyUpdate(_ updatedLobby: MatchLobby?) {
        guard let updatedLobby else {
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

    private func beginQuiz() {
        guard phase == .loading || phase == .matchmaking else { return }

        countdownTask?.cancel()
        currentIndex = 0
        score = 0
        correctCount = 0
        phase = .playing
        startQuestion()
    }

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

    private func autoAdvanceAfterTimeout(from questionIndex: Int) {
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

    func selectSingleAnswer(_ index: Int) {
        guard !hasAnswered, let question = currentQuestion else { return }

        selectedIndexes = [index]
        submit(isCorrect: AnswerChecker.isCorrect(question: question, selectedIndex: index))
    }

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

    func confirmTypedAnswer() {
        let trimmed = typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !hasAnswered, !trimmed.isEmpty, let question = currentQuestion else { return }

        submit(isCorrect: AnswerChecker.isCorrect(question: question, typedAnswer: trimmed))
    }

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

    private func finishGame() async {
        guard phase == .playing, let quiz, let me else { return }

        questionTimerTask?.cancel()
        finalStandings = lobby?.standings ?? []
        phase = .results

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
            // Recalculate points / level / XP from history and save them to players/{id},
            // so the profile, leaderboard and Statistics all show the same numbers.
            await auth?.syncProgress()
        } catch {
            print("❌ History could not be saved: \(error)")
        }

        if let tournament {
            if isLateTournamentEntry {
                // Rank late joiners against everyone who already finished the tournament.
                latePlacement = try? await TournamentService()
                    .placement(for: score, tournamentID: tournament.id, excluding: me.id)
            }
            await saveTournamentResult(tournament: tournament, me: me)
        }

        if let lobby {
            try? await service.finishLobby(id: lobby.id)
        } else if isLateTournamentEntry, let tournament {
            isLoadingLeaderboard = true
            let results = (try? await TournamentService().fetchResults(tournamentID: tournament.id)) ?? []
            soloLeaderboard = results.map {
                SoloScore(
                    id: $0.id,
                    username: $0.username,
                    profileImage: $0.profileImage,
                    score: $0.score,
                    correctAnswers: $0.correctAnswers,
                    totalQuestions: $0.totalQuestions
                )
            }
            isLoadingLeaderboard = false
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

    private var historyMode: GameMode {
        if mode == .tournament { return .tournament }
        return lobby?.isPrivate == true ? .privateGame : mode.historyMode
    }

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

    func leaveGame() async {
        stopBackgroundWork()
        await leaveLobby()
    }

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

    private func stopBackgroundWork() {
        countdownTask?.cancel()
        questionTimerTask?.cancel()
        advanceTask?.cancel()
        advanceTask = nil
    }
}
