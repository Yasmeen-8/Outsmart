//
//  StreakCard.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import SwiftUI

struct StreakCard: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let streak: Streak

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Dates of the current week
    private var weekDays: [Date] {

        let calendar = Calendar.current

        guard let start = calendar.dateInterval(of: .weekOfYear, for: Date())?.start else {
            return []
        }

        return (0..<7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: start)
        }
    }

    var body: some View {

        VStack(alignment: .leading, spacing: 15) {

            // Streak information
            HStack(spacing: 12) {

                Image(systemName: "flame.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(theme.primary)

                VStack(alignment: .leading, spacing: 5) {

                    Text("\(streak.currentStreak) Day Streak")
                        .font(.system(size: 24))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)

                    Text("Longest streak: \(streak.longestStreak) days")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()
            }

            // Weekly playing activity
            HStack(spacing: 4) {

                ForEach(weekDays, id: \.self) { date in

                    let played = streak.playedDays.contains(Calendar.current.startOfDay(for: date))

                    VStack(spacing: 6) {

                        Text(date.formatted(.dateTime.weekday(.narrow)))
                            .font(.system(size: 13))
                            .foregroundStyle(theme.secondaryText)

                        Image(systemName: played ? "checkmark" : "flame")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(played ? theme.buttonText : theme.secondaryText)
                            .frame(width: 28, height: 28)
                            .background(played ? theme.primary : theme.secondaryText.opacity(0.15))
                            .clipShape(Circle())
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            // Streak status
            Text(streak.playedToday ? "You've played today!" : "Play today to keep your streak going!")
                .font(.system(size: 13))
                .foregroundStyle(theme.secondaryText)
                .frame(maxWidth: .infinity)
        }
        .padding(16)
        .background(theme.surface)
        .cornerRadius(15)
    }
}

#Preview {

    StreakCard(streak: .empty)
        .padding()
        .environment(ThemeViewModel())
}
