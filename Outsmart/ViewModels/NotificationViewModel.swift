//
//  NotificationViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class NotificationViewModel {

    // MARK: - Services

    private let notificationService = NotificationService()
    private let friendshipService = FriendshipService()

    // MARK: - Listeners and Tasks

    @ObservationIgnored private var notificationsListener: ListenerRegistration?
    @ObservationIgnored private var listeningUserID: String?
    @ObservationIgnored private var sessionID = UUID()
    @ObservationIgnored private var preferencesTask: Task<Void, Never>?
    @ObservationIgnored private var markAsReadTask: Task<Void, Never>?
    @ObservationIgnored private var bannerDismissTask: Task<Void, Never>?

    // MARK: - Internal State
    
    @ObservationIgnored private var usesPlayerPreferences = true
    @ObservationIgnored private var isMarkingAsRead = false
    @ObservationIgnored private var seenNotificationIDs: Set<String> = []
    @ObservationIgnored private var hasReceivedInitialSnapshot = false
    private var hasLoadedPreferences = false
    @ObservationIgnored private var pendingBanners: [InAppNotification] = []
    @ObservationIgnored private var isAppInBackground = false
    @ObservationIgnored private var bannerSuppressionIDs: Set<UUID> = []

    // MARK: - Notification State

    var notifications: [Notification] = []
    var isLoading = false
    var errorMessage = ""
    var isNotificationsPageOpen = false
    var activeBanner: InAppNotification? = nil
    var selectedNotification: InAppNotification? = nil

    // MARK: - Notification Preferences

    var preferences = NotificationPreferences()
    var isLoadingPreferences = false
    var isSavingPreferences = false
    var preferencesErrorMessage = ""

    // MARK: - Computed Properties

    // Calculate the number of unread notifications
    var unreadCount: Int {
        return notifications.filter { !$0.isRead }.count
    }

    // Check whether notification preferences are ready
    var arePreferencesReady: Bool {
        return hasLoadedPreferences && !isLoadingPreferences
    }

    // MARK: - Notification Permission

    func requestNotificationPermission() async {
        do {
            _ = try await notificationService.requestPermission()
        } catch {
            print("Notification permission error: \(error)")
        }
    }

    // MARK: - Manage Preferences

    // Load the player's saved notification preferences
    func loadPreferences(userID: String) async {
        guard !Task.isCancelled, listeningUserID == userID else { return }

        let currentSessionID = sessionID

        isLoadingPreferences = true
        preferencesErrorMessage = ""

        defer {
            if sessionID == currentSessionID {
                isLoadingPreferences = false
            }
        }

        do {
            let loadedPreferences = try await notificationService.getPreferences(userID: userID)

            guard !Task.isCancelled, sessionID == currentSessionID else { return }

            preferences = loadedPreferences
            hasLoadedPreferences = true

        } catch {
            guard !Task.isCancelled, sessionID == currentSessionID else { return }

            preferencesErrorMessage = error.localizedDescription
        }
    }

    // Save the player's updated notification preferences
    func savePreferences(_ updatedPreferences: NotificationPreferences) async {
        guard let userID = listeningUserID else { return }
        guard arePreferencesReady, !isSavingPreferences else { return }

        let currentSessionID = sessionID

        isSavingPreferences = true
        preferencesErrorMessage = ""

        defer {
            if sessionID == currentSessionID {
                isSavingPreferences = false
            }
        }

        do {
            try await notificationService.savePreferences(userID: userID, preferences: updatedPreferences)

            guard sessionID == currentSessionID else { return }

            preferences = updatedPreferences

            // Remove banners that are no longer allowed
            pendingBanners.removeAll { !canShowBanner($0) }

            if let activeBanner = activeBanner, !canShowBanner(activeBanner) {
                dismissBanner()
            }

        } catch {
            guard sessionID == currentSessionID else { return }

            preferencesErrorMessage = error.localizedDescription
        }
    }

    // MARK: - Notification Filtering

    // Check whether a notification type is enabled
    private func isNotificationEnabled(_ notification: Notification) -> Bool {
        guard usesPlayerPreferences else { return true }
        guard arePreferencesReady else { return false }

        return preferences.isEnabled(for: notification.type)
    }
    // Check whether an in-app banner is allowed
    private func canShowBanner(_ banner: InAppNotification) -> Bool {
        guard usesPlayerPreferences else { return true }
        guard arePreferencesReady, preferences.inAppBanners else { return false }

        switch banner {
        case .notification(let notification):
            return isNotificationEnabled(notification)

        case .chat:
            return preferences.chatMessages
        }
    }

    // MARK: - Detect New Notifications

    private func getNewNotifications(from notifications: [Notification], isFromCache: Bool) -> [Notification] {
        guard !isFromCache else { return [] }

        // Ignore existing notifications when listening starts
        if !hasReceivedInitialSnapshot {
            seenNotificationIDs = Set(notifications.map { $0.id })
            hasReceivedInitialSnapshot = true

            return []
        }

        // Find notifications that have not been seen before
        let newNotifications = notifications.filter {
            !seenNotificationIDs.contains($0.id) && !$0.isRead
        }

        seenNotificationIDs.formUnion(notifications.map { $0.id })

        return newNotifications
    }

    // MARK: - Deliver Notifications

    // Deliver regular notifications according to player preferences
    private func deliverNotifications(_ notifications: [Notification], userID: String) async {
        let currentSessionID = sessionID

        for notification in notifications {
            guard listeningUserID == userID, sessionID == currentSessionID else { return }
            guard isNotificationEnabled(notification) else { continue }

            if !isAppInBackground {
                guard !isNotificationsPageOpen else { continue }

                showBanner(.notification(notification))

            } else {
                guard !usesPlayerPreferences || preferences.deviceNotifications else { continue }

                do {
                    try await notificationService.showNotification(id: notification.id, title: notification.title, body: notification.message)
                } catch {
                    print("Notification delivery failed: \(error)")
                }
            }
        }
    }

    // Deliver chat notifications according to player preferences
    func deliverChatNotification(conversation: ChatConversation, userID: String) async {
        guard listeningUserID == userID else { return }
        guard arePreferencesReady, preferences.chatMessages else { return }

        let currentSessionID = sessionID

        let sender = try? await friendshipService.getPublicProfile(userID: conversation.lastSenderID)

        guard sessionID == currentSessionID else { return }
        guard arePreferencesReady, preferences.chatMessages else { return }

        let title = sender.map { "\($0.firstName) \($0.lastName)" } ?? "New Message"

        if !isAppInBackground {
            showBanner(.chat(conversation, sender: sender))

        } else {
            guard preferences.deviceNotifications else { return }

            do {
                try await notificationService.showNotification(id: "chat-\(conversation.id)-\(conversation.lastMessageID)", title: title, body: conversation.lastMessage)
            } catch {
                print("Chat notification delivery failed: \(error)")
            }
        }
    }

    // MARK: - Notification Listener

    // Start listening for notification changes
    func startListening(userID: String, usesPlayerPreferences: Bool) {
        guard listeningUserID != userID || self.usesPlayerPreferences != usesPlayerPreferences else { return }

        stopListening()

        listeningUserID = userID
        self.usesPlayerPreferences = usesPlayerPreferences
        isLoading = true
        errorMessage = ""

        let currentSessionID = sessionID

        // Load notification preferences
        if usesPlayerPreferences {
            isLoadingPreferences = true

            preferencesTask = Task { [weak self] in
                await self?.loadPreferences(userID: userID)
            }
        }

        // Listen for notification changes
        notificationsListener = notificationService.listenToNotifications(userID: userID) { [weak self] result in
            Task { @MainActor in
                guard let self = self, self.sessionID == currentSessionID else { return }

                self.isLoading = false

                switch result {
                case .success(let (notifications, isFromCache)):
                    self.notifications = notifications
                    self.errorMessage = ""

                    let newNotifications = self.getNewNotifications(from: notifications, isFromCache: isFromCache)

                    if self.isNotificationsPageOpen && !self.isAppInBackground {
                        self.scheduleMarkAsRead()
                    } else {
                        await self.deliverNotifications(newNotifications, userID: userID)
                    }

                case .failure(let error):
                    print("Notification listener failed:", error.localizedDescription)
                    self.stopListening()
                    self.errorMessage = error.localizedDescription
                    self.preferencesErrorMessage = error.localizedDescription
                }
            }
        }
    }

    // Stop listening and clear the previous account's data
    func stopListening() {

        // Invalidate operations belonging to the previous session
        sessionID = UUID()

        // Cancel notification listener
        notificationsListener?.remove()
        notificationsListener = nil
        listeningUserID = nil

        // Cancel preferences loading
        preferencesTask?.cancel()
        preferencesTask = nil

        // Reset notification preferences
        preferences = NotificationPreferences()
        hasLoadedPreferences = false
        isLoadingPreferences = false
        isSavingPreferences = false
        preferencesErrorMessage = ""

        // Cancel mark-as-read task
        markAsReadTask?.cancel()
        markAsReadTask = nil
        isMarkingAsRead = false

        // Reset notification state
        notifications = []
        seenNotificationIDs = []
        hasReceivedInitialSnapshot = false
        isLoading = false
        errorMessage = ""
        isNotificationsPageOpen = false

        // Clear banners and navigation state
        clearBanners()
        bannerSuppressionIDs = []
        selectedNotification = nil
    }

    // MARK: - Notification Page Lifecycle

    // Called when the notifications page opens
    func openNotificationsPage() async {
        isNotificationsPageOpen = true

        scheduleMarkAsRead()
    }

    // Called when the notifications page closes
    func closeNotificationsPage() {
        isNotificationsPageOpen = false

        markAsReadTask?.cancel()
        markAsReadTask = nil
    }

    // MARK: - Mark Notifications as Read

    // Schedule marking notifications as read after one second
    private func scheduleMarkAsRead() {
        guard isNotificationsPageOpen,
              !isAppInBackground,
              unreadCount > 0,
              markAsReadTask == nil,
              !isMarkingAsRead,
              let userID = listeningUserID else { return }

        let currentSessionID = sessionID

        markAsReadTask = Task {
            do {
                try await Task.sleep(for: .seconds(1))

                guard !Task.isCancelled,
                      isNotificationsPageOpen,
                      !isAppInBackground,
                      sessionID == currentSessionID else { return }

                markAsReadTask = nil

                await markAllAsRead(userID: userID)

            } catch {
                // The timer was cancelled
            }
        }
    }

    // Automatically mark notifications as read
    private func markAllAsRead(userID: String) async {
        guard listeningUserID == userID,
              unreadCount > 0,
              !isMarkingAsRead,
              isNotificationsPageOpen,
              !isAppInBackground else { return }

        let currentSessionID = sessionID

        isMarkingAsRead = true

        defer {
            if sessionID == currentSessionID {
                isMarkingAsRead = false
            }
        }

        do {
            try await notificationService.markAllAsRead(userID: userID)

        } catch {
            guard sessionID == currentSessionID else { return }

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - In-App Banner Navigation

    func openBanner(_ banner: InAppNotification) {
        selectedNotification = banner

        dismissBanner()
    }

    // MARK: - Banner Suppression

    // Temporarily hide banners on specific pages
    func suppressBanners(pageID: UUID) {
        bannerSuppressionIDs.insert(pageID)

        clearBanners()
    }

    // Allow banners again when leaving a page
    func resumeBanners(pageID: UUID) {
        bannerSuppressionIDs.remove(pageID)
    }

    // MARK: - Banner Management

    // Display a banner or add it to the queue
    func showBanner(_ banner: InAppNotification) {
        guard bannerSuppressionIDs.isEmpty else { return }
        guard !isAppInBackground else { return }
        guard canShowBanner(banner) else { return }

        // Prevent duplicate banners
        guard activeBanner?.id != banner.id,
              !pendingBanners.contains(where: { $0.id == banner.id }) else { return }

        // Queue the banner if another one is displayed
        if activeBanner != nil {
            pendingBanners.append(banner)
            return
        }

        activeBanner = banner

        // Automatically dismiss the banner after four seconds
        bannerDismissTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(4))

                guard !Task.isCancelled else { return }

                self?.dismissBanner()

            } catch {
                // The dismissal timer was cancelled
            }
        }
    }

    // Dismiss the current banner and display the next allowed banner
    func dismissBanner() {
        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        activeBanner = nil

        while !pendingBanners.isEmpty {
            let nextBanner = pendingBanners.removeFirst()

            if canShowBanner(nextBanner) {
                showBanner(nextBanner)

                if activeBanner != nil {
                    return
                }
            }
        }
    }

    // Clear the active banner and all queued banners
    private func clearBanners() {
        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        activeBanner = nil
        pendingBanners = []
    }

    // MARK: - App Lifecycle

    func updateAppActivity(isInBackground: Bool) {
        isAppInBackground = isInBackground

        if isInBackground {
            clearBanners()

            markAsReadTask?.cancel()
            markAsReadTask = nil

        } else {
            scheduleMarkAsRead()
        }
    }
}
