//
//  NotificationService.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import Foundation
import FirebaseFirestore
import UserNotifications

class NotificationService {
    private let db = Firestore.firestore()
    static let adminID = "yfgEKrwjVBcL5BK0TVyGktmwXMY2"
    
    // Prepare a notification to be saved in a transaction
    func prepareNotification(recipientID: String, senderID: String? = nil, type: NotificationType, title: String, message: String, relatedID: String? = nil) throws -> (reference: DocumentReference, data: [String: Any]) {
        let notificationRef = db.collection("notifications").document()
        let notification = Notification(
            id: notificationRef.documentID,
            recipientID: recipientID,
            senderID: senderID,
            type: type,
            title: title,
            message: message,
            createdAt: Date(),
            isRead: false,
            relatedID: relatedID
        )
        let data = try Firestore.Encoder().encode(notification)
        return (notificationRef, data)
    }

    // Create a new notification
    func sendNotification(recipientID: String, senderID: String? = nil, type: NotificationType, title: String, message: String, relatedID: String? = nil) async throws {
        let notification = try prepareNotification(recipientID: recipientID, senderID: senderID, type: type, title: title, message: message, relatedID: relatedID)
        try await notification.reference.setData(notification.data)
    }

    // Mark all unread notifications as read
    func markAllAsRead(userID: String) async throws {
        let snapshot = try await db.collection("notifications")
            .whereField("recipientID", isEqualTo: userID)
            .whereField("isRead", isEqualTo: false)
            .getDocuments()

        for document in snapshot.documents {
            try await document.reference.updateData(["isRead": true])
        }
    }

    // Listen for real-time notification changes
    func listenToNotifications(userID: String, completion: @escaping (Result<([Notification], Bool), Error>) -> Void) -> ListenerRegistration {
        return db.collection("notifications")
            .whereField("recipientID", isEqualTo: userID)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener(includeMetadataChanges: true) { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else { return }

                do {
                    let notifications = try snapshot.documents.map { document in
                        try document.data(as: Notification.self)
                    }

                    completion(.success((notifications, snapshot.metadata.isFromCache)))
                } catch {
                    completion(.failure(error))
                }
            }
    }
    
    //request player permission to recive notifications
    func requestPermission() async throws -> Bool {
        return try await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
    }
    
    func showNotification(id: String, title: String, body: String) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)

        try await UNUserNotificationCenter.current().add(request)
    }
    
    // Retrieve the player's notification preferences
    func getPreferences(userID: String) async throws -> NotificationPreferences {
        let document = try await db.collection("notificationPreferences").document(userID).getDocument()

        guard document.exists else {
            return NotificationPreferences()
        }

        return try document.data(as: NotificationPreferences.self)
    }
    
    // Save the player's notification preferences
    func savePreferences(userID: String, preferences: NotificationPreferences) async throws {
        let data = try Firestore.Encoder().encode(preferences)

        try await db.collection("notificationPreferences").document(userID).setData(data, merge: true)
    }
    
    // Check whether a game invitation is still available
    func getInvitationCode(lobbyID: String, senderID: String) async throws -> String? {

        let document = try await db.collection("lobbies")
            .document(lobbyID)
            .getDocument(source: .server)

        guard document.exists else { return nil }

        let lobby = try document.data(as: MatchLobby.self)

        guard lobby.isPrivate,
              lobby.hostID == senderID,
              lobby.status == .waiting,
              !lobby.isFull else {
            return nil
        }

        return lobby.joinCode
    }
}
