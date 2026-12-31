//
//  FriendProfileView.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//

import SwiftUI
import FirebaseCore

struct FriendProfileView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let player: PublicProfile
    let friendshipViewModel: FriendshipViewModel

    // Passes the selected player to the parent view.
    var onUnfriend: (PublicProfile) -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Determines whether the full profile can be displayed.
    private var canViewProfile: Bool {
        return !player.isPrivate ||
            friendshipViewModel.isFriend(playerID: player.id)
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 13) {

                    if canViewProfile {
                        Text(player.firstName)
                            .font(.system(size: 32))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.bodyText)
                    }

                    Image(player.profileImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 160, height: 160)
                        .clipShape(Circle())

                    Text("@\(player.username)")
                        .font(.system(size: 22))
                        .fontWeight(.semibold)
                        .foregroundStyle(theme.bodyText)


                    Text("Level \(player.level)")
                        .font(.system(size: 16))
                        .fontWeight(.semibold)
                        .foregroundStyle(theme.buttonText)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 6)
                        .background(theme.primary)
                        .clipShape(Capsule())


                    if canViewProfile {
                        Text(player.bio)
                            .font(.system(size: 20))
                            .foregroundStyle(theme.bodyText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }

                    VStack(spacing: 10) {
                        if friendshipViewModel.isFriend(playerID: player.id) {
                            NavigationLink {
                                ChatView(friend: player, friendshipViewModel: friendshipViewModel)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "bubble.left.fill")

                                    Text("Message")
                                }
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(theme.buttonText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(theme.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }

                        FriendshipActions(player: player, friendshipViewModel: friendshipViewModel, style: .fullWidth, onUnfriend: onUnfriend)
                    }
                    .padding(.vertical, 10)

                    if canViewProfile {

                        // Unlocked badges
                        let badges = Achievement.all.filter {
                            player.achievements?.contains($0.id) ?? false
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


                        Button {
                            // TODO: Display the player's published quizzes.
                        } label: {
                            CustomRow(title: "Quizzes", icon: "list.bullet.clipboard")
                        }
                    } else {

                        VStack(spacing: 15) {
                            Divider()

                            Image(systemName: "lock.fill")
                                .font(.system(size: 45))
                                .foregroundStyle(theme.text)

                            Text("This account is private")
                                .font(.system(size: 22))
                                .fontWeight(.bold)
                                .foregroundStyle(theme.text)

                            Text("Add this player as a friend to view their full profile.")
                                .font(.system(size: 16))
                                .foregroundStyle(theme.secondaryText)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 20)
                    }
                }
                .frame(maxWidth: 450)
                .padding(.horizontal, 25)
                .padding(.vertical, 15)
                .frame(maxWidth: .infinity)
            }
        }
        .tint(theme.text)
        .navigationBarTitleDisplayMode(.inline)
        .hideCustomTabBar()
    }
}
