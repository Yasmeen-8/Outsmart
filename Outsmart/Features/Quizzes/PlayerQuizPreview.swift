//
//  PlayerQuizPreview.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-08 on 30/12/2026.
//

import SwiftUI

struct PlayerQuizPreview: View {

    // Variables

    @Environment(\.dismiss) private var dismiss
    @Environment(ThemeViewModel.self) private var themeViewModel

    let quiz: AdminQuizItem

    @State private var showConfirmation = false
    @State private var showResult = false
    @State private var isSubmitting = false
    @State private var submissionSuccessful = false
    @State private var resultMessage = ""

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    // Functions

    // Returns to My Quizzes
    private func goBack() {

        dismiss()
    }

    // Sends the saved quiz to the admin
    @MainActor
    private func sendForApproval() async {

        guard !isSubmitting else {
            return
        }

        isSubmitting = true

        defer {
            isSubmitting = false
        }

        do {

            try await PlayerQuizService().submitQuiz(
                quiz: quiz
            )

            submissionSuccessful = true

            resultMessage = "Your quiz was submitted successfully."

            showResult = true

        } catch {

            submissionSuccessful = false
            resultMessage = error.localizedDescription
            showResult = true
        }
    }

    // Returns the correct answer symbol
    private func answerSymbol(
        question: QuizQuestion,
        index: Int
    ) -> String {

        if question.type == .mcq {

            return question.correctAnswer == index
                ? "circle.fill"
                : "circle"

        } else {

            return question.correctAnswers.contains(index)
                ? "checkmark.square.fill"
                : "square"
        }
    }

    // Reusable UI elements

    // Displays the selected question and its answers
    private func questionCard(
        question: QuizQuestion,
        number: Int
    ) -> some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 12) {

            Text("Question \(number):")
                .font(.system(size: 16))

            Text(question.question)
                .font(.system(size: 17, weight: .semibold))
                .padding(.horizontal, 5)

            Text("Answers:")
                .font(.system(size: 15))
                .foregroundStyle(theme.secondaryText)
                .padding(.top, 15)
                .padding(.horizontal, 5)

            // MCQ and MAQ answers
            if question.type == .mcq ||
                question.type == .maq {

                ForEach(
                    question.answers.indices,
                    id: \.self
                ) { index in

                    //   Start of stack
                    HStack {

                        Text(question.answers[index])
                            .font(.system(
                                size: 16,
                                weight: .semibold
                            ))

                        Spacer()

                        Image(
                            systemName: answerSymbol(
                                question: question,
                                index: index
                            )
                        )
                        .font(.system(size: 21))

                    }
                    //   End of stack

                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
            }

            // Written and open answers
            if question.type == .input {

                Text(
                    question.openAnswer
                    ? "(Open answer)"
                    : question.correctText
                )
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 5)
                .padding(.bottom, 10)
            }

        }
        //   End of stack

        .foregroundStyle(theme.bodyText)
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme == .light
            ? Color.white
            : theme.surface
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay {

            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.5), lineWidth: 1)
        }
    }

    // Main UI elements

    var body: some View {

        //   Start of stack
        ZStack {

            theme.background
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 20) {

                // Header

                //   Start of stack
                ZStack {

                    Text("Quiz preview")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(theme.bodyText)

                    //   Start of stack
                    HStack {

                        Button(action: goBack) {

                            Image(systemName: "chevron.left")
                                .font(.system(size: 28))
                                .foregroundStyle(theme.bodyText)
                        }

                        Spacer()

                    }
                    //   End of stack

                }
                //   End of stack

                .padding(.top, 15)
                .padding(.bottom, 10)

                // Quiz title

                Text(
                    quiz.title.isEmpty
                    ? "Untitled Quiz"
                    : quiz.title
                )
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.bodyText)

                // Question cards

                ScrollView(showsIndicators: false) {

                    //   Start of stack
                    LazyVStack(spacing: 16) {

                        ForEach(
                            quiz.questions.indices,
                            id: \.self
                        ) { index in

                            questionCard(
                                question: quiz.questions[index],
                                number: index + 1
                            )
                        }

                        if quiz.questions.isEmpty {

                            Text("This quiz has no questions.")
                                .foregroundStyle(theme.secondaryText)
                                .padding()
                        }

                    }
                    //   End of stack

                    .padding(1)
                    .padding(.bottom, 10)
                }

                // Send for Approval button

                Button {

                    showConfirmation = true

                } label: {

                    Text(
                        isSubmitting
                        ? "Sending..."
                        : "Send for Approval"
                    )
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(theme.buttonText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(theme.primary)
                    .clipShape(Capsule())
                }

                .padding(.horizontal, 25)
                .padding(.bottom, 10)
                .disabled(isSubmitting)

            }
            //   End of stack

            .padding(.horizontal, 15)
            .disabled(
                showConfirmation ||
                showResult ||
                isSubmitting
            )

            // Submission confirmation popup
            if showConfirmation {

                CustomPopup(
                    title: "Submit Quiz?",
                    message: "Are you sure you want to send this quiz for approval?",
                    primaryButtonText: "Submit",
                    secondaryButtonText: "Cancel",

                    primaryAction: {

                        showConfirmation = false

                        Task {

                            await sendForApproval()
                        }
                    },

                    secondaryAction: {

                        showConfirmation = false
                    }
                )
            }

            // Submission result popup
            else if showResult {

                CustomPopup(
                    title: submissionSuccessful
                        ? "Quiz Submitted"
                        : "Error",

                    message: resultMessage,
                    primaryButtonText: "Confirm",

                    primaryAction: {

                        showResult = false

                        if submissionSuccessful {

                            dismiss()
                        }
                    }
                )
            }

        }
        //   End of stack

        .navigationBarBackButtonHidden(true)
    }
}

#Preview {

    PlayerQuizPreview(
        quiz: AdminQuizItem(
            title: "Math Quiz",
            category: "Mathematics",
            difficulty: "Easy",
            timerEnabled: true,
            timerValue: 5,
            questions: []
        )
    )
    .environment(ThemeViewModel())
}
