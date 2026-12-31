//
//  FriendshipService.swift
//  Outsmart
//
//  Created by Zahraa on 14/12/2026.
//

import Foundation
import FirebaseFirestore

class FriendshipService {

    private let db = Firestore.firestore()
    private let notificationService = NotificationService()

    // Send a friend request and notify the receiver
    func sendFriendRequest(senderID: String, receiverID: String) async throws {
        // Prevent sending a request to yourself
        guard senderID != receiverID else {
            throw NSError(domain: "FriendshipService", code: 1, userInfo: [NSLocalizedDescriptionKey: "You cannot send a friend request to yourself."])
        }

        // Generate the request ID
        let requestID = [senderID, receiverID].sorted().joined(separator: "_")
        let request = FriendRequest(id: requestID, senderID: senderID, receiverID: receiverID, createdAt: Date())
        let requestRef = db.collection("friendRequests").document(requestID)
        let requestData = try Firestore.Encoder().encode(request)
        let senderRef = db.collection("players").document(senderID)

        // Generate a unique notification reference before the transaction
        let notificationRef = db.collection("notifications").document()

        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                let existingRequest = try transaction.getDocument(requestRef)
                let senderDocument = try transaction.getDocument(senderRef)
                let sender = try senderDocument.data(as: Player.self)

                // Prevent sending a request to an existing friend
                guard !sender.friends.contains(receiverID) else {
                    throw NSError(domain: "FriendshipService", code: 2, userInfo: [NSLocalizedDescriptionKey: "You are already friends with this player."])
                }

                // Prevent duplicate pending requests
                if existingRequest.exists {
                    let oldRequest = try existingRequest.data(as: FriendRequest.self)
                    if oldRequest.status == .pending {
                        throw NSError(domain: "FriendshipService", code: 3, userInfo: [NSLocalizedDescriptionKey: "A pending friend request already exists."])
                    }
                }

                // Prepare the notification
                let notification = try self.notificationService.prepareNotification(recipientID: receiverID, senderID: senderID, type: .friendRequest, title: "New Friend Request", message: "@\(sender.username) wants to outsmart you!", relatedID: requestID)

                // Store the request and notification in the same transaction
                transaction.setData(requestData, forDocument: requestRef)

                var notificationData = notification.data
                notificationData["id"] = notificationRef.documentID
                transaction.setData(notificationData, forDocument: notificationRef)

                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }
    
