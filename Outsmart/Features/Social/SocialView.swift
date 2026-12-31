//
//  SocialView.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

enum SocialDestination: Hashable {
    case chat(String)
}

struct SocialView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(ConversationsViewModel.self) private var conversationsViewModel

    @State private var friendshipViewModel = FriendshipViewModel()
    @State private var friendToRemove: PublicProfile? = nil
    @Binding var selectedNotification: InAppNotification?
    @State private var navigationPath = NavigationPath()
    @State private var notificationFriend: PublicProfile?
    @State private var showNavigationError = false

    private let friendshipService = FriendshipService()

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private let columns = [
        GridItem(.flexible(), spacing: 15),
        GridItem(.flexible(), spacing: 15)
    ]
    
    private func openSelectedNotification(_ banner: InAppNotification) async {
        guard case .chat(let conversation, let sender) = banner,
              let userID = auth.userID else { return }
        defer {
            if !Task.isCancelled && selectedNotification?.id == banner.id {
                selectedNotification = nil
            }
        }
        do {
            let friend: PublicProfile
            if let sender {
                friend = sender
            } else {
                friend = try await friendshipService.getPublicProfile(userID: conversation.lastSenderID)
            }
            guard !Task.isCancelled, auth.userID == userID, selectedNotification?.id == banner.id else { return }
            notificationFriend = friend
            var path = NavigationPath()
            path.append(SocialDestination.chat(friend.id))
            navigationPath = path
        } catch {
            guard !Task.isCancelled, auth.userID == userID else { return }
            showNavigationError = true
        }
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                theme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {

                        Text("Social")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(theme.text)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)


                        LazyVGrid(columns: columns, spacing: 15) {
                            NavigationLink {
                                AllChatsView()
                            } label: {
                                DashboardButton(title: "Chats", subtitle: "Your conversations", icon: "bubble.left.and.bubble.right.fill", backgroundColor: theme.gameButtonBlue, badgeCount: conversationsViewModel.unreadCount(userID: auth.userID ?? "", friendIDs: friendshipViewModel.friends.map { $0.id }))
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                FriendsView()
                            } label: {
                                DashboardButton(title: "Friends", subtitle: "Your connections", icon: "person.2.fill", backgroundColor: theme.gameButtonRed)
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                DiscoverView()
                            } label: {
                                DashboardButton(title: "Discover", subtitle: "Find new players", icon: "magnifyingglass", backgroundColor: theme.gameButtonRed)
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                FriendRequestsView(friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                            } label: {
                                DashboardButton(title: "Requests", subtitle: "Friend requests", icon: "person.badge.plus", backgroundColor: theme.gameButtonBlue, badgeCount: friendshipViewModel.incomingRequests.count)
                            }
                            .buttonStyle(.plain)
                            
                        }
                        LeaderboardView()
                            .padding(.top, 10)
                    }
                    .padding(.horizontal, 25)
                    .padding(.top, 30)
                    .padding(.bottom, 80)
                }
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: SocialDestination.self) { destination in
                    switch destination {
                    case .chat(let senderID):
                        if let friend = notificationFriend, friend.id == senderID {
                            ChatView(friend: friend, friendshipViewModel: friendshipViewModel)
                        }
                    }
                }
            }
        }
        .tint(theme.text)
        .environment(friendshipViewModel)

        .task(id: selectedNotification?.id) {
            guard let banner = selectedNotification else { return }
            await openSelectedNotification(banner)
        }
        .alert("Unable to open notification", isPresented: $showNavigationError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try again.")
        }

        .task(id: auth.player?.id) {
            guard auth.player != nil else {
                friendshipViewModel.stopListening()
                return
            }

            await friendshipViewModel.initializeFriendshipData(auth: auth)
        }


        .onDisappear {
            friendshipViewModel.stopListening()
            friendToRemove = nil
        }
    }
}

#Preview {
    SocialView(selectedNotification: .constant(nil))
        .environment(AuthViewModel())
        .environment(ThemeViewModel())
        .environment(ConversationsViewModel())
        .environment(TabBarViewModel())
}
