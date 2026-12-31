//
//  Streak.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation

struct Streak {

    let currentStreak: Int
    let longestStreak: Int
    let playedToday: Bool
    let playedDays: Set<Date>

    static let empty = Streak(
        currentStreak: 0,
        longestStreak: 0,
        playedToday: false,
        playedDays: []
    )
}
