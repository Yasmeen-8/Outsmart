//
//  NotificationService.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import Foundation
import FirebaseFirestore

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
    // Send a notification directly to Firebase
    func sendNotification(recipientID: String, senderID: String? = nil, type: NotificationType, title: String, message: String, relatedID: String? = nil) async throws {
        let notification = try prepareNotification(recipientID: recipientID, senderID: senderID, type: type, title: title, message: message, relatedID: relatedID)
        try await notification.reference.setData(notification.data)
    }

    // Retrieve all notifications belonging to an account
    func getNotifications(userID: String) async throws -> [Notification] {
        let snapshot = try await db.collection("notifications")
            .whereField("recipientID", isEqualTo: userID)
            .order(by: "createdAt", descending: true)
            .getDocuments()

        return try snapshot.documents.map { document in
            try document.data(as: Notification.self)
        }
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
    func listenToNotifications(userID: String, completion: @escaping (Result<[Notification], Error>) -> Void) -> ListenerRegistration {
        return db.collection("notifications")
            .whereField("recipientID", isEqualTo: userID)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else { return }

                do {
                    let notifications = try snapshot.documents.map { document in
                        try document.data(as: Notification.self)
                    }

                    completion(.success(notifications))
                } catch {
                    completion(.failure(error))
                }
            }
    }
}
