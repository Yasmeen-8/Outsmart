//
//  AchievementBadge.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import SwiftUI

struct AchievementBadge: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let achievement: Achievement

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Badge color based on achievement type
    private var badgeColor: Color {

        switch achievement.requirement {

        case .gamesPlayed:
            return theme.primary

        case .perfectGames:
            return .blue

        case .multiplayerWins:
            return .orange

        case .friends:
            return .green
        }
    }

    var body: some View {

        VStack(spacing: 8) {

            Image(systemName: achievement.icon)
                .font(.system(size: 28))
                .foregroundStyle(badgeColor)
                .frame(width: 65, height: 65)
                .background(badgeColor.opacity(0.15))
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .strokeBorder(badgeColor, lineWidth: 2)
                }

            Text(achievement.title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.bodyText)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(minHeight: 32, alignment: .top)
        }
        .frame(width: 90)
    }
}
