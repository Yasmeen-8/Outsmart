//
//  GameSessionView.swift
//  Outsmart
//

import SwiftUI

struct GameSessionView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    @Environment(\.closePlayFlow) private var closePlayFlow

    @State private var viewModel: GameSessionViewModel

    init(mode: PlayMode, quiz: AdminQuizItem?) {
        _viewModel = State(initialValue: GameSessionViewModel(mode: mode, quiz: quiz))
    }

    init(privateLobby: MatchLobby, quiz: AdminQuizItem?) {
        _viewModel = State(initialValue: GameSessionViewModel(privateLobby: privateLobby, quiz: quiz))
    }

    init(tournament: Tournament, lobby: MatchLobby, quiz: AdminQuizItem) {
        _viewModel = State(initialValue: GameSessionViewModel(tournament: tournament, lobby: lobby, quiz: quiz))
    }

    init(lateTournament tournament: Tournament, quiz: AdminQuizItem) {
        _viewModel = State(initialValue: GameSessionViewModel(lateTournament: tournament, quiz: quiz))
    }

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            switch viewModel.phase {
            case .loading, .matchmaking, .noMatch:
                StartingQuizView(viewModel: viewModel, onCancel: leave)

            case .playing:
                QuestionPage(viewModel: viewModel, onQuit: { Task { await quit() } })

            case .results:
                ResultsPage(viewModel: viewModel, onDone: closePlayFlow.callAsFunction)

            case .failed:
                StartingQuizView(viewModel: viewModel, onCancel: leave)
            }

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

    private func leave() {
        Task {
            await viewModel.leaveGame()

            if viewModel.mode == .random || viewModel.mode == .privateGame || viewModel.mode == .tournament {
                closePlayFlow()
            } else {
                dismiss()
            }
        }
    }

    private func quit() async {
        await viewModel.leaveGame()
        closePlayFlow()
    }
}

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
}

#Preview {
    NavigationStack {
        GameSessionView(mode: .solo, quiz: nil)
    }
    .environment(ThemeViewModel())
    .environment(AuthViewModel())
}
