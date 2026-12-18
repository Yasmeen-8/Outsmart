//
//  AIView.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-212-20 on 06/12/2026.
//

import SwiftUI

struct AIChatBot: View { //   Start of stack
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var prompt = ""
    @State private var messages: [AIChatMessage] = []
    
    @State private var generatedQuestions: [QuizQuestion] = []
    
    @State private var isLoading = false
    @State private var showGeneratedQuestions = false
    
    @State private var errorMessage = ""
    
    private let aiService = AIQuizService()
    
    //   Sends generated questions back to the CreatingAQuiz page
    var onAddedQuestions: ([QuizQuestion]) -> Void
    
    var body: some View { //   Start of stack
        
        VStack(spacing: 0){ //   Start of stack
            
            VStack(spacing: 0){ //   Start of stack
                
                //   Header
                ZStack{
                    Text("AI ChatBot")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.black)
                    
                    HStack{ //   Start of stack
                        
                        Button{
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 30))
                                .foregroundStyle(.black)
                        }
                        
                        Spacer()
                    }
                }  //   End of stack
                
                //   End of stack
                
                .padding(.horizontal, 25)
                .padding(.top, 45)
                .padding(.bottom, 20)
                
                //    Chat Area
                
                ScrollView {
                    
                    VStack(alignment: .leading, spacing: 15){
                        
                        if messages.isEmpty {
                            
                            Text("Hello! I'm your outsmart AI assistnat.")
                                .font(.system(size: 17))
                                .foregroundStyle(.gray)
                                .padding(.top, 20)
                            
                            Text("I can help you create quizzes or individual questions. Hust tell me what topic  you want!")
                                .font(.system(size: 15))
                                .foregroundStyle(.gray)
                        }
                        
                        ForEach(messages){ message in
                            
                            HStack{
                                if message.isUser{
                                    Spacer()
                                }
                                
                                Text(message.text)
                                    .font(.system(size: 16))
                                    .foregroundStyle(.black)
                                    .padding(14)
                                    .background(
                                        message.isUser
                                        ? Color.white
                                        : Color.white.opacity(0.65)
                                    )
                                
                                    .clipShape(RoundedRectangle(cornerRadius: 15)
                                    )
                                
                                if !message.isUser{
                                    Spacer()
                                }
                            }
                        }
                        
                        if isLoading{
                            
                            HStack(spacing: 10){
                                
                                ProgressView()
                                
                                Text("Generating")
                                    .font(.system(size: 15))
                                    .foregroundStyle(.gray)
                            }
                            
                            .padding(.vertical, 10)
                        }
                        
                        //   Generated questions{
                        
                        if showGeneratedQuestions{
                            
                            VStack(alignment: .leading, spacing: 15){
                                
                                Text("Generating Questions")
                                    .font(.system(size: 20, weight: .bold))
                                
                                ForEach(
                                    generatedQuestions.indices,
                                    id : \.self
                                ){ index in
                                    
                                    questionPreview(
                                        
                                        generatedQuestions[index],
                                        number: index + 1
                                    )
                                    
                                }
                                
                                Button{
                                    
                                    onAddedQuestions(generatedQuestions)
                                    dismiss()
                                } label: {
                                    
                                    Text("Add to my quiz")
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(AppColors.darkRed)
                                        .clipShape(Capsule())
                                }
                                
                                .padding(.top, 10)
                            }
                            
                            .padding(15)
                            .background(Color.white.opacity(0.7))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                    }
                    
                    .padding(.horizontal, 20)
                    .padding(.top, 15)
                }
                
                Spacer(minLength: 10)
                
                //   Error message
                
                if !errorMessage.isEmpty{
                    
                    Text(errorMessage)
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 25)
                        .padding(.bottom, 8)
                }
                
                //   Action buttons
                
                HStack(spacing: 10){
                    
                    Button{
                        generateQuiz()
                    } label: {
                        
                        Text("Make me a quiz")
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(AppColors.darkRed)
                            .clipShape(Capsule())
                    }
                    
                    .disabled(isLoading)
                    
                    Button{
                        generateQuestion()
                    }label: {
                        
                        Text("Make me a question")
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(AppColors.darkRed)
                            .clipShape(Capsule())
                    }
                    
                    .disabled(isLoading)
                }
                
                .padding(.horizontal, 2)
                
