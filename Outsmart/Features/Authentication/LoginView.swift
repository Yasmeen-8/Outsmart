//
//  LoginView.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct LoginView: View {
    
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(AuthViewModel.self) private var auth
    
    @State private var username = ""
    @State private var password = ""
    @State private var showValidation = false
    
    var body: some View {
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
                            CustomTextField(title: "Username", placeholder: "Enter your username", text: $username, showValidation: showValidation )
                            
                            CustomTextField(title: "Password", placeholder: "Enter your password", text: $password, isSecure: true, showValidation: showValidation)
                            
                            //forgot password
                            NavigationLink {
                                ForgotPasswordView()
                            } label: {
                                Text("Forgot Password?")
                                    .font(.system(size: 14))
                                    .foregroundStyle(AppColors.darkRed)
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 5)
                            .fontWeight(.bold)
                            
                            //Error message
                            if !auth.errorMessage.isEmpty {
                                Text(auth.errorMessage)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.red)
                                    .multilineTextAlignment(.center)
                            }
                        
                            // Login button
                            CustomButton(title: "LOG IN") {
                                if validateInputs() {
                                    Task {
                                        await auth.signIn(email: username, password: password)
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
                    .disabled(auth.isLoading) // NEW

                    // Loading overlay
                    if auth.isLoading {
                        CustomLoadingView(isFullScreen: true)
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
