
//
//  FriendsView.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//

import SwiftUI

struct FriendsView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(FriendshipViewModel.self) private var friendshipViewModel

    @State private var friendToRemove: PublicProfile? = nil
    @State private var isRemovingFriend = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            if friendshipViewModel.hasLoadedFriendshipData {
                VStack(spacing: 20) {

                    Text("My Friends")
                        .font(.system(size: 30))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)
                        .padding(.top, -10)

                    // Friends List
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            if friendshipViewModel.friends.isEmpty {
                                Text("You don't have any friends yet.")
                                    .foregroundStyle(theme.secondaryText)
                                    .padding(.top, 30)
                            } else {
                                ForEach(friendshipViewModel.friends) { player in
                                    HStack {
                                        NavigationLink {
                                            FriendProfileView(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                                        } label: {
                                            PlayerRow(player: player)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)

                                        FriendshipActions(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                                    }

                                    if player.id != friendshipViewModel.friends.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 25)

            // Error State
            } else if !friendshipViewModel.errorMessage.isEmpty && !friendshipViewModel.isLoading {
                VStack(spacing: 20) {
                    Image(systemName: "exclamationmark.circle")
                        .font(.system(size: 45))
                        .foregroundStyle(theme.text)

                    Text("Unable to load friendship data.")
                        .font(.system(size: 20))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)

                    Text(friendshipViewModel.errorMessage)
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)

                    CustomButton(title: "Retry") {
                        Task {
                            await friendshipViewModel.initializeFriendshipData(auth: auth)
                        }
                    }
                }
                .padding(25)

            // Initial Loading State
            } else {
                CustomLoadingView()
            }
        }
        .tint(theme.text)
        .allowsHitTesting(friendToRemove == nil && !isRemovingFriend)

        // Unfriend Confirmation Popup
        .overlay {
            if let player = friendToRemove {
                CustomPopup(
                    title: "Remove Friend?",
                    message: "Are you sure you want to remove @\(player.username) from your friends list?",
                    icon: "person.fill.xmark",
                    primaryButtonText: "Remove",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        friendToRemove = nil
                        isRemovingFriend = true

                        Task {
                            defer {
                                isRemovingFriend = false
                            }

                            await friendshipViewModel.removeFriend(auth: auth, friendID: player.id)
                        }
                    },
                    secondaryAction: {
                        friendToRemove = nil
                    }
                )
            }
        }

        // Loading Overlay
        .overlay {
            if isRemovingFriend {
                CustomLoadingView(isFullScreen: true)
            }
        }

        // Toast
        .overlay(alignment: .top) {
            if friendshipViewModel.showToast && !isRemovingFriend {
                CustomToast(message: friendshipViewModel.toastMessage, icon: friendshipViewModel.isToastSuccess ? "checkmark.circle.fill" : "xmark.circle.fill", textColor: friendshipViewModel.isToastSuccess ? .black : theme.buttonText, backgroundColor: friendshipViewModel.isToastSuccess ? AppColors.lightBlue : theme.primary)
                    .padding(.horizontal, 25)
                    .padding(.top, 10)
                    .allowsHitTesting(false)
            }
        }
        .hideCustomTabBar()
    }
}

#Preview {
    NavigationStack {
        FriendsView()
    }
    .environment(AuthViewModel())
    .environment(ThemeViewModel())
    .environment(FriendshipViewModel())
    .environment(TabBarViewModel())
}
