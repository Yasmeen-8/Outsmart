import SwiftUI

struct ChangePasswordView: View {

    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    
    @Binding var showSuccessToast: Bool
    
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var newPasswordError = ""
    @State private var confirmPasswordError = ""
    
    @State private var showValidation = false
    @State private var showPopup = false
    

    
    var body: some View {
        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()
            
            VStack(spacing: 25) {
                Text("Change Password")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)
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
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                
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
                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
            }
        }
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
}
