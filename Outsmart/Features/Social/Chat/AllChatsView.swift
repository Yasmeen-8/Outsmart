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

    @State private var friendToDelete: PublicProfile? = nil
    @State private var openMenuFriendID: String? = nil
    @State private var isDeleting = false
    @State private var deletionError = ""
    @State private var showDeletionError = false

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

    private func deleteConversation(friend: PublicProfile) async {
        guard let userID = auth.userID, !isDeleting else { return }

        isDeleting = true
        defer { isDeleting = false }

        do {
            try await conversationsViewModel.deleteConversation(userID: userID, friendID: friend.id)
        } catch {
            deletionError = error.localizedDescription
            showDeletionError = true
        }
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // Page title and new message button
                ZStack(alignment: .trailing) {
                    Text("Chat")
                        .font(.system(size: 30))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity)

                    NavigationLink {
                        NewMessageView()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(theme.text)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, -10)

                // Loading state
                if friendshipViewModel.isLoading || conversationsViewModel.isLoading {
                    CustomLoadingView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if !conversationsViewModel.errorMessage.isEmpty || (!friendshipViewModel.hasLoadedFriendshipData && !friendshipViewModel.errorMessage.isEmpty) {
                    // Error state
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
                            guard let userID = auth.userID else { return }

                            if !conversationsViewModel.errorMessage.isEmpty {
                                conversationsViewModel.stopListening()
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

                } else if !friendshipViewModel.hasLoadedFriendshipData || !conversationsViewModel.hasLoadedConversations {
                    CustomLoadingView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if sortedFriends.isEmpty {
                    // Empty state
                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 45))
                            .foregroundStyle(theme.text)

                        Text("No conversations yet")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(theme.text)

                        Text("Tap + to start a conversation.")
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else {
                    // Conversations list
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            ForEach(sortedFriends) { friend in
                                if let userID = auth.userID,
                                   let conversation = conversationsViewModel.getConversation(userID: userID, friendID: friend.id) {

                                    let messagePreview = conversation.lastSenderID == userID ? "You: \(conversation.lastMessage)" : conversation.lastMessage
                                    let isUnread = conversationsViewModel.hasUnreadMessages(userID: userID, friendID: friend.id)

                                    HStack(spacing: 12) {
                                        NavigationLink {
                                            ChatView(friend: friend, friendshipViewModel: friendshipViewModel)
                                        } label: {
                                            PlayerRow(player: friend, subtitle: messagePreview, timestamp: formatTime(conversation.lastMessageAt), hasUnreadMessages: isUnread)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)

                                        // Conversation dropdown
                                        Button {
                                            openMenuFriendID = openMenuFriendID == friend.id ? nil : friend.id
                                        } label: {
                                            Image(systemName: "ellipsis")
                                                .font(.system(size: 22))
                                                .foregroundStyle(theme.text)
                                                .frame(width: 44, height: 44)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .overlay(alignment: .topTrailing) {
                                            if openMenuFriendID == friend.id {
                                                Button {
                                                    openMenuFriendID = nil
                                                    friendToDelete = friend
                                                } label: {
                                                    HStack(spacing: 10) {
                                                        Image(systemName: "trash")
                                                            .font(.system(size: 18))

                                                        Text("Delete Conversation")
                                                            .font(.system(size: 15))
                                                            .fontWeight(.medium)
                                                    }
                                                    .foregroundStyle(theme.text)
                                                    .padding(15)
                                                    .background(theme == .light ? Color.white : theme.surface)
                                                    .cornerRadius(10)
                                                    .shadow(color: .black.opacity(0.1), radius: 5)
                                                    .fixedSize()
                                                }
                                                .buttonStyle(.plain)
                                                .offset(y: 45)
                                            }
                                        }
                                        .zIndex(openMenuFriendID == friend.id ? 1 : 0)
                                    }
                                    .zIndex(openMenuFriendID == friend.id ? 1 : 0)

                                    if friend.id != sortedFriends.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .padding(.bottom, openMenuFriendID != nil ? 60 : 0)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 25)
            .disabled(friendToDelete != nil || isDeleting)

            // Delete confirmation
            if let friend = friendToDelete {
                CustomPopup(
                    title: "Delete Conversation?",
                    message: "This will delete the conversation for you only. Your friend will still have their messages.",
                    icon: "trash",
                    primaryButtonText: "Delete",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        friendToDelete = nil

                        Task {
                            await deleteConversation(friend: friend)
                        }
                    },
                    secondaryAction: {
                        friendToDelete = nil
                    }
                )
            }

            // Deletion loading
            if isDeleting {
                CustomLoadingView(isFullScreen: true)
            }
        }
        .tint(theme.text)
        .hideCustomTabBar()
        .alert("Unable to Delete Conversation", isPresented: $showDeletionError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deletionError)
        }
        .onDisappear {
            openMenuFriendID = nil
        }
    }
}
