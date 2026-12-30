//
//  ChatConversation.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import Foundation

struct ChatConversation: Identifiable, Codable {
    let id: String
    let participantIDs: [String]
    var lastMessage: String
    var lastMessageAt: Date
    var lastMessageID: String
    var lastSenderID: String
    var lastReadMessageIDs: [String: String]?
    var deletedAtByUser: [String: Date]? = nil
}
