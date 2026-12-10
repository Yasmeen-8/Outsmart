//
//  LoginView.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct LoginView: View {
    
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    @State private var username = ""
    @State private var password = ""
    @State private var showValidation = false
    @State private var isLoggedIn = false
    @Environment(AuthViewModel.self) private var auth
    
    var body: some View {
        if isLoggedIn, let player = auth.player {
            HomeScreenView(username: player.username)

        } else if isLoggedIn, auth.admin != nil {
            AdminDashboardView()

        } else {
            NavigationStack {
                ZStack {
                    AppColors.lightBeige
                        .ignoresSafeArea()
                    VStack{
                        //App logo
                        Image("Logo")
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(25)
                            .frame(
                                width: sizeClass == .regular ? 260 : 200,
                                height: sizeClass == .regular ? 260 : 200
                            )
                        
                        Text("outsmart")
                            .font(.system(size: 30))
                            .fontWeight(.bold)
                            .foregroundStyle(AppColors.darkRed)
                            .padding(.bottom)
                        
                        //Input fields
                        VStack(spacing: 16) {
                            CustomTextField(
                                title: "Username",
                                placeholder: "Enter your username",
                                text: $username,
                                showValidation: showValidation
                            )
                            
                            CustomTextField(
                                title: "Password",
                                placeholder: "Enter your password",
                                text: $password,
                                isSecure: true,
                                showValidation: showValidation
                            )
                            //forgot password
                            NavigationLink {
                                ForgotPasswordView()
                            } label: {
                                Text("Forgot Password?")
                                    .font(.system(size: 16))
                                    .foregroundStyle(AppColors.darkRed)
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 5)
                            .fontWeight(.bold)
                            
                            // Login button
                            PrimaryButton(title: "LOG IN") {
                                if validateInputs() {
                                    Task {
                                        await auth.signIn(
                                            email: username,
                                            password: password
                                        )
                                        
                                        if auth.userID != nil && auth.errorMessage.isEmpty {
                                            isLoggedIn = true
                                        } else {
                                            print(auth.errorMessage)
                                        }
                                    }
                                }
                            }
                            .disabled(auth.isLoading)
                            // Sign up link
                            HStack(spacing: 4) {
                                
                                Text("Don't have an account?")
                                    .foregroundStyle(AppColors.darkRed)
                                
                                NavigationLink{
                                    SignupView()
                                } label: {
                                    Text("Sign Up")
                                        .fontWeight(.bold)
                                        .foregroundStyle(AppColors.darkRed)
                                }
                            }
                            .font(.system(size: 13))
                            .padding(.top, 10)
                        }
                        .frame(maxWidth: 400)
                        .padding(.horizontal, 20)
                    }
                }
            }
        }
    }
    private func validateInputs() -> Bool {
        showValidation = true

        return !username.isEmpty && !password.isEmpty
    }
}

    #Preview {
        LoginView()
            .environment(AuthViewModel())
}
