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

    @ObservationIgnored private var notificationsListener: ListenerRegistration?
    @ObservationIgnored private var listeningUserID: String?
    @ObservationIgnored private var isMarkingAsRead = false
    @ObservationIgnored private var markAsReadTask: Task<Void, Never>? = nil

    var notifications: [Notification] = []
    var isLoading = false
    var errorMessage = ""
    var isNotificationsPageOpen = false

    // Calculate the number of unread notifications
    var unreadCount: Int {
        return notifications.filter { !$0.isRead }.count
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
                case .success(let notifications):
                    self.notifications = notifications
                    self.errorMessage = ""

                    if self.isNotificationsPageOpen {
                        self.scheduleMarkAsRead()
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
        isLoading = false
        errorMessage = ""
        isNotificationsPageOpen = false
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

    // Schedule marking notifications as read after three seconds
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
}
