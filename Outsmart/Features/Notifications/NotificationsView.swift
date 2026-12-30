//
//  NotificationsView.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import SwiftUI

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

    private let friendshipService = FriendshipService()

    let notificationViewModel: NotificationViewModel
    
    @Binding var selectedNotification: Notification?

    init(notificationViewModel: NotificationViewModel, selectedNotification: Binding<Notification?> = .constant(nil)) {
        self.notificationViewModel = notificationViewModel
        self._selectedNotification = selectedNotification
    }

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Notifications received during the current visit.
    private var newNotifications: [Notification] {
        return notificationViewModel.notifications.filter { newNotificationIDs.contains($0.id) }
    }

    // Previously read notifications.
    private var olderNotifications: [Notification] {
        return notificationViewModel.notifications.filter { !newNotificationIDs.contains($0.id) }
    }

    // Used to detect newly received unread notifications.
    private var unreadNotificationIDs: Set<String> {
        return Set(notificationViewModel.notifications.filter { !$0.isRead }.map { $0.id })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                VStack(spacing: 20) {

                    Text("Notifications")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity, alignment: .center)


                    if notificationViewModel.isLoading {
                        CustomLoadingView(isFullScreen: true)

                        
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
                                    notificationViewModel.startListening(userID: userID)

                                    Task {
                                        await notificationViewModel.openNotificationsPage()
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // MARK: - Empty State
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

                    // MARK: - Notifications List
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
                .padding(.horizontal, 25)
                .padding(.top, 30)
                .frame(maxWidth: 450)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .tint(theme.text)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)

            // MARK: - Friend Requests Destination
            .navigationDestination(isPresented: $showFriendRequests) {
                FriendRequestsView(targetRequestID: targetRequestID, unavailableRequestMessage: unavailableRequestMessage)
            }

            // MARK: - Friend Profile Destination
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

            // MARK: - Notification Loading
            .allowsHitTesting(!isCheckingNotification)
            .overlay {
                if isCheckingNotification {
                    CustomLoadingView(isFullScreen: true)
                }
            }

            // MARK: - Error Toast
            .overlay(alignment: .top) {
                if showErrorToast {
                    CustomToast(message: errorToastMessage, icon: "xmark.circle.fill", textColor: theme.buttonText, backgroundColor: theme.primary)
                        .padding(.horizontal, 25)
                        .padding(.top, 10)
                        .allowsHitTesting(false)
                }
            }

            // MARK: - Page Initialization
            .task {
                newNotificationIDs = unreadNotificationIDs
                await notificationViewModel.openNotificationsPage()
            }
            .task(id: selectedNotification?.id) {
                guard let notification = selectedNotification else { return }
                switch notification.type {
                case .friendRequest:
                    await handleFriendRequestNotification(notification: notification)
                case .friendRequestAccepted:
                    await handleAcceptedRequestNotification(notification: notification)
                default:
                    break
                }
                if selectedNotification?.id == notification.id {
                    selectedNotification = nil
                }
            }

            // MARK: - Newly Received Notifications
            .onChange(of: unreadNotificationIDs) { oldValue, newValue in
                newNotificationIDs.formUnion(newValue)
            }

            // MARK: - Cleanup
            .onDisappear {
                notificationViewModel.closeNotificationsPage()
                newNotificationIDs.removeAll()
                errorToastTask?.cancel()
                showErrorToast = false
            }
        }
    }

    // MARK: - New Notifications Header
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

    // MARK: - Reusable Notifications List
    private func notificationList(notifications: [Notification]) -> some View {
        ForEach(notifications) { notification in
            notificationItem(notification: notification)

            if notification.id != notifications.last?.id {
                Divider()
                    .overlay(theme.border.opacity(0.15))
            }
        }
    }

    // MARK: - Notification Item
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
        case .gameInvite, .adminMessage, .quizPublishRequest, .playerReport, .quizReport, .feedback:
            NotificationRow(notification: notification)
        }
    }

    // MARK: - Friend Request Notification Handling
    private func handleFriendRequestNotification(notification: Notification) async {
        guard !isCheckingNotification else {
            return
        }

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

    // MARK: - Accepted Request Notification Handling
    private func handleAcceptedRequestNotification(notification: Notification) async {
        guard !isCheckingNotification else { return }

        isCheckingNotification = true

        defer { isCheckingNotification = false }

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
    
    // MARK: - Unavailable Friend Request
    private func openUnavailableRequest() {
        targetRequestID = nil
        unavailableRequestMessage = "This friend request is no longer available."
        showFriendRequests = true
    }

    // MARK: - Error Toast
    private func displayErrorToast(message: String) {
        errorToastTask?.cancel()

        errorToastMessage = message
        showErrorToast = true

        errorToastTask = Task {
            do {
                try await Task.sleep(for: .seconds(3))
                showErrorToast = false
            } catch {
                // The previous toast timer was cancelled.
            }
        }
    }

    // MARK: - Unfriend Confirmation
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

    // MARK: - Friendship Toast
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
