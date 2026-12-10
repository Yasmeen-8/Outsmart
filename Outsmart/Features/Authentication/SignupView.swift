//
//  SignupView.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct SignupView: View {
    @Environment(\.dismiss) private var dismiss
    
    @Environment(AuthViewModel.self) private var auth
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    
    @State private var selectedImage = ""
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var username = ""
    @State private var email = ""
    @State private var bio = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showValidation = false
    
    private let profileImages = [
        "avatar_01",
        "avatar_02",
        "avatar_03"
    ]
    
    var body: some View {

        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()

            ScrollView {
                
                VStack(alignment: .leading, spacing: 20) {

                    Text("Create an account")
                        .font(.system(size: 28))
                        .fontWeight(.bold)
                        .foregroundStyle(AppColors.darkRed)

                    Text("Choose a profile picture")
                        .font(.system(size: 20))
                        .foregroundStyle(AppColors.darkRed)

                    // Profile picture selection
                    HStack(spacing: 20) {
                        ForEach(profileImages, id: \.self) { image in
                            Button {
                                selectedImage = image
                            } label: {
                                Image(image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                                    .overlay {
                                        Circle()
                                            .strokeBorder(
                                                selectedImage == image
                                                ? AppColors.darkRed : Color.black,
                                                lineWidth: 3
                                            )
                                    }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                    
                    if showValidation && selectedImage.isEmpty {
                        Text("Please select a profile picture.")
                            .font(.system(size: 15))
                            .foregroundStyle(.red)
                    }
                    
                    VStack(spacing: 16) {

                        // First name
                        CustomTextField(
                            title: "First Name",
                            placeholder: "Enter your first name",
                            text: $firstName,
                            showValidation: showValidation
                        )

                        // Last name
                        CustomTextField(
                            title: "Last Name",
                            placeholder: "Enter your last name",
                            text: $lastName,
                            showValidation: showValidation
                        )

                        // Username
                        CustomTextField(
                            title: "Username",
                            placeholder: "Enter your username",
                            text: $username,
                            showValidation: showValidation
                        )

                        // Email
                        CustomTextField(
                            title: "Email",
                            placeholder: "Enter your email",
                            text: $email,
                            showValidation: showValidation,
                            errorMessage: showValidation && !isValidEmail()
                                    ? "Please enter a valid email address."
                                    : ""
                        )

                        // Bio
                        CustomTextField(
                            title: "Bio",
                            placeholder: "Enter your bio",
                            text: $bio,
                            showValidation: showValidation
                        )

                        // Password
                        CustomTextField(
                            title: "Password",
                            placeholder: "Enter your password",
                            text: $password,
                            isSecure: true,
                            showValidation: showValidation,
                            errorMessage: showValidation && !isValidPassword()
                                ? "Password must be at least 6 characters."
                                : ""
                        )

                        CustomTextField(
                            title: "Confirm Password",
                            placeholder: "Confirm your password",
                            text: $confirmPassword,
                            isSecure: true,
                            showValidation: showValidation,
                            errorMessage: showValidation && !passwordsMatch()
                                ? "Passwords do not match."
                                : ""
                        )
                    }
                    PrimaryButton(title: "SIGN UP") {
                        showValidation = true

                        if validateInputs() {
                            Task {
                                await auth.signUp(
                                    firstName: firstName,
                                    lastName: lastName,
                                    username: username,
                                    email: email,
                                    password: password,
                                    profileImage: selectedImage,
                                    bio: bio
                                )
                            }
                        }
                    }
                    .disabled(auth.isLoading)
                    .frame(maxWidth: .infinity)
                    
                    //loading
                    if auth.isLoading {
                        ProgressView()
                            .tint(AppColors.darkRed)
                            .frame(maxWidth: .infinity)
                    }
                    
                    //display firebase errors
                    if !auth.errorMessage.isEmpty {
                        Text(auth.errorMessage)
                            .font(.system(size: 15))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxWidth: 400)
                .padding(.horizontal, 20)
                .padding(.top, 30)
                
                HStack(spacing: 4) {
                    Text("Already have an account?")
                        .foregroundStyle(AppColors.darkRed)

                    Button {
                        if hasSeenWelcome {
                            dismiss()
                        } else {
                            hasSeenWelcome = true
                        }
                    } label: {
                        Text("Log In")
                            .fontWeight(.bold)
                            .foregroundStyle(AppColors.darkRed)
                    }
                }
                .font(.system(size: 13))
                .frame(maxWidth: .infinity)
                .padding(.bottom, 20)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onChange(of: auth.isRegistrationSuccessful) { _, success in
            if success {
                hasSeenWelcome = true
                auth.isRegistrationSuccessful = false
                dismiss()
            }
        }
    }

    private func isValidEmail() -> Bool {
        let emailPattern = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"

        return email.range(
            of: emailPattern,
            options: .regularExpression
        ) != nil
    }
    
    private func isValidPassword() -> Bool {
        return password.count >= 6
    }
    
    private func passwordsMatch() -> Bool {
        return password == confirmPassword
    }
    
    private func validateInputs() -> Bool {
        
        if firstName.isEmpty ||
            lastName.isEmpty ||
            username.isEmpty ||
            email.isEmpty ||
            password.isEmpty ||
            confirmPassword.isEmpty ||
            bio.isEmpty ||
            selectedImage.isEmpty ||
            !isValidEmail() ||
            !isValidPassword() ||
            !passwordsMatch() {
            
            return false
        }
        
        return true
    }
}


    #Preview {
        SignupView()
            .environment(AuthViewModel())
}
