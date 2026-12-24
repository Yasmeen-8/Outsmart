//
//  QuizService.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//

import Foundation
import FirebaseFirestore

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

    // Saves a quiz to Firebase
    func saveQuiz(quiz: AdminQuizItem) async throws {

        let data = try Firestore.Encoder().encode(quiz)

        try await db.collection("quizzes")
            .document(quiz.id)
            .setData(data)
    }

    // Retrieves all quizzes from Firebase
    func getQuizzes() async throws -> [AdminQuizItem] {

        let snapshot = try await db.collection("quizzes")
            .getDocuments()

        return try snapshot.documents.map { document in
            try document.data(as: AdminQuizItem.self)
        }
    }

    // Deletes a quiz from Firebase
    func deleteQuiz(id: String) async throws {

        try await db.collection("quizzes")
            .document(id)
            .delete()
    }
}
