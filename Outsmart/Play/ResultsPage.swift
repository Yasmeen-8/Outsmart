//
//  ResultsPage.swift
//  Outsmart
//
//  Created by BP-36-201-06 on 13/12/2026.
//  Final score screen: points, correct answers, XP earned and standings/leaderboard.
//

import SwiftUI

struct ResultsPage: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: GameSessionViewModel
    let onDone: () -> Void

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 25) {
            // Title
            VStack(spacing: 6) {
                Text("Quiz Complete!")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.bodyText)

                if let quiz = viewModel.quiz {
                    Text(quiz.title)
                        .font(.system(size: 17))
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .padding(.top, 30)

            summaryCard

            // ⭐️ Multiplayer standings or the solo leaderboard
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if viewModel.isMultiplayer {
                        sectionTitle("Standings")
                        ForEach(Array(viewModel.finalStandings.enumerated()), id: \.element.id) { position, player in
                            ResultRow(
                                position: position + 1,
                                name: player.username,
                                detail: "\(player.correctAnswers)/\(viewModel.totalQuestions) correct",
                                score: player.score,
                                isMe: player.id == viewModel.myPlayerID
                            )
                        }
                    } else {
                        sectionTitle("Solo Leaderboard")
                        if viewModel.isLoadingLeaderboard {
                            ProgressView()
                                .tint(theme.text)
                                .frame(maxWidth: .infinity)
                        } else if viewModel.soloLeaderboard.isEmpty {
                            CategoryEmptyState(message: "The leaderboard couldn't be loaded.")
                        }
                        ForEach(Array(viewModel.soloLeaderboard.enumerated()), id: \.element.id) { position, entry in
                            ResultRow(
                                position: position + 1,
                                name: entry.username,
                                detail: "\(entry.correctAnswers)/\(entry.totalQuestions) correct",
                                score: entry.score,
                                isMe: entry.id == viewModel.myPlayerID
                            )
                        }
                    }
                }
                .padding(.horizontal, 25)
            }

            CustomButton(title: "Done", action: onDone, width: 200)
                .padding(.bottom, 25)
        }
    }
    /*
     HOW IT WORKS:
     - Multiplayer: `finalStandings` is the lobby's players sorted by score, frozen the
       moment the last question ended, with this player highlighted.
     - Solo: `soloLeaderboard` is loaded from quizzes/{quizID}/soloScores after this
       player's best score is saved, so their new result is already included.
     - Done closes the whole play flow and returns to the Home page.
     */


    // MARK: - Summary

    // Big score, correct answers, XP gained and (multiplayer) placement
    private var summaryCard: some View {
        VStack(spacing: 14) {
            if let placement = viewModel.placement {
                Text(placementText(placement))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(theme.text)
            }

            Text("\(viewModel.score)")
                .font(.system(size: 56, weight: .heavy))
                .foregroundStyle(theme.bodyText)
                .contentTransition(.numericText())
            Text("points")
                .font(.system(size: 16))
                .foregroundStyle(theme.secondaryText)
                .padding(.top, -12)

            HStack(spacing: 30) {
                statView(value: "\(viewModel.correctCount)/\(viewModel.totalQuestions)", label: "Correct")
                statView(value: "+\(viewModel.score)", label: "XP")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(theme.secondaryText.opacity(0.5), lineWidth: 1)
        }
        .padding(.horizontal, 25)
    }
    /*
     HOW IT WORKS:
     XP earned is the same number as the score: the view model adds the score to
     players/{uid}.xp with a server-side increment when the game finishes.
     */

    private func statView(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(theme.bodyText)
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(theme.secondaryText)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(theme.bodyText)
            .padding(.bottom, 4)
    }

    // "🥇 1st place", "4th place", ...
    private func placementText(_ placement: Int) -> String {
        let medals = [1: "🥇 ", 2: "🥈 ", 3: "🥉 "]
        let suffix: String
        switch placement % 100 {
        case 11, 12, 13: suffix = "th"
        default:
            switch placement % 10 {
            case 1: suffix = "st"
            case 2: suffix = "nd"
            case 3: suffix = "rd"
            default: suffix = "th"
            }
        }
        return "\(medals[placement] ?? "")\(placement)\(suffix) place"
    }
}


// MARK: - Result Row

// One player in the standings / leaderboard
struct ResultRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let position: Int
    let name: String
    let detail: String
    let score: Int
    let isMe: Bool

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        HStack(spacing: 15) {
            Text("\(position)")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(theme.text)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(isMe ? "\(name) (You)" : name)
                    .font(.system(size: 17, weight: isMe ? .bold : .medium))
                    .foregroundStyle(theme.bodyText)
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(theme.secondaryText)
            }

            Spacer()

            Text("\(score)")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(theme.bodyText)
                .monospacedDigit()
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12)
        .background(isMe ? theme.rowHighlight : theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}
