//
//  NotificationRow.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//

import SwiftUI

struct NotificationRow: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    let message: String
    let icon: String
    let createdAt: Date?
    let profileImage: String?

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Used by the Notifications page
    init(notification: Notification, showsTime: Bool = true) {
        self.title = notification.title
        self.message = notification.message
        self.icon = Self.notificationIcon(for: notification.type)
        self.createdAt = showsTime ? notification.createdAt : nil
        self.profileImage = nil
    }

    // Used by chat notification banners
    init(title: String, message: String, icon: String, profileImage: String? = nil) {
        self.title = title
        self.message = message
        self.icon = icon
        self.createdAt = nil
        self.profileImage = profileImage
    }

    private static func notificationIcon(for type: NotificationType) -> String {
        switch type {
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
        case .categorySuggestion:
            return "lightbulb.fill"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            if let profileImage, !profileImage.isEmpty {
                Image(profileImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 45, height: 45)
                    .clipShape(Circle())
            } else {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(theme.buttonText)
                    .frame(width: 45, height: 45)
                    .background(theme.primary)
                    .clipShape(Circle())
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .top, spacing: 8) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(theme.text)

                    Spacer(minLength: 5)

                    if let createdAt {
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            Text(formattedTime(createdAt: createdAt, currentDate: context.date))
                                .font(.system(size: 12))
                                .foregroundStyle(theme.secondaryText)
                                .fixedSize()
                        }
                    }
                }

                Text(message)
                    .font(.system(size: 15))
                    .foregroundStyle(theme.bodyText)
                    .lineLimit(createdAt == nil ? 2 : nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func formattedTime(createdAt: Date, currentDate: Date) -> String {
        let seconds = Int(currentDate.timeIntervalSince(createdAt))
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
