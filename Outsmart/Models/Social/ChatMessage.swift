//
//  ChatMessage.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import Foundation

struct ChatMessage: Identifiable, Codable {
    let id: String
    let senderID: String
    let text: String
    let createdAt: Date
}
