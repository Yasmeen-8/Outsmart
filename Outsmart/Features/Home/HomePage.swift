//
//  HomePage.swift
//  Outsmart
//
//  Created by Guest User on 01/12/2026.
//

import SwiftUI

struct HomePage: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    
    @Environment(AuthViewModel.self) private var auth
    @State private var streakViewModel = StreakViewModel()

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    let UserName: String
    @State private var showCreateQuiz = false
    @State private var showMyQuizzes = false
    @State private var openMyQuizzesAfterSave = false
    @State private var showTutorial = false

    // Which play flow is open (nil = none). Setting it presents PlayFlowView.
    @State private var playMode: PlayMode?

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()
            
            VStack {
                Button {
                    showTutorial = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(theme.text)
                        .frame(width: 40, height: 40)
                }
                .accessibilityLabel("Quick tutorial")
                .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 30)
                    .padding(.bottom, -20)

                Text("Welcome, " + UserName)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 30)
                
                // Zahraa - playing streak
                StreakCard(streak: streakViewModel.streak)
                    .padding(.horizontal, 25)
                    .padding(.top, 10)

                LazyVGrid(columns: columns, spacing: 16) {
                // PLAY NOW
                Button {
                    // Category → quiz → preview → matchmaking with other players
                    playMode = .playNow
                } label: {
                    VStack {
                        Text("⚡")
                            .font(.title)

                        Text("Play Now")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: theme.gameButtonBlue))

                // PLAY SOLO
                Button {
                    // Category → quiz → preview → solo game
                    playMode = .solo
                } label: {
                    VStack {
                        Text("🎮")
                            .font(.title)

                        Text("Play Solo")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: theme.gameButtonRed))

                // PLAY A PRIVATE GAME
                Button {
                    // Category → quiz → invite friends → private lobby (or join with a code)
                    playMode = .privateGame
                } label: {
                    VStack {
                        Text("👥")
                            .font(.title)

                        Text("Private Game")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: theme.gameButtonRed))

                // PLAY A RANDOM GAME
                Button {
                    // Straight to "Starting Quiz..." in any open lobby
                    playMode = .random
                } label: {
                    VStack {
                        Text("🎲")
                            .font(.title)

                        Text("Join a random Game")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: theme.gameButtonBlue))

                // TOURNAMENTS
                Button {
                    // Tournaments list → details → scheduled lobby → quiz
                    playMode = .tournament
                } label: {
                    VStack {
                        Text("🏅")
                            .font(.title)

                        Text("Tournaments")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: theme.gameButtonBlue))

                // CREATE A QUIZ
                Button {
                    showCreateQuiz = true
                } label: {
                    VStack {
                        Text("📚")
                            .font(.title)

                        Text("Create a Quiz")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: theme.gameButtonRed))
            }
                .padding()
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 20)
            .frame(maxHeight: .infinity, alignment: .top)
        }
               .tint(theme.text)
        .task(id: auth.player?.id) {
            await streakViewModel.loadStreak(userID: auth.player?.id)
        }
        .fullScreenCover(isPresented: $showCreateQuiz, onDismiss: {
            if openMyQuizzesAfterSave {
                openMyQuizzesAfterSave = false
                showMyQuizzes = true
            }
        }) {
            CreatingAQuiz(onSaved: {
                openMyQuizzesAfterSave = true
            })
        }
        .fullScreenCover(isPresented: $showMyQuizzes) {
            MyQuizzesView()
        }
        .fullScreenCover(isPresented: $showTutorial) {
            QuickTutorial()
        }
        
        .fullScreenCover(item: $playMode) { mode in
            PlayFlowView(mode: mode)
        }
    }
}
// MARK: - Play Button Style
struct PlayButtonStyle: ButtonStyle {
    @Environment(ThemeViewModel.self) private var themeViewModel

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var backgroundColor: Color = .blue
    var borderColor: Color? = nil
    var textSize: CGFloat = 10

    @ScaledMetric(relativeTo: .body) private var innerPadding: CGFloat = 12

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: textSize, weight: .semibold))
            .foregroundStyle(theme.gameButtonText)
            .multilineTextAlignment(.center)
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 110, maxHeight: .infinity)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor ?? theme.gameButtonBorder, lineWidth: 2)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    HomePage(UserName: "Test")
        .environment(ThemeViewModel())
}
