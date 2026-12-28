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
                    // MARK: - Player Name
                    if canViewProfile {
                        Text(player.firstName)
                            .font(.system(size: 32))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.bodyText)
                    }

                    // MARK: - Profile Image
                    Image(player.profileImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 160, height: 160)
                        .clipShape(Circle())

                    // MARK: - Username
                    Text("@\(player.username)")
                        .font(.system(size: 22))
                        .fontWeight(.semibold)
                        .foregroundStyle(theme.bodyText)

                    // MARK: - Level
                    Text("Level \(player.level)")
                        .font(.system(size: 16))
                        .fontWeight(.semibold)
                        .foregroundStyle(theme.buttonText)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 6)
                        .background(theme.primary)
                        .clipShape(Capsule())

                    // MARK: - Bio
                    if canViewProfile {
                        Text(player.bio)
                            .font(.system(size: 20))
                            .foregroundStyle(theme.bodyText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }

                    // MARK: - Friendship Actions
                    FriendshipActions(player: player, friendshipViewModel: friendshipViewModel, style: .fullWidth, onUnfriend: onUnfriend)
                        .padding(.vertical, 10)

                    if canViewProfile {
                        // MARK: - Badges
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Badges")
                                .font(.system(size: 25))
                                .fontWeight(.bold)
                                .foregroundStyle(theme.text)

                            HStack(spacing: 30) {
                                Image(systemName: "medal.fill")
                                Image(systemName: "medal.fill")
                                Image(systemName: "medal.fill")
                            }
                            .font(.system(size: 40))
                            .foregroundStyle(theme.secondaryText)
                            .frame(maxWidth: .infinity)
                            .padding(18)
                            .background(theme == .light ? Color.white.opacity(0.5) : theme.surface)
                            .cornerRadius(15)
                        }

                        // MARK: - Published Quizzes
                        Button {
                            // TODO: Display the player's published quizzes.
                        } label: {
                            CustomRow(title: "Quizzes", icon: "list.bullet.clipboard")
                        }
                    } else {
                        // MARK: - Private Account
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
