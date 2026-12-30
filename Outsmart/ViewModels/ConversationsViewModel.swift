//
//  ConversationsViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class ConversationsViewModel {
    private let chatService = ChatService()
    private let notificationViewModel: NotificationViewModel?

    @ObservationIgnored private var conversationsListener: ListenerRegistration?
    @ObservationIgnored private var listenerID: UUID?
    @ObservationIgnored private var listeningUserID: String?
    @ObservationIgnored private var lastSeenMessageIDs: [String: String] = [:]
    @ObservationIgnored private var hasReceivedInitialSnapshot = false
    @ObservationIgnored private var activeConversationID: String?

    var conversations: [ChatConversation] = []
    var isLoading = false
    var hasLoadedConversations = false
    var errorMessage = ""
    
    init(notificationViewModel: NotificationViewModel? = nil) {
        self.notificationViewModel = notificationViewModel
    }
    
    private func getNewMessageConversations(from conversations: [ChatConversation], userID: String, isFromCache: Bool) -> [ChatConversation] {
        guard !isFromCache else { return [] }

        if !hasReceivedInitialSnapshot {
            for conversation in conversations {
                lastSeenMessageIDs[conversation.id] = conversation.lastMessageID
            }
            hasReceivedInitialSnapshot = true
            return []
        }

        var newMessageConversations: [ChatConversation] = []

        for conversation in conversations {
            let previousMessageID = lastSeenMessageIDs[conversation.id]
            lastSeenMessageIDs[conversation.id] = conversation.lastMessageID

            guard previousMessageID != conversation.lastMessageID,
                  conversation.lastSenderID != userID,
                  conversation.id != activeConversationID,
                  conversation.lastReadMessageIDs?[userID] != conversation.lastMessageID else { continue }

            if let deletedAt = conversation.deletedAtByUser?[userID],
               conversation.lastMessageAt <= deletedAt {
                continue
            }

            newMessageConversations.append(conversation)
        }

        return newMessageConversations
    }
    
    func openConversation(userID: String, friendID: String) {
        activeConversationID = chatService.getConversationID(userID: userID, friendID: friendID)
    }

    func closeConversation(userID: String, friendID: String) {
        let conversationID = chatService.getConversationID(userID: userID, friendID: friendID)

        if activeConversationID == conversationID {
            activeConversationID = nil
        }
    }

    func startListening(userID: String) {
        guard listeningUserID != userID else { return }

        stopListening()

        let currentListenerID = UUID()
        listenerID = currentListenerID
        listeningUserID = userID
        isLoading = true
        errorMessage = ""

        conversationsListener = chatService.listenToConversations(userID: userID) { [weak self] result in
            Task { @MainActor in
                guard let self, self.listenerID == currentListenerID else { return }

                self.isLoading = false

                switch result {
                case .success(let (conversations, isFromCache)):
                    self.conversations = conversations.sorted { $0.lastMessageAt > $1.lastMessageAt }

                    self.hasLoadedConversations = true
                    self.errorMessage = ""

                    let newMessageConversations = self.getNewMessageConversations(from: conversations, userID: userID, isFromCache: isFromCache)

                    for conversation in newMessageConversations {
                        guard self.listenerID == currentListenerID else { return }
                        guard self.activeConversationID != conversation.id else { continue }

                        await self.notificationViewModel?.deliverChatNotification(conversation: conversation, userID: userID)
                    }

                case .failure(let error):
                    self.hasLoadedConversations = false

                    if !(error is DecodingError) {
                        self.stopListening()
                    }

                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func hasUnreadMessages(userID: String, friendID: String) -> Bool {
        guard let conversation = getConversation(userID: userID, friendID: friendID) else { return false }
        guard conversation.lastSenderID != userID else { return false }

        return conversation.lastReadMessageIDs?[userID] != conversation.lastMessageID
    }

    func unreadCount(userID: String, friendIDs: [String]) -> Int {
        return friendIDs.filter { friendID in
            hasUnreadMessages(userID: userID, friendID: friendID)
        }.count
    }

    func stopListening() {
        conversationsListener?.remove()
        conversationsListener = nil
        listenerID = nil
        listeningUserID = nil
        conversations = []
        isLoading = false
        hasLoadedConversations = false
        errorMessage = ""
        lastSeenMessageIDs = [:]
        hasReceivedInitialSnapshot = false
        activeConversationID = nil
    }

    func getConversation(userID: String, friendID: String) -> ChatConversation? {
        let conversationID = chatService.getConversationID(userID: userID, friendID: friendID)

        guard let conversation = conversations.first(where: { $0.id == conversationID }) else { return nil }

        if let deletedAt = conversation.deletedAtByUser?[userID],
           conversation.lastMessageAt <= deletedAt {
            return nil
        }

        return conversation
    }

    func getDeletionDate(userID: String, friendID: String) -> Date? {
        let conversationID = chatService.getConversationID(userID: userID, friendID: friendID)
        return conversations.first { $0.id == conversationID }?.deletedAtByUser?[userID]
    }

    func deleteConversation(userID: String, friendID: String) async throws {
        try await chatService.deleteConversation(userID: userID, friendID: friendID)
    }
}
