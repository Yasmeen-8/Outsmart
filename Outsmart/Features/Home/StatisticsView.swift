//
//  StatisticsView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//  Implemented by Nabaa Hamza on 15/12/2026.
//  Shows the player's overall stats, a chart of recent scores
//  and how many games they played in each mode.
//

import SwiftUI
import Charts

struct StatisticsView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var viewModel = HistoryViewModel()

    // Only used by the Xcode preview (skips Firestore)
    var previewRecords: [GameRecord]? = nil

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Statistics")
                        .font(.system(size: 32))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity)

                    if viewModel.isLoading {
                        ProgressView()
                            .tint(theme.text)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)

                    } else if !viewModel.errorMessage.isEmpty {
                        Text(viewModel.errorMessage)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)

                    } else if viewModel.gamesPlayed == 0 {
                        VStack(spacing: 10) {
                            Image(systemName: "chart.bar")
                                .font(.system(size: 50))
                                .foregroundStyle(theme.secondaryText)

                            Text("No stats yet")
                                .font(.system(size: 20))
                                .fontWeight(.semibold)
                                .foregroundStyle(theme.bodyText)

                            Text("Play a game to see your statistics.")
                                .font(.system(size: 16))
                                .foregroundStyle(theme.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)

                    } else {
                        statsContent
                    }
                }
                .frame(maxWidth: 450)
                .padding(.horizontal, 25)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
            }
        }
        .tint(theme.text)
        .hideCustomTabBar()
        .task {
            if let previewRecords {
                viewModel.records = previewRecords
            } else {
                await viewModel.loadHistory(userID: auth.player?.id)
            }
        }
    }

    // Stats content
    private var statsContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Summary tiles
            LazyVGrid(columns: columns, spacing: 14) {
                StatTile(title: "Games Played", value: "\(viewModel.gamesPlayed)", icon: "gamecontroller.fill", color: AppColors.lightBlue)

                StatTile(title: "Total Points", value: "\(viewModel.totalPoints)", icon: "star.fill", color: AppColors.lightRed)

                StatTile(title: "Accuracy", value: percent(viewModel.averageAccuracy), icon: "target", color: AppColors.pastelGreen)

                StatTile(title: "Best Score", value: "\(viewModel.bestScore)", icon: "trophy.fill", color: AppColors.pastelRed)

                StatTile(title: "Wins", value: "\(viewModel.wins)", icon: "crown.fill", color: AppColors.darkerBlue)

                StatTile(title: "Win Rate", value: percent(viewModel.winRate), icon: "percent", color: AppColors.pink)
            }

            // Recent scores chart
            sectionTitle("Recent Scores")

            Chart(Array(viewModel.recentGames.enumerated()), id: \.element.id) { item in
                BarMark(
                    x: .value("Game", "#\(item.offset + 1)"),
                    y: .value("Score", item.element.score)
                )
                .foregroundStyle(theme.primary)
                .cornerRadius(6)
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisGridLine()
                        .foregroundStyle(theme.secondaryText.opacity(0.2))

                    AxisTick()
                        .foregroundStyle(theme.secondaryText)

                    AxisValueLabel()
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine()
                        .foregroundStyle(theme.secondaryText.opacity(0.2))

                    AxisTick()
                        .foregroundStyle(theme.secondaryText)

                    AxisValueLabel()
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .frame(height: 200)
            .padding(16)
            .background(theme.surface)
            .cornerRadius(15)

            // Games per mode
            sectionTitle("Games by Mode")

            VStack(spacing: 14) {
                ForEach(GameMode.allCases) { mode in
                    let count = viewModel.gamesCount(for: mode)

                    VStack(spacing: 6) {
                        HStack {
                            Text("\(mode.icon)  \(mode.rawValue)")

                            Spacer()

                            Text("\(count)")
                                .fontWeight(.semibold)
                        }
                        .font(.system(size: 17))
                        .foregroundStyle(theme.bodyText)

                        ProgressView(value: Double(count), total: Double(max(viewModel.gamesPlayed, 1)))
                            .tint(theme.gameButtonBlue)
                    }
                }
            }
            .padding(16)
            .background(theme.surface)
            .cornerRadius(15)

            // Favorite category
            HStack {
                Text("Favorite Category")
                    .foregroundStyle(theme.bodyText)

                Spacer()

                Text(viewModel.favoriteCategory)
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)
            }
            .font(.system(size: 18))
            .padding(16)
            .background(theme.surface)
            .cornerRadius(15)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 25))
            .fontWeight(.bold)
            .foregroundStyle(theme.text)
    }

    private func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }
}

// Small card with an icon, a number and a label
struct StatTile: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    let value: String
    let icon: String
    let color: Color

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(.black)
                .frame(width: 40, height: 40)
                .background(color)
                .clipShape(Circle())

            Text(value)
                .font(.system(size: 26))
                .fontWeight(.bold)
                .foregroundStyle(theme.bodyText)

            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(theme.surface)
        .cornerRadius(15)
    }
}

#Preview {
    NavigationStack {
        StatisticsView(previewRecords: GameRecord.samples)
    }
    .environment(AuthViewModel())
    .environment(ThemeViewModel())
    .environment(TabBarViewModel())
}
