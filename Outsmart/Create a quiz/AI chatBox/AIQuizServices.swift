//
//  AIQuizServices.swift
//  Outsmart
//
//   Created by Zaherah Kadhem on BP-36-212-20 on 06/12/2026.
//   This file is for handling the communication between the firebase and Gemini's response

import Foundation
import FirebaseAILogic


private struct AIQuestionResponse: Decodable {
    let type: String?
    let question: String?
    let answers: [String]?
    let correctAnswers: [Int]?
    let correctText: String?
    let openAnswer: Bool?
}

//  AI Quiz Service

final class AIQuizService {
    
    private let model: GenerativeModel
    
    // Initializer
    init() {
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        
        // Use the current Gemini Flash model.
        // JSON mode helps the AI return data that can be decoded.
        model = ai.generativeModel(
            modelName: "gemini-3.8-flash",
            generationConfig: GenerationConfig(
                responseMIMEType: "application/json"
            )
        )
    }
    
    //  Generate a complete quiz
    
    func generateQuiz(prompt: String) async throws -> [QuizQuestion] {
        
        let fullPrompt = """
        You are an AI quiz generator for an educational
        multiplayer quiz application called Outsmart.
        
        Generate exactly 5 questions based on this request:
        
        \(prompt)
        
        REQUIREMENTS:
        
        1. Use a mixture of mcq, maq and input questions.
        2. MCQ must have exactly one correct answer.
        3. MAQ must have at least two correct answers.
        4. Input questions must have a correctText answer.
        5. MCQ and MAQ must have exactly four answer options.
        6. Keep questions clear and educational.
        7. Use zero-based indexes for correctAnswers.
        8. For input questions, answers and correctAnswers must be empty arrays.
        9. For MCQ and MAQ, correctText must be an empty string.
        10. openAnswer must be false unless appropriate.
        
        Return ONLY a JSON array.
        
        Use this exact structure:
        
        [
          {
            "type": "mcq",
            "question": "Example question?",
            "answers": ["A", "B", "C", "D"],
            "correctAnswers": [0],
            "correctText": "",
            "openAnswer": false
          }
        ]
        
        Do not include Markdown or explanations.
        """
        
        return try await generateQuestions(
            from: fullPrompt,
            expectedCount: 5
        )
    }
    
    //  Generate one question
    
    func generateQuestions(prompt: String) async throws -> [QuizQuestion] {
        
        let fullPrompt = """
        You are an AI question generator for Outsmart.
        
        Generate exactly ONE quiz question based on:
        
        \(prompt)
        
        REQUIREMENTS:
        
        1. Choose mcq, maq or input.
        2. MCQ must have exactly one correct answer.
        3. MAQ must have at least two correct answers.
        4. Input must have a correctText answer.
        5. MCQ and MAQ must have exactly four answer options.
        6. Use zero-based indexes for correctAnswers.
        7. For input questions, answers and correctAnswers must be empty arrays.
        8. For MCQ and MAQ, correctText must be an empty string.
        9. openAnswer must be false unless appropriate.
        
        Return ONLY a JSON array containing one question.
        
        Use this exact structure:
        
        [
          {
            "type": "mcq",
            "question": "Example question?",
            "answers": ["A", "B", "C", "D"],
            "correctAnswers": [0],
            "correctText": "",
            "openAnswer": false
          }
        ]
        
        Do not include Markdown or explanations.
        """
        
        return try await generateQuestions(
            from: fullPrompt,
            expectedCount: 1
        )
    }
    
    //  Firebase request and JSON decoding
    
