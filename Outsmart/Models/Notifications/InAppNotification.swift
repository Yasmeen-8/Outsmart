//
//  InAppNotification.swift
//  Outsmart
//
//  Created by Zahraa on 29/12/2026.
//

import Foundation

enum InAppNotification: Identifiable {
    case notification(Notification)
    case chat(ChatConversation, sender: PublicProfile?)

    var id: String {
        switch self {
        case .notification(let notification):
            return notification.id
        case .chat(let conversation, _):
            return "chat-\(conversation.id)-\(conversation.lastMessageID)"
        }
    }
}
