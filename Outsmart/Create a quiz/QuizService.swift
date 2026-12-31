//
//  QuizService.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

// Stores the information of a saved quiz
struct AdminQuizItem: Identifiable, Codable {

    var id = UUID().uuidString
    var title: String
    var category: String
    var difficulty: String
    var timerEnabled: Bool
    var timerValue: Int
    var questions: [QuizQuestion]

    // Calculates the number of questions
    var questionCount: Int {
        questions.count
    }
}

class QuizService {

    private let db = Firestore.firestore()
    private let notificationService = NotificationService()

    // Saves a quiz to Firebase
    func saveQuiz(quiz: AdminQuizItem) async throws {

        var data = try Firestore.Encoder().encode(quiz)

        // Records when the admin created the quiz
        data["createdAt"] = FieldValue.serverTimestamp()

        try await db.collection("quizzes")
            .document(quiz.id)
            .setData(data)
    }
    
    // Updates the existing quiz in Firebase
    func updateQuiz(quiz: AdminQuizItem) async throws {

        let data = try Firestore.Encoder().encode(quiz)

        try await db.collection("quizzes")
            .document(quiz.id)
            .updateData(data)
    }

    // Retrieves all quizzes from Firebase
    func getQuizzes() async throws -> [AdminQuizItem] {

        let snapshot = try await db.collection("quizzes")
            .getDocuments()

        return try snapshot.documents.map { document in
            try document.data(as: AdminQuizItem.self)
        }
    }
    
    // Retrieves quizzes and their filtering information
    func getAdminQuizList() async throws -> (
        quizzes: [AdminQuizItem],
        playerQuizIDs: Set<String>,
        dates: [String: Date]
    ) {

        // Retrieves all published quizzes
        let snapshot = try await db.collection("quizzes")
            .getDocuments()

        // Retrieves quizzes that were approved from players
        let approvedRequests = try await db
            .collection("quizRequests")
            .whereField("status", isEqualTo: "approved")
            .getDocuments()

        var quizzes: [AdminQuizItem] = []

        var playerQuizIDs: Set<String> = []

        var dates: [String: Date] = [:]

        // Retrieves quiz information and creation dates
        for document in snapshot.documents {

            let quiz = try document.data(
                as: AdminQuizItem.self
            )

            quizzes.append(quiz)

            if let timestamp =
                document.data()["createdAt"] as? Timestamp {

                dates[quiz.id] = timestamp.dateValue()
            }
        }

        // Identifies quizzes originally created by players
        for document in approvedRequests.documents {

            let data = document.data()

            let quizID = document.documentID

            playerQuizIDs.insert(quizID)

            // Uses the original submission date for player quizzes
            if dates[quizID] == nil,
               let timestamp = data["submittedAt"] as? Timestamp {

                dates[quizID] = timestamp.dateValue()
            }
        }

        return (
            quizzes: quizzes,
            playerQuizIDs: playerQuizIDs,
            dates: dates
        )
    }

    // Deletes a quiz from Firebase
    func deleteQuiz(id: String) async throws {

        try await db.collection("quizzes")
            .document(id)
            .delete()
    }
}

// Quiz Request Structure

struct QuizRequest: Identifiable, Codable {

    var id: String
    var quiz: AdminQuizItem
    var playerID: String
    var playerName: String
    var submittedAt: Date
    var status: String = "pending"
}


// Quiz Request Functions

extension QuizService {

    // Sends a player's quiz for admin approval
    func submitQuizRequest(quiz: AdminQuizItem) async throws {

        guard let userID = Auth.auth().currentUser?.uid else {
            throw NSError(
                domain: "QuizService",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Please log in before submitting a quiz."
                ]
            )
        }

        // Retrieves the player's existing profile
        let player = try await UserService().getPlayer(userID: userID)

        let request = QuizRequest(
            id: quiz.id,
            quiz: quiz,
            playerID: userID,
            playerName: "\(player.firstName) \(player.lastName)",
            submittedAt: Date()
        )

