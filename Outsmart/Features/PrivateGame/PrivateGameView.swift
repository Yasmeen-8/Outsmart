//
//  PrivateGameView.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  Entry screen for private games: host a new game or join with a code.
//  Opened from the "Private Game" button on the Home page.
//

import SwiftUI

struct PrivateGameView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = PrivateGameViewModel()

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background
                    .ignoresSafeArea()

                if let startedLobby = viewModel.startedLobby {
                    // The host pressed start: play the real quiz
                    GameSessionView(privateLobby: startedLobby, quiz: nil)
                } else if viewModel.lobby != nil {
                    PrivateLobbyView(viewModel: viewModel)
                } else {
                    PrivateGameMenu(viewModel: viewModel)
                }

                if viewModel.isLoading {
                    CustomLoadingView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task {
                            await viewModel.leaveGame(playerID: auth.player?.id)
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(theme.text)
                    }
                }
            }
            // The quiz has its own quit button
            .toolbar(viewModel.startedLobby == nil ? .visible : .hidden, for: .navigationBar)
            .alert("Game closed", isPresented: $viewModel.gameWasClosed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The host closed this game.")
            }
        }
        .environment(\.closePlayFlow, ClosePlayFlowAction { dismiss() })
        .tint(theme.text)
        .hideCustomTabBar()
        .task {
            await viewModel.loadQuizzes()
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }
}

// Host or join
struct PrivateGameMenu: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: PrivateGameViewModel

    @State private var selectedQuizID: String? = nil
    @State private var maxPlayers = 6
    @State private var joinCode = ""

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Text("👥")
                    .font(.system(size: 60))

                Text("Private Game")
                    .font(.system(size: 32))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)

                Text("Host a game and share the code with your friends, or enter a code to join one.")
                    .font(.system(size: 17))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                // Host
                VStack(alignment: .leading, spacing: 14) {
                    Text("Host a game")
                        .font(.system(size: 22))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.bodyText)

                    HStack {
                        Text("Quiz")
                            .font(.system(size: 18))
                            .foregroundStyle(theme.text)

                        Spacer()

                        Picker("Quiz", selection: $selectedQuizID) {
                            Text("Choose a quiz").tag(String?.none)

                            ForEach(viewModel.quizzes) { quiz in
                                Text(quiz.title).tag(String?.some(quiz.id))
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    Stepper("Max players: \(maxPlayers)", value: $maxPlayers, in: 2...10)
                        .font(.system(size: 18))
                        .foregroundStyle(theme.text)

                    CustomButton(title: "CREATE GAME") {
                        Task {
                            await viewModel.createGame(host: auth.player, quizID: selectedQuizID, maxPlayers: maxPlayers)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(18)
                .background(theme.surface)
                .cornerRadius(15)

                Text("OR")
                    .font(.system(size: 18))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.secondaryText)

                // Join
                VStack(alignment: .leading, spacing: 14) {
                    Text("Join a game")
                        .font(.system(size: 22))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.bodyText)

                    CustomTextField(title: "Game code", placeholder: "e.g. K7P2QX", text: $joinCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .onChange(of: joinCode) { _, newValue in
                            // Only letters/numbers, uppercase, max 6
                            let cleaned = String(newValue.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))

                            if cleaned != newValue {
                                joinCode = cleaned
                            }
                        }

                    CustomButton(title: "JOIN GAME", color: theme.gameButtonBlue, textColor: theme.bodyText) {
                        Task {
                            await viewModel.joinGame(code: joinCode, player: auth.player)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(18)
                .background(theme.surface)
                .cornerRadius(15)

                if !viewModel.errorMessage.isEmpty {
                    Text(viewModel.errorMessage)
                        .font(.system(size: 15))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: 450)
            .padding(.horizontal, 25)
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
        }
    }
}

// Lobby
struct PrivateLobbyView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: PrivateGameViewModel

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        if let game = viewModel.lobby {
            let players = game.players.values.sorted { $0.joinedAt < $1.joinedAt }
            let isHost = game.hostID == auth.player?.id

            VStack(spacing: 20) {
                Text("Game Lobby")
                    .font(.system(size: 32))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)

                Text(game.quizTitle)
                    .font(.system(size: 20))
                    .fontWeight(.semibold)
                    .foregroundStyle(theme.bodyText)

                // Code to share
                VStack(spacing: 8) {
                    Text("Game code")
                        .font(.system(size: 16))
                        .foregroundStyle(theme.secondaryText)

                    Text(game.joinCode ?? "")
                        .font(.system(size: 44, weight: .bold, design: .monospaced))
                        .kerning(6)
                        .foregroundStyle(theme.text)

                    Button {
                        UIPasteboard.general.string = game.joinCode
                    } label: {
                        Label("Copy code", systemImage: "doc.on.doc")
                            .font(.system(size: 15))
                            .foregroundStyle(theme.bodyText)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(theme.surface)
                .cornerRadius(15)

                // Players (updates live)
                Text("Players (\(game.players.count)/\(game.maxPlayers))")
                    .font(.system(size: 22))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.bodyText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 18) {
                        ForEach(players) { player in
                            VStack(spacing: 6) {
                                Image(player.profileImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 70, height: 70)
                                    .clipShape(Circle())

                                Text(player.username)
                                    .font(.system(size: 15))
                                    .fontWeight(.medium)
                                    .foregroundStyle(theme.bodyText)
                                    .lineLimit(1)

                                if player.id == game.hostID {
                                    Text("👑 Host")
                                        .font(.system(size: 12))
                                        .foregroundStyle(theme.text)
                                }
                            }
                        }
                    }
                }

                // Start (host) or wait (everyone else)
                if isHost {
                    CustomButton(title: "START GAME") {
                        Task {
                            await viewModel.startGame()
                        }
                    }
                    .disabled(game.players.count < 2)
                    .opacity(game.players.count < 2 ? 0.5 : 1)

                    if game.players.count < 2 {
                        Text("Waiting for at least one more player…")
                            .font(.system(size: 15))
                            .foregroundStyle(theme.secondaryText)
                    }
                } else {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(theme.text)

                        Text("Waiting for the host to start…")
                            .font(.system(size: 16))
                            .foregroundStyle(theme.bodyText)
                    }
                }

                CustomButton(title: isHost ? "CLOSE GAME" : "LEAVE GAME", color: theme.surface, textColor: theme.text) {
                    Task {
                        await viewModel.leaveGame(playerID: auth.player?.id)
                    }
                }

                if !viewModel.errorMessage.isEmpty {
                    Text(viewModel.errorMessage)
                        .font(.system(size: 15))
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: 450)
            .padding(.horizontal, 25)
            .padding(.bottom, 20)
        }
    }
}

#Preview {
    PrivateGameView()
        .environment(AuthViewModel())
        .environment(ThemeViewModel())
        .environment(TabBarViewModel())
}
