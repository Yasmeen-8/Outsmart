//
//  MyQuizzesView.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-08 on 30/12/2026.
//

import SwiftUI
import FirebaseCore

struct MyQuizzesView: View {

    // Variables

    @Environment(\.dismiss) private var dismiss
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var quizzes: [AdminQuizItem] = []
    @State private var searchText = ""
    @State private var selectedCategory: String? = nil

    @State private var showCreatingQuiz = false
    @State private var previewQuiz: AdminQuizItem? = nil
    @State private var editingQuiz: AdminQuizItem? = nil
    @State private var selectedQuiz: AdminQuizItem? = nil

    @State private var isLoading = true
    @State private var isDeleting = false
    @State private var errorMessage = ""

    private let quizService = PlayerQuizService()

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    // Functions

    // Retrieves the player's saved quizzes
    @MainActor
    private func loadQuizzes() async {

        isLoading = true

        defer {
            isLoading = false
        }

        do {

            quizzes = try await quizService.getQuizzes()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // Searches and filters the saved quizzes
    private func searchQuizzes() -> [AdminQuizItem] {

        quizzes.filter { quiz in

            let matchesSearch = searchText.isEmpty ||
                quiz.title.localizedCaseInsensitiveContains(
                    searchText
                )

            let matchesCategory = selectedCategory == nil ||
                quiz.category == selectedCategory

            return matchesSearch && matchesCategory
        }
    }

    // Returns the available quiz categories
    private func categories() -> [String] {

        Array(
            Set(
                quizzes.map(\.category)
                    .filter { !$0.isEmpty }
            )
        )
        .sorted()
    }

    // Deletes the selected saved quiz
    @MainActor
    private func deleteQuiz(
        quiz: AdminQuizItem
    ) async {

        isDeleting = true

        defer {
            isDeleting = false
        }

        do {

            try await quizService.deleteQuiz(id: quiz.id)

            quizzes.removeAll {
                $0.id == quiz.id
            }

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // Returns to the previous page
    private func goBack() {

        dismiss()
    }

    // Opens the Create a Quiz page
    private func addQuiz() {

        showCreatingQuiz = true
    }

    // Opens the selected quiz for editing
    private func editQuiz(quiz: AdminQuizItem) {

        editingQuiz = quiz
    }

    // Opens the selected quiz preview
    private func viewQuiz(quiz: AdminQuizItem) {

        previewQuiz = quiz
    }

    // Displays the delete confirmation
    private func confirmDelete(quiz: AdminQuizItem) {

        selectedQuiz = quiz
    }

    // Reusable UI elements

    // Creates the Delete and Edit buttons
    private func redButton(
        title: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.buttonText)
                .frame(width: 60, height: 30)
                .background(theme.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // Displays each saved quiz
    private func quizRow(
        quiz: AdminQuizItem
    ) -> some View {

        //   Start of stack
        VStack(spacing: 0) {

            //   Start of stack
            HStack(spacing: 8) {

                // Quiz information

                //   Start of stack
                VStack(alignment: .leading, spacing: 5) {

                    Text(
                        quiz.title.isEmpty
                        ? "Untitled Quiz"
                        : quiz.title
                    )
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.bodyText)
                    .lineLimit(1)

                    Text("\(quiz.questionCount) questions")
                        .font(.system(size: 13))
                        .foregroundStyle(theme.secondaryText)

                }
                //   End of stack

                Spacer(minLength: 5)

                // Delete button
                redButton(title: "Delete") {

                    confirmDelete(quiz: quiz)
                }

                // Edit button
                redButton(title: "Edit") {

                    editQuiz(quiz: quiz)
                }

                // Quiz preview button
                Button {

                    viewQuiz(quiz: quiz)

                } label: {

                    Image(systemName: "chevron.right")
                        .font(.system(size: 22))
                        .foregroundStyle(theme.bodyText)
                }

            }
            //   End of stack

            .padding(.horizontal, 10)
            .padding(.vertical, 12)

            Divider()

        }
        //   End of stack
    }

    // Main UI elements

    var body: some View {

        //   Start of stack
        ZStack {

            theme.background
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 15) {

                // Header

                //   Start of stack
                ZStack {

                    Text("My Quizzes")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(theme.bodyText)

                    //   Start of stack
                    HStack {

                        Button(action: goBack) {

                            Image(systemName: "chevron.left")
                                .font(.system(size: 28))
                                .foregroundStyle(theme.bodyText)
                        }

                        Spacer()

                        // Filter button
                        Menu {

                            Button("All Categories") {

                                selectedCategory = nil
                            }

                            ForEach(categories(), id: \.self) { category in

                                Button(category) {

                                    selectedCategory = category
                                }
                            }

                        } label: {

                            Image(
                                systemName: "line.3.horizontal.decrease"
                            )
                            .font(.system(size: 25))
                            .foregroundStyle(theme.bodyText)
                            .frame(width: 48, height: 48)
                            .background(Color.gray.opacity(0.18))
                            .clipShape(Circle())
                        }

                    }
                    //   End of stack

                }
                //   End of stack

                .padding(.horizontal, 10)
                .padding(.top, 10)

                // Search bar

                //   Start of stack
                HStack {

                    Spacer()

                    //   Start of stack
                    HStack(spacing: 10) {

                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 22))

                        TextField(
                            "Search Quizzes",
                            text: $searchText
                        )
                        .font(.system(size: 16))

                    }
                    //   End of stack

                    .foregroundStyle(theme.bodyText)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: 340)
                    .frame(height: 45)
                    .background(
                        theme == .light
                        ? AppColors.darkBeige
                        : theme.surface
                    )
                    .clipShape(Capsule())

                }
                //   End of stack

                .padding(.top, 15)

                Rectangle()
                    .fill(theme.bodyText)
                    .frame(height: 1)

                // Saved quiz list

                ScrollView(showsIndicators: false) {

                    //   Start of stack
                    LazyVStack(spacing: 0) {

                        if isLoading {

                            ProgressView()
                                .padding(.top, 40)

                        } else if searchQuizzes().isEmpty {

                            Text(
                                quizzes.isEmpty
                                ? "You have no saved quizzes yet."
                                : "No matching quizzes found."
                            )
                            .foregroundStyle(theme.secondaryText)
                            .padding(.top, 40)

                        } else {

                            ForEach(searchQuizzes()) { quiz in

                                quizRow(quiz: quiz)
                            }
                        }

                    }
                    //   End of stack
                }

                // Add quiz button

                //   Start of stack
                HStack {

                    Button(action: addQuiz) {

                        Image(systemName: "plus")
                            .font(.system(size: 25, weight: .bold))
                            .foregroundStyle(theme.buttonText)
                            .frame(width: 60, height: 60)
                            .background(theme.primary)
                            .clipShape(Circle())
                    }

                    Spacer()

                }
                //   End of stack

                .padding(.leading, 15)
                .padding(.bottom, 10)

            }
            //   End of stack

            .padding(.horizontal, 15)
            .disabled(
                selectedQuiz != nil ||
                !errorMessage.isEmpty ||
                isDeleting
            )

            // Delete confirmation popup
            if let quiz = selectedQuiz {

                CustomPopup(
                    title: "Delete Quiz",
                    message: "Are you sure you want to delete this quiz?",
                    primaryButtonText: "Delete",
                    secondaryButtonText: "Cancel",

                    primaryAction: {

                        selectedQuiz = nil

                        Task {

                            await deleteQuiz(quiz: quiz)
                        }
                    },

                    secondaryAction: {

                        selectedQuiz = nil
                    }
                )
            }

            // Error popup
            else if !errorMessage.isEmpty {

                CustomPopup(
                    title: "Error",
                    message: errorMessage,
                    primaryButtonText: "Confirm",

                    primaryAction: {

                        errorMessage = ""
                    }
                )
            }

        }
        //   End of stack

        .navigationBarBackButtonHidden(true)
        .hideCustomTabBar()

        .task {

            await loadQuizzes()
        }

        // Opens the player Create a Quiz page
        .fullScreenCover(
            isPresented: $showCreatingQuiz,
            onDismiss: {

                Task {

                    await loadQuizzes()
                }
            }
        ) {

            CreatingAQuiz()
        }

        // Opens the player quiz preview
        .fullScreenCover(
            item: $previewQuiz,
            onDismiss: {

                Task {

                    await loadQuizzes()
                }
            }
        ) { quiz in

            PlayerQuizPreview(quiz: quiz)
        }

        // Opens the player quiz editor
        .fullScreenCover(
            item: $editingQuiz,
            onDismiss: {

                Task {

                    await loadQuizzes()
                }
            }
        ) { quiz in

            PlayerEditQuiz(quiz: quiz)
        }
    }
}

#Preview {

    if FirebaseApp.app() == nil {

        FirebaseApp.configure()
    }

    return MyQuizzesView()
        .environment(ThemeViewModel())
        .environment(TabBarViewModel())
}
