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
    private let playerService = PlayerService()
    
    var userID: String? = nil
    var errorMessage = ""
    var isLoading = false
    var isRegistrationSuccessful = false
    
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = ""

        do {
            userID = try await authService.signIn(email: email, password: password)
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
                try await playerService.createPlayer(player: player)

                userID = uid
            } catch {
                errorMessage = error.localizedDescription
                
                let exists = try await playerService.playerExists(userID: uid)
                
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
