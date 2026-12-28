
//
//  CreatingAQuiz.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-16 on 01/12/2026.
//

import SwiftUI

struct CreatingAQuiz: View {
    
    @Environment(\.dismiss) private var dismiss

    @State private var isSubmitting = false
    @State private var showSubmissionAlert = false
    @State private var submissionMessage = ""
    @State private var submissionSuccessful = false
    
    //  Variable that stores the corresponding data inputted or chosed by the user
    
    @State private var quiztitle = ""
    @State private var selectedCategory = ""
    @State private var selectedDifficulty = ""
    @State private var timerEnabled = true
    @State private var timerValue = 5
    @State private var questions: [QuizQuestion] = []
    @State private var showAIChatbot = false
    
    var body: some View {

        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()

            ScrollView(showsIndicators: true) {

                VStack(spacing: 25) {

                    // HEADER
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.backward")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.black)
                                .padding(10)
                        }

                        Spacer()

                        Text("Create a quiz")
                            .font(.title)
                            .fontWeight(.semibold)

                        Spacer()

                        Button {
                            showAIChatbot = true
                        } label: {
                            Image(systemName: "brain.fill")
                                .font(.system(size: 28))
                                .padding(10)
                        }
                        .foregroundStyle(.black)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                    // TITLE
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Title")
                            .font(.headline)

                        TextField("Quiz title", text: $quiztitle)
                            .padding()
                            .frame(height: 55)
                            .background(Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color.gray, lineWidth: 1)
                            )
                    }
                    .padding(.horizontal, 25)

                    // CATEGORY AND DIFFICULTY
                    HStack(alignment: .top, spacing: 25) {

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Category")
                                .font(.title2)

                            Menu {
                                Button("General Knowledge") {
                                    selectedCategory = "General Knowledge"
                                }
                                Button("Mathematics") {
                                    selectedCategory = "Mathematics"
                                }
                                Button("History") {
                                    selectedCategory = "History"
                                }
                                Button("Geography") {
                                    selectedCategory = "Geography"
                                }
                                Button("Science") {
                                    selectedCategory = "Science"
                                }
                                Button("Technology") {
                                    selectedCategory = "Technology"
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "star.circle.fill")
                                    Text(selectedCategory.isEmpty ? "Select" : selectedCategory)
                                    Image(systemName: "chevron.down")
                                }
                                .foregroundStyle(.black)
                            }
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Difficulty")
                                .font(.title2)

