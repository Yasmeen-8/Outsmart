//
//  NotificationSettingsView.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import SwiftUI

struct NotificationSettingsView: View {

    @Environment(AuthViewModel.self) private var auth
    @Environment(NotificationViewModel.self) private var notificationViewModel
    @Environment(ThemeViewModel.self) private var themeViewModel

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var isLoading: Bool {
        return notificationViewModel.isLoadingPreferences || notificationViewModel.isSavingPreferences
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 25) {
                    Text("Notification Settings")
                        .font(.system(size: 30))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.bodyText)

                    Text("Choose which notification alerts you want to receive.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)

                    // Notification delivery
                    VStack(alignment: .leading, spacing: 15) {
                        sectionTitle("Notification Delivery")

                        notificationToggle(
                            title: "In-App Banners",
                            icon: "bell",
                            keyPath: \.inAppBanners
                        )

                        descriptionText("Show notification banners while using the app.")

                        Divider()

                        notificationToggle(
                            title: "Device Notifications",
                            icon: "iphone",
                            keyPath: \.deviceNotifications
                        )

                        descriptionText("Allow device notification alerts when the app is in the background.")
                    }

                    // Social notifications
                    VStack(alignment: .leading, spacing: 15) {
                        sectionTitle("Social")

                        notificationToggle(
                            title: "Friend Requests",
                            icon: "person.badge.plus",
                            keyPath: \.friendRequests
                        )

                        Divider()

                        notificationToggle(
                            title: "Friend Requests Accepted",
                            icon: "person.2",
                            keyPath: \.friendRequestAccepted
                        )

                        Divider()

                        notificationToggle(
                            title: "Chat Messages",
                            icon: "bubble.left.and.bubble.right",
                            keyPath: \.chatMessages
                        )
                        
                        Divider()

                        notificationToggle(
                            title: "Game Invitations",
                            icon: "gamecontroller",
                            keyPath: \.gameInvitations
                        )
                    }

                    descriptionText("Muting notifications does not affect your messages, friend requests, notification history or unread counts.")

                    // Display preferences errors
                    if !notificationViewModel.preferencesErrorMessage.isEmpty {
                        Text(notificationViewModel.preferencesErrorMessage)
                            .font(.system(size: 14))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)

                        if !notificationViewModel.arePreferencesReady {
                            CustomButton(title: "Retry") {
                                guard let userID = auth.player?.id else { return }

                                Task {
                                    await notificationViewModel.loadPreferences(userID: userID)
                                }
                            }
                        }
                    }
                }
                .adaptiveContent()
                .padding(.bottom, 15)
            }
            .scrollIndicators(.hidden)
            .allowsHitTesting(!isLoading)
        }
        .tint(theme.text)
        .task {
            guard let userID = auth.player?.id else { return }

            notificationViewModel.startListening(userID: userID, usesPlayerPreferences: true)

            if !notificationViewModel.arePreferencesReady && !notificationViewModel.isLoadingPreferences {
                await notificationViewModel.loadPreferences(userID: userID)
            }
        }
        .hideCustomTabBar()
        .overlay {
            if isLoading {
                CustomLoadingView(isFullScreen: true)
            }
        }
    }

    // MARK: - Section Title

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 24))
            .fontWeight(.bold)
            .foregroundStyle(theme.text)
    }

    // MARK: - Description Text

    private func descriptionText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Notification Toggle

    private func notificationToggle(title: String, icon: String, keyPath: WritableKeyPath<NotificationPreferences, Bool>) -> some View {
        Toggle(isOn: Binding(
            get: {
                notificationViewModel.preferences[keyPath: keyPath]
            },
            set: { newValue in
                var updatedPreferences = notificationViewModel.preferences

                updatedPreferences[keyPath: keyPath] = newValue

                Task {
                    await notificationViewModel.savePreferences(updatedPreferences)
                }
            }
        )) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(theme.text)

                Text(title)
                    .foregroundStyle(theme.bodyText)
            }
        }
        .tint(theme.primary)
        .disabled(isLoading || !notificationViewModel.arePreferencesReady || auth.player == nil)
    }
}
