//
//  LeaderboardView.swift
//  Outsmart
//
//  Created by Zahraa on 30/12/2026.
//

import SwiftUI

struct LeaderboardView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @State private var viewModel = LeaderboardViewModel()

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 15) {
            Text("Leaderboard")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(theme.text)

            if viewModel.isLoading {
                CustomLoadingView(isFullScreen: false)
                    .frame(height: 120)
            } else if !viewModel.errorMessage.isEmpty {
                VStack(spacing: 15) {
                    Text("Unable to load leaderboard.")
                        .foregroundStyle(theme.text)
                    CustomButton(title: "Retry") {
                        guard let userID = auth.userID else { return }
                        Task {
                            await viewModel.loadLeaderboard(userID: userID, currentPlayer: auth.player)
                        }
                    }
                }
            } else {
                LeaderboardContent(entries: Array(viewModel.entries.prefix(5)), currentUserID: auth.userID ?? "")
            }
        }
        .adaptiveContent(maxWidth: AdaptiveLayout.wideContentMaxWidth)
        // Reload when the user changes, when their points change (e.g. after finishing a quiz),
        // or when their friends list changes.
        .task(id: LeaderboardReloadKey(userID: auth.userID, points: auth.player?.points, friends: auth.player?.friends)) {
            guard let userID = auth.userID else { return }
            await viewModel.loadLeaderboard(userID: userID, currentPlayer: auth.player)
        }
    }
}

private struct LeaderboardReloadKey: Equatable {
    let userID: String?
    let points: Int?
    let friends: [String]?
}

struct LeaderboardContent: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    let entries: [Leaderboard]
    let currentUserID: String

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private let podiumOrder = [1, 0, 2]

    var body: some View {
        VStack(spacing: 25) {
            if entries.isEmpty {
                Text("No rankings yet")
                    .foregroundStyle(theme.secondaryText)
            } else {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(podiumOrder, id: \.self) { index in
                        if entries.indices.contains(index) {
                            podiumPlayer(player: entries[index], rank: index + 1)
                        } else {
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: 1)
                        }
                    }
                }

                VStack(spacing: 12) {
                    ForEach(Array(entries.enumerated().dropFirst(3)), id: \.element.id) { item in
                        leaderboardRow(player: item.element, rank: item.offset + 1)
                    }
                }
            }
        }
        .padding(.vertical, 15)
    }

    private func podiumPlayer(player: Leaderboard, rank: Int) -> some View {
        VStack(spacing: 7) {
            if rank == 1 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 25))
                    .foregroundStyle(theme.text)
            }

            Image(player.profileImage)
                .resizable()
                .scaledToFill()
                .frame(width: 55, height: 55)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(player.id == currentUserID ? theme.primary : Color.clear, lineWidth: 3)
                }

            Text(player.id == currentUserID ? "You" : player.username)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.text)
                .lineLimit(1)

            Text("\(player.points) pts")
                .font(.system(size: 13))
                .foregroundStyle(theme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            RoundedRectangle(cornerRadius: 12)
                .fill(rank == 1 ? theme.primary : rank == 2 ? theme.gameButtonBlue : theme.gameButtonRed)
                .frame(height: rank == 1 ? 110 : rank == 2 ? 80 : 55)
                .overlay {
                    Text("\(rank)")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(rank == 1 ? theme.buttonText : theme.gameButtonText)
                }
        }
        .frame(maxWidth: .infinity)
    }

    private func leaderboardRow(player: Leaderboard, rank: Int) -> some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(theme.text)
                .frame(width: 30)

            Image(player.profileImage)
                .resizable()
                .scaledToFill()
                .frame(width: 45, height: 45)
                .clipShape(Circle())

            Text(player.id == currentUserID ? "\(player.username) (You)" : player.username)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.text)
                .lineLimit(1)

            Spacer()

            Text("\(player.points) pts")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(theme.text)
                .fixedSize()
        }
        .padding(12)
        .background(player.id == currentUserID ? theme.rowHighlight : theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}


#Preview {
    let themeViewModel = ThemeViewModel()
    ScrollView {
        LeaderboardContent(entries: [
            Leaderboard(id: "1", username: "Yasmeen", profileImage: "avatar_01", points: 3200),
            Leaderboard(id: "2", username: "Nabaa", profileImage: "avatar_02", points: 2450),
            Leaderboard(id: "3", username: "Zaherah", profileImage: "avatar_03", points: 2100),
            Leaderboard(id: "4", username: "Fatima", profileImage: "avatar_01", points: 1950),
            Leaderboard(id: "5", username: "Zahraa", profileImage: "avatar_02", points: 1800),
            Leaderboard(id: "6", username: "Maryam", profileImage: "avatar_03", points: 1420)
        ], currentUserID: "5")
        .padding(25)
    }
    .background(themeViewModel.selectedTheme.background.ignoresSafeArea())
    .environment(themeViewModel)
}
