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
}
