//
//  StreakService.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation

class StreakService {

    // Calculate streaks from the player's game history
    func calculateStreak(records: [GameRecord], now: Date = Date(), calendar: Calendar = .current) -> Streak {

        let today = calendar.startOfDay(for: now)

        // Get unique playing days
        let playedDays = Set(records.filter {
            $0.playedAt <= now
        }.map {
            calendar.startOfDay(for: $0.playedAt)
        })

        let sortedDays = playedDays.sorted()

        guard let lastPlayedDay = sortedDays.last else {
            return .empty
        }

        var consecutiveDays = 0
        var longestStreak = 0
        var previousDay: Date?

        // Calculate consecutive playing days
        for day in sortedDays {

            if let previousDay,
               let nextDay = calendar.date(byAdding: .day, value: 1, to: previousDay),
               calendar.isDate(day, inSameDayAs: nextDay) {

                consecutiveDays += 1

            } else {

                consecutiveDays = 1
            }

            longestStreak = max(longestStreak, consecutiveDays)
            previousDay = day
        }

        // Check whether the current streak is still active
        let playedToday = playedDays.contains(today)

        let playedYesterday = calendar.date(byAdding: .day, value: -1, to: today).map {
            calendar.isDate(lastPlayedDay, inSameDayAs: $0)
        } ?? false

        let currentStreak = playedToday || playedYesterday ? consecutiveDays : 0

        return Streak(
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            playedToday: playedToday,
            playedDays: playedDays
        )
    }
}
