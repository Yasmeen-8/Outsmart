//
//  AdminFeedbackDetailView.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//

import SwiftUI

struct AdminFeedbackDetailView: View {

    // Variables

    @Environment(\.dismiss) private var dismiss

    // Stores the selected feedback
    let feedback: AdminFeedbackMessage

    // Functions

    // Returns to the feedback list
    private func goBack() {

        dismiss()
    }

    // Reusable UI elements

    // Displays the feedback message
    private var feedbackCard: some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 20) {

            // Feedback title
            Text(feedback.title)
                .font(.system(
                    size: 22,
                    weight: .bold
                ))

            // Feedback type
            Text(feedback.feedbackType)
                .font(.system(size: 15))
                .foregroundStyle(AppColors.darkRed)

            Divider()

            Text(
                feedback.kind == "quizRejection"
                ? "Rejection reason:"
                : "Admin feedback:"
            )
            .font(.system(
                size: 17,
                weight: .semibold
            ))

            // Feedback message
            Text(feedback.message)
                .font(.system(size: 17))
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )

            Divider()

            //   Start of stack
            HStack(spacing: 10) {

                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 35))

                Text("Outsmart Admin")
                    .font(.system(size: 14))

                Spacer()

                Text(
                    feedback.createdAt.formatted(
                        date: .abbreviated,
                        time: .shortened
                    )
                )
                .font(.system(size: 12))
                .foregroundStyle(.gray)
                .multilineTextAlignment(.trailing)

            }
            //   End of stack

        }
        //   End of stack

        .padding(22)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.pink)
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    // Main UI elements

    var body: some View {

        //   Start of stack
        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 20) {

                SupportHeader(
                    title: "Feedback",
                    onBack: goBack
                )

                Divider()
                    .overlay(Color.black)

                ScrollView(showsIndicators: false) {

                    feedbackCard
                        .padding(25)
                }

            }
            //   End of stack

            .foregroundStyle(.black)

        }
        //   End of stack

        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(.light)
    }
}

#Preview {

    AdminFeedbackDetailView(
        feedback: AdminFeedbackMessage(
            id: "preview",
            kind: "quizRejection",
            sourceID: "previewQuiz",
            title: "Math Quiz",
            message: "Please review the correct answers for questions 2 and 5.",
            createdAt: Date()
        )
    )
}
