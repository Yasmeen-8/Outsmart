//
//  PlayerQuizService.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-08 on 30/12/2026.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class PlayerQuizService {

    private let db = Firestore.firestore()

    // Retrieves the logged-in player's ID
    private func getPlayerID() throws -> String {

        guard let userID = Auth.auth().currentUser?.uid else {

            throw makeError("Please log in first.")
        }

        return userID
    }

    // Returns the player's private saved quizzes collection
    private func savedQuizzesCollection(
        userID: String
    ) -> CollectionReference {

        db.collection("players")
            .document(userID)
            .collection("savedQuizzes")
    }

    // Creates an error message
    private func makeError(_ message: String) -> NSError {

        NSError(
            domain: "PlayerQuizService",
            code: 1,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }

    // Saves a new player quiz
    func saveQuiz(quiz: AdminQuizItem) async throws {

        let userID = try getPlayerID()

        let data = try Firestore.Encoder().encode(quiz)

        try await savedQuizzesCollection(userID: userID)
            .document(quiz.id)
            .setData(data)
    }

    // Retrieves the current player's saved quizzes
    func getQuizzes() async throws -> [AdminQuizItem] {

        let userID = try getPlayerID()

        let collection = savedQuizzesCollection(
            userID: userID
        )

        let snapshot = try await collection.getDocuments()

        var quizzes = try snapshot.documents.map { document in

            try document.data(as: AdminQuizItem.self)
        }

        // Transfers the old locally saved draft, if one exists
        let oldKey = "playerQuizDraft.\(userID)"

        if let data = UserDefaults.standard.data(forKey: oldKey),
           let oldQuiz = try? JSONDecoder().decode(
               AdminQuizItem.self,
               from: data
           ) {

            if !quizzes.contains(where: { $0.id == oldQuiz.id }) {

                let quizData = try Firestore.Encoder().encode(
                    oldQuiz
                )

                try await collection
                    .document(oldQuiz.id)
                    .setData(quizData)

                quizzes.append(oldQuiz)
            }

            UserDefaults.standard.removeObject(forKey: oldKey)
        }

        return quizzes.sorted {
            $0.title.localizedCaseInsensitiveCompare($1.title)
                == .orderedAscending
        }
    }

    // Updates an existing player quiz
    func updateQuiz(quiz: AdminQuizItem) async throws {

        let userID = try getPlayerID()

        let data = try Firestore.Encoder().encode(quiz)

        try await savedQuizzesCollection(userID: userID)
            .document(quiz.id)
            .updateData(data)
    }

    // Deletes a player quiz
    func deleteQuiz(id: String) async throws {

        let userID = try getPlayerID()

        try await savedQuizzesCollection(userID: userID)
            .document(id)
            .delete()
    }

    // Validates a quiz before sending it to the admin
    private func validateQuiz(
        quiz: AdminQuizItem
    ) throws {

        guard !quiz.title.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty,

              !quiz.category.isEmpty,
              ["Easy", "Hard"].contains(quiz.difficulty),
              (1...60).contains(quiz.timerValue),
              !quiz.questions.isEmpty else {

            throw makeError(
                "Please complete all quiz details."
            )
        }

        for question in quiz.questions {

            guard !question.question.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty else {

                throw makeError(
                    "Please complete all questions."
                )
            }

            if question.type == .mcq ||
                question.type == .maq {

                guard question.answers.count >= 2,

                      question.answers.allSatisfy({
                          !$0.trimmingCharacters(
                              in: .whitespacesAndNewlines
                          ).isEmpty
                      }) else {

                    throw makeError(
                        "Please complete all answer options."
                    )
                }
            }

            switch question.type {

            case .mcq:

                guard question.answers.indices.contains(
                    question.correctAnswer
                ) else {

                    throw makeError(
                        "Please select a correct MCQ answer."
                    )
                }

            case .maq:

                guard question.correctAnswers.count >= 2,

                      question.correctAnswers.allSatisfy({
                          question.answers.indices.contains($0)
                      }) else {

                    throw makeError(
                        "Please select at least two correct MAQ answers."
                    )
                }

            case .input:

                if !question.openAnswer {

                    guard !question.correctText.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty else {

                        throw makeError(
                            "Please enter the correct written answer."
                        )
                    }
                }
            }
        }
    }

    // Sends a saved quiz to the admin for approval
    func submitQuiz(quiz: AdminQuizItem) async throws {

        try validateQuiz(quiz: quiz)

        let userID = try getPlayerID()

        let player = try await UserService().getPlayer(
            userID: userID
        )

        let request = QuizRequest(
            id: quiz.id,
            quiz: quiz,
            playerID: userID,
            playerName: "\(player.firstName) \(player.lastName)",
            submittedAt: Date(),
            status: "pending"
        )

        let data = try Firestore.Encoder().encode(request)

        let requestRef = db.collection("quizRequests")
            .document(request.id)

        let savedQuizRef = savedQuizzesCollection(
            userID: userID
        )
        .document(quiz.id)

        // Submits the quiz 
        let batch = db.batch()

        batch.setData(
            data,
            forDocument: requestRef
        )

        batch.deleteDocument(savedQuizRef)

        // Sends the quiz for approval without deleting the saved copy
        try await requestRef.setData(data)
    }
}
