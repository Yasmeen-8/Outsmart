//
//  TournamentsView.swift
//  Outsmart
//
//  Tournaments flow, opened from the "Tournaments" button on the Home page:
//  tournaments list → tournament details (+ rules) → "Joining Tournament..." lobby → live game.
//

import SwiftUI
import Observation
import FirebaseFirestore

// MARK: - View Model

@MainActor
@Observable
final class TournamentsViewModel {

    // Which part of the flow is showing
    enum Stage: Equatable {
        case browsing   // list / details / rules (inside a NavigationStack)
        case joining    // "Joining Tournament..." lobby, waiting for the start time
        case playing    // GameSessionView
    }

    private(set) var stage: Stage = .browsing

    // List
    private(set) var tournaments: [Tournament] = []
    private(set) var isLoadingList = true

    // Details (cached per tournament ID)
    private(set) var quizzes: [String: AdminQuizItem] = [:]
    private(set) var participantCounts: [String: Int] = [:]
    private(set) var registeredIDs: Set<String> = []

    // Lobby
    private(set) var activeTournament: Tournament?
    private(set) var activeQuiz: AdminQuizItem?
    private(set) var lobby: MatchLobby?

    private(set) var isWorking = false
    var errorMessage: String?       // shown inline on the details page
    var infoMessage: String?
    var lobbyErrorMessage: String?  // shown as an alert after leaving the lobby (join failed, cancelled)

    @ObservationIgnored private let service = TournamentService()
    @ObservationIgnored private var listListener: ListenerRegistration?
    @ObservationIgnored private var lobbyListener: ListenerRegistration?
    @ObservationIgnored private var startTask: Task<Void, Never>?
    @ObservationIgnored private var myID: String?

    // How long phones keep trying to start the lobby after the start time (bad network, etc.)
    private let startGracePeriod: TimeInterval = 30


    // MARK: List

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


    // MARK: Details

    // ⭐️ Loads the quiz (for the question count), the player's registration and the number of players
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

    // ⭐️ "Participate": registers the player, and goes straight into the lobby if it is open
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

            if tournament.isLobbyOpen() {
                await enterLobby(tournament: tournament, player: me)
            } else {
                infoMessage = "You're registered! The lobby opens \(tournament.lobbyOpensAt.formatted(date: .abbreviated, time: .shortened))."
            }
        } catch {
            print("❌ Tournaments – participating failed: \(error)")
            errorMessage = error.localizedDescription
        }
    }
    /*
     HOW IT WORKS:
     1. The player is saved in tournaments/{id}/participants/{uid} (only once).
     2. If the start is still far away, they get a "You're registered" message and can
        come back later. The button turns into "Join Lobby" once the lobby opens.
     3. Inside the lobby window they go straight to the "Joining Tournament..." screen.
     */

    // Leaves a tournament the player registered for (before it starts)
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


    // MARK: Lobby

    private func enterLobby(tournament: Tournament, player: MatchPlayer) async {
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
                // The player pressed Leave while joining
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

    // Live lobby updates: players joining/leaving, the lobby starting
    private func handleLobbyUpdate(_ updatedLobby: MatchLobby?) {
        guard stage == .joining else { return }

        // Deleted while waiting: only happens when everyone left
        guard let updatedLobby else { return }

        lobby = updatedLobby

        if updatedLobby.status == .inProgress {
            startPlaying()
        }
    }

    // ⭐️ Every second: when the start time arrives, try to start the lobby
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
                        // Network problem: keep trying for a little while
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
    /*
     HOW IT WORKS:
     Every phone in the lobby counts down to the same `startsAt` saved in the tournament.
     At zero each phone calls `startLobby`; the transaction makes sure the lobby flips to
     "inProgress" once, and the lobby listener moves any phone that was a bit late.
     If fewer than `minPlayers` joined, every phone leaves and shows a "cancelled" message.
     */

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

    // "Leave" in the lobby
    func leaveLobby() async {
        let tournament = activeTournament
        let playerID = myID
        let wasInLobby = lobby != nil

        backToBrowsing()

        if wasInLobby, let tournament, let playerID {
            try? await service.leaveLobby(tournament: tournament, playerID: playerID)
        }
    }

    // Called when the whole flow is closed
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


// MARK: - Root View

// Shown by PlayFlowView for `PlayMode.tournament`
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
                if let tournament = viewModel.activeTournament,
                   let lobby = viewModel.lobby,
                   let quiz = viewModel.activeQuiz {
                    GameSessionView(tournament: tournament, lobby: lobby, quiz: quiz)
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

    // Errors from the lobby (join failed, not enough players → cancelled)
    private var lobbyErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.lobbyErrorMessage != nil },
            set: { if !$0 { viewModel.lobbyErrorMessage = nil } }
        )
    }
}
/*
 HOW IT WORKS:
 Same structure as the Private Game: only the browsing part lives inside a
 NavigationStack (list → details → rules). Joining a lobby replaces the whole stack
 with the "Joining Tournament..." screen, and when the tournament starts that is
 replaced by GameSessionView, which runs the questions like every multiplayer game.
 */

// Pushes the rules page from the "?" button
struct TournamentRulesRoute: Hashable {
    let tournament: Tournament
}


// MARK: - Tournaments List

struct TournamentListScreen: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.closePlayFlow) private var closePlayFlow

    let viewModel: TournamentsViewModel

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 0) {
            PlayHeader(title: "Tournaments", onBack: closePlayFlow)

            // Refreshes every second so countdowns tick and cards move from Upcoming to Live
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


// MARK: - Cards

// Blue card with the countdown to the start ("time left")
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

// Faded locked card ("Coming Soon")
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


// MARK: - Tournament Details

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

    // Category, questions, timer, rewards, start time and players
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

    // ⭐️ The button changes with the schedule and the player's registration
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

            case .started, .ended:
                disabledButton("Already Started")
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
/*
 HOW IT WORKS:
 The page refreshes every second (TimelineView) so the button follows the schedule:
 - before the lobby opens: "Participate" registers, then "Registered ✓" + countdown;
 - inside the lobby window: "Participate" / "Join Lobby" opens the waiting lobby;
 - after the start: nobody can join anymore.
 The question count comes from the quiz itself (quizzes/{quizID}).
 */

// Icon + text row on the details page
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


// MARK: - Rules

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


// MARK: - Joining Tournament (lobby)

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

            // Live lobby info once the player is inside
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
/*
 HOW IT WORKS:
 The hourglass shows straight away while the lobby is being joined. Once inside, the
 player count updates live from the lobby listener and the countdown ticks to the
 tournament's start time. Leaving removes the player from the lobby (they stay
 registered, so they can join again before the start).
 */


#Preview {
    PlayFlowView(mode: .tournament)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
