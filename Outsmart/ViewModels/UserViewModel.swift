//
//  UserViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
class UserViewModel {

    private let userService = UserService()

    var isLoading = false
    var errorMessage = ""

    func updateProfile(auth: AuthViewModel, firstName: String, lastName: String, username: String, bio: String, profileImage: String) async {

        guard let player = auth.player else {
            errorMessage = "Player not found."
            return
        }

        isLoading = true
        errorMessage = ""

        do {
            try await userService.updatePlayer(userID: player.id, firstName: firstName, lastName: lastName, username: username, bio: bio, profileImage: profileImage)

            auth.player?.firstName = firstName
            auth.player?.lastName = lastName
            auth.player?.username = username
            auth.player?.bio = bio
            auth.player?.profileImage = profileImage

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
    
    // Change account privacy
    func updatePrivacy(auth: AuthViewModel, isPrivate: Bool) async {

        guard let player = auth.player else {
            errorMessage = "Player not found."
            return
        }

        isLoading = true
        errorMessage = ""

        do {
            try await userService.updatePrivacy(userID: player.id, isPrivate: isPrivate)

            if auth.player?.id == player.id {
                auth.player?.isPrivate = isPrivate
            }

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
    
    
}
