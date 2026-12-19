//
//  SettingsView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct SettingsView: View {
    
    @Environment(AuthViewModel.self) private var auth
    
    @State private var userViewModel = UserViewModel()
    
    @State private var showLogoutPopup = false
    @State private var showSuccessToast = false

    var body: some View {
        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()

            VStack(spacing: 25) {
                Text("Settings")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)
                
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
                        Label("Private Account", systemImage: "lock")
                    }
                    .tint(AppColors.darkRed)
                    .foregroundStyle(.black)
                    .disabled(userViewModel.isLoading || auth.player == nil)

                    Text("When your account is private, only friends can view your achievements and published quizzes on your profile.")
                        .font(.system(size: 12))
                        .foregroundStyle(.gray)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Account")
                        .font(.system(size: 24))
                        .fontWeight(.bold)
                        .foregroundStyle(AppColors.darkRed)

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

                VStack(alignment: .leading, spacing: 10) {
                    Text("Support")
                        .font(.system(size: 24))
                        .fontWeight(.bold)
                        .foregroundStyle(AppColors.darkRed)

                    CustomRow(title: "Send Feedback", icon: "bubble.left")

                    Divider()

                    CustomRow(title: "Help & Support", icon: "questionmark.circle")
                }

                Spacer()

                //show logout error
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
                        .foregroundStyle(AppColors.darkRed)
                }
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 25)
            .padding(.bottom,15)
            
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
        .toolbar(.hidden, for: .tabBar)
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

#Preview {
    SettingsView()
        .environment(AuthViewModel())
}
