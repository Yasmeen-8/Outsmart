//
//  ChooseCategoryView.swift
//  Outsmart
//
//  "Choose a category to play" screen + the "Tell us your suggestion" popup.
//

import SwiftUI

struct ChooseCategoryView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.closePlayFlow) private var closePlayFlow

    let mode: PlayMode

    // Private Game only: shows "Or: Join Game" under the categories
    var onJoinWithCode: (() -> Void)? = nil

    // Reuses the admin's category view model: same "Categories" collection, same search
    @State private var viewModel = CategoryViewModel()
    @State private var showSuggestionPopup = false
    @State private var toastMessage: String?

    private let columns = [
        GridItem(.flexible(), spacing: 20),
        GridItem(.flexible(), spacing: 20)
    ]

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // Header
                PlayHeader(title: mode == .privateGame ? "Private Game" : "Choose a category to play", onBack: closePlayFlow)

                CategorySearchBar(text: $viewModel.searchText, placeholder: "Search a category")
                    .padding(.horizontal, 25)

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 25)
                }

                // Category grid
                ScrollView {
                    if viewModel.filteredCategories.isEmpty && !viewModel.isLoading {
                        CategoryEmptyState(message: viewModel.searchText.isEmpty ? "No categories yet." : "No categories match your search.")
                    } else {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(viewModel.filteredCategories) { category in
                                NavigationLink {
                                    PickAQuiz(category: category, mode: mode)
                                } label: {
                                    PlayCategoryCard(category: category)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 25)
                    }

                    // "Missing a category? Let us know!"
                    HStack(spacing: 4) {
                        Text("Missing a category?")
                            .foregroundStyle(theme.bodyText)

                        Button("Let us know!") {
                            showSuggestionPopup = true
                        }
                        .foregroundStyle(.blue)
                    }
                    .font(.system(size: 15))
                    .padding(.vertical, 20)
                }

                // "Or: Join Game" (Private Game design)
                if let onJoinWithCode {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Or:")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(theme.bodyText)

                        CustomButton(title: "Join Game", action: onJoinWithCode, width: 190)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 25)
                    .padding(.bottom, 20)
                }
            }

            // Suggestion popup
            if showSuggestionPopup {
                SuggestCategoryPopup(
                    onCancel: { showSuggestionPopup = false },
                    onSend: sendSuggestion
                )
            }

            if viewModel.isLoading {
                CustomLoadingView()
            }
        }
        .overlay(alignment: .bottom) {
            if let toastMessage {
                Text(toastMessage)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.buttonText)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(theme.primary)
                    .clipShape(Capsule())
                    .padding(.bottom, 30)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showSuggestionPopup)
        .animation(.easeInOut(duration: 0.2), value: toastMessage)
        .navigationBarBackButtonHidden(true)
        .onAppear { viewModel.startListeningToCategories() }
        .onDisappear { viewModel.stopListeningToCategories() }
    }
    /*
     HOW IT WORKS:
     - `CategoryViewModel` (from AdminCategory.swift) listens live to the "Categories"
       collection, so a category the admin adds or approves shows up instantly here.
     - The search bar filters through `filteredCategories`, same as the admin page.
     - Each card is a NavigationLink to the quiz list for that category; the play mode
       is passed along so the preview later knows whether to matchmake or play solo.
     */

    // ⭐️ Saves the suggestion to "SuggestedCategories" with the player's username
    private func sendSuggestion(_ title: String) async -> Bool {
        let username = auth.player?.username ?? "unknown"

        do {
            try await PlayService().suggestCategory(title: title, username: username)
            showSuggestionPopup = false
            showToast("Thanks! Your suggestion was sent.")
            return true
        } catch {
            showToast(error.localizedDescription)
            return false
        }
    }
    /*
     HOW IT WORKS:
     The document gets `title` (what the player typed) and `username` (from the logged
     in Player), which is exactly what the admin's "Category suggestions" page lists.
     */

    // Shows a short message at the bottom of the screen for 2 seconds
    private func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(for: .seconds(2))
            toastMessage = nil
        }
    }
}


// MARK: - Category Card

// A category tile without the admin's Edit/Delete buttons
struct PlayCategoryCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let category: QuizCategory

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 12) {
            CategoryIconView(icon: category.icon)

            Text(category.title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(theme.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 25)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(theme.secondaryText.opacity(0.6), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 20))
    }
}
/*
 HOW IT WORKS:
 Same look as the admin's CategoryCard (icon from the category's SF Symbol name +
 title), reusing `CategoryIconView`, so both sides of the app stay consistent.
 */


// MARK: - Suggestion Popup

// "Tell us your suggestion" popup with a text field and Cancel / Send buttons
struct SuggestCategoryPopup: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let onCancel: () -> Void
    let onSend: (_ title: String) async -> Bool

    @State private var title = ""
    @State private var isSending = false

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)

            VStack(spacing: 30) {
                Text("Tell us your suggestion")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(theme.bodyText)

                TextField("Enter input here", text: $title)
                    .foregroundStyle(theme.bodyText)
                    .padding(14)
                    .overlay {
                        Rectangle()
                            .stroke(theme.secondaryText.opacity(0.5), lineWidth: 1)
                    }

                HStack(spacing: 20) {
                    CustomButton(title: "Cancel", color: theme.primary, action: onCancel, width: 120)

                    CustomButton(title: "Send", color: theme.primary, action: send, width: 120)
                        .opacity(trimmedTitle.isEmpty ? 0.45 : 1)
                        .disabled(trimmedTitle.isEmpty || isSending)
                }
            }
            .padding(25)
            .frame(maxWidth: 360)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 25))
            .overlay {
                RoundedRectangle(cornerRadius: 25)
                    .stroke(theme.secondaryText.opacity(0.4), lineWidth: 1)
            }
            .padding(.horizontal, 25)
        }
        .transition(.opacity)
    }

    private func send() {
        isSending = true
        Task {
            _ = await onSend(trimmedTitle)
            isSending = false
        }
    }
}
/*
 HOW IT WORKS:
 "Send" stays faded and disabled until something is typed (as in the design). The
 popup doesn't talk to Firestore itself; it hands the text to ChooseCategoryView,
 which saves it and closes the popup on success.
 */


// MARK: - Shared Header

// Back chevron + title used by the play screens
struct PlayHeader<Trailing: View>: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    let onBack: () -> Void
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ZStack {
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(themeViewModel.selectedTheme.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 50)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(themeViewModel.selectedTheme.bodyText)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Back")

                Spacer()

                trailing
            }
        }
        .padding(.horizontal, 15)
        .padding(.top, 10)
    }
}

extension PlayHeader where Trailing == EmptyView {
    init(title: String, onBack: @escaping () -> Void) {
        self.init(title: title, onBack: onBack) { EmptyView() }
    }
}
/*
 HOW IT WORKS:
 One header for every play screen so they all line up. `trailing` is optional, e.g.
 the quiz list puts its filter button there.
 */

#Preview {
    NavigationStack {
        ChooseCategoryView(mode: .playNow)
    }
    .environment(ThemeViewModel())
    .environment(AuthViewModel())
}
