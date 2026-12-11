//
//  EditProfileView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct EditProfileView: View {
    
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    @State private var userViewModel = UserViewModel()
    
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var username = ""
    @State private var bio = ""
    @State private var newProfilePicture = ""
    
    @State private var showValidation = false
    @State private var showProfilePictures = false
    @State private var showPopup = false
    
    @Binding var showSuccessToast: Bool
    


    var body: some View {

        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()
            
            VStack(spacing: 20) {

                Text("Edit Profile")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)

                ZStack(alignment: .bottomTrailing) {

                    Image(newProfilePicture)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 160, height: 160)
                        .clipShape(Circle())

                    Button {
                        showProfilePictures = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 28))
                            .foregroundStyle(.black)
                            .padding(6)
                            .background(AppColors.lightBeige)
                            .clipShape(Circle())
                    }
                    .offset(x: 5, y: -15)
                }
                
                VStack(spacing: 16) {

                    CustomTextField(title: "First Name", placeholder: "Enter your first name", text: $firstName, showValidation: showValidation)

                    CustomTextField(title: "Last Name", placeholder: "Enter your last name", text: $lastName, showValidation: showValidation)

                    CustomTextField(title: "Username", placeholder: "Enter your username", text: $username, showValidation: showValidation)

                    CustomTextField(title: "Bio", placeholder: "Enter your bio", text: $bio, showValidation: showValidation)
                }
                
                CustomButton(title: "Save Changes") {
                    showValidation = true

                    if validateFields() {
                        showPopup = true
                    }
                }
                .padding(.bottom, 20)
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 20)
            .padding(.top, 40)
            .frame(maxHeight: .infinity, alignment: .top)
            .disabled(userViewModel.isLoading)
            
            if showPopup {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                
                CustomPopup(
                    title: "Save Changes?",
                    message: "Are you sure you want to save your changes?",
                    primaryButtonText: "Save",
                    secondaryButtonText: "Cancel",
                    primaryAction: {
                        showPopup = false

                        Task {
                            await userViewModel.updateProfile(auth: auth, firstName: firstName, lastName: lastName, username: username, bio: bio, profileImage: newProfilePicture)

                            if userViewModel.errorMessage.isEmpty {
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
            
            if userViewModel.isLoading {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
            }
        }
        .onAppear { loadPlayerData() }
        .sheet(isPresented: $showProfilePictures) {
            ProfilePictureSelectionView(
                newProfilePicture: $newProfilePicture
            )
        }
    }
    
    private func loadPlayerData() {

        if let player = auth.player {

            firstName = player.firstName
            lastName = player.lastName
            username = player.username
            bio = player.bio
            newProfilePicture = player.profileImage
        }
    }
    
    private func validateFields() -> Bool {
        return !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !bio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !newProfilePicture.isEmpty
    }
}

#Preview {

    let auth = AuthViewModel()

    auth.player = Player(
        id: "test123",
        username: "Zahraa123",
        firstName: "Zahraa",
        lastName: "Ahmed",
        email: "test@example.com",
        profileImage: "avatar_01",
        bio: "I love quizzes!"
    )

    return EditProfileView(showSuccessToast: .constant(false))
        .environment(auth)
}
