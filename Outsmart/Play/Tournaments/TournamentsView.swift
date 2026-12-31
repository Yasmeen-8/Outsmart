//
//  TournamentsView.swift
//  Outsmart
//

import SwiftUI
import Observation
import FirebaseFirestore

@MainActor
@Observable
final class TournamentsViewModel {

    enum Stage: Equatable {
        case browsing
        case joining
        case playing
    }

    private(set) var stage: Stage = .browsing

    private(set) var tournaments: [Tournament] = []
    private(set) var isLoadingList = true

    private(set) var quizzes: [String: AdminQuizItem] = [:]
    private(set) var participantCounts: [String: Int] = [:]
    private(set) var registeredIDs: Set<String> = []

    private(set) var activeTournament: Tournament?
    private(set) var activeQuiz: AdminQuizItem?
    private(set) var lobby: MatchLobby?
    private(set) var isLateEntry = false

    private(set) var isWorking = false
    var errorMessage: String?
    var infoMessage: String?
    var lobbyErrorMessage: String?

    @ObservationIgnored private let service = TournamentService()
    @ObservationIgnored private var listListener: ListenerRegistration?
    @ObservationIgnored private var lobbyListener: ListenerRegistration?
    @ObservationIgnored private var startTask: Task<Void, Never>?
    @ObservationIgnored private var myID: String?

    private let startGracePeriod: TimeInterval = 30

    func live(at date: Date) -> [Tournament] {
        tournaments.filter {
            let status = $0.status(at: date)
            return status == .open || status == .started
        }
    }

    func upcoming(at date: Date) -> [Tournament] {
        tournaments.filter { $0.status(at: date) == .comingSoon }
    }

    func startListening() {
        guard listListener == nil else { return }

        listListener = service.listenToTournaments { [weak self] list in
            Task { @MainActor in
                self?.tournaments = list
                self?.isLoadingList = false
            }
        }
    }

    func stopListening() {
        listListener?.remove()
        listListener = nil
    }

    func loadDetails(for tournament: Tournament, playerID: String?) async {
        errorMessage = nil
        infoMessage = nil

        if quizzes[tournament.id] == nil {
            do {
                quizzes[tournament.id] = try await service.fetchQuiz(for: tournament)
            } catch {
                print("❌ Tournaments – quiz \(tournament.quizID) could not be loaded: \(error)")
                errorMessage = "This tournament's quiz could not be loaded."
            }
        }

        if let playerID,
           let registered = try? await service.isRegistered(tournamentID: tournament.id, playerID: playerID) {
            if registered {
                registeredIDs.insert(tournament.id)
            } else {
                registeredIDs.remove(tournament.id)
            }
        }

        if let count = try? await service.participantCount(tournamentID: tournament.id) {
            participantCounts[tournament.id] = count
        }
    }

    func isRegistered(_ tournament: Tournament) -> Bool {
        registeredIDs.contains(tournament.id)
    }

    func participate(in tournament: Tournament, player: Player?) async {
        guard let player else {
            errorMessage = PlayError.notLoggedIn.localizedDescription
            return
        }
        let me = MatchPlayer(id: player.id, username: player.username, profileImage: player.profileImage)

        isWorking = true
        defer { isWorking = false }
        errorMessage = nil
        infoMessage = nil

        do {
            if !isRegistered(tournament) {
                try await service.register(tournament: tournament, player: me)
                registeredIDs.insert(tournament.id)
                participantCounts[tournament.id, default: 0] += 1
            }

            if tournament.canJoinLate() {
                await joinLate(tournament: tournament, playerID: me.id)
            } else if tournament.isLobbyOpen() {
                await enterLobby(tournament: tournament, player: me)
            } else {
                infoMessage = "You're registered! The lobby opens \(tournament.lobbyOpensAt.formatted(date: .abbreviated, time: .shortened))."
            }
        } catch {
            print("❌ Tournaments – participating failed: \(error)")
            errorMessage = error.localizedDescription
        }
    }

