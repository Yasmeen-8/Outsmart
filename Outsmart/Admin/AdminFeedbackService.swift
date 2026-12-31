//
//  AdminFeedbackService.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//



import Foundation
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth

// Stores the feedback sent by an administrator
struct AdminFeedbackMessage: Identifiable, Codable {

    let id: String
    let kind: String
    let sourceID: String
    let title: String
    let message: String
    let createdAt: Date

    // Returns the feedback type displayed in the UI
    var feedbackType: String {

        kind == "quizRejection"
            ? "Quiz rejected"
            : "Report response"
    }
}


final class AdminFeedbackService {

    private var db: Firestore {

        Firestore.firestore()
    }

    // Retrieves the logged-in player's ID
    private func currentUserID() throws -> String {

        guard FirebaseApp.app() != nil,
              let userID = Auth.auth().currentUser?.uid else {

            throw NSError(
                domain: "AdminFeedbackService",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Please log in first."
                ]
            )
        }

        return userID
    }

    // Returns the player's private feedback collection
    private func feedbackCollection(
        userID: String
    ) -> CollectionReference {

        db.collection("players")
            .document(userID)
            .collection("adminFeedback")
    }

    // Retrieves all feedback received by the player
    func getFeedback() async throws -> [AdminFeedbackMessage] {

        let userID = try currentUserID()
        
        print("Firebase project: \(FirebaseApp.app()?.options.projectID ?? "Unknown")")
        print("Player UID: \(userID)")
        print("Feedback path: players/\(userID)/adminFeedback")

        let snapshot = try await feedbackCollection(
            userID: userID
        )
        .order(by: "createdAt", descending: true)
        .getDocuments()

        return try snapshot.documents.map { document in

            try document.data(
                as: AdminFeedbackMessage.self
            )
        }
    }

    // Deletes feedback from the player's inbox
    func deleteFeedback(
        id: String
    ) async throws {

        let userID = try currentUserID()

        try await feedbackCollection(userID: userID)
            .document(id)
            .delete()
    }
}
