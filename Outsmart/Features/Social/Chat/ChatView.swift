//
//  ChatView.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

struct ChatView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(ConversationsViewModel.self) private var conversationsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var chatViewModel = ChatViewModel()

    let friend: PublicProfile
    let friendshipViewModel: FriendshipViewModel

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var visibleMessages: [ChatMessage] {
        guard conversationsViewModel.hasLoadedConversations else { return [] }
        guard let userID = auth.userID else { return [] }

        guard let deletedAt = conversationsViewModel.getDeletionDate(userID: userID, friendID: friend.id) else {
            return chatViewModel.messages
        }

        return chatViewModel.messages.filter { $0.createdAt > deletedAt }
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Chat Header
                HStack(spacing: 12) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(theme.text)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        FriendProfileView(player: friend, friendshipViewModel: friendshipViewModel, onUnfriend: { _ in dismiss() })
                    } label: {
                        HStack(spacing: 10) {
                            Image(friend.profileImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 45, height: 45)
                                .clipShape(Circle())

                            Text("@\(friend.username)")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(theme.text)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(theme.background)

                Divider()

                // Messages List
                if chatViewModel.isLoading || (!conversationsViewModel.hasLoadedConversations && conversationsViewModel.errorMessage.isEmpty) {
                    CustomLoadingView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if visibleMessages.isEmpty {
                    VStack(spacing: 12) {
                        if !chatViewModel.errorMessage.isEmpty || !conversationsViewModel.errorMessage.isEmpty {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 45))
                                .foregroundStyle(theme.text)

                            Text("Something went wrong")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(theme.text)

                            Text(!conversationsViewModel.errorMessage.isEmpty ? conversationsViewModel.errorMessage : chatViewModel.errorMessage)
                                .font(.system(size: 14))
                                .foregroundStyle(theme.secondaryText)
                                .multilineTextAlignment(.center)

                            CustomButton(title: "Retry") {
                                guard let userID = auth.userID else { return }

                                if !conversationsViewModel.hasLoadedConversations {
                                    conversationsViewModel.stopListening()
                                    conversationsViewModel.startListening(userID: userID)
                                }

                                chatViewModel.retryListening(userID: userID, friendID: friend.id)
                            }
                        } else {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.system(size: 45))
                                .foregroundStyle(theme.text)

                            Text("No messages yet")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(theme.text)

                            Text("Start the conversation!")
                                .font(.system(size: 14))
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(visibleMessages) { message in
                                    MessageBubble(message: message, isSentByMe: message.senderID == auth.userID)
                                        .id(message.id)
                                }
                            }
                            .padding(.vertical, 16)
                        }
                        .defaultScrollAnchor(.bottom)
                        .onChange(of: visibleMessages.last?.id) { _, newMessageID in
                            if let newMessageID {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    proxy.scrollTo(newMessageID, anchor: .bottom)
                                }
                            }
                        }
                    }
                }

                // Chat Error
                if !chatViewModel.errorMessage.isEmpty && !visibleMessages.isEmpty {
                    Text(chatViewModel.errorMessage)
                        .font(.system(size: 13))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }

                // Message Composer
                HStack(spacing: 12) {
                    TextField("Type a message...", text: $chatViewModel.messageText, axis: .vertical)
                        .font(.system(size: 16))
                        .foregroundStyle(theme.bodyText)
                        .lineLimit(1...4)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(theme.surface)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule()
                                .stroke(theme.textFieldBorder, lineWidth: 1)
                        }
                        .disabled(chatViewModel.isSending)

                    Button {
                        guard let userID = auth.userID else { return }

                        Task {
                            await chatViewModel.sendMessage(userID: userID, friendID: friend.id)
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(theme.primary)
                                .frame(width: 44, height: 44)

                            if chatViewModel.isSending {
                                ProgressView()
                                    .tint(theme.buttonText)
                            } else {
                                Image(systemName: "paperplane.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(theme.buttonText)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(!conversationsViewModel.hasLoadedConversations || chatViewModel.isLoading || chatViewModel.isSending || chatViewModel.messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatViewModel.messageText.utf8.count > 4000)
                    .opacity(!conversationsViewModel.hasLoadedConversations || chatViewModel.isLoading || chatViewModel.messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatViewModel.messageText.utf8.count > 4000 ? 0.5 : 1)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(theme.background)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .hideCustomTabBar()
        .task(id: auth.userID) {
            guard let userID = auth.userID else {
                chatViewModel.stopListening()
                return
            }

            if scenePhase == .active {
                conversationsViewModel.openConversation(userID: userID, friendID: friend.id)
            }

            chatViewModel.startListening(userID: userID, friendID: friend.id)
        }
        .task(id: scenePhase == .active ? visibleMessages.last?.id : nil) {
            guard scenePhase == .active else { return }
            guard let userID = auth.userID else { return }
            guard !chatViewModel.isLoading, !visibleMessages.isEmpty else { return }

            await chatViewModel.markLatestMessageAsRead(userID: userID, friendID: friend.id)
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard let userID = auth.userID else { return }

            if newPhase == .active {
                conversationsViewModel.openConversation(userID: userID, friendID: friend.id)
            } else {
                conversationsViewModel.closeConversation(userID: userID, friendID: friend.id)
            }
        }
        .onDisappear {
            if let userID = auth.userID {
                conversationsViewModel.closeConversation(userID: userID, friendID: friend.id)
            }

            chatViewModel.stopListening()
        }
    }
}
