//
//  AllChatsView.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

struct AllChatsView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(FriendshipViewModel.self) private var friendshipViewModel
    @Environment(ConversationsViewModel.self) private var conversationsViewModel

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var sortedFriends: [PublicProfile] {
        guard let userID = auth.userID else {
            return []
        }

        return friendshipViewModel.friends.filter { friend in
            conversationsViewModel.getConversation(userID: userID, friendID: friend.id) != nil
        }.sorted { firstFriend, secondFriend in
            let firstDate = conversationsViewModel.getConversation(userID: userID, friendID: firstFriend.id)?.lastMessageAt ?? Date.distantPast
            let secondDate = conversationsViewModel.getConversation(userID: userID, friendID: secondFriend.id)?.lastMessageAt ?? Date.distantPast

            return firstDate > secondDate
        }
    }

    private func formatTime(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            return date.formatted(.dateTime.hour().minute())
        } else if Calendar.current.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            return date.formatted(.dateTime.day().month().year())
        }
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {

                Text("Chat")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)
                    .padding(.top, -10)

                if friendshipViewModel.isLoading || conversationsViewModel.isLoading {
                    CustomLoadingView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if !conversationsViewModel.errorMessage.isEmpty || (!friendshipViewModel.hasLoadedFriendshipData && !friendshipViewModel.errorMessage.isEmpty) {
                    // Error State
                    VStack(spacing: 15) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.system(size: 45))
                            .foregroundStyle(theme.text)

                        Text("Unable to load conversations.")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(theme.text)

                        Text(!conversationsViewModel.errorMessage.isEmpty ? conversationsViewModel.errorMessage : friendshipViewModel.errorMessage)
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)

                        CustomButton(title: "Retry") {
                            guard let userID = auth.userID else {
                                return
                            }

                            if !conversationsViewModel.errorMessage.isEmpty {
                                conversationsViewModel.startListening(userID: userID)
                            }

                            if !friendshipViewModel.hasLoadedFriendshipData {
                                Task {
                                    await friendshipViewModel.initializeFriendshipData(auth: auth)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if !friendshipViewModel.hasLoadedFriendshipData {
                    CustomLoadingView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if sortedFriends.isEmpty {
                    // Empty State
                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 45))
                            .foregroundStyle(theme.text)

                        Text("No conversations yet")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(theme.text)

                        Text("Visit a friend's profile to start a conversation.")
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else {
                    // Conversations List
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            ForEach(sortedFriends) { friend in
                                if let userID = auth.userID,
                                   let conversation = conversationsViewModel.getConversation(userID: userID, friendID: friend.id) {

                                    let messagePreview = conversation.lastSenderID == userID ? "You: \(conversation.lastMessage)" : conversation.lastMessage
                                    let isUnread = conversationsViewModel.hasUnreadMessages(userID: userID, friendID: friend.id)

                                    NavigationLink {
                                        ChatView(friend: friend, friendshipViewModel: friendshipViewModel)
                                    } label: {
                                        PlayerRow(player: friend, subtitle: messagePreview, timestamp: formatTime(conversation.lastMessageAt), hasUnreadMessages: isUnread)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    if friend.id != sortedFriends.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 25)
        }
        .tint(theme.text)
        .hideCustomTabBar()
    }
}
