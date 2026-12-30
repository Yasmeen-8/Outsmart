//
//  ChatService.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import Foundation
import FirebaseFirestore

class ChatService {
    private let db = Firestore.firestore()

    //give each conversation a unique id
    func getConversationID(userID: String, friendID: String) -> String {
        return [userID, friendID].sorted().joined(separator: "_")
    }
    //access convirsation
    private func getConversationReference(userID: String, friendID: String) -> DocumentReference {
        let conversationID = getConversationID(userID: userID, friendID: friendID)
        return db.collection("conversations").document(conversationID)
    }
    
    //access all messages in a conviersation
    private func getMessagesReference(userID: String, friendID: String) -> CollectionReference {
        let conversationReference = getConversationReference(userID: userID, friendID: friendID)
        return conversationReference.collection("messages")
    }
    
    //send message 
    func sendMessage(senderID: String, receiverID: String, text: String) async throws {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        let conversationReference = getConversationReference(userID: senderID, friendID: receiverID)
        let messageReference = getMessagesReference(userID: senderID, friendID: receiverID).document()

        let messageData: [String: Any] = [
            "id": messageReference.documentID,
            "senderID": senderID,
            "text": trimmedText,
            "createdAt": FieldValue.serverTimestamp()
        ]

        let conversationData: [String: Any] = [
            "id": conversationReference.documentID,
            "participantIDs": [senderID, receiverID].sorted(),
            "lastMessage": trimmedText,
            "lastMessageAt": FieldValue.serverTimestamp(),
            "lastMessageID": messageReference.documentID,
            "lastSenderID": senderID
        ]

        let batch = db.batch()
        batch.setData(conversationData, forDocument: conversationReference, merge: true)
        batch.setData(messageData, forDocument: messageReference)
        try await batch.commit()
    }
    
    func markAsRead(userID: String, friendID: String, messageID: String) async throws {
        let conversationReference = getConversationReference(userID: userID, friendID: friendID)

        try await conversationReference.updateData([
            FieldPath(["lastReadMessageIDs", userID]): messageID
        ])
    }
    
    func deleteConversation(userID: String, friendID: String) async throws {
        let conversationReference = getConversationReference(userID: userID, friendID: friendID)

        try await conversationReference.updateData([
            FieldPath(["deletedAtByUser", userID]): FieldValue.serverTimestamp()
        ])
    }
    
    //get messgaes in realtime
    func listenToMessages(userID: String, friendID: String, completion: @escaping (Result<[ChatMessage], Error>) -> Void) -> ListenerRegistration {
        return getMessagesReference(userID: userID, friendID: friendID)
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                do {
                    let messages: [ChatMessage] = try snapshot?.documents.map { document in
                        try document.data(as: ChatMessage.self, with: .estimate)
                    } ?? []

                    completion(.success(Array(messages.reversed())))
                } catch {
                    completion(.failure(error))
                }
            }
    }
    
    func listenToConversations(userID: String, completion: @escaping (Result<([ChatConversation], Bool), Error>) -> Void) -> ListenerRegistration {
        return db.collection("conversations")
            .whereField("participantIDs", arrayContains: userID)
            .addSnapshotListener(includeMetadataChanges: true) { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else { return }

                do {
                    let conversations = try snapshot.documents.map { document in
                        try document.data(as: ChatConversation.self, with: .estimate)
                    }

                    completion(.success((conversations, snapshot.metadata.isFromCache)))
                } catch {
                    completion(.failure(error))
                }
            }
    }
}


