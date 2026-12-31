//
//  AdminFeedbackInboxView.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//

import SwiftUI

struct AdminFeedbackInboxView: View {

    // Variables

    @Environment(\.dismiss) private var dismiss

    @State private var feedbackList: [AdminFeedbackMessage] = []
    @State private var selectedFeedback: AdminFeedbackMessage?

    @State private var feedbackToDelete: AdminFeedbackMessage?

    @State private var isLoading = true
    @State private var isDeleting = false
    @State private var errorMessage = ""

    private let feedbackService = AdminFeedbackService()

    // Functions

    // Retrieves the player's received feedback
    @MainActor
    private func loadFeedback() async {

        isLoading = true

        defer {
            isLoading = false
        }

        do {

            feedbackList = try await feedbackService.getFeedback()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // Opens the selected feedback
    private func viewFeedback(
        feedback: AdminFeedbackMessage
    ) {

        selectedFeedback = feedback
    }

    // Displays the delete confirmation
    private func confirmDelete(
        feedback: AdminFeedbackMessage
    ) {

        feedbackToDelete = feedback
    }

    // Deletes the selected feedback
    @MainActor
    private func deleteFeedback(
        feedback: AdminFeedbackMessage
    ) async {

        guard !isDeleting else {
            return
        }

        isDeleting = true

        defer {
            isDeleting = false
        }

        do {

            try await feedbackService.deleteFeedback(
                id: feedback.id
            )

            feedbackList.removeAll {

                $0.id == feedback.id
            }

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // Returns to Settings
    private func goBack() {

        dismiss()
    }

    // Reusable UI elements

    // Creates a row for each feedback message
    private func feedbackRow(
        feedback: AdminFeedbackMessage
    ) -> some View {

        //   Start of stack
        VStack(spacing: 0) {

            //   Start of stack
            HStack(spacing: 10) {

                // Feedback information

                //   Start of stack
                VStack(alignment: .leading, spacing: 6) {

                    Text(feedback.title)
                        .font(.system(
                            size: 16,
                            weight: .semibold
                        ))
                        .lineLimit(2)

                    Text(feedback.feedbackType)
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.darkRed)

                    Text(
                        feedback.createdAt.formatted(
                            date: .abbreviated,
                            time: .omitted
                        )
                    )
                    .font(.system(size: 12))
                    .foregroundStyle(.gray)

                }
                //   End of stack

                Spacer(minLength: 5)

                // Delete button
                Button {

                    confirmDelete(feedback: feedback)

                } label: {

                    Text("Delete")
                        .font(.system(
                            size: 14,
                            weight: .medium
                        ))
                        .foregroundStyle(.white)
                        .frame(width: 65, height: 32)
                        .background(AppColors.darkRed)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                // Feedback preview button
                Button {

                    viewFeedback(feedback: feedback)

                } label: {

                    Image(systemName: "chevron.right")
                        .font(.system(size: 22))
                        .foregroundStyle(.black)
                }
                .accessibilityLabel("View feedback")

            }
            //   End of stack

            .padding(.horizontal, 12)
            .padding(.vertical, 14)

            Divider()
                .overlay(Color.gray.opacity(0.3))

        }
        //   End of stack
    }

    // Main UI elements

    var body: some View {

        //   Start of stack
        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 15) {

                // Page header
                SupportHeader(
                    title: "Help & Support",
                    onBack: goBack
                )

                Text("Received Feedback")
                    .font(.system(
                        size: 20,
                        weight: .semibold
                    ))
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )

                Divider()
                    .overlay(Color.black)

                // Feedback list
                ScrollView(showsIndicators: false) {

                    //   Start of stack
                    LazyVStack(spacing: 0) {

                        if isLoading {

                            ProgressView()
                                .padding(.top, 40)

                        } else if feedbackList.isEmpty {

                            Text("No feedback received yet.")
                                .foregroundStyle(.gray)
                                .padding(.top, 40)

                        } else {

                            ForEach(feedbackList) { feedback in

                                feedbackRow(
                                    feedback: feedback
                                )
                            }
                        }

                    }
                    //   End of stack

                }
                .refreshable {

                    await loadFeedback()
                }

            }
            //   End of stack

            .foregroundStyle(.black)
            .padding(.horizontal, 15)
            .disabled(
                feedbackToDelete != nil ||
                !errorMessage.isEmpty ||
                isDeleting
            )

            // Delete confirmation popup
            if let feedback = feedbackToDelete {

                SupportPopup(
                    title: "Delete Feedback?",
                    message: "Are you sure you want to delete this feedback?",

                    onConfirm: {

                        feedbackToDelete = nil

                        Task {

                            await deleteFeedback(
                                feedback: feedback
                            )
                        }
                    },

                    onCancel: {

                        feedbackToDelete = nil
                    }
                )
            }

            // Error popup
            else if !errorMessage.isEmpty {

                SupportPopup(
                    title: "Error",
                    message: errorMessage,

                    onConfirm: {

                        errorMessage = ""
                    }
                )
            }

        }
        //   End of stack

        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(.light)

        // Loads feedback when the page opens
        .task {

            await loadFeedback()
        }

        // Opens the selected feedback preview
        .fullScreenCover(
            item: $selectedFeedback
        ) { feedback in

            AdminFeedbackDetailView(
                feedback: feedback
            )
        }
    }
}

#Preview {

    AdminFeedbackInboxView()
}
