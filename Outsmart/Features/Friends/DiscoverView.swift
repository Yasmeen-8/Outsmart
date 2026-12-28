//
//  DiscoverView.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

struct DiscoverView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(FriendshipViewModel.self) private var friendshipViewModel

    @State private var searchText = ""
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var friendToRemove: PublicProfile? = nil
    @State private var isRemovingFriend = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var isSearching: Bool {
        return !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            if friendshipViewModel.hasLoadedFriendshipData {
                VStack(spacing: 20) {

                    Text("Discover")
                        .font(.system(size: 30))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)
                        .padding(.top, -10)


                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(theme.text)

                        TextField("Search by username...", text: $searchText, prompt: Text("Search by username...").foregroundStyle(theme.secondaryText))
                            .foregroundStyle(theme.bodyText)
                            .tint(theme.text)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .onChange(of: searchText) { _, newValue in
                                searchTask?.cancel()

                                friendshipViewModel.searchResults = []
                                friendshipViewModel.searchErrorMessage = ""

                                if newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    friendshipViewModel.isSearchingPlayers = false
                                    return
                                }

                                friendshipViewModel.isSearchingPlayers = true

                                searchTask = Task {
                                    do {
                                        try await Task.sleep(for: .milliseconds(500))

                                        if let player = auth.player {
                                            await friendshipViewModel.searchPlayers(username: newValue, currentUserID: player.id)
                                        } else {
                                            friendshipViewModel.isSearchingPlayers = false
                                        }
                                    } catch {
                                        // Search delay was cancelled.
                                    }
                                }
                            }
                    }
                    .padding(12)
                    .background(theme == .light ? Color.white : theme.surface)
                    .cornerRadius(10)


                    if isSearching {
                        HStack {
                            Text("Search Results")
                                .font(.system(size: 22))
                                .fontWeight(.bold)
                                .foregroundStyle(theme.text)

                            Spacer()
                        }
                    }


                    ScrollView {
                        LazyVStack(spacing: 15) {
                            if !isSearching {
                                VStack(spacing: 12) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 45))
                                        .foregroundStyle(theme.text)

                                    Text("Find new players")
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundStyle(theme.text)

                                    Text("Search for new players to outsmart!")
                                        .foregroundStyle(theme.secondaryText)
                                        .multilineTextAlignment(.center)
                                }
                                .padding(.top, 40)

                            } else if friendshipViewModel.isSearchingPlayers {
                                ProgressView()
                                    .tint(theme.text)
                                    .padding(.top, 30)

                                Text("Searching...")
                                    .foregroundStyle(theme.secondaryText)

                            } else if !friendshipViewModel.searchErrorMessage.isEmpty {
                                Text(friendshipViewModel.searchErrorMessage)
                                    .foregroundStyle(theme.text)
                                    .padding(.top, 30)

                            } else if friendshipViewModel.searchResults.isEmpty {
                                Text("No players found.")
                                    .foregroundStyle(theme.secondaryText)
                                    .padding(.top, 30)

                            } else {
                                ForEach(friendshipViewModel.searchResults) { player in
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

                                    if player.id != friendshipViewModel.searchResults.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 25)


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


            } else {
                CustomLoadingView()
            }
        }
        .tint(theme.text)
        .allowsHitTesting(friendToRemove == nil && !isRemovingFriend)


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


        .overlay {
            if isRemovingFriend {
                CustomLoadingView(isFullScreen: true)
            }
        }


        .overlay(alignment: .top) {
            if friendshipViewModel.showToast && !isRemovingFriend {
                CustomToast(message: friendshipViewModel.toastMessage, icon: friendshipViewModel.isToastSuccess ? "checkmark.circle.fill" : "xmark.circle.fill", textColor: friendshipViewModel.isToastSuccess ? .black : theme.buttonText, backgroundColor: friendshipViewModel.isToastSuccess ? AppColors.lightBlue : theme.primary)
                    .padding(.horizontal, 25)
                    .padding(.top, 10)
                    .allowsHitTesting(false)
            }
        }


        .onDisappear {
            searchTask?.cancel()
            searchTask = nil
            searchText = ""
            friendshipViewModel.isSearchingPlayers = false
            friendshipViewModel.searchResults = []
            friendshipViewModel.searchErrorMessage = ""
        }
        .hideCustomTabBar()
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
    }
    .environment(AuthViewModel())
    .environment(ThemeViewModel())
    .environment(FriendshipViewModel())
    .environment(TabBarViewModel())
}
