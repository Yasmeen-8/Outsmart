//
//  quickTutorial.swift
//  Outsmart
//
//  Created by Guest User on 31/12/2026.
//

import SwiftUI

/// A short, swipeable 5-page tutorial opened from the "?" button on the home page.
struct QuickTutorial: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var currentPage = 0

    private let pageCount = 5

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    private var isLastPage: Bool {
        currentPage == pageCount - 1
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip button (hidden on the last page, which has "Get started" instead)
                HStack {
                    Spacer()
                    Button("Skip") {
                        dismiss()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.bodyText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(theme.surface, in: Capsule())
                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    .opacity(isLastPage ? 0 : 1)
                    .disabled(isLastPage)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)

                TabView(selection: $currentPage) {
                    welcomePage.tag(0)
                    playYourWayPage.tag(1)
                    playAndLearnPage.tag(2)
                    competePage.tag(3)
                    getStartedPage.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Bottom area: page dots, or "Get started" on the last page
                ZStack {
                    if isLastPage {
                        Button("Get started") {
                            dismiss()
                        }
                        .font(.headline)
                        .foregroundStyle(theme.buttonText)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(theme.primary, in: Capsule())
                        .transition(.opacity)
                    } else {
                        pageIndicator
                            .transition(.opacity)
                    }
                }
                .frame(height: 60)
                .padding(.bottom, 40)
                .animation(.easeInOut(duration: 0.2), value: currentPage)
            }
        }
    }

    // MARK: - Pages

    private var welcomePage: some View {
        TutorialPage(
            title: "outsmart",
            description: "Challenge your mind, test your knowledge, and make learning fun!"
        ) {
            logoImage
        }
    }

    private var playYourWayPage: some View {
        TutorialPage(
            title: "Play your way!",
            description: "Play solo, challenge your friends, or compete online with players from around the world."
        ) {
            HStack(spacing: 10) {
                TutorialTile(emoji: "⚡", label: "Play Now")
                TutorialTile(emoji: "🎮", label: "Play Solo")
                TutorialTile(emoji: "👥", label: "Private Game")
            }
            .padding(.horizontal, 16)
        }
    }

    private var playAndLearnPage: some View {
        TutorialPage(
            title: "Play & Learn!",
            description: "Test yourself in any of the different categories and challenges that we offer."
        ) {
            // Staggered layout of category tiles
            HStack(alignment: .center, spacing: 24) {
                TutorialTile(emoji: "📐", label: "Mathematics", size: 115)
                    .offset(y: -10)
                VStack(spacing: 30) {
                    TutorialTile(emoji: "💡", label: "General", size: 115)
                    TutorialTile(emoji: "⚙️", label: "Technology", size: 115)
                        .offset(x: -10)
                }
            }
        }
    }

    private var competePage: some View {
        TutorialPage(
            title: "Compete & Achieve!",
            description: "Level up, earn achievements, and join tournaments to compete with players worldwide."
        ) {
            Text("🏆")
                .font(.system(size: 140))
        }
    }

    private var getStartedPage: some View {
        TutorialPage(
            title: "Lets get started!",
            description: "Every question is a chance to learn something new and become a little smarter."
        ) {
            logoImage
        }
    }

    private var logoImage: some View {
        Image("Logo")
            .resizable()
            .scaledToFit()
            .frame(width: 200, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    // MARK: - Page Indicator

    private var pageIndicator: some View {
        HStack(spacing: 10) {
            ForEach(0..<pageCount, id: \.self) { index in
                Circle()
                    .fill(index == currentPage ? theme.primary : Color.gray.opacity(0.3))
                    .frame(width: 14, height: 14)
                    .onTapGesture {
                        withAnimation { currentPage = index }
                    }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(currentPage + 1) of \(pageCount)")
    }
}

// MARK: - Tutorial Page Layout

/// Shared layout for each tutorial page: title, illustration, then description.
private struct TutorialPage<Illustration: View>: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    let description: String
    @ViewBuilder let illustration: Illustration

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(theme.bodyText)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.horizontal, 20)
                .padding(.top, 40)

            Spacer()

            illustration

            Spacer()

            Text(description)
                .font(.subheadline)
                .foregroundStyle(theme.bodyText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 20)
        }
    }
}

// MARK: - Tutorial Tile

/// A faded, non-interactive preview of a home/category button.
private struct TutorialTile: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let emoji: String
    let label: String
    var size: CGFloat = 105

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 6) {
            Text(emoji)
                .font(.system(size: 34))
            Text(label)
                .font(.caption)
                .foregroundStyle(theme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(6)
        .frame(width: size, height: size)
        .background(theme.secondaryText.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(theme.surface, lineWidth: 3)
        )
        .opacity(0.85)
    }
}

#Preview {
    QuickTutorial()
        .environment(ThemeViewModel())
}
