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

/// A player's level, XP inside that level, and lifetime points.
nonisolated struct PlayerProgress: Equatable, Sendable {
    static let xpPerLevel = 100

    var level: Int
    var xp: Int
    var points: Int

    /// Builds level and XP from a lifetime points total (every point earned is 1 XP).
    /// Players start at level 1 and level up every `xpPerLevel` XP.
    init(totalPoints: Int) {
        let total = max(totalPoints, 0)
        self.points = total
        self.level = 1 + total / Self.xpPerLevel
        self.xp = total % Self.xpPerLevel
    }
}
