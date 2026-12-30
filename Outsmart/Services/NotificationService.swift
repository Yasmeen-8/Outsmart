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
}
