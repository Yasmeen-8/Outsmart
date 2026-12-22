//
//  ChangeEmailView.swift
//  Outsmart
//
//  Created by Zahraa on 14/12/2026.
//

import SwiftUI

struct ChangeEmailView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var newEmail = ""
    @State private var currentPassword = ""
    @State private var newEmailError = ""
    @State private var currentPasswordError = ""

    @State private var showValidation = false
    @State private var showPopup = false
    @State private var showSuccessToast = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 25) {
                Text("Change Email")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)

                // Input fields
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Current Email")
                            .fontWeight(.medium)
                            .foregroundStyle(theme.text)

                        Text(auth.player?.email ?? "")
                            .foregroundStyle(theme.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(theme == .light ? Color.gray.opacity(0.1) : theme.surface)
                            .cornerRadius(10)
                    }

                    CustomTextField(title: "New Email", placeholder: "Enter new email", text: $newEmail, showValidation: showValidation, errorMessage: newEmailError)

                    CustomTextField(title: "Password", placeholder: "Enter password", text: $currentPassword, isSecure: true, showValidation: showValidation, errorMessage: currentPasswordError)

                    Text("A verification link will be sent to your new email address.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)
                }

                // General error messages
                if !auth.errorMessage.isEmpty {
                    Text(auth.errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                // Change Email button
                CustomButton(title: "Change Email") {
                    auth.errorMessage = ""
                    currentPasswordError = ""
                    showValidation = true

                    if validateFields() {
                        Task {
                            let isPasswordCorrect = await auth.verifyPassword(currentPassword: currentPassword)

                            if isPasswordCorrect {
                                showPopup = true
                            } else if auth.errorMessage == "Incorrect current password." {
                                currentPasswordError = auth.errorMessage
                                auth.errorMessage = ""
                            }
                        }
                    }
                }

                Spacer()
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 25)
            .padding(.top, 30)
            .disabled(showPopup || auth.isLoading)

            // Confirmation popup
            if showPopup {
                CustomPopup(
                    title: "Change Email?",
                    message: "Are you sure you want to change your email address? You will need to verify your new email.",
                    icon: "envelope.badge.shield.half.filled",
                    primaryButtonText: "Confirm",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        showPopup = false

                        Task {
                            await auth.changeEmail(currentPassword: currentPassword, newEmail: newEmail)

                            if auth.errorMessage.isEmpty {
                                showSuccessToast = true
                                currentPassword = ""
                                newEmail = ""
                                showValidation = false
                            } else if auth.errorMessage == "This email address is already in use." {
                                newEmailError = auth.errorMessage
                                auth.errorMessage = ""
                            }
                        }
                    },
                    secondaryAction: {
                        showPopup = false
                    }
                )
            }

            if auth.isLoading {
                CustomLoadingView(isFullScreen: true)
            }
        }
        .tint(theme.text)
        .hideCustomTabBar()
        .onAppear {
            auth.errorMessage = ""
        }
        .onChange(of: currentPassword) {
            currentPasswordError = ""
        }
        .onChange(of: newEmail) {
            newEmailError = ""
        }
        .overlay(alignment: .top) {
            if showSuccessToast {
                CustomToast(message: "Verification link sent successfully!")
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

    // Input validation
    private func validateFields() -> Bool {
        newEmailError = ""

        if !newEmail.isEmpty {
            let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"

            if !NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: newEmail) {
                newEmailError = "Please enter a valid email address."
            } else if newEmail.lowercased() == auth.player?.email.lowercased() {
                newEmailError = "New email must be different from your current email."
            }
        }

        return !newEmail.isEmpty && !currentPassword.isEmpty && newEmailError.isEmpty
    }
}

#Preview {
    ChangeEmailView()
        .environment(AuthViewModel())
        .environment(TabBarViewModel())
        .environment(ThemeViewModel())
}
