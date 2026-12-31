//
//  AdminReports.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 29/12/2026.
//

import SwiftUI

struct AdminReports: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss

    @State private var reports: [SupportReport] = []
    @State private var feedback: [AppFeedback] = []

    @State private var showReports: Bool

    @State private var selectedReport: SupportReport?

    @State private var isLoading = false
    @State private var errorMessage = ""

    var previewOnly = false

    // Sets the initial tab when opening the reports and feedback page
    init(previewOnly: Bool = false, opensFeedback: Bool = false) {
        self.previewOnly = previewOnly
        _showReports = State(initialValue: !opensFeedback)
    }

    //  Functions

    // Returns to the admin homepage
    private func goBack() {

        dismiss()
    }


    // Retrieves the reports and feedback
    @MainActor
    private func loadData() async {

        guard !isLoading else {
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            reports = try await SupportService()
                .getPendingReports()

            feedback = try await SupportService()
                .getFeedback()

        } catch {

            errorMessage = error.localizedDescription
        }
    }


    // Opens the selected report
    private func openReport(
        report: SupportReport
    ) {

        selectedReport = report
    }


    //  Reusable UI Elements

    // Creates the Reports and Feedbacks tabs
    private func tabButton(
        title: String,
        reportsTab: Bool
    ) -> some View {

        Button {

            showReports = reportsTab

        } label: {

            //   Start of stack
            VStack(spacing: 8) {

                Text(title)
                    .font(.system(
                        size: 23,
                        weight: .semibold
                    ))
                    .foregroundStyle(.black)

                Rectangle()
                    .fill(
                        showReports == reportsTab
                        ? Color.black
                        : Color.clear
                    )
                    .frame(height: 1)

            }
            //   End of stack

            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }


    // Creates a row for every report
    private func reportRow(
        report: SupportReport
    ) -> some View {

        //   Start of stack
        VStack(spacing: 0) {

            Button {

                openReport(report: report)

            } label: {

                //   Start of stack
                HStack(spacing: 15) {

                    Image(
                        systemName: "person.crop.circle.fill"
                    )
                    .font(.system(size: 45))
                    .foregroundStyle(.black)


                    //   Start of stack
                    VStack(alignment: .leading, spacing: 6) {

                        Text(report.category)
                            .font(.system(
                                size: 18,
                                weight: .medium
                            ))
                            .foregroundStyle(.black)

                        Text(report.playerName)
                            .font(.system(size: 14))
                            .foregroundStyle(.gray)

                    }
                    //   End of stack

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 23))
                        .foregroundStyle(.black)

                }
                //   End of stack

                .padding(.horizontal, 20)
                .padding(.vertical, 15)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider()
                .overlay(Color.black)

        }
        //   End of stack
    }


    // Creates a card for every rating
    private func feedbackCard(
        item: AppFeedback
    ) -> some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 15) {

            //   Start of stack
            HStack(alignment: .top, spacing: 12) {

                Image(
                    systemName: "person.crop.circle.fill"
                )
                .font(.system(size: 45))
                .foregroundStyle(.black)


                //   Start of stack
                VStack(alignment: .leading, spacing: 5) {

                    Text("App Feedback")
                        .font(.system(
                            size: 20,
                            weight: .semibold
                        ))

                    Text(item.playerName)
                        .font(.system(size: 14))
                        .foregroundStyle(.gray)

                }
                //   End of stack

                Spacer()


                // Player's rating

                //   Start of stack
                HStack(spacing: 3) {

                    Text("\(item.rating)")
                        .font(.system(size: 20))
                        .foregroundStyle(.black)

                    Image(systemName: "star.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(
                            Color(hex: "#D6A800")
                        )

                }
                //   End of stack

            }
            //   End of stack


            // Player's optional feedback comment
            if !item.comment.isEmpty {

                Text(item.comment)
                    .font(.system(size: 16))
                    .foregroundStyle(.black)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )

            } else {

                Text("No comment provided.")
                    .font(.system(size: 14))
                    .foregroundStyle(.gray)
            }

        }
        //   End of stack

        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.pink)
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
        .padding(.horizontal, 20)
    }


    //  Main UI Elements

    var body: some View {

        //   Start of stack
        VStack(spacing: 15) {

            SupportHeader(
                title: "",
                onBack: goBack
            )


            // Reports and Feedbacks tabs

            //   Start of stack
            HStack(spacing: 35) {

                tabButton(
                    title: "Reports",
                    reportsTab: true
                )

                tabButton(
                    title: "Feedbacks",
                    reportsTab: false
                )

            }
            //   End of stack

            .padding(.horizontal, 35)


            ScrollView(showsIndicators: false) {

                //   Start of stack
                LazyVStack(spacing: showReports ? 0 : 20) {

                    // Loading indicator
                    if isLoading {

                        ProgressView("Loading...")
                            .padding(30)


                    // Error message
                    } else if !errorMessage.isEmpty {

                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .padding(20)

                        Button("Try Again") {

                            Task {
                                await loadData()
                            }
                        }
                        .foregroundStyle(AppColors.darkRed)


                    // Reports section
                    } else if showReports {

                        if reports.isEmpty {

                            Text("No pending reports.")
                                .foregroundStyle(.gray)
                                .padding(30)

                        } else {

                            ForEach(reports) { report in

                                reportRow(report: report)
                            }
                        }


                    // Feedbacks section
                    } else {

                        if feedback.isEmpty {

                            Text("No feedback has been submitted.")
                                .foregroundStyle(.gray)
                                .padding(30)

                        } else {

                            ForEach(feedback) { item in

                                feedbackCard(item: item)
                            }
                        }
                    }

                }
                //   End of stack

                .padding(.top, 10)
                .padding(.bottom, 20)
            }

            .refreshable {

                await loadData()
            }

        }
        //   End of stack

        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(
            AppColors.lightBeige.ignoresSafeArea()
        )
        .foregroundStyle(.black)
        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(.light)


        // Retrieves the data when the page opens
        .task {

            if !previewOnly {

                await loadData()
            }
        }


        // Opens the selected report
        .fullScreenCover(
            item: $selectedReport,
            onDismiss: {

                Task {
                    await loadData()
                }
            }
        ) { report in

            AdminReportDetail(report: report)
        }
    }
}


#Preview {
    AdminReports(previewOnly: true)
}
