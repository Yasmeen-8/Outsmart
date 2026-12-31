//
//  QuizPreviewView.swift
//  Outsmart
//

import SwiftUI

struct QuizPreviewView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    let quiz: AdminQuizItem
    let mode: PlayMode

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 35) {
                PlayHeader(title: "", onBack: { dismiss() })

                Text(quiz.title)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 25)

                VStack(alignment: .leading, spacing: 28) {
                    QuizDetailRow(icon: "square.grid.2x2.fill", text: quiz.category)

                    if !quiz.difficulty.isEmpty {
                        QuizDetailRow(icon: "chart.bar.fill", text: quiz.difficulty)
                    }

                    QuizDetailRow(icon: "list.bullet", text: "\(quiz.questionCount) Question\(quiz.questionCount == 1 ? "" : "s")")

                    QuizDetailRow(
                        icon: "clock",
                        text: quiz.timerEnabled ? "\(quiz.timerValue) seconds per question" : "No time limit"
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 40)

                NavigationLink {
                    GameSessionView(mode: mode, quiz: quiz)
                } label: {
                    Text(mode.playButtonTitle)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(theme.buttonText)
                        .padding(.horizontal, 45)
                        .padding(.vertical, 16)
                        .background(theme.primary)
                        .clipShape(Capsule())
                }
                .disabled(quiz.questions.isEmpty)
                .padding(.top, 10)

                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

struct QuizDetailRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundStyle(themeViewModel.selectedTheme.text)
                .frame(width: 50)

            Text(text)
                .font(.system(size: 21))
                .foregroundStyle(themeViewModel.selectedTheme.bodyText)
        }
    }
}

#Preview {
    NavigationStack {
        QuizPreviewView(
            quiz: AdminQuizItem(title: "World Challenge", category: "General Knowledge", difficulty: "Easy", timerEnabled: false, timerValue: 0, questions: []),
            mode: .playNow
        )
    }
    .environment(ThemeViewModel())
    .environment(AuthViewModel())
}
