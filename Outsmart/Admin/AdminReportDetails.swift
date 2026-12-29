//
//  AdminReportDetails.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 29/12/2026.
//


import SwiftUI

struct AdminReportDetail: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss

    // Stores the selected report
    let report: SupportReport

    @State private var reply = ""
    @State private var isWorking = false

    @State private var showDiscardConfirmation = false

    @State private var popupTitle: String? = nil
    @State private var popupMessage = ""

    @State private var reviewSuccessful = false


    //  Functions

    // Returns to the reports page
    private func goBack() {

        dismiss()
    }


    // Saves the admin's feedback or discards the report
    @MainActor
    private func reviewReport(
        discard: Bool
    ) async {

        guard !isWorking else {
            return
        }

        isWorking = true

        defer {
            isWorking = false
        }

        do {

            try await SupportService().reviewReport(
                reportID: report.id,
                reply: discard ? nil : reply
            )

            reviewSuccessful = true

            popupTitle = discard
                ? "Report discarded."
                : "Feedback successfully submitted."

            popupMessage = discard
                ? ""
                : "Your response has been saved."

        } catch {

            reviewSuccessful = false

            popupTitle = "Error"

            popupMessage = error.localizedDescription
        }
    }


    //  Reusable UI Elements

    // Displays the selected report
    private var reportCard: some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 25) {

            // Report category
            Text(report.category)
                .font(.system(
                    size: 20,
                    weight: .bold
                ))


            // Player's report description
            Text(report.message)
                .font(.system(size: 16))
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )


            // Player information and submission date

            //   Start of stack
            HStack(spacing: 10) {

                Image(
                    systemName: "person.crop.circle.fill"
                )
                .font(.system(size: 43))
                .foregroundStyle(.black)

                Text(report.playerName)
                    .font(.system(size: 15))

                Spacer()

                Text(
                    report.createdAt.formatted(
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

        .padding(20)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.pink)
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }


    // Creates action buttons
    private func actionButton(
        title: String,
        color: Color,
        textColor: Color,
        width: CGFloat,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(
                    size: 17,
                    weight: .medium
                ))
                .foregroundStyle(textColor)
                .frame(width: width, height: 45)
                .background(color)
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
        }
        .disabled(isWorking)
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
                    title: "Report",
                    onBack: goBack
                )

                Divider()
                    .overlay(Color.black)


                ScrollView(showsIndicators: false) {

                    //   Start of stack
                    VStack(spacing: 20) {

                        // Selected report
                        reportCard


                        // Admin's feedback text box
                        SupportTextBox(
                            text: $reply,
                            placeholder: "Type feedback...",
                            height: 180
                        )


                        // Submit feedback button

                        //   Start of stack
                        HStack {

                            Spacer()

                            actionButton(
                                title: isWorking
                                    ? "Processing..."
                                    : "Submit Feedback",

                                color: AppColors.lightBlue,
                                textColor: .black,
                                width: 190
                            ) {

                                Task {

                                    await reviewReport(
                                        discard: false
                                    )
                                }
                            }

                        }
                        //   End of stack


                        // Discard report button

                        //   Start of stack
                        HStack {

                            Spacer()

                            actionButton(
                                title: "Discard",
                                color: AppColors.darkRed,
                                textColor: .white,
                                width: 140
                            ) {

                                showDiscardConfirmation = true
                            }

                        }
                        //   End of stack

                    }
                    //   End of stack

                    .padding(25)
                }

            }
            //   End of stack

            .foregroundStyle(.black)
            .disabled(
                isWorking ||
                showDiscardConfirmation ||
                popupTitle != nil
            )


            // Discard confirmation popup
            if showDiscardConfirmation {

                SupportPopup(
                    title: "Are you sure you want to discard this report?",
                    onConfirm: {

                        showDiscardConfirmation = false

                        Task {

                            await reviewReport(
                                discard: true
                            )
                        }
                    },
                    onCancel: {

                        showDiscardConfirmation = false
                    }
                )

            }


            // Success or error popup
            else if let popupTitle = popupTitle {

                SupportPopup(
                    title: popupTitle,
                    message: popupMessage,
                    onConfirm: {

                        self.popupTitle = nil

                        if reviewSuccessful {

                            dismiss()
                        }
                    }
                )
            }

        }
        //   End of stack

        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(.light)
    }
}


#Preview {

    AdminReportDetail(
        report: SupportReport(
            id: "preview",
            playerID: "previewPlayer",
            playerName: "Maria",
            category: "Create quiz not working",
            message: "I am unable to create a new quiz.",
            createdAt: Date()
        )
    )
}
