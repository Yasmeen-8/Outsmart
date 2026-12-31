import SwiftUI

struct ProfileView: View {
    
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var showSuccessToast = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background
                    .ignoresSafeArea()

                ScrollView {

                    VStack(spacing: 13) {
                    // Settings Icon
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 34))
                            .foregroundStyle(theme.text)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)

                    if let player = auth.player {
                        // Name
                        Text(player.firstName)
                            .font(.system(size: 32))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.bodyText)

                        // Profile Picture & Edit
                        ZStack(alignment: .bottomTrailing) {
                            Image(player.profileImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 160, height: 160)
                                .clipShape(Circle())

                            NavigationLink {
                                EditProfileView(showSuccessToast: $showSuccessToast)
                            } label: {
                                Image(systemName: "square.and.pencil")
                                    .font(.system(size: 28))
                                    .foregroundStyle(theme.text)
                                    .padding(6)
                                    .background(theme.background)
                                    .clipShape(Circle())
                            }
                            .offset(x: 5, y: -15)
                        }

                        // Username
                        Text("@\(player.username)")
                            .font(.system(size: 22))
                            .fontWeight(.semibold)
                            .foregroundStyle(theme.bodyText)

                        // Bio
                        Text(player.bio)
                            .font(.system(size: 20))
                            .foregroundStyle(theme.bodyText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)

                        // Level and XP
                        VStack(spacing: 10) {
                            HStack {
                                Text("Level \(player.level)")

                                Spacer()

                                Text("\(player.xp)/\(PlayerProgress.xpPerLevel) XP")
                            }
                            .font(.system(size: 17))
                            .fontWeight(.semibold)
                            .foregroundStyle(theme.bodyText)

                            ProgressView(value: Double(min(max(player.xp, 0), PlayerProgress.xpPerLevel)), total: Double(PlayerProgress.xpPerLevel))
                                .tint(AppColors.lightBlue)
                                .scaleEffect(x: 1, y: 2)

                            // Total points (lifetime score, same as Statistics and the leaderboard)
                            HStack(spacing: 6) {
                                Image(systemName: "star.fill")
                                    .foregroundStyle(AppColors.lightRed)

                                Text("Total Points")

                                Spacer()

                                Text("\(player.points) pts")
                                    .fontWeight(.bold)
                            }
                            .font(.system(size: 17))
                            .foregroundStyle(theme.bodyText)
                            .padding(.top, 4)
                        }

                        // Unlocked badges
                        let badges = Achievement.all.filter {
                            player.achievements.contains($0.id)
                        }

                        if !badges.isEmpty {

                            VStack(alignment: .leading, spacing: 12) {

                                Text("Badges")
                                    .font(.system(size: 25))
                                    .fontWeight(.bold)
                                    .foregroundStyle(theme.text)

                                ScrollView(.horizontal, showsIndicators: false) {

                                    HStack(spacing: 12) {

                                        ForEach(badges) { achievement in
                                            AchievementBadge(achievement: achievement)
                                        }
                                    }
                                    .padding(.vertical, 5)
                                }
                            }
                        }

                        VStack(spacing: 5) {
                            NavigationLink {
                                MyQuizzesView()
                            } label: {
                                CustomRow(title: "My Quizzes", icon: "list.bullet.clipboard")
                            }

                            Divider()

                            NavigationLink {
                                HistoryView()
                            } label: {
                                CustomRow(title: "History", icon: "clock.arrow.circlepath")
                            }

                            Divider()

                            NavigationLink {
                                StatisticsView()
                            } label: {
                                CustomRow(title: "Statistics", icon: "chart.bar")
                            }
                        }
                    }
                }
                .adaptiveContent()
                .padding(.top, -10)
                .padding(.bottom, 80)
            }
            .scrollIndicators(.hidden)
        }
        .overlay(alignment: .top) {
                if showSuccessToast {
                    CustomToast(message: "Profile updated successfully!")
                        .padding(.top, 10)
                        .task {
                            do {
                                try await Task.sleep(for: .seconds(3))
                                showSuccessToast = false
                            } catch {
                                // Timer cancelled
                            }
                        }
                }
            }
        }
        .tint(theme.text)
    }
}

#Preview {
    let auth = AuthViewModel()

    auth.player = Player(id: "test123", username: "Zahraa123", firstName: "Zahraa", lastName: "Ahmed", email: "test@example.com", profileImage: "avatar_01", bio: "I love quizzes!", level: 3, points: 280, xp: 80)

    return ProfileView()
        .environment(auth)
        .environment(ThemeViewModel())
        .environment(TabBarViewModel())
}
