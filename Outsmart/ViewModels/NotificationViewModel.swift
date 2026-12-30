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

    private let notificationService = NotificationService()
    private let friendshipService = FriendshipService()
    

    @ObservationIgnored private var notificationsListener: ListenerRegistration?
    @ObservationIgnored private var listeningUserID: String?
    @ObservationIgnored private var isMarkingAsRead = false
    @ObservationIgnored private var markAsReadTask: Task<Void, Never>? = nil
    @ObservationIgnored private var seenNotificationIDs: Set<String> = []
    @ObservationIgnored private var hasReceivedInitialSnapshot = false
    @ObservationIgnored private var pendingBanners: [InAppNotification] = []
    @ObservationIgnored private var bannerDismissTask: Task<Void, Never>?
    @ObservationIgnored private var isAppInBackground = false
    @ObservationIgnored private var bannerSuppressionIDs: Set<UUID> = []

    var notifications: [Notification] = []
    var isLoading = false
    var errorMessage = ""
    var isNotificationsPageOpen = false
    var activeBanner: InAppNotification? = nil
    var selectedNotification: InAppNotification? = nil

    // Calculate the number of unread notifications
    var unreadCount: Int {
        return notifications.filter { !$0.isRead }.count
    }
    
    func openBanner(_ banner: InAppNotification) {
        selectedNotification = banner
        dismissBanner()
    }
    
    func suppressBanners(pageID: UUID) {
        bannerSuppressionIDs.insert(pageID)

        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        activeBanner = nil
        pendingBanners = []
    }

    func resumeBanners(pageID: UUID) {
        bannerSuppressionIDs.remove(pageID)
    }
    
    func requestNotificationPermission() async {
        do {
            _ = try await notificationService.requestPermission()
        } catch {
            print("Notification permission error: \(error)")
        }
    }
    
    private func getNewNotifications(from notifications: [Notification], isFromCache: Bool) -> [Notification] {
        guard !isFromCache else { return [] }

        if !hasReceivedInitialSnapshot {
            seenNotificationIDs = Set(notifications.map { $0.id })
            hasReceivedInitialSnapshot = true
            return []
        }

        let newNotifications = notifications.filter {
            !seenNotificationIDs.contains($0.id) && !$0.isRead
        }

        seenNotificationIDs.formUnion(notifications.map { $0.id })

        return newNotifications
    }
    
    private func deliverNotifications(_ notifications: [Notification], userID: String) async {
        for notification in notifications {
            guard listeningUserID == userID else { return }

            if !isAppInBackground {
                guard !isNotificationsPageOpen else { continue }
                showBanner(.notification(notification))
            } else {
                do {
                    try await notificationService.showNotification(id: notification.id, title: notification.title, body: notification.message)
                } catch {
                    print("Notification delivery failed: \(error)")
                }
            }
        }
    }
    
    func deliverChatNotification(conversation: ChatConversation, userID: String) async {
        guard listeningUserID == userID else { return }
        let sender = try? await friendshipService.getPublicProfile(userID: conversation.lastSenderID)
        guard listeningUserID == userID else { return }
        let title = sender.map { "\($0.firstName) \($0.lastName)" } ?? "New Message"
        if !isAppInBackground {
            showBanner(.chat(conversation, sender: sender))
        } else {
            do {
                try await notificationService.showNotification(id: "chat-\(conversation.id)-\(conversation.lastMessageID)", title: title, body: conversation.lastMessage)
            } catch {
                print("Chat notification delivery failed: \(error)")
            }
        }
    }

    // Start listening for notification changes
    func startListening(userID: String) {
        guard listeningUserID != userID else { return }

        stopListening()

        listeningUserID = userID
        isLoading = true
        errorMessage = ""

        notificationsListener = notificationService.listenToNotifications(userID: userID) { [weak self] result in
            Task { @MainActor in
                guard let self = self, self.listeningUserID == userID else { return }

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
                    self.errorMessage = error.localizedDescription
                    self.notificationsListener?.remove()
                    self.notificationsListener = nil
                    self.listeningUserID = nil
                    self.markAsReadTask?.cancel()
                    self.markAsReadTask = nil
                }
            }
        }
    }

    // Stop listening and clear the previous account's data
    func stopListening() {
        markAsReadTask?.cancel()
        markAsReadTask = nil
        notificationsListener?.remove()
        notificationsListener = nil
        listeningUserID = nil
        notifications = []
        seenNotificationIDs = []
        hasReceivedInitialSnapshot = false
        isLoading = false
        errorMessage = ""
        isNotificationsPageOpen = false
        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        activeBanner = nil
        pendingBanners = []
        selectedNotification = nil
    }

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

    // Schedule marking notifications as read after one second
    private func scheduleMarkAsRead() {
        guard isNotificationsPageOpen,
              unreadCount > 0,
              markAsReadTask == nil,
              !isMarkingAsRead,
              let userID = listeningUserID else { return }

        markAsReadTask = Task {
            do {
                try await Task.sleep(for: .seconds(1))

                guard !Task.isCancelled,
                      isNotificationsPageOpen,
                      listeningUserID == userID else { return }

                markAsReadTask = nil

                await markAllAsRead()

            } catch {
                // The timer was cancelled.
            }
        }
    }

    // Automatically mark notifications as read
    private func markAllAsRead() async {
        guard let userID = listeningUserID else { return }

        guard unreadCount > 0,
              !isMarkingAsRead,
              isNotificationsPageOpen else { return }

        isMarkingAsRead = true

        defer { isMarkingAsRead = false }

        do {
            try await notificationService.markAllAsRead(userID: userID)

        } catch {
            guard listeningUserID == userID else { return }

            errorMessage = error.localizedDescription
        }
    }
    
    func showBanner(_ banner: InAppNotification) {
        guard bannerSuppressionIDs.isEmpty else { return }
        if activeBanner != nil {
            pendingBanners.append(banner)
            return
        }

        activeBanner = banner

        bannerDismissTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled else { return }
                self?.dismissBanner()
            } catch {
                return
            }
        }
    }
    
    func dismissBanner() {
        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        activeBanner = nil

        if !pendingBanners.isEmpty {
            let nextBanner = pendingBanners.removeFirst()
            showBanner(nextBanner)
        }
    }
    
    func updateAppActivity(isInBackground: Bool) {
        isAppInBackground = isInBackground

        if isInBackground {
            bannerDismissTask?.cancel()
            bannerDismissTask = nil
            activeBanner = nil
            pendingBanners = []
            markAsReadTask?.cancel()
            markAsReadTask = nil
        } else {
            scheduleMarkAsRead()
        }
    }
}
