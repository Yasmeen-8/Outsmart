//
//  SettingsView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct SettingsView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var userViewModel = UserViewModel()
    @State private var showLogoutPopup = false
    @State private var showSuccessToast = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 25) {
                    Text("Settings")
                        .font(.system(size: 30))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.bodyText)

                    // Account privacy
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: Binding(
                            get: {
                                auth.player?.isPrivate ?? false
                            },
                            set: { newValue in
                                Task {
                                    await userViewModel.updatePrivacy(auth: auth, isPrivate: newValue)
                                }
                            }
                        )) {
                            HStack {
                                Image(systemName: "lock")
                                    .foregroundStyle(theme.text)

                                Text("Private Account")
                                    .foregroundStyle(theme.bodyText)
                            }
                        }
                        .tint(theme.primary)
                        .foregroundStyle(theme.bodyText)
                        .disabled(userViewModel.isLoading || auth.player == nil)

                        Text("When your account is private, only friends can view your achievements and published quizzes on your profile.")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryText)
                    }

                    // Account
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Account")
                            .font(.system(size: 24))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.text)

                        NavigationLink {
                            ChangeEmailView()
                        } label: {
                            CustomRow(title: "Change Email", icon: "envelope")
                        }

                        Divider()

                        NavigationLink {
                            ChangePasswordView(showSuccessToast: $showSuccessToast)
                        } label: {
                            CustomRow(title: "Change Password", icon: "lock")
                        }
                    }

                    // Appearance
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Appearance")
                            .font(.system(size: 24))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.text)

                        NavigationLink {
                            AppearanceView()
                        } label: {
                            CustomRow(title: "App Theme", icon: "circle.lefthalf.filled")
                        }
                    }

                    // Support
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Support")
                            .font(.system(size: 24))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.text)

                        NavigationLink {

                            HelpCenter()
                                .hideCustomTabBar()

                        } label: {

                            CustomRow(
                                title: "Send Feedback",
                                icon: "bubble.left"
                            )
                        }

                        Divider()

                        CustomRow(title: "Help & Support", icon: "questionmark.circle")
                    }

                    // Information
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Information")
                            .font(.system(size: 24))
                            .fontWeight(.bold)
                            .foregroundStyle(theme.text)

                        NavigationLink {
                            AboutView()
                        } label: {
                            CustomRow(title: "About OUTSMART", icon: "info.circle")
                        }

                        Divider()

                        NavigationLink {
                            RulesView()
                        } label: {
                            CustomRow(title: "Rules & Guidelines", icon: "doc.text")
                        }
                    }

                    // Show logout error
                    if !auth.errorMessage.isEmpty {
                        Text(auth.errorMessage)
                            .font(.system(size: 14))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    CustomButton(title: "Log Out") {
                        showLogoutPopup = true
                    }

                    Button {
                        // Delete account functionality
                    } label: {
                        Text("Delete Account")
                            .foregroundStyle(theme.text)
                    }
                }
                .padding(.horizontal, 25)
                .padding(.bottom, 15)
                .frame(maxWidth: 450)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .allowsHitTesting(!showLogoutPopup && !userViewModel.isLoading)

            if showLogoutPopup {
                CustomPopup(
                    title: "Log Out?",
                    message: "Are you sure you want to log out?",
                    icon: "rectangle.portrait.and.arrow.right",
                    primaryButtonText: "Log Out",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        showLogoutPopup = false
                        auth.signOut()
                    },
                    secondaryAction: {
                        showLogoutPopup = false
                    }
                )
            }
        }
        .tint(theme.text)
        .hideCustomTabBar()
        .onAppear { auth.errorMessage = "" }
        .overlay {
            if userViewModel.isLoading {
                CustomLoadingView(isFullScreen: true)
            }
        }
        .overlay(alignment: .top) {
            if showSuccessToast {
                CustomToast(message: "Password changed successfully!")
                    .padding(.top, 10)
                    .task {
                        do {
                            try await Task.sleep(for: .seconds(3))
                            showSuccessToast = false
                        } catch {
                            // Timer cancelled
                        }
                    }
            }
        }
    }
}
