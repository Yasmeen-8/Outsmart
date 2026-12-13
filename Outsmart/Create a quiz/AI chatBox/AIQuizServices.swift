//
//  AIQuizServices.swift
//  Outsmart
//
//   Created by Zaherah Kadhem on BP-36-212-20 on 06/12/2026.
//   This file is for handling the communication between the firebase and Gemini's response

import Foundation
import FirebaseAILogic

//   AI question structure

struct AIQuestionResponse : Decodable { //  Start of stack
    
    var type: String
    var question: String
    var answers: [String]
    var correctAnswers: [Int]
    var correctText: String
    var openAnswer: Bool
    
}//   End of stack


//   AI quiz service

class AIQuizService { //  Start of stack
    
    private let model: GenerativeModel
    
    
    //  Initilizer
    init() {
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        
        model = ai.generativeModel(modelName: "gemini-2.5-flash")
    }
    //   End of stack
    
    //  Generating a quiz
    
    func generateQuiz(prompt: String) async throws -> [QuizQuestion]{ //  Start of stack
        
        let fullPrompt = """
        You are an AI quiz generator for an educational
        multiplayer quiz application called Outsmart.
        
        Generate 5 quiz questions based on this request:
        
        \(prompt)
        
        Requirements:
        
        1. Generate a mixture of MCQ, MAQ and Input questions.
        2. MCQ must have exactly one correct answer.
        3. MAQ must have at least two correct answers.
        4. Input questions must have a correctText answer.
        5. MCQ and MAQ must have four answer options.
        6. Keep questions clear and educational.
        
        Return ONLY a valid JSON array.
        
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
        
        IMPORTANT:
        - type must be mcq, maq or input.
        - correctAnswers uses zero-based indexes.
        - Do not include Markdown or explanations.
        """
        
        return try await generateQuestions(from: fullPrompt)
        
    }//   End of stack
    
    func generateQuestions(prompt: String) async throws -> [QuizQuestion]{ //   Start of stack
        
        let fullPrompt = """
        You are an AI question generator for Outsmart.
        
        Generate exactly ONE quiz question based on:
        
        \(prompt)
        
        Requirements:
        
        - Choose the most suitable type: mcq, maq or input.
        - MCQ has exactly one correct answer.
        - MAQ has at least two correct answers.
        - Input has a correctText answer.
        - MCQ and MAQ must have four answer options.
        
        Return ONLY a valid JSON array containing one object.
        
        Use this structure:
        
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
        
        IMPORTANT:
        - correctAnswers uses zero-based indexes.
        - Do not include Markdown or explanations.
        """
        
        return try await generateQuestions(from: fullPrompt)
    }//   End of stack
    
    
    //   Firebase request
    
    private func generateQuestions(from prompt: String) async throws -> [QuizQuestion]{ //   start of stack
        
        let response = try await model.generateContent(prompt)
        
        guard let responsetext = response.text else {//   Start of stack
            throw AIQuizError.emptyResponse
        }
        
        //   Remove markdwn formatting id Gemini adds it.
        let cleanedText = responsetext
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let jsonData = cleanedText.data(using: .utf8) else{
            throw AIQuizError.invalidResponse
        }//   End of stack
        
        let decodedQuestions = try JSONDecoder().decode([AIQuestionResponse].self, from: jsonData)
        
        guard !decodedQuestions.isEmpty else {//   Start of stack
            throw AIQuizError.emptyResponse
        }//   End of stack
        
        
        return try decodedQuestions.map { item in //   Start of stack
            
            let questionType: QuestionType
            
            switch item.type.lowercased() {
                
            case "mcq":
                questionType = .mcq
                
            case "maq":
                questionType = .maq
                
            case "input":
                questionType = .input
                
            default:
                throw AIQuizError.invalidQuestionType
            }
            
            var newQuestion = QuizQuestion(type: questionType)
            
            newQuestion.question = item.question
            newQuestion.answers = item.answers
            newQuestion.correctText = item.correctText
            newQuestion.openAnswer = item.openAnswer
            
            switch questionType{
                
            case .mcq:
                guard item.answers.count == 4,
                      let correct = item.correctAnswers.first,
                      item.correctAnswers.count == 1,
                      item.answers.indices.contains(correct) else{
                    throw AIQuizError.invalidQuestion
                }
                
                newQuestion.correctAnswer = correct
                
            case .maq:
                
                let correctSet = Set(item.correctAnswers)
                
                guard item.answers.count == 4,
                      correctSet.count >= 2,
                      correctSet.allSatisfy({
                          item.answers.indices.contains($0)
                      }) else {
                    throw AIQuizError.invalidQuestion
                }
                
                newQuestion.correctAnswers = correctSet
                
            case .input:
                
                guard !item.correctText.isEmpty else {
                    throw AIQuizError.invalidQuestion
                }
            }
                return newQuestion
            }
        }
    }//   End of stack
    
    
    //   Errors
    enum AIQuizError: LocalizedError {//   Start of stack
        
        case emptyResponse
        case invalidResponse
        case invalidQuestionType
        case invalidQuestion
        
        var errorDescription: String? {
            
            switch self {
                
            case .emptyResponse:
                return "The AI returned an empty response."
                
            case .invalidResponse:
                return "The AI returned an invalid response."
                
            case .invalidQuestionType:
                return "The AI generated an unsupported question type."
                
            case .invalidQuestion:
                return "One of the generated questions has invalid answers."
                
            }
        }
        
    }//   End of stack


 
    
    

