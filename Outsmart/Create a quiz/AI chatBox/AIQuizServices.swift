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
        
        // JSON mode helps the AI return data that can be decoded.
        model = ai.generativeModel(
            modelName: "gemini-3.5-flash-lite",
            generationConfig: GenerationConfig(
                responseMIMEType: "application/json"
            )
        )
    }
    
    // Generate a complete quiz
    func generateQuiz(prompt: String) async throws -> [QuizQuestion] {

        let count = requestedQuestionCount(
            in: prompt,
            defaultCount: 10
        )

        return try await generateRequestedQuestions(
            prompt: prompt,
            count: count
        )
    }

    // Generate questions based on the user's request
    func generateQuestions(prompt: String) async throws -> [QuizQuestion] {

        let count = requestedQuestionCount(
            in: prompt,
            defaultCount: 1
        )

        return try await generateRequestedQuestions(
            prompt: prompt,
            count: count
        )
    }

    // Detect how many questions the user requested
    private func requestedQuestionCount(
        in prompt: String,
        defaultCount: Int
    ) -> Int {

        let text = prompt.lowercased()

        // Recognize numbers written as words
        let numberWords = [
            "one", "two", "three", "four", "five",
            "six", "seven", "eight", "nine", "ten",
            "eleven", "twelve", "thirteen", "fourteen",
            "fifteen", "sixteen", "seventeen",
            "eighteen", "nineteen", "twenty"
        ]

        // Detect requests such as "5 questions" or "five math questions"
        let pattern = #"\b([0-9]+|"#
            + numberWords.joined(separator: "|")
            + #")\b(?:[\s-]+[a-z]+){0,3}[\s-]+(?:questions?|mcqs?|maqs?)\b"#

        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(
               in: text,
               range: NSRange(text.startIndex..<text.endIndex, in: text)
           ),
           let range = Range(match.range(at: 1), in: text) {

            let numberText = String(text[range])

            // If the number is written using digits
            if let number = Int(numberText) {
                return number
            }

            // If the number is written using words
            if let index = numberWords.firstIndex(of: numberText) {
                return index + 1
            }
        }

        // Generate 10 questions if the user requests a quiz
        // or multiple questions without specifying an amount
        if text.range(
            of: #"\b(quiz|quizzes|questions|mcqs|maqs)\b"#,
            options: .regularExpression
        ) != nil {
            return 10
        }

        // Use the default if no amount is specified
        return defaultCount
    }

    // Prepare the AI prompt using the requested number of questions
    private func generateRequestedQuestions(
        prompt: String,
        count: Int
    ) async throws -> [QuizQuestion] {

        guard (1...30).contains(count) else {
            throw AIQuizError.generationFailed(
                "Please request between 1 and 30 questions."
            )
        }

        let fullPrompt = """
        You are an AI quiz generator for an educational
        multiplayer quiz application called Outsmart.

        Generate exactly \(count) questions based on the
        following user request:

        \(prompt)

        REQUIREMENTS:

        1. Generate exactly \(count) different questions.
        2. Follow the topic and difficulty requested by the user.
        3. Use the requested question type if specified.
           Otherwise, choose from mcq, maq and input questions.
        4. MCQ must have exactly one correct answer.
        5. MAQ must have at least two correct answers.
        6. Input questions must have a correctText answer.
        7. MCQ and MAQ must have exactly four answer options.
        8. Keep questions clear and educational.
        9. Use zero-based indexes for correctAnswers.
        10. For input questions, answers and correctAnswers
            must be empty arrays.
        11. For MCQ and MAQ, correctText must be an empty string.
        12. openAnswer must be false unless appropriate.

        Return ONLY a JSON array containing exactly
        \(count) question objects.

        Each question must follow this structure:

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

        The example above shows the structure of one question.
        Repeat the structure for all \(count) questions.

        Do not include Markdown or explanations.
        """

        return try await generateQuestions(
            from: fullPrompt,
            expectedCount: count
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

