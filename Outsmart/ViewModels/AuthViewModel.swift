//
//  AuthViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import Foundation
import Observation
import FirebaseAuth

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
    var isCheckingSession = true
    var hasSessionRestoreFailed = false
    
    //SIGNIN
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = ""

        do {
            let uid = try await authService.signIn(email: email, password: password)

            if try await userService.adminExists(userID: uid) {
                admin = try await userService.getAdmin(userID: uid)
                print("Admin login successful")
            } else if try await userService.playerExists(userID: uid) {
                player = try await userService.getPlayer(userID: uid)

                await syncEmail()

                guard player?.id == uid else {
                    errorMessage = "Your session has expired. Please log in again."
                    isLoading = false
                    return
                }

                Task { await syncProgress() }

                print("Player login successful")
            } else {
                try authService.signOut()
                errorMessage = "Account profile not found."
                isLoading = false
                return
            }

            userID = uid
        } catch {
            errorMessage = getAuthErrorMessage(error)
        }

        isLoading = false
    }
    
    func signUp(firstName: String, lastName: String, username: String, email: String, password: String, profileImage: String, bio: String) async {
        isLoading = true
        errorMessage = ""
        userID = nil
        isRegistrationSuccessful = false

        let normalizedEmail = email.lowercased()

        do {
            let uid = try await authService.signUp(email: normalizedEmail, password: password)

            let player = Player(id: uid, username: username, firstName: firstName, lastName: lastName, email: normalizedEmail, profileImage: profileImage, bio: bio)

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
    
    //Sign out
    func signOut() {
        errorMessage = ""

        do {
            try authService.signOut()

            userID = nil
            player = nil
            admin = nil

        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // Restore the existing authentication session
    func restoreSession() async {
        isCheckingSession = true
        hasSessionRestoreFailed = false
        errorMessage = ""

        defer {
            isCheckingSession = false
        }

        guard let uid = await authService.getCurrentUserID() else {
            return
        }

        do {
            try await authService.validateSession()

            if try await userService.adminExists(userID: uid) {
                admin = try await userService.getAdmin(userID: uid)
                userID = uid

            } else if try await userService.playerExists(userID: uid) {
                player = try await userService.getPlayer(userID: uid)
                await syncEmail()

                guard player?.id == uid else {
                    return
                }

                userID = uid
                Task { await syncProgress() }

            } else {
                try authService.signOut()
                errorMessage = "Account not found."
            }

        } catch {
            let nsError = error as NSError
            let errorCode = AuthErrorCode(rawValue: nsError.code)

            if nsError.domain == AuthErrorDomain &&
                (errorCode == .userNotFound ||
                 errorCode == .userDisabled ||
                 errorCode == .userTokenExpired ||
                 errorCode == .invalidUserToken) {

                signOut()

                if errorMessage.isEmpty {
                    errorMessage = "Your session has expired. Please log in again."
                }

            } else {
                userID = nil
                player = nil
                admin = nil
                hasSessionRestoreFailed = true
                errorMessage = getAuthErrorMessage(error)
            }
        }
    }
    
    func changePassword(currentPassword: String, newPassword: String) async {
        isLoading = true
        errorMessage = ""

        do {
            try await authService.changePassword(currentPassword: currentPassword, newPassword: newPassword)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
    
    func resetPassword(email: String) async {
        isLoading = true
        errorMessage = ""

        do {
            try await authService.resetPassword(email: email)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
    
    func changeEmail(currentPassword: String, newEmail: String) async {
        isLoading = true
        errorMessage = ""

        do {
            try await authService.changeEmail(currentPassword: currentPassword, newEmail: newEmail.lowercased())
        } catch {
            errorMessage = getAuthErrorMessage(error)
        }

        isLoading = false
    }
    
    func verifyPassword(currentPassword: String) async -> Bool {
        isLoading = true
        errorMessage = ""

        do {
            try await authService.verifyPassword(currentPassword: currentPassword)
            isLoading = false
            return true
        } catch {
            let errorCode = AuthErrorCode(rawValue: (error as NSError).code)

            if errorCode == .wrongPassword || errorCode == .invalidCredential {
                errorMessage = "Incorrect password."
            } else {
                errorMessage = getAuthErrorMessage(error)
            }

            isLoading = false
            return false
        }
    }
    
    // Recalculates points, level and XP from game history, saves them to the
    // player's document and updates the signed-in player so the UI refreshes.
    // Includes games played before progress was stored on the account.
    func syncProgress() async {
        guard let playerID = player?.id else { return }

        let historyService = HistoryService()

        // 1. Calculate from history and show it right away, so the profile always
        //    matches Statistics, even if saving below fails.
        let progress: PlayerProgress
        do {
            progress = try await historyService.calculateProgress(userID: playerID)
        } catch {
            print("❌ Player history could not be loaded: \(error)")
            return
        }

        if player?.id == playerID {
            player?.points = progress.points
            player?.level = progress.level
            player?.xp = progress.xp
        }

        // 2. Save to players/{id} and publicProfiles/{id}.
        do {
            try await historyService.saveProgress(progress, userID: playerID)
        } catch {
            // Usually means the Firestore security rules don't allow the player to
            // update their own points / level / xp fields.
            print("❌ Player progress could not be saved: \(error)")
        }
    }

    func syncEmail() async {
        guard let player = player else {
            return
        }

        do {
            let currentEmail = try await authService.getCurrentEmail()

            if currentEmail != player.email {
                try await userService.updateEmail(userID: player.id, newEmail: currentEmail)

                if self.player?.id == player.id {
                    self.player?.email = currentEmail
                }
            }
        } catch {
            guard self.player?.id == player.id else {
                return
            }

            let nsError = error as NSError

            if nsError.domain == AuthErrorDomain {
                let errorCode = AuthErrorCode(rawValue: nsError.code)

                if errorCode == .userTokenExpired || errorCode == .invalidUserToken || errorCode == .userDisabled || errorCode == .userNotFound {
                    signOut()
                    return
                }
            }

            print("Email synchronization failed: \(error.localizedDescription)")
        }
    }
    
    private func getAuthErrorMessage(_ error: Error) -> String {

        let errorCode = AuthErrorCode(rawValue: (error as NSError).code)

        switch errorCode {

        case .wrongPassword, .userNotFound, .invalidCredential:
            return "Incorrect email or password."

        case .invalidEmail:
            return "Please enter a valid email address."

        case .networkError:
            return "Please check your internet connection."

        case .tooManyRequests:
            return "Too many attempts. Please try again later."
            
        case .emailAlreadyInUse:
            return "This email address is already in use."

        case .requiresRecentLogin:
            return "Please log in again and try again."

        case .userMismatch:
            return "Unable to verify your account."

        default:
            return "Something went wrong. Please try again."
            
        }
    }
    
    
}
