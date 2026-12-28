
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

    @State private var friendshipViewModel = FriendshipViewModel()
    @State private var searchText = ""
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var friendToRemove: PublicProfile? = nil
    @State private var isRemovingFriend = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Determines whether the player is searching.
    private var isSearching: Bool {
        return !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var displayedPlayers: [PublicProfile] {
        if isSearching {
            return friendshipViewModel.searchResults
        } else {
            return friendshipViewModel.friends
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background
                    .ignoresSafeArea()

                if friendshipViewModel.hasLoadedFriendshipData {
                    VStack(spacing: 20) {
                        ZStack {
                            Text("Friends")
                                .font(.system(size: 30))
                                .fontWeight(.bold)
                                .foregroundStyle(theme.text)

                            HStack {
                                Spacer()

                                NavigationLink {
                                    FriendRequestsView(friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                                } label: {
                                    ZStack(alignment: .topTrailing) {
                                        Image(systemName: "person.badge.plus")
                                            .font(.system(size: 30))
                                            .foregroundStyle(theme.text)

                                        // Display the number of incoming requests.
                                        if !friendshipViewModel.incomingRequests.isEmpty {
                                            Text("\(friendshipViewModel.incomingRequests.count)")
                                                .font(.system(size: 11))
                                                .fontWeight(.bold)
                                                .foregroundStyle(theme.buttonText)
                                                .padding(5)
                                                .background(theme.primary)
                                                .clipShape(Capsule())
                                                .offset(x: 8, y: -8)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        // MARK: - Search Field
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(theme.text)

                            TextField("Search by username...", text: $searchText, prompt: Text("Search by username...").foregroundStyle(theme.secondaryText))
                                .foregroundStyle(theme.bodyText)
                                .tint(theme.text)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .onChange(of: searchText) { oldValue, newValue in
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

                        // MARK: - Section Title
                        HStack {
                            Text(isSearching ? "Search Results" : "My Friends")
                                .font(.system(size: 22))
                                .fontWeight(.bold)
                                .foregroundStyle(theme.text)

                            Spacer()
                        }

                        // MARK: - Players List
                        ScrollView {
                            VStack(spacing: 15) {
                                // Search loading.
                                if isSearching && friendshipViewModel.isSearchingPlayers {
                                    ProgressView()
                                        .tint(theme.text)
                                        .padding(.top, 30)

                                    Text("Searching...")
                                        .foregroundStyle(theme.secondaryText)

                                // Search error.
                                } else if isSearching && !friendshipViewModel.searchErrorMessage.isEmpty {
                                    Text(friendshipViewModel.searchErrorMessage)
                                        .foregroundStyle(theme.text)
                                        .padding(.top, 30)

                                // Empty results or friends list.
                                } else if displayedPlayers.isEmpty {
                                    if isSearching {
                                        Text("No players found.")
                                            .foregroundStyle(theme.secondaryText)
                                            .padding(.top, 30)
                                    } else if !friendshipViewModel.isLoading {
                                        Text("You don't have any friends yet.")
                                            .foregroundStyle(theme.secondaryText)
                                            .padding(.top, 30)
                                    }

                                // Display players and friendship actions.
                                } else {
                                    ForEach(displayedPlayers) { player in
                                        HStack {
                                            // Open the selected player's profile.
                                            NavigationLink {
                                                FriendProfileView(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                                            } label: {
                                                PlayerRow(player: player)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .contentShape(Rectangle())
                                            }
                                            .buttonStyle(.plain)

                                            // Display friendship actions separately.
                                            FriendshipActions(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                                        }

                                        // Display a divider between players.
                                        if player.id != displayedPlayers.last?.id {
                                            Divider()
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 25)

                // MARK: - Error State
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

                // MARK: - Initial Loading State
                } else {
                    CustomLoadingView()
                }
            }
        }
        .tint(theme.text)

        // Prevent interaction while a popup or loading screen is displayed.
        .allowsHitTesting(friendToRemove == nil && !isRemovingFriend)

        // MARK: - Unfriend Confirmation Popup
        .overlay {
            if let player = friendToRemove {
                CustomPopup(
                    title: "Remove Friend?",
                    message: "Are you sure you want to remove @\(player.username) from your friends list?",
                    icon: "person.fill.xmark",
                    primaryButtonText: "Remove",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        // Close the confirmation popup.
                        friendToRemove = nil

                        // Display the loading screen.
                        isRemovingFriend = true

                        Task {
                            // Hide the loading screen when the operation finishes.
                            defer {
                                isRemovingFriend = false
                            }

                            // Remove the selected friend.
                            await friendshipViewModel.removeFriend(auth: auth, friendID: player.id)
                        }
                    },
                    secondaryAction: {
                        // Close without removing the friend.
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

        // MARK: - Initialization
        .task(id: auth.player?.id) {
            friendToRemove = nil
            await friendshipViewModel.initializeFriendshipData(auth: auth)
        }

        // MARK: - Cleanup
        .onDisappear {
            friendshipViewModel.stopListening()
            searchTask?.cancel()
            searchTask = nil
            searchText = ""
            friendshipViewModel.isSearchingPlayers = false
            friendshipViewModel.searchResults = []
            friendshipViewModel.searchErrorMessage = ""
            friendToRemove = nil
        }
    }
}

// MARK: - Preview
#Preview {
    FriendsView()
        .environment(AuthViewModel())
        .environment(ThemeViewModel())
        .environment(TabBarViewModel())
}
