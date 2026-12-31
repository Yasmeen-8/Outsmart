//
//  AchievementRow.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import SwiftUI

struct AchievementRow: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let achievement: Achievement
    let isUnlocked: Bool
    let progress: Int

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {

        HStack(spacing: 15) {

            Image(systemName: achievement.icon)
                .font(.system(size: 30))
                .foregroundStyle(isUnlocked ? theme.buttonText : theme.secondaryText)
                .frame(width: 65, height: 65)
                .background(isUnlocked ? theme.primary : theme.secondaryText.opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 8) {

                HStack {

                    Text(achievement.title)
                        .font(.system(size: 18))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)

                    Spacer()

                    Image(systemName: isUnlocked ? "checkmark.circle.fill" : "lock.fill")
                        .foregroundStyle(isUnlocked ? theme.primary : theme.secondaryText)
                }

                Text(achievement.description)
                    .font(.system(size: 14))
                    .foregroundStyle(theme.secondaryText)

                ProgressView(value: Double(progress), total: Double(achievement.target))
                    .tint(theme.primary)

                Text("\(progress)/\(achievement.target)")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .padding(15)
        .background(theme.surface)
        .cornerRadius(15)
    }
}

#Preview {

    VStack(spacing: 15) {

        AchievementRow(achievement: Achievement.all[0], isUnlocked: true, progress: 1)

        AchievementRow(achievement: Achievement.all[1], isUnlocked: false, progress: 4)
    }
    .padding()
    .environment(ThemeViewModel())
}
