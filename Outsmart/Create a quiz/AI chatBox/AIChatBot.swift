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
                } //   End of stack
                
            } //   End of stack
            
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
                                    
                                )
                                
                            }
                        }
                    }
                }
            }
            
            
        } //   End of stack
        
    } //   End of stack
    
    //   Chat message model
    
    struct AIChatMessage: Identifiable { //   Start of stack
        
        var id = UUID()
        var text: String
        var isUser: Bool
        
    } //   End of stack
    
} //   End of stack

#Preview { //   Start of stack
    AIChatBot()
} //   End of stack
