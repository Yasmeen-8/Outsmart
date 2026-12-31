//
//  Notification.swift
//  Outsmart
//
//  Created by Zahraa on 20/12/2026.
//
import Foundation

enum NotificationType: String, Codable {
    case gameInvite
    case friendRequest
    case friendRequestAccepted
    case adminMessage
    case quizPublishRequest
    case playerReport
    case quizReport
    case feedback
    case categorySuggestion
}

struct Notification: Identifiable, Codable {
    let id: String
    let recipientID: String
    let senderID: String?
    let type: NotificationType
    let title: String
    let message: String
    let createdAt: Date
    var isRead: Bool = false
    let relatedID: String?
}
