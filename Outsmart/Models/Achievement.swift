//
//  Achievement.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation

enum AchievementRequirement {
    case gamesPlayed
    case perfectGames
    case multiplayerWins
    case friends
}

struct Achievement: Identifiable {

    let id: String
    let title: String
    let description: String
    let icon: String
    let requirement: AchievementRequirement
    let target: Int

    static let all: [Achievement] = [
        Achievement(id: "first_steps", title: "First Steps", description: "Complete your first game", icon: "flag.fill", requirement: .gamesPlayed, target: 1),
        Achievement(id: "quiz_lover", title: "Quiz Lover", description: "Complete 10 games", icon: "book.fill", requirement: .gamesPlayed, target: 10),
        Achievement(id: "quiz_master", title: "Quiz Master", description: "Complete 50 games", icon: "brain.head.profile", requirement: .gamesPlayed, target: 50),
        Achievement(id: "perfectionist", title: "Perfectionist", description: "Complete a game with 100% accuracy", icon: "target", requirement: .perfectGames, target: 1),
        Achievement(id: "flawless", title: "Flawless", description: "Complete 5 perfect games", icon: "star.fill", requirement: .perfectGames, target: 5),
        Achievement(id: "first_victory", title: "First Victory", description: "Win your first multiplayer game", icon: "trophy.fill", requirement: .multiplayerWins, target: 1),
        Achievement(id: "champion", title: "Champion", description: "Win 10 multiplayer games", icon: "crown.fill", requirement: .multiplayerWins, target: 10),
        Achievement(id: "friendly_face", title: "Friendly Face", description: "Make your first friend", icon: "person.fill", requirement: .friends, target: 1),
        Achievement(id: "social_butterfly", title: "Social Butterfly", description: "Have 5 friends", icon: "person.2.fill", requirement: .friends, target: 5),
        Achievement(id: "popular", title: "Popular", description: "Have 10 friends", icon: "person.3.fill", requirement: .friends, target: 10)
    ]
}