    // Listen for changes to received friend requests
    func listenToIncomingRequests(
        userID: String,
        completion: @escaping (Result<[FriendRequest], Error>) -> Void
    ) -> ListenerRegistration {

        return db.collection("friendRequests")
            .whereField("receiverID", isEqualTo: userID)
            .whereField("status", isEqualTo: "pending")
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else {
                    return
                }

                do {
                    let requests = try snapshot.documents.map { document in
                        try document.data(as: FriendRequest.self)
                    }

                    completion(.success(requests))

                } catch {
                    completion(.failure(error))
                }
            }
    }
    
    // Listen for changes to sent friend requests
    func listenToOutgoingRequests( userID: String, completion: @escaping (Result<[FriendRequest], Error>) -> Void) -> ListenerRegistration {
        return db.collection("friendRequests")
            .whereField("senderID", isEqualTo: userID)
            .whereField("status", isEqualTo: "pending")
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else {
                    return
                }

                do {
                    let requests = try snapshot.documents.map { document in
                        try document.data(as: FriendRequest.self)
                    }

                    completion(.success(requests))

                } catch {
                    completion(.failure(error))
                }
            }
    }
    
    // Listen for changes to the player's friend IDs
    func listenToFriendIDs(
        userID: String,
        completion: @escaping (Result<[String], Error>) -> Void
    ) -> ListenerRegistration {

        return db.collection("players")
            .document(userID)
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else {
                    return
                }

                do {
                    let player = try snapshot.data(as: Player.self)

                    completion(.success(player.friends))

                } catch {
                    completion(.failure(error))
                }
            }
    }
    
    //getting all requests that you got
    func getIncomingRequests(userID: String) async throws -> [FriendRequest] {
        let snapshot = try await db.collection("friendRequests")
            .whereField("receiverID", isEqualTo: userID)
            .whereField("status", isEqualTo: "pending")
            .getDocuments()
        
        //decode into swift objects
        return try snapshot.documents.map { document in
            try document.data(as: FriendRequest.self)
        }
    }
    
    // Retrieves a friend request regardless of its current status.
    func getFriendRequest(requestID: String) async throws -> FriendRequest? {
        let document = try await db.collection("friendRequests").document(requestID).getDocument(source: .server)

        guard document.exists else {
            return nil
        }

        return try document.data(as: FriendRequest.self)
    }
    
    //getting all requests that you sent
    func getOutgoingRequests(userID: String) async throws -> [FriendRequest] {

        let snapshot = try await db.collection("friendRequests")
            .whereField("senderID", isEqualTo: userID)
            .whereField("status", isEqualTo: "pending")
            .getDocuments()

        return try snapshot.documents.map { document in
            try document.data(as: FriendRequest.self)
        }
    }

    // Accept a friend request and notify the original sender
    func acceptFriendRequest(requestID: String) async throws {
        let requestRef = db.collection("friendRequests").document(requestID)
        let notificationRef = db.collection("notifications").document()

        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                let requestDocument = try transaction.getDocument(requestRef)
                let friendRequest = try requestDocument.data(as: FriendRequest.self)

                guard friendRequest.status == .pending else {
                    throw NSError(domain: "FriendshipService", code: 6, userInfo: [NSLocalizedDescriptionKey: "This friend request is no longer pending."])
                }

                let senderRef = self.db.collection("players").document(friendRequest.senderID)
                let receiverRef = self.db.collection("players").document(friendRequest.receiverID)

                let receiverDocument = try transaction.getDocument(receiverRef)
                let receiver = try receiverDocument.data(as: Player.self)

                // Create the acceptance notification
                let notification = Notification(id: notificationRef.documentID, recipientID: friendRequest.senderID, senderID: friendRequest.receiverID, type: .friendRequestAccepted, title: "Friend Request Accepted", message: "@\(receiver.username) accepted your friend request!", createdAt: Date(), isRead: false, relatedID: requestID)

                let notificationData = try Firestore.Encoder().encode(notification)

                // Add each player to the other player's friends list
                transaction.updateData(["friends": FieldValue.arrayUnion([friendRequest.receiverID])], forDocument: senderRef)
                transaction.updateData(["friends": FieldValue.arrayUnion([friendRequest.senderID])], forDocument: receiverRef)

                // Update the request status
                transaction.updateData(["status": FriendRequestStatus.accepted.rawValue], forDocument: requestRef)

                // Save the acceptance notification
                transaction.setData(notificationData, forDocument: notificationRef)

                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }
    
    //decline request
    func declineFriendRequest(requestID: String) async throws {

        let requestRef = db.collection("friendRequests").document(requestID)

        try await requestRef.updateData(["status": FriendRequestStatus.declined.rawValue])
    }
    
    //cancel request
    func cancelFriendRequest(requestID: String) async throws {

        let requestRef = db.collection("friendRequests").document(requestID)

        try await requestRef.updateData(["status": FriendRequestStatus.cancelled.rawValue])
    }
    
    //unfried
    func removeFriend(userID: String, friendID: String) async throws {

        let requestID = [userID, friendID].sorted().joined(separator: "_")

        let requestRef = db.collection("friendRequests").document(requestID)
        
        _ = try await db.runTransaction { transaction, errorPointer in

            do {

                let requestDocument = try transaction.getDocument(requestRef)

                let friendRequest = try requestDocument.data(as: FriendRequest.self)
                
                guard friendRequest.status == .accepted else {
                    throw NSError(domain: "FriendshipService", code: 7, userInfo: [NSLocalizedDescriptionKey: "This friendship does not exist."])
                }
                
                let senderRef = self.db.collection("players").document(friendRequest.senderID)

                let receiverRef = self.db.collection("players").document(friendRequest.receiverID)
                
                transaction.updateData(["friends": FieldValue.arrayRemove([friendRequest.receiverID])], forDocument: senderRef)

                transaction.updateData(["friends": FieldValue.arrayRemove([friendRequest.senderID])], forDocument: receiverRef)
                
                transaction.updateData(["status": FriendRequestStatus.removed.rawValue], forDocument: requestRef)
                return nil

            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }
    
    // Retrieve the player's friend IDs
    func getFriendIDs(userID: String) async throws -> [String] {
        let document = try await db.collection("players").document(userID).getDocument(source: .server)
        
        let player = try document.data(as: Player.self)
        return player.friends
    }
    
    // Retrieve friends' public profiles
    func getFriends(userID: String) async throws -> [PublicProfile] {
        let friendIDs = try await getFriendIDs(userID: userID)

        var friends: [PublicProfile] = []
        var missingIDs: [String] = []

        for friendID in friendIDs {
            switch await lookUpFriend(friendID: friendID) {
            case .active(let profile):
                friends.append(profile)
            case .hidden:
                continue
            case .missing:
                missingIDs.append(friendID)
            }
        }

        await removeMissingFriends(userID: userID, missingIDs: missingIDs)

        return friends
    }

    enum FriendLookup {
        case active(PublicProfile)
        case hidden
        case missing
    }

    // Check a friend's account
    func lookUpFriend(friendID: String) async -> FriendLookup {
        if let playerDocument = try? await db.collection("players").document(friendID).getDocument() {
            guard playerDocument.exists else { return .missing }

            if let player = try? playerDocument.data(as: Player.self), player.isBanActive() {
                return .hidden
            }
        }

        guard let document = try? await db.collection("publicProfiles").document(friendID).getDocument() else {
            return .hidden
        }

        // Skip friends whose public profile is missing or can't be decoded,
        // so one bad document doesn't break the whole friends list / leaderboard.
        guard document.exists else { return .missing }
        guard let profile = try? document.data(as: PublicProfile.self) else { return .hidden }

        return profile.isBanActive() ? .hidden : .active(profile)
    }

    // Remove deleted friends
    func removeMissingFriends(userID: String, missingIDs: [String]) async {
        guard !missingIDs.isEmpty else { return }

        do {
            try await db.collection("players").document(userID).updateData([
                "friends": FieldValue.arrayRemove(missingIDs)
            ])
        } catch {
            print("Missing friends could not be removed: \(error)")
        }
    }
    
    // Search for players by username
    func searchPlayers(username: String, currentUserID: String) async throws -> [PublicProfile] {
        let search = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !search.isEmpty else { return [] }

        let snapshot = try await db.collection("publicProfiles").getDocuments()

        let profiles = try snapshot.documents.map { document in
            try document.data(as: PublicProfile.self)
        }

        let results = profiles.filter { profile in
            profile.id != currentUserID &&
            profile.username.lowercased().hasPrefix(search)
        }.sorted {
            $0.username.lowercased() < $1.username.lowercased()
        }

        return Array(results.prefix(20))
    }
    
    // Retrieve a player's public profile
    func getPublicProfile(userID: String) async throws -> PublicProfile {
        let document = try await db.collection("publicProfiles").document(userID).getDocument()

        return try document.data(as: PublicProfile.self)
    }
}