                //   Text input
                HStack{ //   Start of stack
                    
                    TextField(
                        "Ask ChatBot",
                        text: $prompt,
                        axis: .vertical
                    )
                    
                    .font(.system(size: 18))
                    .lineLimit(1...3)
                    .disabled(isLoading)
                    
                    Button{
                        generateQuestion()
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .foregroundStyle(AppColors.darkRed)
                            .font(.system(size: 20))
                    }
                    
                    .disabled(isLoading || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } //   End of stack
                
                .padding(18)
                .frame(minHeight: 75)
                .background(Color.white)
                .overlay{
                    
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(
                            Color.gray.opacity(0.4),
                            lineWidth: 1
                        )
                }
                
                .padding(.horizontal, 25)
                .padding(.top, 15)
                .padding(.bottom, 30)
                
                
            } //   End of stack
            
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.lightBeige)
            .clipShape(RoundedRectangle(cornerRadius: 90))
            .padding(.horizontal, 20)
            .padding(.vertical)
            
        } //   End of stack
        .padding(12)
        .background(AppColors.lightBeige)
        .ignoresSafeArea(edges: .bottom)
        
    } //   End of stack
    

    
    
    //   Question preview
    
    @ViewBuilder
    private func questionPreview( //   Start of stack
        _ question: QuizQuestion,
        number: Int
    ) -> some View{
        VStack(alignment: .leading,spacing: 10){
            
            Text("Question \(number)")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(AppColors.darkRed)
            
            Text(question.question)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.black)
            
            if question.type == .mcq || question.type == .maq {
                
                ForEach(
                    question.answers.indices,
                    id: \.self
                ){ index in
                    
                    VStack{
                        
                        Text(question.answers[index])
                            .font(.system(size: 14))
                        
                        Spacer()
                        
                        let isCorrect = question.type == .mcq
                        ? question.correctAnswer == index
                        : question.correctAnswers.contains(index)
                        
                        if isCorrect{
                            
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }
                    
                    .padding(10)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            } else{
                
                Text("Correct asnwer: \(question.correctText)")
                    .font(.system(size: 14))
                    .foregroundStyle(.green)
            }
        }
        
        .padding(12)
        .background(Color.white.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    } //   End of stack
    
    
    //   Generate quiz
    
    private func generateQuiz(){ //   Start of stack
        
        let userPrompt = prompt.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        
        guard !isLoading else {return}
        
        let finalPrompt = userPrompt.isEmpty
        ? "Generate a general knowledge quiz."
        : userPrompt
        
        prompt = ""
        
        Task{
            await requestQuiz(finalPrompt)
        }
    } //   End of stack
    
    
    //   Generate question
    
    
    private func generateQuestion() { //   Start of

        let userPrompt = prompt.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        // Stop if another request is already running
        guard !isLoading else {
            return
        }

        // Use a general question if the user leaves the prompt empty
        let finalPrompt = userPrompt.isEmpty
            ? "Generate a general knowledge question."
            : userPrompt

        prompt = ""

        Task {
            await requestQuestion(finalPrompt)
        }
    } //   End of stack
    
    
    //   Quiz request
    
    @MainActor
    private func requestQuiz(_ userPrompt: String) async{ //   Start of stack
        
        isLoading = true
        errorMessage = ""
        showGeneratedQuestions = false
        generatedQuestions = []
        
        messages.append(
            AIChatMessage(
                text: userPrompt,
                isUser: true
            )
        )
        
        do{
            
            let questions = try await aiService.generateQuiz(prompt: userPrompt)
            
            generatedQuestions = questions
            showGeneratedQuestions = true
            
            messages.append(
                AIChatMessage(
                    text: "I've generated \(questions.count) questions for your quiz! Review them below.",
                    isUser: false
                )
            )
            
        } catch{
            errorMessage = error.localizedDescription
            
            messages.append(
                AIChatMessage(
                    text: "Sorry, I couldn't generate your quiz. Please try again",
                    isUser: false
                )
            )
        }
        
        isLoading = false
    } //   End of stack
    
    //   Question request
    
    @MainActor
    private func requestQuestion(_ userPrompt: String) async { //   Start of stack
        
        isLoading = true
        errorMessage = ""
        showGeneratedQuestions = false
        generatedQuestions = []
        
        messages.append(
            AIChatMessage(
                text: userPrompt,
                isUser: true
            )
        )
        
        do{
            
            let questions = try await aiService.generateQuestions(prompt: userPrompt)
            
            generatedQuestions = questions
            showGeneratedQuestions = true
            
            messages.append(
                AIChatMessage(
                    text: "Here's your generated question! You can add it to your quiz below.",
                    isUser: false
                )
            )

        } catch{
            
            errorMessage = error.localizedDescription
            
            messages.append(
                AIChatMessage(
                    text: "Sorry, I couldn't generate your questions. Please try again",
                    isUser: false
                )
            )
        }
        
        isLoading = false
    } //   End of stack
        
} //   End of stack

 //   Chat message model
   
   struct AIChatMessage: Identifiable { //   Start of stack
       
       var id = UUID()
       var text: String
       var isUser: Bool
       
   } //   End of stack
#Preview { //   Start of stack
    AIChatBot{
        question in
        print("Generated \(question.count) questions")
    }
} //   End of stack
