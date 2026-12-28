//
//  DashboardButton.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

struct DashboardButton: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    let subtitle: String
    let icon: String
    let backgroundColor: Color
    var badgeCount: Int = 0

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Icon and Badge
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundStyle(theme.gameButtonText)

                Spacer()

                if badgeCount > 0 {
                    Text(badgeCount > 99 ? "99+" : "\(badgeCount)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.buttonText)
                        .padding(6)
                        .background(theme.primary)
                        .clipShape(Capsule())
                }
            }

            Spacer(minLength: 5)

            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(theme.gameButtonText)

            Text(subtitle)
                .font(.system(size: 12))
                .foregroundStyle(theme.gameButtonText.opacity(0.8))
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 125, alignment: .leading)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

#Preview {
    DashboardButton(title: "Chats", subtitle: "Your conversations", icon: "bubble.left.and.bubble.right.fill", backgroundColor: AppColors.lightBlue, badgeCount: 2)
        .frame(width: 180)
        .environment(ThemeViewModel())
}
