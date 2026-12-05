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
    var userID: String? = nil
    var errorMessage = ""
    var isLoading = false
    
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
    
}
