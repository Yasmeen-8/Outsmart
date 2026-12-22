//
//  CheckInboxView.swift
//  Outsmart
//
//  Created by Zahraa on 12/12/2026.
//

import SwiftUI

struct CheckInboxView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var remainingSeconds = 60
    @State private var countdownID = 0
    @State private var showSuccessToast = false

    let email: String
    let onBackToLogin: () -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "envelope.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(theme.text)

                Text("Check Your Inbox")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)

                Text("You will receive a link to reset your password.")
                    .font(.system(size: 20))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                Text("Make sure to check your spam folder too.")
                    .font(.system(size: 18))
                    .foregroundStyle(theme.secondaryText)
                    .multilineTextAlignment(.center)

                CustomButton(title: "Back to Login") {
                    onBackToLogin()
                }
                .padding(.vertical, 10)

                Text("Didn't receive the email?")
                    .font(.system(size: 15))
                    .foregroundStyle(theme.bodyText)

                Button {
                    Task {
                        await auth.resetPassword(email: email)

                        if auth.errorMessage.isEmpty {
                            remainingSeconds = 60
                            countdownID += 1
                            showSuccessToast = true
                        }
                    }
                } label: {
                    Text(remainingSeconds > 0 ? "Resend in \(remainingSeconds)s" : "Resend Email")
                        .fontWeight(.semibold)
                        .foregroundStyle(remainingSeconds > 0 || auth.isLoading ? theme.secondaryText : theme.text)
                }
                .disabled(remainingSeconds > 0 || auth.isLoading)

                if !auth.errorMessage.isEmpty {
                    Text(auth.errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 25)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .disabled(auth.isLoading)

            if auth.isLoading {
                CustomLoadingView(isFullScreen: true)
            }
        }
        .tint(theme.text)
        .task(id: countdownID) { await startCountdown() }
        .overlay(alignment: .top) {
            if showSuccessToast {
                CustomToast(message: "Reset link sent successfully!")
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

    private func startCountdown() async {
        while remainingSeconds > 0 {
            do {
                try await Task.sleep(for: .seconds(1))
                remainingSeconds -= 1
            } catch {
                return
            }
        }
    }
}

#Preview {
    CheckInboxView(email: "player@example.com", onBackToLogin: {})
        .environment(AuthViewModel())
        .environment(ThemeViewModel())
}