    private func generateQuestions(
        from prompt: String,
        expectedCount: Int
    ) async throws -> [QuizQuestion] {
        
        do {
            
            // Send the request to Gemini through Firebase.
            let response = try await model.generateContent(prompt)
            
            guard let responseText = response.text,
                  !responseText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                  ).isEmpty else {
                
                throw AIQuizError.emptyResponse
            }
            
            // Extract the JSON array in case the AI adds extra text.
            let jsonText = extractJSONArray(from: responseText)
            
            guard let jsonData = jsonText.data(using: .utf8) else {
                throw AIQuizError.invalidResponse
            }
            
            // Decode the JSON into our temporary AI response model.
            let decodedQuestions = try JSONDecoder().decode(
                [AIQuestionResponse].self,
                from: jsonData
            )
            
            guard !decodedQuestions.isEmpty else {
                throw AIQuizError.emptyResponse
            }
            
            // Check that Gemini returned the requested number.
            guard decodedQuestions.count == expectedCount else {
                throw AIQuizError.wrongQuestionCount
            }
            
            // Convert the AI response into your existing QuizQuestion model.
            return try decodedQuestions.map { item in
                
                guard let rawType = item.type,
                      let rawQuestion = item.question else {
                    throw AIQuizError.invalidQuestion
                }
                
                let questionText = rawQuestion.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                
                guard !questionText.isEmpty else {
                    throw AIQuizError.invalidQuestion
                }
                
                let answers = item.answers ?? []
                let correctIndexes = item.correctAnswers ?? []
                let correctText = item.correctText ?? ""
                
                let questionType: QuestionType
                
                // Convert the AI's string into your QuestionType enum.
                switch rawType.lowercased().trimmingCharacters(
                    in: .whitespacesAndNewlines
                ) {
                    
                case "mcq":
                    questionType = .mcq
                    
                case "maq":
                    questionType = .maq
                    
                case "input":
                    questionType = .input
                    
                default:
                    throw AIQuizError.invalidQuestionType
                }
                
                // Create a new question using your existing model.
                var newQuestion = QuizQuestion(type: questionType)
                
                newQuestion.question = questionText
                newQuestion.answers = answers
                newQuestion.correctText = correctText
                newQuestion.openAnswer = item.openAnswer ?? false
                
                // Validate the answers according to question type.
                switch questionType {
                    
                case .mcq:
                    
                    guard answers.count == 4,
                          correctIndexes.count == 1,
                          answers.indices.contains(correctIndexes[0]),
                          answers.allSatisfy({
                              !$0.trimmingCharacters(
                                in: .whitespacesAndNewlines
                              ).isEmpty
                          }) else {
                        
                        throw AIQuizError.invalidQuestion
                    }
                    
                    // MCQ has one correct answer.
                    newQuestion.correctAnswer = correctIndexes[0]
                    
                case .maq:
                    
                    let correctSet = Set(correctIndexes)
                    
                    guard answers.count == 4,
                          correctSet.count >= 2,
                          correctSet.allSatisfy({
                              answers.indices.contains($0)
                          }),
                          answers.allSatisfy({
                              !$0.trimmingCharacters(
                                in: .whitespacesAndNewlines
                              ).isEmpty
                          }) else {
                        
                        throw AIQuizError.invalidQuestion
                    }
                    
                    // MAQ can have multiple correct answers.
                    newQuestion.correctAnswers = correctSet
                    
                case .input:
                    
                    guard !correctText.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty else {
                        
                        throw AIQuizError.invalidQuestion
                    }
                }
                
                return newQuestion
            }
            
            
        } catch let error as AIQuizError {
            
            throw error
            
        } catch let error as GenerateContentError {
            
            // Print the actual Firebase AI Logic error.
            print("========== FIREBASE AI ERROR ==========")
            print("Error: \(error)")
            print("Description: \(error.localizedDescription)")
            
            // Check which Firebase error occurred.
            switch error {
                
            case .internalError(let underlying):
                
                print("INTERNAL ERROR:")
                print(underlying)
                print(underlying.localizedDescription)
                
            case .promptImageContentError(let underlying):
                
                print("PROMPT ERROR:")
                print(underlying)
                
            case .promptBlocked(let response):
                
                print("PROMPT WAS BLOCKED:")
                print(response)
                
            case .responseStoppedEarly(let reason, let response):
                
                print("RESPONSE STOPPED EARLY:")
                print("Reason: \(reason)")
                print("Response: \(response)")
            }
            
            print("=======================================")
            
            throw AIQuizError.generationFailed(
                error.localizedDescription
            )
            
        } catch {
            
            // Catch any other errors.
            print("OTHER GENERATION ERROR:")
            print(error)
            
            let nsError = error as NSError
            
            print("Domain: \(nsError.domain)")
            print("Code: \(nsError.code)")
            print("Details: \(nsError.userInfo)")
            
            throw AIQuizError.generationFailed(
                error.localizedDescription
            )
        }
    }
        
        // MARK: - Extract JSON
        
        private func extractJSONArray(from text: String) -> String {
            
            // Remove Markdown code formatting if Gemini adds it.
            let cleanedText = text
                .replacingOccurrences(
                    of: "```json",
                    with: "",
                    options: .caseInsensitive
                )
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Find the beginning and end of the JSON array.
            guard let firstBracket = cleanedText.firstIndex(of: "["),
                  let lastBracket = cleanedText.lastIndex(of: "]"),
                  firstBracket <= lastBracket else {
                
                return cleanedText
            }
            
            return String(cleanedText[firstBracket...lastBracket])
        }
    }
    
    //  Error handling
    
    private enum AIQuizError: LocalizedError {
        
        case emptyResponse
        case invalidResponse
        case invalidQuestionType
        case invalidQuestion
        case wrongQuestionCount
        case generationFailed(String)
        
        var errorDescription: String? {
            
            switch self {
                
            case .emptyResponse:
                return "The AI returned an empty response."
                
            case .invalidResponse:
                return "The AI response could not be read."
                
            case .invalidQuestionType:
                return "The AI generated an unsupported question type."
                
            case .invalidQuestion:
                return "One of the generated questions has invalid answers."
                
            case .wrongQuestionCount:
                return "The AI did not generate the required number of questions."
                
            case .generationFailed(let message):
                return "AI generation failed: \(message)"
            }
        }
    }

