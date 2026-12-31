//
//  PublicProfile.swift
//  Outsmart
//
//  Created by Zahraa on 15/12/2026.
//

import Foundation

struct PublicProfile: Identifiable, Codable {

    let id: String
    var username: String
    var firstName: String
    var lastName: String
    var profileImage: String
    var bio: String
    var level: Int
    var isPrivate: Bool
    var points: Int?
    var achievements: [String]?
    
    init(player: Player) {
        self.id = player.id
        self.username = player.username
        self.firstName = player.firstName
        self.lastName = player.lastName
        self.profileImage = player.profileImage
        self.bio = player.bio
        self.level = player.level
        self.isPrivate = player.isPrivate
        self.points = player.points
        self.achievements = player.achievements
    }
}
