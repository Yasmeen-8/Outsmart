import SwiftUI

struct ChangePasswordView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    @Binding var showSuccessToast: Bool

    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var newPasswordError = ""
    @State private var confirmPasswordError = ""

    @State private var showValidation = false
    @State private var showPopup = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 25) {
                Text("Change Password")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)
                    .padding(.vertical, 10)

                VStack(spacing: 16) {
                    CustomTextField(title: "Current Password", placeholder: "Enter current password", text: $currentPassword, isSecure: true, showValidation: showValidation)

                    CustomTextField(title: "New Password", placeholder: "Enter new password", text: $newPassword, isSecure: true, showValidation: showValidation, errorMessage: newPasswordError)

                    CustomTextField(title: "Confirm Password", placeholder: "Confirm new password", text: $confirmPassword, isSecure: true, showValidation: showValidation, errorMessage: confirmPasswordError)
                }

                if !auth.errorMessage.isEmpty {
                    Text(auth.errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                CustomButton(title: "Change Password") {
                    auth.errorMessage = ""
                    showValidation = true

                    if validateFields() {
                        showPopup = true
                    }
                }

                Spacer()
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 25)
            .disabled(auth.isLoading || showPopup)

            if showPopup {
                CustomPopup(
                    title: "Change Password?",
                    message: "Are you sure you want to change your password?",
                    icon: "lock.shield",
                    primaryButtonText: "Confirm",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        showPopup = false

                        Task {
                            await auth.changePassword(currentPassword: currentPassword, newPassword: newPassword)

                            if auth.errorMessage.isEmpty {
                                showSuccessToast = true
                                dismiss()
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
    }

    // Validate password fields
    private func validateFields() -> Bool {
        newPasswordError = ""
        confirmPasswordError = ""

        if !newPassword.isEmpty {
            if newPassword.count < 6 {
                newPasswordError = "Password must contain at least 6 characters."
            } else if newPassword == currentPassword {
                newPasswordError = "New password must be different from current password."
            }
        }

        if !confirmPassword.isEmpty && newPassword != confirmPassword {
            confirmPasswordError = "Passwords do not match."
        }

        return !currentPassword.isEmpty &&
               !newPassword.isEmpty &&
               !confirmPassword.isEmpty &&
               newPasswordError.isEmpty &&
               confirmPasswordError.isEmpty
    }
}

#Preview {
    ChangePasswordView(showSuccessToast: .constant(false))
        .environment(AuthViewModel())
        .environment(TabBarViewModel())
        .environment(ThemeViewModel())
}