                            Menu {
                                Button("Easy") {
                                    selectedDifficulty = "Easy"
                                }
                                Button("Hard") {
                                    selectedDifficulty = "Hard"
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "star.circle.fill")
                                    Text(selectedDifficulty.isEmpty ? "Select" : selectedDifficulty)
                                    Image(systemName: "chevron.down")
                                }
                                .foregroundStyle(.black)
                            }
                        }
                    }
                    .padding(.horizontal, 25)

                    // ADD QUESTION BUTTONS
                    HStack(spacing: 15) {

                        Button {
                            questions.append(makeQuestion(type: .mcq))
                        } label: {
                            Label("Add MCQ", systemImage: "plus.circle.fill")
                        }

                        Button {
                            questions.append(makeQuestion(type: .input))
                        } label: {
                            Label("Add Input", systemImage: "plus.circle.fill")
                        }

                        Button {
                            questions.append(makeQuestion(type: .maq))
                        } label: {
                            Label("Add MAQ", systemImage: "plus.circle.fill")
                        }
                    }
                    .font(.system(size: 14))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 12)
                    .background(Color.gray.opacity(0.25))
                    .clipShape(Capsule())

                    // QUESTIONS
                    ForEach(questions.indices, id: \.self) { index in

                        VStack(alignment: .leading, spacing: 12) {

                            HStack {
                                Text("Question \(index + 1):")
                                    .font(.headline)

                                Spacer()

                                if questions[index].type == .input {
                                    Text("Input question")
                                        .font(.caption)
                                }
                            }

                            TextField(
                                "Question",
                                text: $questions[index].question
                            )
                            .padding()
                            .background(Color.white)
                            .overlay {
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color.gray, lineWidth: 1)
                            }

                            if questions[index].type == .mcq {

                                Text("Answers:")
                                    .font(.subheadline)

                                VStack(spacing: 8) {
                                    ForEach(
                                        questions[index].answers.indices,
                                        id: \.self
                                    ) { optionIndex in

                                        HStack {
                                            TextField(
                                                "Answer \(optionIndex + 1)",
                                                text: $questions[index].answers[optionIndex]
                                            )
                                            .padding(8)
                                            .background(Color.white)

                                            Button {
                                                questions[index].correctAnswer = optionIndex
                                            } label: {
                                                Image(
                                                    systemName: questions[index].correctAnswer == optionIndex
                                                    ? "largecircle.fill.circle"
                                                    : "circle"
                                                )
                                                .foregroundStyle(AppColors.darkRed)
                                            }
                                        }
                                    }
                                }

                            } else if questions[index].type == .maq {

                                Text("Answers:")
                                    .font(.subheadline)

                                VStack(spacing: 8) {
                                    ForEach(
                                        questions[index].answers.indices,
                                        id: \.self
                                    ) { optionIndex in

                                        HStack {
                                            TextField(
                                                "Answer \(optionIndex + 1)",
                                                text: $questions[index].answers[optionIndex]
                                            )
                                            .padding(8)
                                            .background(Color.white)

                                            Button {
                                                if questions[index].correctAnswers.contains(optionIndex) {
                                                    questions[index].correctAnswers.remove(optionIndex)
                                                } else {
                                                    questions[index].correctAnswers.insert(optionIndex)
                                                }
                                            } label: {
                                                Image(
                                                    systemName: questions[index].correctAnswers.contains(optionIndex)
                                                    ? "checkmark.square.fill"
                                                    : "square"
                                                )
                                                .foregroundStyle(AppColors.darkRed)
                                            }
                                        }
                                    }
                                }

                            } else if questions[index].type == .input {

                                Text("Correct answer:")
                                    .font(.subheadline)

                                TextField(
                                    "Answer",
                                    text: $questions[index].correctText
                                )
                                .padding(10)
                                .background(Color.white)

                                Toggle(
                                    "Open Answer",
                                    isOn: $questions[index].openAnswer
                                )
                                .tint(AppColors.darkRed)
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal, 20)
                    }

                    // TIMER AND SAVE BUTTONS
                    VStack(spacing: 15) {

                        HStack {
                            Text("Set Timer")
                                .font(.title3)

                            Spacer()

                            if timerEnabled {
                                HStack(spacing: 5) {
                                    Text("\(timerValue)")
                                        .font(.system(size: 30))
                                        .bold()

                                    Stepper("", value: $timerValue, in: 1...60)
                                        .labelsHidden()
                                        .fixedSize()
                                }
                            }

                            Toggle("", isOn: $timerEnabled)
                                .labelsHidden()
                                .fixedSize()
                                .tint(AppColors.darkRed)
                        }
                        .padding(.vertical, 10)

                        Divider()
                            .overlay(Color.black)

                        HStack(spacing: 15) {

                            Button {
                                // Will add functionality later
                            } label: {
                                Text("Save")
                                    .font(.title3)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 18)
                                    .background(AppColors.darkRed)
                                    .clipShape(Capsule())
                            }

                            Button {
                                Task {
                                    await sendForApproval()
                                }
                            } label: {

                                Text(isSubmitting ? "Sending..." : "Send for Approval")
                                    .font(.title3)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 18)
                                    .background(AppColors.darkRed)
                                    .clipShape(Capsule())
                            }
                            .disabled(isSubmitting || submissionSuccessful)
                        }

                        Divider()
                            .overlay(Color.black)
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $showAIChatbot) {
            AIChatBot { newQuestion in
                questions.append(contentsOf: newQuestion)
                
                
            }
           
            .alert(
                submissionSuccessful ? "Quiz Submitted" : "Error",
                isPresented: $showSubmissionAlert
            ) {
                Button("OK") {
                    if submissionSuccessful {
                        dismiss()
                    }
                }
            } message: {
                Text(submissionMessage)
            }

            
        }
        
        
    }

    
    
    //   Creates a new question and makes sure MCQ and MAQ questions have four answer options
    
    private func makeQuestion(type: QuestionType) -> QuizQuestion{
        
        var newQuestion = QuizQuestion(type: type)
        
        if type == .mcq || type == .maq{
            
            //   Add missing options if the question starts with fewer than 4
            
            let missingOptions = max(0, 4 - newQuestion.answers.count)
            
            newQuestion.answers.append(
                contentsOf: Array(
                    repeating: "",
                    count: missingOptions
                )
            )
        }
        
        return newQuestion
    }
    
    // Sends the created quiz to the admin
    @MainActor
    private func sendForApproval() async {

        guard !isSubmitting, !submissionSuccessful else {
            return
        }

        // Validates the quiz details
        guard !quiztitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty,
              !selectedCategory.isEmpty,
              !selectedDifficulty.isEmpty,
              !questions.isEmpty else {

            submissionMessage = "Please complete all quiz details."
            showSubmissionAlert = true
            return
        }

        // Validates the questions and answers
        for question in questions {

            guard !question.question.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty else {
                submissionMessage = "Please complete all questions."
                showSubmissionAlert = true
                return
            }

            if question.type == .mcq || question.type == .maq {

                guard question.answers.count >= 2,
                      question.answers.allSatisfy({
                          !$0.trimmingCharacters(
                              in: .whitespacesAndNewlines
                          ).isEmpty
                      }) else {

                    submissionMessage = "Please complete all answer options."
                    showSubmissionAlert = true
                    return
                }
            }

            if question.type == .mcq {

                guard question.answers.indices.contains(
                    question.correctAnswer
                ) else {
                    submissionMessage = "Please select a correct MCQ answer."
                    showSubmissionAlert = true
                    return
                }
            }

            if question.type == .maq {

                guard question.correctAnswers.count >= 2,
                      question.correctAnswers.allSatisfy({
                          question.answers.indices.contains($0)
                      }) else {

                    submissionMessage = "Please select at least two correct answers for MAQ questions."
                    showSubmissionAlert = true
                    return
                }
            }

            if question.type == .input && !question.openAnswer {

                guard !question.correctText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty else {
                    submissionMessage = "Please enter the correct written answer."
                    showSubmissionAlert = true
                    return
                }
            }
        }

        isSubmitting = true

        defer {
            isSubmitting = false
        }

        // Creates a quiz using the existing structure
        let quiz = AdminQuizItem(
            title: quiztitle,
            category: selectedCategory,
            difficulty: selectedDifficulty,
            timerEnabled: timerEnabled,
            timerValue: timerValue,
            questions: questions
        )

        do {
            try await QuizService().submitQuizRequest(quiz: quiz)

            submissionSuccessful = true
            submissionMessage = "Your quiz has been sent for approval."
            showSubmissionAlert = true

        } catch {

            submissionMessage = error.localizedDescription
            showSubmissionAlert = true
        }
    }
    
}

#Preview {
    CreatingAQuiz()
}