    func withdraw(from tournament: Tournament, playerID: String?) async {
        guard let playerID else { return }

        do {
            try await service.unregister(tournamentID: tournament.id, playerID: playerID)
            registeredIDs.remove(tournament.id)
            participantCounts[tournament.id] = max(0, (participantCounts[tournament.id] ?? 1) - 1)
            infoMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// The tournament is already running, so skip the lobby and play straight away.
    private func joinLate(tournament: Tournament, playerID: String) async {
        do {
            if try await service.hasResult(tournamentID: tournament.id, playerID: playerID) {
                throw TournamentError.alreadyPlayed
            }

            let quiz: AdminQuizItem
            if let cached = quizzes[tournament.id] {
                quiz = cached
            } else {
                quiz = try await service.fetchQuiz(for: tournament)
                quizzes[tournament.id] = quiz
            }

            activeTournament = tournament
            activeQuiz = quiz
            lobby = nil
            myID = playerID
            isLateEntry = true
            stage = .playing
        } catch {
            print("❌ Tournaments – joining late failed: \(error)")
            errorMessage = error.localizedDescription
        }
    }

    private func enterLobby(tournament: Tournament, player: MatchPlayer) async {
        isLateEntry = false
        activeTournament = tournament
        lobby = nil
        myID = player.id
        stage = .joining

        do {
            let quiz: AdminQuizItem
            if let cached = quizzes[tournament.id] {
                quiz = cached
            } else {
                quiz = try await service.fetchQuiz(for: tournament)
                quizzes[tournament.id] = quiz
            }
            activeQuiz = quiz

            let joined = try await service.joinLobby(tournament: tournament, quiz: quiz, player: player)
            guard stage == .joining else {
                try? await service.leaveLobby(tournament: tournament, playerID: player.id)
                return
            }
            lobby = joined

            lobbyListener?.remove()
            lobbyListener = service.listenToLobby(tournament: tournament) { [weak self] updatedLobby in
                Task { @MainActor in
                    self?.handleLobbyUpdate(updatedLobby)
                }
            }

            startCountdown(for: tournament)
        } catch {
            print("❌ Tournaments – joining the lobby failed: \(error)")
            backToBrowsing()
            lobbyErrorMessage = error.localizedDescription
        }
    }

    private func handleLobbyUpdate(_ updatedLobby: MatchLobby?) {
        guard stage == .joining else { return }

        guard let updatedLobby else { return }

        lobby = updatedLobby

        if updatedLobby.status == .inProgress {
            startPlaying()
        }
    }

    private func startCountdown(for tournament: Tournament) {
        startTask?.cancel()

        startTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.stage == .joining else { return }

                let now = Date()
                if now >= tournament.startsAt {
                    do {
                        if try await self.service.startLobby(tournament: tournament) {
                            self.startPlaying()
                        } else {
                            await self.cancelTournament(reason: TournamentError.notEnoughPlayers)
                        }
                        return
                    } catch {
                        print("❌ Tournaments – starting the lobby failed: \(error)")
                        if now.timeIntervalSince(tournament.startsAt) > self.startGracePeriod {
                            await self.cancelTournament(reason: error)
                            return
                        }
                    }
                }

                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func startPlaying() {
        guard stage == .joining, lobby != nil, activeQuiz != nil else { return }
        startTask?.cancel()
        lobbyListener?.remove()
        lobbyListener = nil
        stage = .playing
    }

    private func cancelTournament(reason: Error) async {
        await leaveLobby()
        lobbyErrorMessage = reason.localizedDescription
    }

    func leaveLobby() async {
        let tournament = activeTournament
        let playerID = myID
        let wasInLobby = lobby != nil

        backToBrowsing()

        if wasInLobby, let tournament, let playerID {
            try? await service.leaveLobby(tournament: tournament, playerID: playerID)
        }
    }

    func close() async {
        if stage == .joining {
            await leaveLobby()
        }
        stopListening()
    }

    private func backToBrowsing() {
        startTask?.cancel()
        startTask = nil
        lobbyListener?.remove()
        lobbyListener = nil
        lobby = nil
        stage = .browsing
    }
}

struct TournamentsView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var viewModel = TournamentsViewModel()

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            switch viewModel.stage {
            case .browsing:
                NavigationStack {
                    TournamentListScreen(viewModel: viewModel)
                        .navigationDestination(for: Tournament.self) { tournament in
                            TournamentDetailsScreen(viewModel: viewModel, tournament: tournament)
                        }
                        .navigationDestination(for: TournamentRulesRoute.self) { route in
                            TournamentRulesScreen(rules: route.tournament.rules)
                        }
                }

            case .joining:
                TournamentLobbyScreen(viewModel: viewModel)

            case .playing:
                if let tournament = viewModel.activeTournament, let quiz = viewModel.activeQuiz {
                    if viewModel.isLateEntry {
                        GameSessionView(lateTournament: tournament, quiz: quiz)
                    } else if let lobby = viewModel.lobby {
                        GameSessionView(tournament: tournament, lobby: lobby, quiz: quiz)
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.stage)
        .tint(theme.text)
        .task { viewModel.startListening() }
        .alert("Tournament", isPresented: lobbyErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.lobbyErrorMessage ?? "")
        }
        .onDisappear {
            Task { await viewModel.close() }
        }
    }

    private var lobbyErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.lobbyErrorMessage != nil },
            set: { if !$0 { viewModel.lobbyErrorMessage = nil } }
        )
    }
}

struct TournamentRulesRoute: Hashable {
    let tournament: Tournament
}

