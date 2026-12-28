//
//  AdminQuizPreview.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-212-03 on 28/12/2026.
//  Displays the selected quiz for the admin to review.
//

import SwiftUI

struct AdminQuizPreview: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss

    // Stores the selected quiz
    let quiz: AdminQuizItem

    var playerName: String? = nil

    var showHeader = true

    var onApprove: (() -> Void)? = nil
    var onDiscard: (() -> Void)? = nil


    //  Functions

    // Returns to the previous page
    private func goBack() {

        dismiss()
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


    //  Reusable UI Elements

    // Creates the Approve and Discard buttons
    private func actionButton(
        title: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }


    // Creates a card for each question
    private func questionCard(
        question: QuizQuestion,
        number: Int
    ) -> some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 12) {

            // Question number
            Text("Question \(number):")
                .font(.system(size: 16))
                .foregroundStyle(.black)

            // Question text
            Text(question.question)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 5)

            Text("Answers:")
                .font(.system(size: 15))
                .foregroundStyle(.gray)
                .padding(.top, 15)
                .padding(.horizontal, 5)


            // Displays MCQ and MAQ answers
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
                            .foregroundStyle(.black)

                        Spacer()

                        Image(
                            systemName: answerSymbol(
                                question: question,
                                index: index
                            )
                        )
                        .font(.system(size: 21))
                        .foregroundStyle(.black)

                    }
                    //   End of stack

                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
            }


            // Displays written and open answers
            if question.type == .input {

                Text(
                    question.openAnswer
                    ? "(Open answer)"
                    : question.correctText
                )
                .font(.system(
                    size: 16,
                    weight: .semibold
                ))
                .foregroundStyle(.black)
                .padding(.horizontal, 5)
                .padding(.bottom, 10)
            }

        }
        //   End of stack

        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay {

            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    Color.gray.opacity(0.5),
                    lineWidth: 1
                )
        }
    }


    //  Main UI Elements

    var body: some View {

        //   Start of stack
        VStack(spacing: 20) {

            // Page header
            if showHeader {

                //   Start of stack
                ZStack {

                    Text("Quiz preview")
                        .font(.system(
                            size: 26,
                            weight: .bold
                        ))
                        .foregroundStyle(.black)

                    //   Start of stack
                    HStack {

                        Button(action: goBack) {

                            Image(systemName: "chevron.left")
                                .font(.system(size: 28))
                                .foregroundStyle(.black)
                        }

                        Spacer()

                    }
                    //   End of stack
                }
                //   End of stack

                .padding(.top, 15)
                .padding(.bottom, 10)
            }


            // Selected quiz information

            //   Start of stack
            VStack(spacing: 5) {

                Text(quiz.title)
                    .font(.system(
                        size: 20,
                        weight: .semibold
                    ))
                    .foregroundStyle(.black)

                // Displays player name for quiz requests
                if let playerName = playerName {

                    Text(playerName)
                        .font(.system(size: 14))
                        .foregroundStyle(.gray)
                }

            }
            //   End of stack


            // Displays all questions from the selected quiz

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
                            .foregroundStyle(.gray)
                            .padding()
                    }

                }
                //   End of stack

                .padding(1)
                .padding(.bottom, 10)
            }


            // Only displays these buttons for quiz requests

            if let onApprove = onApprove,
               let onDiscard = onDiscard {

                //   Start of stack
                HStack(spacing: 15) {

                    actionButton(
                        title: "Approve",
                        color: AppColors.darkRed,
                        action: onApprove
                    )

                    actionButton(
                        title: "Discard",
                        color: AppColors.grayishPurple,
                        action: onDiscard
                    )

                }
                //   End of stack

                .padding(.horizontal, 25)
                .padding(.bottom, 10)
            }

        }
        //   End of stack

        .padding(.horizontal, showHeader ? 15 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.lightBeige.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    AdminQuizPreview(
        quiz: AdminQuizItem(
            title: "Quiz Preview",
            category: "",
            difficulty: "",
            timerEnabled: false,
            timerValue: 0,
            questions: []
        )
    )
}
