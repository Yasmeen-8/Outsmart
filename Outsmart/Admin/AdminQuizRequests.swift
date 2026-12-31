//
//  AdminQuizRequests.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//


import SwiftUI
import FirebaseCore

//  Confirmation and Result Alerts

private enum QuizRequestAlert: Identifiable {

    case confirmation(QuizRequest, Bool)
    case message(String, String)

    var id: String {
        switch self {

        case .confirmation(let request, let approve):
            return "\(request.id)-\(approve)"

        case .message(let title, let message):
            return title + message
        }
    }
}


struct AdminQuizRequests: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss

    @State private var requests: [QuizRequest] = []
    @State private var searchText = ""
    @State private var selectedRequest: QuizRequest?

    @State private var isLoading = true
    @State private var isReviewing = false

    @State private var activeAlert: QuizRequestAlert?
    
    @State private var targetRequestID: String?
    
    // Allows opening a specific quiz request from a notification
    init(targetRequestID: String? = nil) {
        _targetRequestID = State(initialValue: targetRequestID)
    }


    //  Functions

    // Retrieves pending requests from Firebase
    @MainActor
    private func loadRequests() async {

        isLoading = true

        defer {
            isLoading = false
        }

        do {
            requests = try await QuizService().getPendingRequests()
            
            if let targetRequestID {
                self.targetRequestID = nil
                if let request = requests.first(where: { $0.id == targetRequestID }) {
                    viewQuiz(request: request)
                } else {
                    activeAlert = .message("Unavailable", "This quiz request has already been reviewed or is no longer available.")
                }
            }

        } catch {
            activeAlert = .message(
                "Error",
                error.localizedDescription
            )
        }
    }


    // Searches by quiz title or player name
    private func searchRequests() -> [QuizRequest] {

        if searchText.isEmpty {
            return requests
        }

        return requests.filter {

            $0.quiz.title.localizedCaseInsensitiveContains(searchText)
            ||
            $0.playerName.localizedCaseInsensitiveContains(searchText)
        }
    }


    // Returns to the requests list or Admin Home
    private func goBack() {

        if selectedRequest != nil {
            selectedRequest = nil
        } else {
            dismiss()
        }
    }


    // Opens the selected quiz preview
    private func viewQuiz(request: QuizRequest) {

        selectedRequest = request
    }


    // Displays the approval confirmation
    private func confirmApprove(request: QuizRequest) {

        activeAlert = .confirmation(request, true)
    }


    // Displays the discard confirmation
    private func confirmDiscard(request: QuizRequest) {

        activeAlert = .confirmation(request, false)
    }


    // Approves or rejects the selected request
    @MainActor
    private func reviewRequest(
        request: QuizRequest,
        approve: Bool,
        rejectionReason: String = ""
    ) async {

        guard !isReviewing else {
            return
        }

        isReviewing = true

        defer {
            isReviewing = false
        }

        do {

            if approve {

                try await QuizService().approveRequest(
                    request: request
                )

            } else {

                try await QuizService().discardRequest(
                    request: request,
                    reason: rejectionReason
                )
            }

            // Removes the request from the pending list
            requests.removeAll {

                $0.id == request.id
            }

            selectedRequest = nil

            // Displays the result
            activeAlert = .message(
                "Success",
                approve
                ? "Quiz has been approved and published."
                : "Quiz rejected. Feedback has been sent to the player."
            )

        } catch {

            activeAlert = .message(
                "Error",
                error.localizedDescription
            )
        }
    }


    // Displays confirmation and result popups
    @ViewBuilder
    private func makePopup(
        _ item: QuizRequestAlert
    ) -> some View {

        switch item {

        case .confirmation(let request, let approve):

            // Approval confirmation
            if approve {

                CustomPopup(
                    title: "Approve Quiz",
                    message: "Are you sure you want to approve and publish this quiz?",
                    primaryButtonText: "Approve",
                    secondaryButtonText: "Cancel",

                    primaryAction: {

                        activeAlert = nil

                        Task {

                            await reviewRequest(
                                request: request,
                                approve: true
                            )
                        }
                    },

                    secondaryAction: {

                        activeAlert = nil
                    }
                )

            } else {

                // Rejection reason popup
                QuizRejectionPopup(

                    onConfirm: { reason in

                        activeAlert = nil

                        Task {

                            await reviewRequest(
                                request: request,
                                approve: false,
                                rejectionReason: reason
                            )
                        }
                    },

                    onCancel: {

                        activeAlert = nil
                    }
                )
            }

        // Success and error popups
        case .message(let title, let message):

            CustomPopup(
                title: title,
                message: message,
                primaryButtonText: "OK",

                primaryAction: {

                    activeAlert = nil
                }
            )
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
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }


    // Creates a row for each pending request
    private func requestRow(
        request: QuizRequest
    ) -> some View {

        VStack(spacing: 0) {

            HStack(spacing: 8) {

                // Quiz information
                VStack(alignment: .leading, spacing: 5) {

                    Text(request.quiz.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black)
                        .lineLimit(2)

                    Text(request.playerName)
                        .font(.system(size: 12))
                        .foregroundStyle(.gray)
                }

                Spacer(minLength: 5)

                // Approve button
                actionButton(
                    title: "Approve",
                    color: AppColors.darkRed
                ) {
                    confirmApprove(request: request)
                }
                .frame(width: 72)

                // Discard button
                actionButton(
                    title: "Discard",
                    color: AppColors.grayishPurple
                ) {
                    confirmDiscard(request: request)
                }
                .frame(width: 72)

                // Opens the quiz preview
                Button {
                    viewQuiz(request: request)
                } label: {

                    Image(systemName: "chevron.right")
                        .font(.system(size: 23))
                        .foregroundStyle(.black)
                }
                .accessibilityLabel("Preview quiz")
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 5)

            Divider()
        }
    }


    // Creates a read-only question preview
    private func questionCard(
        question: QuizQuestion,
        number: Int
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("Question \(number):")
                .font(.system(size: 14))

            Text(question.question)
                .font(.system(size: 16, weight: .semibold))

            Text("Answers:")
                .font(.system(size: 14))
                .foregroundStyle(.gray)
                .padding(.top, 8)

            // MCQ answers
            if question.type == .mcq {

                ForEach(question.answers.indices, id: \.self) { index in

                    HStack {

                        Text(question.answers[index])
                            .font(.system(size: 15))

                        Spacer()

                        Image(
                            systemName:
                                question.correctAnswer == index
                                ? "circle.fill"
                                : "circle"
                        )
                        .font(.system(size: 19))
                    }
                    .padding(.vertical, 4)
                }

            // MAQ answers
            } else if question.type == .maq {

                ForEach(question.answers.indices, id: \.self) { index in

                    HStack {

                        Text(question.answers[index])
                            .font(.system(size: 15))

                        Spacer()

                        Image(
                            systemName:
                                question.correctAnswers.contains(index)
                                ? "checkmark.square.fill"
                                : "square"
                        )
                        .font(.system(size: 19))
                    }
                    .padding(.vertical, 4)
                }

            // Written or open answers
            } else if question.type == .input {

                Text(
                    question.openAnswer
                    ? "(Open answer)"
                    : question.correctText
                )
                .font(.system(size: 15, weight: .medium))
            }
        }
        .foregroundStyle(.black)
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay {

            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.5), lineWidth: 1)
        }
    }


    // MARK: - Pending Requests UI

    private var pendingRequestsPage: some View {

        VStack(spacing: 12) {

            // Pending requests title and search bar
            HStack(spacing: 10) {

                Text("Pending Requests")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.black)

                Spacer(minLength: 0)

                HStack(spacing: 6) {

                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.gray)

                    TextField(
                        "Search requests",
                        text: $searchText
                    )
                    .font(.system(size: 17))
                }
                .padding(10)
                .frame(maxWidth: 360)
                .background(AppColors.darkBeige)
                .clipShape(Capsule())
            }

            Rectangle()
                .fill(Color.black)
                .frame(height: 1)

            // List of pending quiz requests
            ScrollView(showsIndicators: false) {

                LazyVStack(spacing: 0) {

                    if isLoading {

                        ProgressView("Loading requests...")
                            .padding(30)

                    } else if searchRequests().isEmpty {

                        Text(
                            searchText.isEmpty
                            ? "No pending quiz requests."
                            : "No matching requests."
                        )
                        .foregroundStyle(.gray)
                        .padding(30)

                    } else {

                        ForEach(searchRequests()) { request in

                            requestRow(request: request)
                        }
                    }
                }
            }
            .refreshable {
                if !isLoading && !isReviewing {
                    await loadRequests()
                }
            }
        }
    }


    //  Quiz Preview UI

    // Displays the selected quiz request
    private func quizPreview(
        request: QuizRequest
    ) -> some View {

        AdminQuizPreview(
            quiz: request.quiz,
            playerName: request.playerName,
            showHeader: false,
            onApprove: {

                confirmApprove(request: request)
            },
            onDiscard: {

                confirmDiscard(request: request)
            }
        )
    }


    //  Main UI Elements

    var body: some View {

        VStack(spacing: 20) {

            // Page header
            ZStack {

                Text(
                    selectedRequest == nil
                    ? "Quiz requests"
                    : "Quiz preview"
                )
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(.black)

                HStack {

                    Button(action: goBack) {

                        Image(systemName: "chevron.left")
                            .font(.system(size: 28))
                            .foregroundStyle(.black)
                    }

                    Spacer()
                }
            }
            .padding(.top, 15)
            .padding(.bottom, 10)

            // Switches between the two pages
            if let request = selectedRequest {

                quizPreview(request: request)

            } else {

                pendingRequestsPage
            }

            if isReviewing {

                ProgressView("Processing request...")
                    .padding(10)
            }
        }
        .padding(.horizontal, 15)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.lightBeige.ignoresSafeArea())
        .preferredColorScheme(.light)
        .navigationBarBackButtonHidden(true)
        .disabled(isReviewing)

        // Loads requests when the page opens
        .task {
            await loadRequests()
        }

        // Displays confirmations and results
        //   Prevents interaction with the page while a popup is open

        .allowsHitTesting(activeAlert == nil)

        //   Displays confirmations and results

        .overlay {

            if let item = activeAlert {
                makePopup(item)
            }
        }
    }
}


#Preview {
    if FirebaseApp.app() == nil {
        FirebaseApp.configure()
    }

    return AdminQuizRequests()
        .environment(ThemeViewModel())
}
