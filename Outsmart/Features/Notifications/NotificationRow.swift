//
//  NotificationRow.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import SwiftUI

struct NotificationRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let notification: Notification

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Determine the icon based on the notification type
    private var notificationIcon: String {
        switch notification.type {
        case .gameInvite:
            return "gamecontroller.fill"
        case .friendRequest:
            return "person.badge.plus"
        case .adminMessage:
            return "shield.checkered"
        case .quizPublishRequest:
            return "doc.text.fill"
        case .playerReport:
            return "person.crop.circle.badge.exclamationmark"
        case .quizReport:
            return "flag.fill"
        case .feedback:
            return "bubble.left.fill"
        case .friendRequestAccepted:
            return "person.fill.checkmark"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: notificationIcon)
                .font(.system(size: 20))
                .foregroundStyle(theme.buttonText)
                .frame(width: 45, height: 45)
                .background(theme.primary)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .top, spacing: 8) {
                    Text(notification.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(theme.text)

                    Spacer(minLength: 5)

                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        Text(formattedTime(currentDate: context.date))
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryText)
                            .fixedSize()
                    }
                }

                Text(notification.message)
                    .font(.system(size: 15))
                    .foregroundStyle(theme.bodyText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    // Display the largest applicable time unit
    private func formattedTime(currentDate: Date) -> String {
        let seconds = Int(currentDate.timeIntervalSince(notification.createdAt))

        let minutes = seconds / 60
        let hours = minutes / 60
        let days = hours / 24
        let weeks = days / 7

        if seconds < 60 {
            return "Just now"
        } else if minutes < 60 {
            return "\(minutes)m ago"
        } else if hours < 24 {
            return "\(hours)h ago"
        } else if days < 7 {
            return "\(days)d ago"
        } else {
            return "\(weeks)w ago"
        }
    }
}
