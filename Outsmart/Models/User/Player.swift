//
//  User.swift
//  Outsmart
//
//  Created by Zahraa on 03/12/2026.
//

import Foundation

struct Player: Identifiable, Codable {

    // Account information
    let id: String
    var username: String
    var firstName : String
    var lastName : String
    var email: String
    var profileImage: String
    var bio: String

    // Player progression
    var level: Int = 1
    var points: Int = 0
    var xp: Int = 0

    var friends: [String] = []
    var achievements: [String] = []
    var unlockedProfileImages: [String] = []
    
    var isBanned: Bool = false
    var banReason: String?
    var bannedUntil: Date?
    
    var isPrivate: Bool = false
}
