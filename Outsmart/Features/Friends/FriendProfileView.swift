//
//  FriendProfileView.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//

import SwiftUI
import FirebaseCore

struct FriendProfileView: View {

    let player: PublicProfile
    let friendshipViewModel: FriendshipViewModel

    // Passes the selected player to the parent view.
    var onUnfriend: (PublicProfile) -> Void


    // Determines whether the full profile can be displayed.
    private var canViewProfile: Bool {

        return !player.isPrivate ||
            friendshipViewModel.isFriend(playerID: player.id)
    }


    var body: some View {

        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()

            ScrollView {

                VStack(spacing: 13) {

                    // MARK: - Player Name

                    if canViewProfile {

                        Text(player.firstName)
                            .font(.system(size: 32))
                            .fontWeight(.bold)
                            .foregroundStyle(.black)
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
                        .foregroundStyle(.black)


                    // MARK: - Level

                    Text("Level \(player.level)")
                        .font(.system(size: 16))
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 6)
                        .background(AppColors.darkRed)
                        .clipShape(Capsule())


                    // MARK: - Bio

                    if canViewProfile {

                        Text(player.bio)
                            .font(.system(size: 20))
                            .foregroundStyle(.black)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }


                    // MARK: - Friendship Actions

                    FriendshipActions(
                        player: player,
                        friendshipViewModel: friendshipViewModel,
                        style: .fullWidth,
                        onUnfriend: onUnfriend
                    )
                    .padding(.vertical, 10)


                    if canViewProfile {

                        // MARK: - Badges

                        VStack(alignment: .leading, spacing: 12) {

                            Text("Badges")
                                .font(.system(size: 25))
                                .fontWeight(.bold)
                                .foregroundStyle(AppColors.darkRed)

                            HStack(spacing: 30) {

                                Image(systemName: "medal.fill")

                                Image(systemName: "medal.fill")

                                Image(systemName: "medal.fill")
                            }
                            .font(.system(size: 40))
                            .foregroundStyle(.gray)
                            .frame(maxWidth: .infinity)
                            .padding(18)
                            .background(.white.opacity(0.5))
                            .cornerRadius(15)
                        }


                        // MARK: - Published Quizzes

                        Button {

                            // TODO: Display the player's published quizzes.

                        } label: {

                            CustomRow(
                                title: "Quizzes",
                                icon: "list.bullet.clipboard"
                            )
                        }


                    } else {

                        // MARK: - Private Account

                        VStack(spacing: 15) {

                            Divider()

                            Image(systemName: "lock.fill")
                                .font(.system(size: 45))
                                .foregroundStyle(AppColors.darkRed)

                            Text("This account is private")
                                .font(.system(size: 22))
                                .fontWeight(.bold)
                                .foregroundStyle(AppColors.darkRed)

                            Text("Add this player as a friend to view their full profile.")
                                .font(.system(size: 16))
                                .foregroundStyle(.gray)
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
        .navigationBarTitleDisplayMode(.inline)
    }
}


// MARK: - Public Account Preview

#Preview("Public Account") {

    if FirebaseApp.app() == nil {

        FirebaseApp.configure()
    }

    let viewModel = FriendshipViewModel()

    var previewPlayer = Player(
        id: "preview1",
        username: "sara123",
        firstName: "Sara",
        lastName: "Ahmed",
        email: "sara@example.com",
        profileImage: "avatar_01",
        bio: "I love quizzes and learning new things!"
    )

    previewPlayer.isPrivate = false

    let player = PublicProfile(player: previewPlayer)

    viewModel.hasLoadedFriendshipData = true

    return NavigationStack {

        FriendProfileView(
            player: player,
            friendshipViewModel: viewModel,
            onUnfriend: { selectedPlayer in

                print("Remove \(selectedPlayer.username)")
            }
        )
    }
    .environment(AuthViewModel())
    .allowsHitTesting(false)
}


// MARK: - Private Account Preview

#Preview("Private Account") {

    if FirebaseApp.app() == nil {

        FirebaseApp.configure()
    }

    let viewModel = FriendshipViewModel()

    var previewPlayer = Player(
        id: "preview2",
        username: "noor123",
        firstName: "Noor",
        lastName: "Hassan",
        email: "noor@example.com",
        profileImage: "avatar_02",
        bio: "Welcome to my profile!"
    )

    previewPlayer.isPrivate = true

    let player = PublicProfile(player: previewPlayer)

    viewModel.hasLoadedFriendshipData = true

    return NavigationStack {

        FriendProfileView(
            player: player,
            friendshipViewModel: viewModel,
            onUnfriend: { selectedPlayer in

                print("Remove \(selectedPlayer.username)")
            }
        )
    }
    .environment(AuthViewModel())
    .allowsHitTesting(false)
}
