//
//  PickAQuiz.swift
//  Outsmart
//
//  Created by Guest User on 28/12/2026.
//  Lists the quizzes of one category, with difficulty and timer filters.
//

import SwiftUI
import FirebaseFirestore

// Timer filter options (based on the quiz's `timerEnabled` field)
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

    // Only set inside the Private Game flow (see PlayFlowView.swift)
    @Environment(\.pickPrivateGameQuiz) private var pickPrivateGameQuiz

    let category: QuizCategory
    let mode: PlayMode

    @State private var quizzes: [AdminQuizItem] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    // Filters (nil difficulty = every difficulty)
    @State private var difficultyFilter: String?
    @State private var timerFilter: QuizTimerFilter = .all

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    // Difficulties that actually exist in this category (e.g. "Easy", "Hard")
    private var availableDifficulties: [String] {
        Array(Set(quizzes.map(\.difficulty)).filter { !$0.isEmpty }).sorted()
    }

    // ⭐️ The list after applying both filters
    private var filteredQuizzes: [AdminQuizItem] {
        quizzes.filter { quiz in
            let difficultyMatches = difficultyFilter == nil || quiz.difficulty == difficultyFilter
            return difficultyMatches && timerFilter.matches(quiz)
        }
    }
    /*
     HOW IT WORKS:
     Quizzes are loaded once from Firestore, then filtered on the phone, so changing
     a filter is instant and needs no extra Firestore indexes. The difficulty options
     come from the quizzes' own `difficulty` values instead of a hard-coded list, so
     a new difficulty added in "Create a Quiz" appears here automatically.
     */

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
                                // Private Game: hand the quiz back to PrivateGameConnection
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

    // Funnel button that opens the difficulty and timer filters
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
    /*
     HOW IT WORKS:
     A native Menu with two inline Pickers. Selecting an option writes straight into
     `difficultyFilter` / `timerFilter`, which re-computes `filteredQuizzes`. The icon
     turns filled while a filter is active so players can tell the list is filtered.
     */

    // Loads this category's quizzes from the "quizzes" collection
    private func loadQuizzes() async {
        guard quizzes.isEmpty else { return }

        do {
            quizzes = try await PlayService().fetchQuizzes(categoryTitle: category.title)
            errorMessage = nil
        } catch {
            print("❌ PickAQuiz – loading quizzes for \(category.title) failed: \(error)")

            // Firestore security rules blocked the read
            if (error as NSError).code == FirestoreErrorCode.permissionDenied.rawValue {
                errorMessage = "You don't have permission to view quizzes. Check the Firestore rules for the \"quizzes\" collection."
            } else {
                errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }
    /*
     HOW IT WORKS:
     Any failure is printed to the Xcode console and shown in red above the list.
     A "permission denied" error means the Firestore rules don't let players read
     the "quizzes" collection, so the message says exactly that.
     */
}


// MARK: - Quiz Row

// One row in the quiz list: title, details and a chevron
struct PlayQuizRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let quiz: AdminQuizItem

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    // e.g. "Easy · 10 questions · 5s timer"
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
/*
 HOW IT WORKS:
 The design shows "Created by @Username", but quizzes in Firestore don't store who
 created them yet, so the row shows the quiz's real details instead. If a creator
 field is added to AdminQuizItem later, it can be shown here.
 */

#Preview {
    NavigationStack {
        PickAQuiz(category: QuizCategory(id: "1", title: "General Knowledge", icon: "globe"), mode: .playNow)
    }
    .environment(ThemeViewModel())
    .environment(AuthViewModel())
}
