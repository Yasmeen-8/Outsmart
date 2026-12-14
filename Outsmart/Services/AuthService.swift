//
//  AuthService.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import Foundation
import FirebaseAuth

class AuthService {

    // Sign in
    func signIn(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)

        return result.user.uid
    }

    // Sign up
    func signUp(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)

        return result.user.uid
    }

    // Delete account
    func deleteAccount(userID: String) async throws {
        guard let user = Auth.auth().currentUser, user.uid == userID else {
            throw NSError(domain: "AuthService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Account could not be verified."])
        }

        try await user.delete()
    }

    // Sign out
    func signOut() throws {
        try Auth.auth().signOut()
    }
    
    // Get the currently authenticated user's ID
    @MainActor
    func getCurrentUserID() async -> String? {
        await withCheckedContinuation { continuation in
            var handle: AuthStateDidChangeListenerHandle?

            handle = Auth.auth().addStateDidChangeListener { auth, user in
                if let handle = handle {
                    auth.removeStateDidChangeListener(handle)
                }

                continuation.resume(returning: user?.uid)
            }
        }
    }
    
    // Validate the existing authentication session
    func validateSession() async throws {
        guard let user = Auth.auth().currentUser else {
            throw NSError(domain: "AuthService", code: 1, userInfo: [NSLocalizedDescriptionKey: "No active session."])
        }

        try await user.reload()
        _ = try await user.getIDToken(forcingRefresh: true)
    }

    // Forgot password
    func resetPassword(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }

    // Change password
    func changePassword(currentPassword: String, newPassword: String) async throws {
        guard let user = Auth.auth().currentUser, let email = user.email else {
            throw NSError(domain: "AuthService", code: 1, userInfo: [NSLocalizedDescriptionKey: "User not found."])
        }

        let credential = EmailAuthProvider.credential(withEmail: email, password: currentPassword)

        try await user.reauthenticate(with: credential)

        try await user.updatePassword(to: newPassword)
    }

    // Verify current password
    func verifyPassword(currentPassword: String) async throws {
        guard let user = Auth.auth().currentUser, let email = user.email else {
            throw NSError(domain: "AuthService", code: 1, userInfo: [NSLocalizedDescriptionKey: "User not found."])
        }

        let credential = EmailAuthProvider.credential(withEmail: email, password: currentPassword)

        try await user.reauthenticate(with: credential)
    }

    // Change email
    func changeEmail(currentPassword: String, newEmail: String) async throws {
        try await verifyPassword(currentPassword: currentPassword)

        guard let user = Auth.auth().currentUser else {
            throw NSError(domain: "AuthService", code: 1, userInfo: [NSLocalizedDescriptionKey: "User not found."])
        }

        try await user.sendEmailVerification(beforeUpdatingEmail: newEmail)
    }

    // Retrieve the latest email
    func getCurrentEmail() async throws -> String {
        guard let user = Auth.auth().currentUser else {
            throw NSError(domain: "AuthService", code: 1, userInfo: [NSLocalizedDescriptionKey: "User not found."])
        }

        try await user.reload()

        guard let email = user.email else {
            throw NSError(domain: "AuthService", code: 2, userInfo: [NSLocalizedDescriptionKey: "Email not found."])
        }

        _ = try await user.getIDToken(forcingRefresh: true)

        return email
    }
    
}