struct TournamentListScreen: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.closePlayFlow) private var closePlayFlow

    let viewModel: TournamentsViewModel

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 0) {
            PlayHeader(title: "Tournaments", onBack: closePlayFlow.callAsFunction)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if viewModel.isLoadingList {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.top, 40)
                        } else {
                            section(title: "Live Tournaments") {
                                let live = viewModel.live(at: context.date)
                                if live.isEmpty {
                                    CategoryEmptyState(message: "No live tournaments right now.")
                                }
                                ForEach(live) { tournament in
                                    NavigationLink(value: tournament) {
                                        LiveTournamentCard(tournament: tournament, now: context.date)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            section(title: "Upcoming Tournaments") {
                                let upcoming = viewModel.upcoming(at: context.date)
                                if upcoming.isEmpty {
                                    CategoryEmptyState(message: "No upcoming tournaments yet.")
                                }
                                ForEach(upcoming) { tournament in
                                    UpcomingTournamentCard(tournament: tournament)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.vertical, 15)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(.isHeader)

            Rectangle()
                .fill(theme.secondaryText.opacity(0.6))
                .frame(height: 1)
        }

        VStack(spacing: 16) {
            content()
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
    }
}

struct LiveTournamentCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let tournament: Tournament
    let now: Date

    var body: some View {
        let theme = themeViewModel.selectedTheme
        let hasStarted = tournament.status(at: now) == .started

        VStack(spacing: 6) {
            Text(tournament.title)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)

            Image(systemName: tournament.icon ?? "timer")
                .font(.system(size: 50, weight: .medium))
                .foregroundStyle(theme.text)
                .accessibilityHidden(true)

            if hasStarted {
                Text("In progress")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(theme.text)

                Text("Tap to join")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.text)
            } else {
                Text("time left:")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.text)

                Text(Tournament.countdownText(until: tournament.startsAt, from: now))
                    .font(.system(size: 32, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(theme.text)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(tournament.cardHexColor.map { Color(hex: $0) } ?? theme.gameButtonBlue)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows the tournament details")
    }
}

struct UpcomingTournamentCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let tournament: Tournament

    var body: some View {
        let theme = themeViewModel.selectedTheme

        VStack(spacing: 8) {
            Text(tournament.title)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(theme.text.opacity(0.6))
                .multilineTextAlignment(.center)

            Image(systemName: "lock.fill")
                .font(.system(size: 54))
                .foregroundStyle(theme.bodyText)
                .accessibilityHidden(true)

            Text("Coming Soon")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(theme.text.opacity(0.6))

            Text("Opens \(tournament.registrationOpensAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.system(size: 13))
                .foregroundStyle(theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(theme.gameButtonBlue.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

struct TournamentDetailsScreen: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    let viewModel: TournamentsViewModel
    let tournament: Tournament

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 0) {
            PlayHeader(title: "", onBack: { dismiss() }) {
                NavigationLink(value: TournamentRulesRoute(tournament: tournament)) {
                    Image(systemName: "questionmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(theme.buttonText)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(theme.primary))
                }
                .accessibilityLabel("Tournament rules")
            }

            TimelineView(.periodic(from: .now, by: 1)) { context in
                ScrollView {
                    VStack(spacing: 24) {
                        Text(tournament.title)
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(theme.text)
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)

                        if !tournament.description.isEmpty {
                            Text(tournament.description)
                                .font(.system(size: 18))
                                .foregroundStyle(theme.bodyText)
                                .multilineTextAlignment(.center)
                        }

                        infoRows(now: context.date)

                        messages

                        actionButton(now: context.date)
                    }
                    .padding(.horizontal, 25)
                    .padding(.vertical, 10)
                }
            }
        }
        .background(theme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.loadDetails(for: tournament, playerID: auth.player?.id) }
    }

    private func infoRows(now: Date) -> some View {
        let quiz = viewModel.quizzes[tournament.id]
        let category = tournament.category.isEmpty ? (quiz?.category ?? "") : tournament.category

        return VStack(alignment: .leading, spacing: 22) {
            if !category.isEmpty {
                TournamentInfoRow(icon: "square.on.circle.fill", text: category)
            }

            TournamentInfoRow(
                icon: "list.bullet",
                text: quiz.map { "\($0.questionCount) Question\($0.questionCount == 1 ? "" : "s")" } ?? "Loading questions…"
            )

            TournamentInfoRow(icon: "clock", text: "\(tournament.secondsPerQuestion) seconds/ question")

            if !tournament.rewardText.isEmpty {
                TournamentInfoRow(icon: "gift", text: tournament.rewardText)
            }

            TournamentInfoRow(
                icon: "calendar",
                text: "Starts \(tournament.startsAt.formatted(date: .abbreviated, time: .shortened))"
            )

            if let count = viewModel.participantCounts[tournament.id] {
                TournamentInfoRow(
                    icon: "person.2",
                    text: "\(count) player\(count == 1 ? "" : "s") registered · max \(tournament.maxPlayers)"
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
    }

    @ViewBuilder
    private var messages: some View {
        if let info = viewModel.infoMessage {
            Text(info)
                .font(.system(size: 14))
                .foregroundStyle(theme.bodyText)
                .multilineTextAlignment(.center)
        }
        if let error = viewModel.errorMessage {
            Text(error)
                .font(.system(size: 14))
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
        }
    }

    @ViewBuilder
    private func actionButton(now: Date) -> some View {
        let status = tournament.status(at: now)
        let registered = viewModel.isRegistered(tournament)
        let lobbyOpen = tournament.isLobbyOpen(at: now)

        VStack(spacing: 10) {
            switch status {
            case .open where lobbyOpen:
                CustomButton(title: registered ? "Join Lobby" : "Participate", action: participate, width: 190)
                    .disabled(viewModel.isWorking)

            case .open where registered:
                disabledButton("Registered ✓")
                Text("Lobby opens in \(Tournament.countdownText(until: tournament.lobbyOpensAt, from: now))")
                    .font(.system(size: 14))
                    .monospacedDigit()
                    .foregroundStyle(theme.secondaryText)

                Button("Withdraw") {
                    Task { await viewModel.withdraw(from: tournament, playerID: auth.player?.id) }
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.secondaryText)

            case .open:
                CustomButton(title: "Participate", action: participate, width: 190)
                    .disabled(viewModel.isWorking)

            case .comingSoon:
                disabledButton("Coming Soon")

            case .started:
                CustomButton(title: "Join Now", action: participate, width: 190)
                    .disabled(viewModel.isWorking)
                Text("Tournament in progress · ends in \(Tournament.countdownText(until: tournament.effectiveEndsAt, from: now))")
                    .font(.system(size: 14))
                    .monospacedDigit()
                    .foregroundStyle(theme.secondaryText)
                    .multilineTextAlignment(.center)

            case .ended:
                disabledButton("Ended")
            }

            if viewModel.isWorking {
                ProgressView()
            }
        }
        .padding(.top, 6)
    }

    private func disabledButton(_ title: String) -> some View {
        CustomButton(
            title: title,
            color: theme.secondaryText.opacity(0.2),
            textColor: theme.secondaryText,
            action: {},
            width: 190
        )
        .disabled(true)
    }

    private func participate() {
        Task { await viewModel.participate(in: tournament, player: auth.player) }
    }
}

struct TournamentInfoRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 18) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundStyle(themeViewModel.selectedTheme.text)
                .frame(width: 44)
                .accessibilityHidden(true)

            Text(text)
                .font(.system(size: 18))
                .foregroundStyle(themeViewModel.selectedTheme.bodyText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct TournamentRulesScreen: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    let rules: [String]

    var body: some View {
        let theme = themeViewModel.selectedTheme

        VStack(spacing: 0) {
            PlayHeader(title: "", onBack: { dismiss() })

            ScrollView {
                VStack(spacing: 24) {
                    Text("Rules")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.text)
                        .accessibilityAddTraits(.isHeader)

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(rules.enumerated()), id: \.offset) { _, rule in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("•")
                                Text(rule)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .font(.system(size: 20))
                            .foregroundStyle(theme.bodyText)
                        }
                    }
                }
                .padding(.horizontal, 30)
                .padding(.top, 10)
            }
        }
        .background(theme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct TournamentLobbyScreen: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: TournamentsViewModel

    @State private var isRotated = false

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            Image(systemName: "hourglass")
                .font(.system(size: 130, weight: .bold))
                .foregroundStyle(theme.bodyText)
                .rotationEffect(.degrees(isRotated ? 180 : 0))
                .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: false), value: isRotated)
                .accessibilityHidden(true)

            Text("Joining Tournament...")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(theme.bodyText)

            if let tournament = viewModel.activeTournament, let lobby = viewModel.lobby {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    VStack(spacing: 8) {
                        Text(tournament.title)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(theme.text)

                        Text("Starts in \(Tournament.countdownText(until: tournament.startsAt, from: context.date))")
                            .font(.system(size: 17))
                            .monospacedDigit()
                            .foregroundStyle(theme.bodyText)

                        Text("Players: \(lobby.players.count)/\(lobby.maxPlayers)")
                            .font(.system(size: 15))
                            .foregroundStyle(theme.secondaryText)

                        if lobby.players.count < lobby.minPlayers {
                            Text("At least \(lobby.minPlayers) players are needed to start.")
                                .font(.system(size: 13))
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                    .multilineTextAlignment(.center)
                }
            }

            Spacer()

            CustomButton(title: "Leave", action: { Task { await viewModel.leaveLobby() } }, width: 160)
                .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 25)
        .onAppear { isRotated = true }
    }
}

#Preview {
    PlayFlowView(mode: .tournament)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
