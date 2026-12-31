//
//  AchievementsView.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import SwiftUI

struct AchievementsView: View {

    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @State private var viewModel = AchievementViewModel()

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {

        NavigationStack {
            ZStack {

                theme.background.ignoresSafeArea()

                VStack(spacing: 20) {

                    // Header
                    Text("Achievements")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)

                    if viewModel.isLoading {

                        CustomLoadingView(isFullScreen: true)

                    } else if !viewModel.errorMessage.isEmpty {

                        VStack(spacing: 15) {

                            Text(viewModel.errorMessage)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)

                            CustomButton(title: "Retry") {
                                Task {
                                    await viewModel.loadAchievements(auth: auth)
                                }
                            }
                        }
                        .frame(maxHeight: .infinity)

                    } else {

                        ScrollView {

                            VStack(spacing: 20) {

                                // Overall achievement progress
                                VStack(spacing: 10) {

                                    Text("\(viewModel.unlockedCount) of \(Achievement.all.count) Unlocked")
                                        .font(.system(size: 18))
                                        .fontWeight(.semibold)
                                        .foregroundStyle(theme.text)

                                    ProgressView(value: Double(viewModel.unlockedCount), total: Double(Achievement.all.count))
                                        .tint(theme.primary)
                                }

                                // Achievement list
                                LazyVStack(spacing: 12) {

                                    ForEach(Achievement.all) { achievement in

                                        AchievementRow(achievement: achievement, isUnlocked: viewModel.isUnlocked(achievement), progress: viewModel.progress(for: achievement))
                                    }
                                }
                            }
                            .padding(.bottom, 80)
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                .adaptiveContent()
                .padding(.top, 30)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .tint(theme.text)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
            .task(id: auth.player?.id) {
                await viewModel.loadAchievements(auth: auth)
            }
        }
    }
}
