//
//  NotificationsView.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import SwiftUI
import FirebaseCore

struct NotificationsView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var newNotificationIDs: Set<String> = []
    @State private var isCheckingNotification = false
    @State private var showFriendRequests = false
    @State private var showFriendProfile = false
    @State private var targetRequestID: String? = nil
    @State private var unavailableRequestMessage: String? = nil
    @State private var selectedPlayer: PublicProfile? = nil
    @State private var friendshipViewModel = FriendshipViewModel()

    @State private var friendToRemove: PublicProfile? = nil
    @State private var isRemovingFriend = false
    @State private var showErrorToast = false
    @State private var errorToastMessage = ""
    @State private var errorToastTask: Task<Void, Never>? = nil

    @State private var selectedReport: SupportReport? = nil
    @State private var showFeedbackPage = false
    @State private var selectedQuizNotification: Notification? = nil

    // Private game invitation
    private struct GameInvitation: Identifiable {
        let id: String
        let code: String
    }

    @State private var selectedGameInvitation: GameInvitation?

    @State private var showCategorySuggestions = false
    @State private var categoryViewModel = CategoryViewModel()

    private let friendshipService = FriendshipService()

    let notificationViewModel: NotificationViewModel

    @Binding var selectedNotification: Notification?

    // Allows the page to receive a selected notification from a banner
    init(notificationViewModel: NotificationViewModel, selectedNotification: Binding<Notification?> = .constant(nil)) {
        self.notificationViewModel = notificationViewModel
        self._selectedNotification = selectedNotification
    }

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Notifications received during the current visit
    private var newNotifications: [Notification] {
        return notificationViewModel.notifications.filter {
            newNotificationIDs.contains($0.id)
        }
    }

    // Notifications not included in the new notifications section
    private var olderNotifications: [Notification] {
        return notificationViewModel.notifications.filter {
            !newNotificationIDs.contains($0.id)
        }
    }

    // Used to detect newly received unread notifications
    private var unreadNotificationIDs: Set<String> {
        return Set(notificationViewModel.notifications.filter { !$0.isRead }.map { $0.id })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    // Header
                    ZStack(alignment: .trailing) {
                        Text("Notifications")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(theme.text)
                            .frame(maxWidth: .infinity, alignment: .center)

                        if auth.player != nil && auth.admin == nil {
                            NavigationLink {
                                NotificationSettingsView()
                                    .environment(notificationViewModel)
                            } label: {
                                Image(systemName: "gearshape")
                                    .font(.system(size: 34))
                                    .foregroundStyle(theme.text)
                                    .frame(width: 44, height: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Notification Settings")
                        }
                    }

                    // Loading state
                    if notificationViewModel.isLoading {
                        CustomLoadingView(isFullScreen: true)

                    // Error state
                    } else if !notificationViewModel.errorMessage.isEmpty {
                        VStack(spacing: 15) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 40))
                                .foregroundStyle(theme.text)

                            Text("Unable to load notifications.")
                                .font(.system(size: 16))
                                .foregroundStyle(theme.text)
                                .multilineTextAlignment(.center)

                            CustomButton(title: "Retry") {
                                if let userID = auth.userID {
                                    notificationViewModel.stopListening()
                                    notificationViewModel.startListening(userID: userID, usesPlayerPreferences: auth.admin == nil)

                                    Task {
                                        await notificationViewModel.openNotificationsPage()
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Empty state
                    } else if notificationViewModel.notifications.isEmpty {
                        VStack(spacing: 15) {
                            Image(systemName: "bell.slash")
                                .font(.system(size: 45))
                                .foregroundStyle(theme.text)

                            Text("No Notifications")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(theme.text)

                            Text("Your notifications will appear here.")
                                .font(.system(size: 15))
                                .foregroundStyle(theme.secondaryText)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Notifications list
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                if !newNotifications.isEmpty {
                                    newNotificationsHeader

                                    notificationList(notifications: newNotifications)

                                    Rectangle()
                                        .fill(theme.border.opacity(0.4))
                                        .frame(height: 1)
                                        .padding(.bottom, 10)
                                }

                                notificationList(notifications: olderNotifications)
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                .adaptiveContent(maxWidth: AdaptiveLayout.wideContentMaxWidth)
                .padding(.top, 30)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .tint(theme.text)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)

            // Opens the related friend request
            .navigationDestination(isPresented: $showFriendRequests) {
                FriendRequestsView(targetRequestID: targetRequestID, unavailableRequestMessage: unavailableRequestMessage)
            }

            // Opens the category suggestions page
            .navigationDestination(isPresented: $showCategorySuggestions) {
                CategorySuggestionsView(viewModel: categoryViewModel)
            }

            // Opens the related player's profile
            .navigationDestination(isPresented: $showFriendProfile) {
                if let player = selectedPlayer {
                    FriendProfileView(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in friendToRemove = selectedPlayer })
                        .allowsHitTesting(friendToRemove == nil && !isRemovingFriend)
                        .overlay {
                            unfriendPopup
                        }
                        .overlay {
                            if isRemovingFriend {
                                CustomLoadingView(isFullScreen: true)
                            }
                        }
                        .overlay(alignment: .top) {
                            friendshipToast
                        }
                        .task(id: auth.player?.id) {
                            await friendshipViewModel.initializeFriendshipData(auth: auth)
                        }
                        .onDisappear {
                            friendshipViewModel.stopListening()
                        }
                }
            }

            // Shows loading while checking the related notification
            .allowsHitTesting(!isCheckingNotification)
            .overlay {
                if isCheckingNotification {
                    CustomLoadingView(isFullScreen: true)
                }
            }

            // Displays notification errors
            .overlay(alignment: .top) {
                if showErrorToast {
                    CustomToast(message: errorToastMessage, icon: "xmark.circle.fill", textColor: theme.buttonText, backgroundColor: theme.primary)
                        .padding(.horizontal, 25)
                        .padding(.top, 10)
                        .allowsHitTesting(false)
                }
            }

            // Opens the specific report
            .fullScreenCover(item: $selectedReport) { report in
                AdminReportDetail(report: report)
            }

            // Opens the feedback section
            .fullScreenCover(isPresented: $showFeedbackPage) {
                AdminReports(opensFeedback: true)
            }

            // Opens the specific quiz request
            .fullScreenCover(item: $selectedQuizNotification) { notification in
                AdminQuizRequests(targetRequestID: notification.relatedID)
            }

            // Opens the invited private game
            .fullScreenCover(item: $selectedGameInvitation) { invitation in
                PrivateGameConnection(initialJoinCode: invitation.code)
            }

            // Handles notifications selected from in-app banners
            .task(id: selectedNotification?.id) {
                guard let notification = selectedNotification else { return }

                switch notification.type {
                case .friendRequest:
                    await handleFriendRequestNotification(notification: notification)

                case .friendRequestAccepted:
                    await handleAcceptedRequestNotification(notification: notification)

                case .gameInvite:
                    await handleGameInvitation(notification: notification)

                case .playerReport, .quizReport, .feedback, .quizPublishRequest, .categorySuggestion:
                    await handleAdminNotification(notification: notification)

                default:
                    break
                }

                if selectedNotification?.id == notification.id {
                    selectedNotification = nil
                }
            }

            // Initializes the notifications page
            .task {
                newNotificationIDs = unreadNotificationIDs
                await notificationViewModel.openNotificationsPage()
            }

            // Includes newly received notifications in the new section
            .onChange(of: unreadNotificationIDs) { _, newValue in
                newNotificationIDs.formUnion(newValue)
            }

            // Clears temporary data when leaving the page
            .onDisappear {
                notificationViewModel.closeNotificationsPage()
                newNotificationIDs.removeAll()
                errorToastTask?.cancel()
                showErrorToast = false
            }
        }
    }

    // MARK: - Notifications List

    // Displays the new notifications header
    private var newNotificationsHeader: some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(theme.border.opacity(0.4))
                .frame(height: 1)

            Text("New")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.text)
                .fixedSize()

            Rectangle()
                .fill(theme.border.opacity(0.4))
                .frame(height: 1)
        }
        .padding(.vertical, 8)
    }

    // Reusable list for new and older notifications
    private func notificationList(notifications: [Notification]) -> some View {
        ForEach(notifications) { notification in
            notificationItem(notification: notification)

            if notification.id != notifications.last?.id {
                Divider()
                    .overlay(theme.border.opacity(0.15))
            }
        }
    }

    // Determines the action for each notification type
    @ViewBuilder
    private func notificationItem(notification: Notification) -> some View {
        switch notification.type {
        case .friendRequest:
            Button {
                Task {
                    await handleFriendRequestNotification(notification: notification)
                }
            } label: {
                NotificationRow(notification: notification)
            }
            .buttonStyle(.plain)

        case .friendRequestAccepted:
            Button {
                Task {
                    await handleAcceptedRequestNotification(notification: notification)
                }
            } label: {
                NotificationRow(notification: notification)
            }
            .buttonStyle(.plain)

        case .playerReport, .quizReport, .feedback, .quizPublishRequest, .categorySuggestion:
            if auth.admin != nil {
                Button {
                    Task {
                        await handleAdminNotification(notification: notification)
                    }
                } label: {
                    NotificationRow(notification: notification)
                }
                .buttonStyle(.plain)
            } else {
                NotificationRow(notification: notification)
            }

        case .gameInvite:
            Button {
                Task {
                    await handleGameInvitation(notification: notification)
                }
            } label: {
                NotificationRow(notification: notification)
            }
            .buttonStyle(.plain)

        case .adminMessage:
            NotificationRow(notification: notification)
        }
    }

    // MARK: - Game Invitations

    // Open the private game associated with the notification
    private func handleGameInvitation(notification: Notification) async {
        guard let userID = auth.player?.id,
              notification.recipientID == userID,
              !isCheckingNotification else { return }

        guard let lobbyID = notification.relatedID,
              let senderID = notification.senderID else {
            displayErrorToast(message: "This invitation is unavailable.")
            return
        }

        isCheckingNotification = true
        defer { isCheckingNotification = false }

        do {
            let code = try await NotificationService().getInvitationCode(lobbyID: lobbyID, senderID: senderID)

            guard !Task.isCancelled, auth.player?.id == userID else { return }

            guard let code else {
                displayErrorToast(message: "This game is no longer available.")
                return
            }

            selectedGameInvitation = GameInvitation(id: notification.id, code: code)

        } catch {
            guard !Task.isCancelled, auth.player?.id == userID else { return }
            displayErrorToast(message: "Unable to open this game.")
        }
    }

    // MARK: - Admin Notifications

    // Handles quiz requests, reports and feedback notifications
    private func handleAdminNotification(notification: Notification) async {
        guard auth.admin != nil,
              notification.recipientID == auth.userID,
              !isCheckingNotification else { return }

        // Opens the category suggestions page
        if notification.type == .categorySuggestion {
            showCategorySuggestions = true
            return
        }

        // Opens the related quiz request
        if notification.type == .quizPublishRequest {
            guard notification.relatedID != nil else {
                displayErrorToast(message: "This quiz request is no longer available.")
                return
            }

            selectedQuizNotification = notification
            return
        }

        // Opens the feedback section
        if notification.type == .feedback {
            showFeedbackPage = true
            return
        }

        // Retrieves the report associated with the notification
        guard let reportID = notification.relatedID else {
            displayErrorToast(message: "This report is no longer available.")
            return
        }

        isCheckingNotification = true

        defer {
            isCheckingNotification = false
        }

        do {
            let reports = try await SupportService().getPendingReports()

            guard !Task.isCancelled else { return }

            guard let report = reports.first(where: { $0.id == reportID }) else {
                displayErrorToast(message: "This report has already been reviewed or is unavailable.")
                return
            }

            selectedReport = report
        } catch {
            guard !Task.isCancelled else { return }
            displayErrorToast(message: "Unable to open this report. Please try again.")
        }
    }

    // MARK: - Friendship Notifications

    // Checks the current status of a friend request
    private func handleFriendRequestNotification(notification: Notification) async {
        guard !isCheckingNotification else { return }

        isCheckingNotification = true

        defer {
            isCheckingNotification = false
        }

        targetRequestID = nil
        unavailableRequestMessage = nil
        selectedPlayer = nil

        guard let requestID = notification.relatedID else {
            openUnavailableRequest()
            return
        }

        do {
            guard let request = try await friendshipService.getFriendRequest(requestID: requestID) else {
                openUnavailableRequest()
                return
            }

            guard request.senderID == notification.senderID,
                  request.receiverID == auth.player?.id else {
                openUnavailableRequest()
                return
            }

            switch request.status {
            case .pending:
                targetRequestID = request.id
                showFriendRequests = true

            case .accepted:
                selectedPlayer = try await friendshipService.getPublicProfile(userID: request.senderID)
                showFriendProfile = true

            default:
                openUnavailableRequest()
            }
        } catch {
            displayErrorToast(message: "Unable to open this notification. Please try again.")
        }
    }

    // Opens the profile of the player who accepted the request
    private func handleAcceptedRequestNotification(notification: Notification) async {
        guard !isCheckingNotification else { return }

        isCheckingNotification = true

        defer {
            isCheckingNotification = false
        }

        guard let senderID = notification.senderID else {
            displayErrorToast(message: "This player's profile is no longer available.")
            return
        }

        do {
            selectedPlayer = try await friendshipService.getPublicProfile(userID: senderID)
            showFriendProfile = true
        } catch {
            displayErrorToast(message: "Unable to open this player's profile.")
        }
    }

    // Opens the requests page with an unavailable request message
    private func openUnavailableRequest() {
        targetRequestID = nil
        unavailableRequestMessage = "This friend request is no longer available."
        showFriendRequests = true
    }

    // MARK: - Error Toast

    // Displays a temporary error toast
    private func displayErrorToast(message: String) {
        errorToastTask?.cancel()

        errorToastMessage = message
        showErrorToast = true

        errorToastTask = Task {
            do {
                try await Task.sleep(for: .seconds(3))
                showErrorToast = false
            } catch {
                // The previous toast timer was cancelled
            }
        }
    }

    // MARK: - Friendship Popup and Toast

    // Displays the unfriend confirmation popup
    @ViewBuilder
    private var unfriendPopup: some View {
        if let player = friendToRemove {
            CustomPopup(
                title: "Remove Friend?",
                message: "Are you sure you want to remove @\(player.username) from your friends list?",
                icon: "person.fill.xmark",
                primaryButtonText: "Remove",
                secondaryButtonText: "Cancel",
                primaryAction: {
                    friendToRemove = nil
                    isRemovingFriend = true

                    Task {
                        defer {
                            isRemovingFriend = false
                        }

                        await friendshipViewModel.removeFriend(auth: auth, friendID: player.id)
                    }
                },
                secondaryAction: {
                    friendToRemove = nil
                }
            )
        }
    }

    // Displays the result of a friendship action
    @ViewBuilder
    private var friendshipToast: some View {
        if friendshipViewModel.showToast && !isRemovingFriend {
            CustomToast(message: friendshipViewModel.toastMessage, icon: friendshipViewModel.isToastSuccess ? "checkmark.circle.fill" : "xmark.circle.fill", textColor: friendshipViewModel.isToastSuccess ? .black : theme.buttonText, backgroundColor: friendshipViewModel.isToastSuccess ? AppColors.lightBlue : theme.primary)
                .padding(.horizontal, 25)
                .padding(.top, 10)
                .allowsHitTesting(false)
        }
    }
}
