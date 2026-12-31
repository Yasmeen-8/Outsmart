//
//  PickAQuiz.swift
//  Outsmart
//
//  Created by Guest User on 28/12/2026.
//

import SwiftUI
import FirebaseFirestore

enum QuizTimerFilter: String, CaseIterable, Identifiable {
    case all = "Any"
    case timed = "Timed"
    case untimed = "No time limit"

    var id: String { rawValue }

    func matches(_ quiz: AdminQuizItem) -> Bool {
        switch self {
        case .all: return true
        case .timed: return quiz.timerEnabled
        case .untimed: return !quiz.timerEnabled
        }
    }
}

struct PickAQuiz: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    @Environment(\.pickPrivateGameQuiz) private var pickPrivateGameQuiz

    let category: QuizCategory
    let mode: PlayMode

    @State private var quizzes: [AdminQuizItem] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    @State private var difficultyFilter: String?
    @State private var timerFilter: QuizTimerFilter = .all

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    private var availableDifficulties: [String] {
        Array(Set(quizzes.map(\.difficulty)).filter { !$0.isEmpty }).sorted()
    }

    private var filteredQuizzes: [AdminQuizItem] {
        quizzes.filter { quiz in
            let difficultyMatches = difficultyFilter == nil || quiz.difficulty == difficultyFilter
            return difficultyMatches && timerFilter.matches(quiz)
        }
    }

    private var isFiltering: Bool {
        difficultyFilter != nil || timerFilter != .all
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 15) {
                PlayHeader(title: category.title, onBack: { dismiss() }) {
                    filterMenu
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 25)
                }

                ScrollView {
                    LazyVStack(spacing: 0) {
                        if filteredQuizzes.isEmpty && !isLoading {
                            CategoryEmptyState(message: isFiltering ? "No quizzes match these filters." : "No quizzes in this category yet.")
                        }

                        ForEach(filteredQuizzes) { quiz in
                            if let pickPrivateGameQuiz {
                                Button {
                                    pickPrivateGameQuiz(quiz)
                                } label: {
                                    PlayQuizRow(quiz: quiz)
                                }
                                .buttonStyle(.plain)
                            } else {
                                NavigationLink {
                                    QuizPreviewView(quiz: quiz, mode: mode)
                                } label: {
                                    PlayQuizRow(quiz: quiz)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 25)
                }
            }

            if isLoading {
                CustomLoadingView()
            }
        }
        .navigationBarBackButtonHidden(true)
        .task { await loadQuizzes() }
    }

    private var filterMenu: some View {
        Menu {
            Section("Difficulty") {
                Picker("Difficulty", selection: $difficultyFilter) {
                    Text("Any").tag(String?.none)
                    ForEach(availableDifficulties, id: \.self) { difficulty in
                        Text(difficulty).tag(String?.some(difficulty))
                    }
                }
            }

            Section("Timer") {
                Picker("Timer", selection: $timerFilter) {
                    ForEach(QuizTimerFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
            }
        } label: {
            Image(systemName: isFiltering
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
                .font(.system(size: 26))
                .foregroundStyle(theme.bodyText)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel("Filter quizzes")
    }

    private func loadQuizzes() async {
        guard quizzes.isEmpty else { return }

        do {
            quizzes = try await PlayService().fetchQuizzes(categoryTitle: category.title)
            errorMessage = nil
        } catch {
            print("❌ PickAQuiz – loading quizzes for \(category.title) failed: \(error)")

            if (error as NSError).code == FirestoreErrorCode.permissionDenied.rawValue {
                errorMessage = "You don't have permission to view quizzes. Check the Firestore rules for the \"quizzes\" collection."
            } else {
                errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }
}

struct PlayQuizRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let quiz: AdminQuizItem

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    private var details: String {
        var parts: [String] = []
        if !quiz.difficulty.isEmpty { parts.append(quiz.difficulty) }
        parts.append("\(quiz.questionCount) question\(quiz.questionCount == 1 ? "" : "s")")
        parts.append(quiz.timerEnabled ? "\(quiz.timerValue)s timer" : "No time limit")
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(quiz.title)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(theme.bodyText)

                    Text(details)
                        .font(.system(size: 12))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(theme.bodyText)
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())

            Divider()
                .background(theme.secondaryText)
        }
    }
}

#Preview {
    NavigationStack {
        PickAQuiz(category: QuizCategory(id: "1", title: "General Knowledge", icon: "globe"), mode: .playNow)
    }
    .environment(ThemeViewModel())
    .environment(AuthViewModel())
}
