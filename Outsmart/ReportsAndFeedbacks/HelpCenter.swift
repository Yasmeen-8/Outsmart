//
//  HelpCenter.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 29/12/2026.
//


import SwiftUI

struct HelpCenter: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss

    @State private var rating = 0
    @State private var feedbackComment = ""

    @State private var selectedProblem = ""
    @State private var reportMessage = ""

    @State private var isSubmitting = false
    @State private var popupTitle: String? = nil
    @State private var popupMessage = ""


    // Available problem categories
    private let problems = [

        "Create quiz not working",
        "Friend request not sending",
        "Quizzes not loading",
        "Not receiving notifications",
        "App freezing",
        "Login problem",
        "Other"
    ]


    //  Functions

    // Returns to the settings page
    private func goBack() {

        dismiss()
    }


    // Displays the corresponding popup
    private func showPopup(
        title: String,
        message: String = ""
    ) {

        popupTitle = title
        popupMessage = message
    }


    // Submits the player's rating
    @MainActor
    private func submitRating() async {

        guard !isSubmitting else {
            return
        }

        isSubmitting = true

        defer {
            isSubmitting = false
        }

        do {

            try await SupportService().submitRating(
                rating: rating,
                comment: feedbackComment
            )

            // Clears the submitted information
            rating = 0
            feedbackComment = ""

            showPopup(
                title: "Thank you for your feedback!",
                message: "Your rating has been submitted."
            )

        } catch {

            showPopup(
                title: "Error",
                message: error.localizedDescription
            )
        }
    }


    // Submits the player's report
    @MainActor
    private func submitReport() async {

        guard !isSubmitting else {
            return
        }

        isSubmitting = true

        defer {
            isSubmitting = false
        }

        do {

            try await SupportService().submitReport(
                category: selectedProblem,
                message: reportMessage
            )

            // Clears the submitted information
            selectedProblem = ""
            reportMessage = ""

            showPopup(
                title: "Your report was submitted.",
                message: "An administrator will review your report."
            )

        } catch {

            showPopup(
                title: "Error",
                message: error.localizedDescription
            )
        }
    }


    //  Reusable UI Elements

    // Creates the submission buttons
    private func submitButton(
        title: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: 220)
                .frame(height: 44)
                .background(AppColors.lightRed)
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
        }
        .disabled(isSubmitting)
    }


    // Creates the rating section
    private var ratingSection: some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 20) {

            Text("Rate the app")
                .font(.system(size: 23, weight: .semibold))


            //   Start of stack
            VStack(spacing: 20) {

                // Rating stars

                //   Start of stack
                HStack(spacing: 10) {

                    ForEach(1...5, id: \.self) { star in

                        Button {

                            rating = star

                        } label: {

                            Image(
                                systemName: star <= rating
                                ? "star.fill"
                                : "star"
                            )
                            .font(.system(size: 33))
                            .foregroundStyle(
                                star <= rating
                                ? Color.yellow
                                : Color.black
                            )
                            .frame(maxWidth: .infinity)
                        }
                        .accessibilityLabel(
                            "\(star) star rating"
                        )
                    }

                }
                //   End of stack


                // Optional feedback text box
                SupportTextBox(
                    text: $feedbackComment,
                    placeholder: "Tell us what you think (Optional)",
                    height: 100
                )


                // Submit rating button
                submitButton(title: "Submit Rating") {

                    Task {
                        await submitRating()
                    }
                }

            }
            //   End of stack

            .padding(18)
            .background(AppColors.lightBlue)
            .clipShape(
                RoundedRectangle(cornerRadius: 20)
            )

        }
        //   End of stack
    }


    // Creates the report section
    private var reportSection: some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 20) {

            Text("Report a problem")
                .font(.system(size: 23, weight: .semibold))


            //   Start of stack
            VStack(spacing: 16) {

                // Problem selection menu
                Menu {

                    ForEach(problems, id: \.self) { problem in

                        Button(problem) {

                            selectedProblem = problem
                        }
                    }

                } label: {

                    //   Start of stack
                    HStack {

                        Text(
                            selectedProblem.isEmpty
                            ? "Choose your problem..."
                            : selectedProblem
                        )
                        .font(.system(size: 16))
                        .foregroundStyle(.black)

                        Spacer()

                        Image(systemName: "chevron.down")
                            .foregroundStyle(.black)

                    }
                    //   End of stack

                    .padding(15)
                    .background(Color.white)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 15)
                    )
                }


                // Problem description
                SupportTextBox(
                    text: $reportMessage,
                    placeholder: "Describe your problem...",
                    height: 110
                )


                // Submit report button
                submitButton(title: "Submit Report") {

                    Task {
                        await submitReport()
                    }
                }

            }
            //   End of stack

            .padding(17)
            .background(AppColors.lightBlue)
            .clipShape(
                RoundedRectangle(cornerRadius: 20)
            )

        }
        //   End of stack
    }


    //  Main UI Elements

    var body: some View {

        //   Start of stack
        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()


            //   Start of stack
            VStack(spacing: 20) {

                // Page header
                SupportHeader(
                    title: "Help Center",
                    onBack: goBack
                )

                Divider()
                    .overlay(Color.black)


                ScrollView(showsIndicators: false) {

                    //   Start of stack
                    VStack(spacing: 35) {

                        ratingSection

                        reportSection

                        if isSubmitting {

                            ProgressView()
                        }

                    }
                    //   End of stack

                    .padding(.horizontal, 25)
                    .padding(.vertical, 15)
                }

            }
            //   End of stack

            .foregroundStyle(.black)
            .disabled(
                isSubmitting || popupTitle != nil
            )


            // Displays a confirmation or error popup
            if let popupTitle = popupTitle {

                SupportPopup(
                    title: popupTitle,
                    message: popupMessage,
                    onConfirm: {

                        self.popupTitle = nil
                    }
                )
            }

        }
        //   End of stack

        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(.light)
    }
}


