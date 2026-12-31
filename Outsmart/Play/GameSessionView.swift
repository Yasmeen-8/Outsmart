//
//  GameSessionView.swift
//  Outsmart
//
//  Hosts one game from start to finish: loading/matchmaking → questions → results.
//

import SwiftUI

struct GameSessionView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    @Environment(\.closePlayFlow) private var closePlayFlow

    @State private var viewModel: GameSessionViewModel

    // Play Now / Solo / Random
    init(mode: PlayMode, quiz: AdminQuizItem?) {
        _viewModel = State(initialValue: GameSessionViewModel(mode: mode, quiz: quiz))
    }

    // ⭐️ PRIVATE LOBBY HOOK: show a lobby created/joined by the Private Game screens
    init(privateLobby: MatchLobby, quiz: AdminQuizItem?) {
        _viewModel = State(initialValue: GameSessionViewModel(privateLobby: privateLobby, quiz: quiz))
    }

    // ⭐️ TOURNAMENT HOOK: play a tournament once its scheduled lobby has started
    init(tournament: Tournament, lobby: MatchLobby, quiz: AdminQuizItem) {
        _viewModel = State(initialValue: GameSessionViewModel(tournament: tournament, lobby: lobby, quiz: quiz))
    }

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            // ⭐️ One screen per phase of the game
            switch viewModel.phase {
            case .loading, .matchmaking, .noMatch:
                StartingQuizView(viewModel: viewModel, onCancel: leave)

            case .playing:
                QuestionPage(viewModel: viewModel, onQuit: { Task { await quit() } })

            case .results:
                ResultsPage(viewModel: viewModel, onDone: closePlayFlow)

            case .failed:
                StartingQuizView(viewModel: viewModel, onCancel: leave)
            }

            // "There's no match, want to play solo?"
            if viewModel.phase == .noMatch {
                CustomPopup(
                    title: "There's no match",
                    message: "Want to play solo?",
                    icon: "person.fill.questionmark",
                    primaryButtonText: "Confirm",
                    secondaryButtonText: "Cancel",
                    primaryAction: { Task { await viewModel.playSoloInstead() } },
                    secondaryAction: leave
                )
            }

            // Error popup (e.g. no quizzes, lobby closed, no internet)
            if case .failed(let message) = viewModel.phase {
                CustomPopup(
                    title: "Something went wrong",
                    message: message,
                    icon: "exclamationmark.triangle",
                    primaryButtonText: "OK",
                    primaryAction: leave
                )
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.phase)
        .navigationBarBackButtonHidden(true)
        .task { await viewModel.start(auth: auth) }
        .onDisappear { viewModel.stop() }
    }
    /*
     HOW IT WORKS:
     - `.task` starts the game once when the screen appears (solo, matchmaking or random).
     - The view model's `phase` decides what is on screen; changing it animates
       smoothly from the loading screen to the questions to the results.
     - The no-match popup's Confirm restarts the SAME quiz as a solo game; Cancel
       leaves and goes back.
     - `onDisappear` stops timers/listeners and leaves the lobby, so closing the app
       flow never leaves a "ghost" player in someone else's lobby.
     */

    // Leaves the lobby and goes back one screen (or closes the flow for random games)
    private func leave() {
        Task {
            await viewModel.leaveGame()

            // Random, private and tournament games aren't pushed on a navigation stack, so there's nothing to go back to
            if viewModel.mode == .random || viewModel.mode == .privateGame || viewModel.mode == .tournament {
                closePlayFlow()
            } else {
                dismiss()
            }
        }
    }

    // X button during the quiz: leave and return Home
    private func quit() async {
        await viewModel.leaveGame()
        closePlayFlow()
    }
}


// MARK: - Starting Quiz / Matchmaking Screen

// Hourglass "Starting Quiz..." screen, with live player count while matchmaking
struct StartingQuizView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: GameSessionViewModel
    let onCancel: () -> Void

    @State private var isRotated = false

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    private var isMatchmaking: Bool {
        viewModel.phase == .matchmaking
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

            Text("Starting Quiz...")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(theme.bodyText)

            // Live matchmaking info
            if isMatchmaking, let lobby = viewModel.lobby {
                VStack(spacing: 8) {
                    Text(lobby.quizTitle)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(theme.bodyText)

                    Text("Players: \(viewModel.playersInLobby)/\(viewModel.minPlayers)")
                        .font(.system(size: 17))
                        .foregroundStyle(theme.secondaryText)

                    if lobby.isPrivate {
                        Text("Waiting for the host to start the game.")
                            .font(.system(size: 15))
                            .foregroundStyle(theme.secondaryText)
                    } else {
                        Text("Finding players… \(viewModel.matchmakingSecondsLeft)s")
                            .font(.system(size: 15))
                            .foregroundStyle(theme.secondaryText)
                            .monospacedDigit()
                    }
                }
            }

            Spacer()

            if isMatchmaking {
                CustomButton(title: "Cancel", action: onCancel, width: 160)
                    .padding(.bottom, 30)
            }
        }
        .frame(maxWidth: .infinity)
        .onAppear { isRotated = true }
    }
    /*
     HOW IT WORKS:
     Solo games only show the hourglass for a moment. In Play Now / Random games this
     screen IS the lobby: the player count and the seconds left update live from the
     lobby listener and countdown. Cancel leaves the lobby at any time.
     */
}

#Preview {
    NavigationStack {
        GameSessionView(mode: .solo, quiz: nil)
    }
    .environment(ThemeViewModel())
    .environment(AuthViewModel())
}
