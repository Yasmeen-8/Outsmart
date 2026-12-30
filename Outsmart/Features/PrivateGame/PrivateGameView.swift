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
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = PrivateGameViewModel()

    var body: some View {

        NavigationStack {

            ZStack {

                AppColors.lightBeige
                    .ignoresSafeArea()

                if let game = viewModel.game {
                    if game.status == .started {
                        // Play a game (Yasmeen): to connect, create the lobby with
                        // PlayService.createLobby(isPrivate: true) and show
                        // GameSessionView(privateLobby:quiz:) here
                        Text("Starting game...")
                    } else {
                        PrivateLobbyView(viewModel: viewModel)
                    }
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
                            .foregroundStyle(.black)
                    }
                }
            }
            .alert("Game closed", isPresented: $viewModel.gameWasClosed) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("The host closed this game.")
            }
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }
}

// MARK: - Host or join

struct PrivateGameMenu: View {

    @Environment(AuthViewModel.self) private var auth
    let viewModel: PrivateGameViewModel

    @State private var quizTitle = ""
    @State private var maxPlayers = 6
    @State private var joinCode = ""

    var body: some View {

        ScrollView {

            VStack(spacing: 22) {

                Text("👥")
                    .font(.system(size: 60))

                Text("Private Game")
                    .font(.system(size: 32))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)

                Text("Host a game and share the code with your friends, or enter a code to join one.")
                    .font(.system(size: 17))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                // Host
                VStack(alignment: .leading, spacing: 14) {

                    Text("Host a game")
                        .font(.system(size: 22))
                        .fontWeight(.bold)
                        .foregroundStyle(.black)

                    CustomTextField(title: "Quiz", placeholder: "Enter quiz name", text: $quizTitle)

                    Stepper("Max players: \(maxPlayers)", value: $maxPlayers, in: 2...10)
                        .font(.system(size: 18))
                        .foregroundStyle(AppColors.darkRed)

                    CustomButton(title: "CREATE GAME") {
                        Task {
                            await viewModel.createGame(host: auth.player, quizTitle: quizTitle, maxPlayers: maxPlayers)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(18)
                .background(.white.opacity(0.6))
                .cornerRadius(15)

                Text("OR")
                    .font(.system(size: 18))
                    .fontWeight(.bold)
                    .foregroundStyle(.gray)

                // Join
                VStack(alignment: .leading, spacing: 14) {

                    Text("Join a game")
                        .font(.system(size: 22))
                        .fontWeight(.bold)
                        .foregroundStyle(.black)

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

                    CustomButton(title: "JOIN GAME", color: AppColors.lightBlue, textColor: .black) {
                        Task {
                            await viewModel.joinGame(code: joinCode, player: auth.player)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(18)
                .background(.white.opacity(0.6))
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

// MARK: - Lobby

struct PrivateLobbyView: View {

    @Environment(AuthViewModel.self) private var auth
    let viewModel: PrivateGameViewModel

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {

        if let game = viewModel.game {

            let isHost = game.hostID == auth.player?.id

            VStack(spacing: 20) {

                Text("Game Lobby")
                    .font(.system(size: 32))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)

                Text(game.quizTitle)
                    .font(.system(size: 20))
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)

                // Code to share
                VStack(spacing: 8) {
                    Text("Game code")
                        .font(.system(size: 16))
                        .foregroundStyle(.gray)

                    Text(game.code)
                        .font(.system(size: 44, weight: .bold, design: .monospaced))
                        .kerning(6)
                        .foregroundStyle(AppColors.darkRed)

                    Button {
                        UIPasteboard.general.string = game.code
                    } label: {
                        Label("Copy code", systemImage: "doc.on.doc")
                            .font(.system(size: 15))
                            .foregroundStyle(.black)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(.white.opacity(0.7))
                .cornerRadius(15)

                // Players (updates live)
                Text("Players (\(game.players.count)/\(game.maxPlayers))")
                    .font(.system(size: 22))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 18) {
                        ForEach(game.players) { player in
                            VStack(spacing: 6) {
                                Image(player.profileImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 70, height: 70)
                                    .clipShape(Circle())

                                Text(player.username)
                                    .font(.system(size: 15))
                                    .fontWeight(.medium)
                                    .foregroundStyle(.black)
                                    .lineLimit(1)

                                if player.id == game.hostID {
                                    Text("👑 Host")
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppColors.darkRed)
                                }
                            }
                        }
                    }
                }

                // Start (host) or wait (everyone else)
                if isHost {
                    CustomButton(title: "START GAME") {
                        Task { await viewModel.startGame() }
                    }
                    .disabled(game.players.count < 2)
                    .opacity(game.players.count < 2 ? 0.5 : 1)

                    if game.players.count < 2 {
                        Text("Waiting for at least one more player…")
                            .font(.system(size: 15))
                            .foregroundStyle(.gray)
                    }
                } else {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Waiting for the host to start…")
                            .font(.system(size: 16))
                            .foregroundStyle(.black)
                    }
                }

                CustomButton(title: isHost ? "CLOSE GAME" : "LEAVE GAME", color: .white, textColor: AppColors.darkRed) {
                    Task { await viewModel.leaveGame(playerID: auth.player?.id) }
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
}
