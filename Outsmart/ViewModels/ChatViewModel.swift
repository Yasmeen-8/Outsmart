//
//  ChatViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class ChatViewModel {
    private let chatService = ChatService()

    @ObservationIgnored private var listenerID: UUID?
    @ObservationIgnored private var messagesListener: ListenerRegistration?
    @ObservationIgnored private var listeningConversationID: String?
    @ObservationIgnored private var lastMarkedMessageID: String?
    @ObservationIgnored private var isMarkingAsRead = false

    var messages: [ChatMessage] = []
    var messageText = ""
    var isLoading = false
    var isSending = false
    var errorMessage = ""

    func startListening(userID: String, friendID: String) {
        let conversationID = chatService.getConversationID(userID: userID, friendID: friendID)

        guard listeningConversationID != conversationID else { return }

        stopListening()

        let currentListenerID = UUID()
        listenerID = currentListenerID
        listeningConversationID = conversationID
        messages = []
        isLoading = true
        errorMessage = ""

        messagesListener = chatService.listenToMessages(userID: userID, friendID: friendID) { [weak self] result in
            Task { @MainActor in
                guard let self, self.listenerID == currentListenerID else { return }

                self.isLoading = false

                switch result {
                case .success(let messages):
                    self.messages = messages
                    self.errorMessage = ""

                case .failure(let error):
                    self.errorMessage = error.localizedDescription

                    if !(error is DecodingError) {
                        self.stopListening()
                    }
                }
            }
        }
    }

    func retryListening(userID: String, friendID: String) {
        stopListening()
        startListening(userID: userID, friendID: friendID)
    }

    func markLatestMessageAsRead(userID: String, friendID: String) async {
        guard let currentListenerID = listenerID else { return }
        guard listeningConversationID == chatService.getConversationID(userID: userID, friendID: friendID) else { return }
        guard !isMarkingAsRead else { return }

        isMarkingAsRead = true

        defer {
            if listenerID == currentListenerID {
                isMarkingAsRead = false
            }
        }

        while listenerID == currentListenerID {
            guard let latestMessage = messages.last else { return }
            guard latestMessage.senderID != userID else { return }
            guard latestMessage.id != lastMarkedMessageID else { return }

            do {
                try await chatService.markAsRead(userID: userID, friendID: friendID, messageID: latestMessage.id)

                guard listenerID == currentListenerID else { return }

                lastMarkedMessageID = latestMessage.id
            } catch {
                guard listenerID == currentListenerID else { return }

                errorMessage = error.localizedDescription
                return
            }
        }
    }

    func stopListening() {
        messagesListener?.remove()
        messagesListener = nil
        listeningConversationID = nil
        listenerID = nil
        lastMarkedMessageID = nil
        isMarkingAsRead = false
        isLoading = false
    }

    func sendMessage(userID: String, friendID: String) async {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !text.isEmpty, !isSending else { return }

        isSending = true
        errorMessage = ""

        defer {
            isSending = false
        }

        do {
            try await chatService.sendMessage(senderID: userID, receiverID: friendID, text: text)
            messageText = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
