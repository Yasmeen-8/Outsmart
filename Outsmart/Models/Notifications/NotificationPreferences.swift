//
//  NotificationPreferences.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import Foundation

struct NotificationPreferences: Codable {
    var friendRequests: Bool = true
    var friendRequestAccepted: Bool = true
    var chatMessages: Bool = true
    var inAppBanners: Bool = true
    var deviceNotifications: Bool = true

    // Check whether a notification type is enabled
    func isEnabled(for type: NotificationType) -> Bool {
        switch type {
        case .friendRequest:
            return friendRequests
        case .friendRequestAccepted:
            return friendRequestAccepted
        default:
            return true
        }
    }
}