        let data = try Firestore.Encoder().encode(request)
        let requestRef = db.collection("quizRequests").document(request.id)
        let notification = try notificationService.prepareNotification(
            recipientID: NotificationService.adminID,
            senderID: userID,
            type: .quizPublishRequest,
            title: "New Quiz Request",
            message: "A new quiz is waiting for your approval.",
            relatedID: request.id
        )
        let batch = db.batch()
        batch.setData(data, forDocument: requestRef)
        batch.setData(notification.data, forDocument: notification.reference)
        try await batch.commit()
    }


    // Retrieves only pending quiz requests
    func getPendingRequests() async throws -> [QuizRequest] {

        let snapshot = try await db.collection("quizRequests")
            .whereField("status", isEqualTo: "pending")
            .getDocuments()

        let requests = try snapshot.documents.map { document in
            try document.data(as: QuizRequest.self)
        }

        return requests.sorted {
            $0.submittedAt > $1.submittedAt
        }
    }


    // Approves and publishes a quiz
    func approveRequest(request: QuizRequest) async throws {
        
        guard let adminID = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "QuizService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Please log in first."
            ])
        }

        let requestRef = db.collection("quizRequests")
            .document(request.id)

        let quizRef = db.collection("quizzes")
            .document(request.id)

        let snapshot = try await requestRef.getDocument(source: .server)

        guard let data = snapshot.data(),
              data["status"] as? String == "pending",
              let quizData = data["quiz"] as? [String: Any] else {

            throw NSError(
                domain: "QuizService",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "This quiz request is no longer pending."
                ]
            )
        }

        let batch = db.batch()

        // Publishes the original submitted quiz
        batch.setData(quizData, forDocument: quizRef)

        // Changes the request's status
        batch.updateData(
            ["status": "approved"],
            forDocument: requestRef
        )

        let notification = try notificationService.prepareNotification(
            recipientID: request.playerID,
            senderID: adminID,
            type: .adminMessage,
            title: "Quiz Approved",
            message: "Your quiz \"\(String(request.quiz.title.prefix(100)))\" has been approved!",
            relatedID: request.id
        )
        batch.setData(notification.data, forDocument: notification.reference)
        try await batch.commit()
    }


    // Rejects a quiz and sends the reason to the player
    func discardRequest(request: QuizRequest, reason: String) async throws {

        guard let adminID = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "QuizService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Please log in first."
            ])
        }

        let cleanReason = reason.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanReason.isEmpty,
              cleanReason.count <= 2000 else {
            throw NSError(
                domain: "QuizService",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Please enter a valid rejection reason."
                ]
            )
        }

        // Selected quiz request
        let requestRef = db.collection("quizRequests")
            .document(request.id)

        // Creates the feedback message
        let feedback = AdminFeedbackMessage(
            id: "quiz_\(request.id)",
            kind: "quizRejection",
            sourceID: request.id,
            title: request.quiz.title,
            message: cleanReason,
            createdAt: Date()
        )

        // Player's feedback inbox
        let feedbackRef = db.collection("players")
            .document(request.playerID)
            .collection("adminFeedback")
            .document(feedback.id)

        let data = try Firestore.Encoder().encode(feedback)

        let batch = db.batch()

        // Rejects the quiz request
        batch.updateData(
            ["status": "rejected"],
            forDocument: requestRef
        )

        // Sends the rejection reason to the player
        batch.setData(
            data,
            forDocument: feedbackRef
        )

        // Creates the quiz rejection notification
        let notification = try notificationService.prepareNotification(
            recipientID: request.playerID,
            senderID: adminID,
            type: .adminMessage,
            title: "Quiz Rejected",
            message: "Your quiz \"\(String(request.quiz.title.prefix(100)))\" was rejected.\n\nReason: \(cleanReason)",
            relatedID: request.id
        )

        batch.setData(notification.data, forDocument: notification.reference)

        try await batch.commit()
    }
}
