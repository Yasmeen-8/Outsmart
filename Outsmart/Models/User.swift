//
//  User.swift
//  Outsmart
//
//  Created by Zahraa on 03/12/2026.
//

import Foundation

struct User: Identifiable, Codable {

    // Account information
    let id: String
    var username: String
    var email: String
    var profileImage: String
    var bio: String
    var role: String = "player"

    // Player progression
    var level: Int = 1
    var points: Int = 0
    var xp: Int = 0

    var friends: [String] = []
    var achievementIDs: [String] = []
    var unlockedProfileImages: [String] = []
    
    var isBanned: Bool = false
    var banReason: String?
    var bannedUntil: Date?
}
