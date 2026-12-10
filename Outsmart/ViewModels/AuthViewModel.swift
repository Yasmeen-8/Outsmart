//
//  AuthViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
class AuthViewModel {
    
    private let authService = AuthService()
    private let userService = UserService()
    
    var userID: String? = nil
    var player: Player? = nil
    var admin: Admin? = nil
    var errorMessage = ""
    var isLoading = false
    var isRegistrationSuccessful = false
    
    //SIGNIN
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = ""

        do {
            let uid = try await authService.signIn(
                email: email,
                password: password
            )

            if try await userService.adminExists(userID: uid) {

                admin = try await userService.getAdmin(userID: uid)
                print("Admin login successful")

            } else if try await userService.playerExists(userID: uid) {

                player = try await userService.getPlayer(userID: uid)
                print("Player login successful")

            } else {

                try authService.signOut()
                errorMessage = "Account profile not found."
                isLoading = false
                return
            }

            userID = uid

        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    func signUp(
        firstName: String,
        lastName: String,
        username: String,
        email: String,
        password: String,
        profileImage: String,
        bio: String
    ) async {
        
        isLoading = true
        errorMessage = ""
        userID = nil
        isRegistrationSuccessful = false
        
        let normalizedEmail = email.lowercased()
        
        do {
            let uid = try await authService.signUp(
                email: normalizedEmail,
                password: password
            )
            let player = Player(
                id: uid,
                username: username,
                firstName: firstName,
                lastName: lastName,
                email: normalizedEmail,
                profileImage: profileImage,
                bio: bio
            )
            do {
                try await userService.createPlayer(player: player)

                userID = uid
            } catch {
                errorMessage = error.localizedDescription
                
                let exists = try await userService.playerExists(userID: uid)
                
                if exists == false {
                    try await authService.deleteAccount(userID: uid)
                } else {
                    errorMessage = ""
                }
            }
            
            if errorMessage.isEmpty {
                try authService.signOut()

                userID = nil
                isRegistrationSuccessful = true
            }
            
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
        
    }
}
