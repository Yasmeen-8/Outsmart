//
//  FriendRequest.swift
//  Outsmart
//
//  Created by Zahraa on 14/12/2026.
//

import Foundation

enum FriendRequestStatus: String, Codable {
    case pending
    case accepted
    case declined
    case cancelled
    case removed
}

struct FriendRequest: Identifiable, Codable {
    let id: String
    let senderID: String
    let receiverID: String
    var status: FriendRequestStatus = .pending
    let createdAt: Date
}
