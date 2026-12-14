//
//  DeleteAccountView.swift
//  Outsmart
//
//  Created by Zahraa on 14/12/2026.
//

import SwiftUI

struct DeleteAccountView: View {

    @Environment(AuthViewModel.self) private var auth

    @State private var password = ""
    @State private var passwordError = ""
    @State private var showValidation = false
    @State private var showPopup = false

    var body: some View {
        ZStack {
            AppColors.lightBeige.ignoresSafeArea()

            VStack(spacing: 25) {

                Text("Delete Account")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)

                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(AppColors.darkRed)

                Text("This action cannot be undone.")
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.darkRed)

                Text("Are you sure you want to permanently delete your account?")
                    .font(.system(size: 14))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)

                CustomTextField(title: "Password", placeholder: "Enter password", text: $password, isSecure: true)

                if !auth.errorMessage.isEmpty {
                    Text(auth.errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                
                CustomButton(title: "Delete Account") {
                    auth.errorMessage = ""
                    passwordError = ""
                    showValidation = true

                    if !password.isEmpty {
                        Task {
                            let isPasswordCorrect = await auth.verifyPassword(currentPassword: password)

                            if isPasswordCorrect {
                                showPopup = true
                            } else if auth.errorMessage == "Incorrect password." {
                                passwordError = auth.errorMessage
                                auth.errorMessage = ""
                            }
                        }
                    }
                }
                .disabled(auth.isLoading)

                Spacer()
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 25)
            .padding(.top, 30)
            .disabled(showPopup || auth.isLoading)
            
            // Confirmation popup
            if showPopup {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                CustomPopup(
                    title: "Delete Account?",
                    message: "Are you sure you want to permanently delete your account? This action cannot be undone.",
                    icon: "exclamationmark.triangle.fill",
                    primaryButtonText: "Delete",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        showPopup = false

                        // Account deletion logic will be added later
                    },
                    secondaryAction: {
                        showPopup = false
                    }
                )
            }
            
            // Loading indicator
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
        .onChange(of: password) {
            passwordError = ""
        }
    }
}

#Preview {
    DeleteAccountView()
        .environment(AuthViewModel())
}
