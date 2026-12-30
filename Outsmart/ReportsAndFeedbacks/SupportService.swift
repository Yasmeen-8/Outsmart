//
//  SupportService.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 29/12/2026.
//


import Foundation
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth


// Stores the player's rating and feedback
struct AppFeedback: Identifiable, Codable {

    let id: String
    let playerID: String
    let playerName: String
    let rating: Int
    let comment: String
    let createdAt: Date
}


// Stores the player's report
struct SupportReport: Identifiable, Codable {

    let id: String
    let playerID: String
    let playerName: String
    let category: String
    let message: String
    let createdAt: Date

    var status: String = "pending"
}


final class SupportService {

    // Firebase database
    private var db: Firestore {
        Firestore.firestore()
    }


    // Creates an error message
    private func makeError(
        _ message: String
    ) -> NSError {

        NSError(
            domain: "SupportService",
            code: 1,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }


    // Retrieves the signed-in user's ID
    private func currentUserID() throws -> String {

        guard FirebaseApp.app() != nil,
              let userID = Auth.auth().currentUser?.uid else {

            throw makeError(
                "Please log in before continuing."
            )
        }

        return userID
    }


    // Retrieves the current player's information
    private func currentPlayer() async throws -> Player {

        let userID = try currentUserID()

        return try await UserService().getPlayer(
            userID: userID
        )
    }


    // Checks whether the current user is an admin
    private func currentAdminID() async throws -> String {

        let userID = try currentUserID()

        guard try await UserService().adminExists(
            userID: userID
        ) else {

            throw makeError(
                "Only administrators can access this feature."
            )
        }

        return userID
    }


    // Submits the player's rating and feedback
    func submitRating(
        rating: Int,
        comment: String
    ) async throws {

        guard rating >= 1 && rating <= 5 else {

            throw makeError(
                "Please select a star rating."
            )
        }

        guard comment.count <= 2000 else {

            throw makeError(
                "Your feedback is too long."
            )
        }

        let player = try await currentPlayer()

        let reference = db.collection("appFeedback")
            .document()

        let feedback = AppFeedback(
            id: reference.documentID,
            playerID: player.id,
            playerName: player.firstName,
            rating: rating,
            comment: comment,
            createdAt: Date()
        )

        let data = try Firestore.Encoder().encode(
            feedback
        )

        try await reference.setData(data)
    }


    // Submits the player's report
    func submitReport(
        category: String,
        message: String
    ) async throws {

        guard !category.isEmpty else {

            throw makeError(
                "Please choose your problem."
            )
        }

        let description = message.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !description.isEmpty else {

            throw makeError(
                "Please describe your problem."
            )
        }

        guard description.count <= 2000 else {

            throw makeError(
                "Your report is too long."
            )
        }

        let player = try await currentPlayer()

        let reference = db.collection("supportReports")
            .document()

        let report = SupportReport(
            id: reference.documentID,
            playerID: player.id,
            playerName: player.firstName,
            category: category,
            message: description,
            createdAt: Date()
        )

        let data = try Firestore.Encoder().encode(
            report
        )

        try await reference.setData(data)
    }


    // Retrieves all pending reports
    func getPendingReports() async throws -> [SupportReport] {

        _ = try await currentAdminID()

        let snapshot = try await db
            .collection("supportReports")
            .whereField("status", isEqualTo: "pending")
            .getDocuments()

        let reports = try snapshot.documents.map {

            try $0.data(as: SupportReport.self)
        }

        return reports.sorted {

            $0.createdAt > $1.createdAt
        }
    }


    // Retrieves all ratings and feedback
    func getFeedback() async throws -> [AppFeedback] {

        _ = try await currentAdminID()

        let snapshot = try await db
            .collection("appFeedback")
            .getDocuments()

        let feedback = try snapshot.documents.map {

            try $0.data(as: AppFeedback.self)
        }

        return feedback.sorted {

            $0.createdAt > $1.createdAt
        }
    }


    // Replies to or discards a report
    func reviewReport(
        reportID: String,
        reply: String?
    ) async throws {

        let adminID = try await currentAdminID()

        let cleanReply = reply?.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if let cleanReply = cleanReply {

            guard !cleanReply.isEmpty,
                  cleanReply.count <= 2000 else {

                throw makeError(
                    "Please enter valid feedback."
                )
            }
        }


        let reportReference = db
            .collection("supportReports")
            .document(reportID)


        // Updates the existing report
        _ = try await db.runTransaction {
            transaction, errorPointer in

            do {

                let document = try transaction.getDocument(
                    reportReference
                )

                let report = try document.data(
                    as: SupportReport.self
                )

                // Prevents reviewing a report twice
                guard report.status == "pending" else {

                    throw self.makeError(
                        "This report has already been reviewed."
                    )
                }


                var changes: [String: Any] = [

                    "status": cleanReply == nil
                        ? "discarded"
                        : "replied",

                    "reviewedBy": adminID,

                    "reviewedAt": FieldValue.serverTimestamp()
                ]


                // Stores the admin's response
                if let cleanReply = cleanReply {

                    changes["adminReply"] = cleanReply
                }


                transaction.updateData(
                    changes,
                    forDocument: reportReference
                )

                return nil

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }
        }
    }
}