// Shared header for support pages

struct SupportHeader: View {

    let title: String
    let onBack: () -> Void

    var body: some View {

        //   Start of stack
        ZStack {

            Text(title)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.black)


            //   Start of stack
            HStack {

                Button(action: onBack) {

                    Image(systemName: "chevron.left")
                        .font(.system(size: 28))
                        .foregroundStyle(.black)
                }

                Spacer()

            }
            //   End of stack

        }
        //   End of stack

        .padding(.horizontal, 20)
        .padding(.vertical, 20)
    }
}


// Shared text box for support pages

struct SupportTextBox: View {

    @Binding var text: String

    let placeholder: String

    var height: CGFloat = 100

    var body: some View {

        //   Start of stack
        ZStack(alignment: .topLeading) {

            TextEditor(text: $text)
                .scrollContentBackground(.hidden)
                .foregroundStyle(.black)
                .font(.system(size: 16))
                .padding(8)

            if text.isEmpty {

                Text(placeholder)
                    .font(.system(size: 15))
                    .foregroundStyle(.gray.opacity(0.7))
                    .padding(.horizontal, 13)
                    .padding(.top, 16)
                    .allowsHitTesting(false)
            }

        }
        //   End of stack

        .frame(height: height)
        .background(Color.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 15)
        )
    }
}


// Shared popup for support pages

struct SupportPopup: View {

    let title: String

    var message = ""

    let onConfirm: () -> Void

    var onCancel: (() -> Void)? = nil


    // Creates the popup buttons
    private func popupButton(
        title: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 45)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }


    var body: some View {

        //   Start of stack
        ZStack {

            Color.black.opacity(0.3)
                .ignoresSafeArea()


            //   Start of stack
            VStack(spacing: 20) {

                Text(title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)


                if !message.isEmpty {

                    Text(message)
                        .font(.system(size: 15))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                }


                //   Start of stack
                HStack(spacing: 15) {

                    if let onCancel = onCancel {

                        popupButton(
                            title: "Cancel",
                            color: AppColors.lightBlue,
                            action: onCancel
                        )
                    }

                    popupButton(
                        title: "Confirm",
                        color: AppColors.darkRed,
                        action: onConfirm
                    )

                }
                //   End of stack

                .frame(
                    maxWidth: onCancel == nil
                    ? 180 : .infinity
                )

            }
            //   End of stack

            .padding(25)
            .frame(maxWidth: 320)
            .background(Color(hex: "#E7E7E7"))
            .clipShape(
                RoundedRectangle(cornerRadius: 28)
            )
            .padding(.horizontal, 25)

        }
        //   End of stack
    }
}


#Preview {
    HelpCenter()
}
