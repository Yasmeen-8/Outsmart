//
//  AuthService.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import Foundation
import FirebaseAuth

class AuthService {
    func signIn(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        
        return result.user.uid
    }
    
    func signUp(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().createUser(
            withEmail: email,
            password: password
        )
        return result.user.uid
    }
    
    func deleteAccount(userID: String) async throws {

        guard let user = Auth.auth().currentUser,
              user.uid == userID else {
            throw NSError(
                domain: "AuthService",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "Account could not be verified."
                ]
            )
        }
        try await user.delete()
    }
    
    func signOut() throws {
        try Auth.auth().signOut()
    }
}


