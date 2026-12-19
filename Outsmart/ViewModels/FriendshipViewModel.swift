
//
//  FriendshipViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class FriendshipViewModel {

    private let friendshipService = FriendshipService()

    // MARK: - Listener Properties

    @ObservationIgnored
    private var incomingRequestsListener: ListenerRegistration?

    @ObservationIgnored
    private var outgoingRequestsListener: ListenerRegistration?

    @ObservationIgnored
    private var friendsListener: ListenerRegistration?

    @ObservationIgnored
    private var friendsUpdateTask: Task<Void, Never>?

    @ObservationIgnored
    private var listeningUserID: String?


    // MARK: - Friendship Data

    var friends: [PublicProfile] = []
    var incomingRequests: [FriendRequest] = []
    var outgoingRequests: [FriendRequest] = []
    var searchResults: [PublicProfile] = []

    // Stores previously retrieved public profiles
    var requestProfiles: [String: PublicProfile] = [:]


    // MARK: - Loading and Error States

    var isLoading = false
    var errorMessage = ""

    var isSearchingPlayers = false
    var searchErrorMessage = ""

    var hasLoadedFriendshipData = false


    // MARK: - Toast Properties

    var toastMessage = ""
    var isToastSuccess = true
    var showToast = false

    private var toastTask: Task<Void, Never>? = nil


    // MARK: - Real-Time Listeners

    // Loads initial friendship data and starts listeners
    func initializeFriendshipData(auth: AuthViewModel) async {

        guard !isLoading else {
            return
        }

        stopListening()

        await loadFriendshipData(auth: auth)

        guard hasLoadedFriendshipData,
              !Task.isCancelled else {
            return
        }

        startListening(auth: auth)
    }


    // Starts all real-time friendship listeners
    func startListening(auth: AuthViewModel) {

        // Make sure a player is logged in
        guard let userID = auth.player?.id else {
            return
        }

        // Prevent duplicate listeners
        guard listeningUserID != userID else {
            return
        }

        // Remove previous listeners
        stopListening()

        listeningUserID = userID

        // Listen to incoming requests
        incomingRequestsListener = friendshipService
            .listenToIncomingRequests(userID: userID) { [weak self] result in

                Task { @MainActor in

                    guard let self = self,
                          self.listeningUserID == userID,
                          auth.player?.id == userID else {
                        return
                    }

                    switch result {

                    case .success(let requests):

                        // Update incoming requests
                        self.incomingRequests = requests

                        // Retrieve missing sender profiles
                        do {

                            try await self.loadMissingRequestProfiles(
                                requests: requests,
                                isIncoming: true,
                                userID: userID
                            )

                        } catch {

                            if self.listeningUserID == userID {
                                self.handleListenerError(error)
                            }
                        }

                    case .failure(let error):

                        self.handleListenerError(error)
                    }
                }
            }

        // Listen to outgoing requests
        outgoingRequestsListener = friendshipService
            .listenToOutgoingRequests(userID: userID) { [weak self] result in

                Task { @MainActor in

                    guard let self = self,
                          self.listeningUserID == userID,
                          auth.player?.id == userID else {
                        return
                    }

                    switch result {

                    case .success(let requests):

                        // Update outgoing requests
                        self.outgoingRequests = requests

                        // Retrieve missing receiver profiles
                        do {

                            try await self.loadMissingRequestProfiles(
                                requests: requests,
                                isIncoming: false,
                                userID: userID
                            )

                        } catch {

                            if self.listeningUserID == userID {
                                self.handleListenerError(error)
                            }
                        }

                    case .failure(let error):

                        self.handleListenerError(error)
                    }
                }
            }

        // Listen to changes in the player's friend IDs
        friendsListener = friendshipService
            .listenToFriendIDs(userID: userID) { [weak self] result in

                Task { @MainActor in

                    guard let self = self,
                          self.listeningUserID == userID,
                          auth.player?.id == userID else {
                        return
                    }

                    switch result {

                    case .success(let friendIDs):

                        // Update the logged-in player's friend IDs
                        auth.player?.friends = friendIDs

                        // Cancel the previous friends update
                        self.friendsUpdateTask?.cancel()

                        // Start a new friends update
                        self.friendsUpdateTask = Task {

                            do {

                                try await self.updateFriendsProfiles(
                                    friendIDs: friendIDs,
                                    userID: userID
                                )

                            } catch {

                                guard !Task.isCancelled,
                                      self.listeningUserID == userID else {
                                    return
                                }

                                self.handleListenerError(error)
                            }
                        }

                    case .failure(let error):

                        self.handleListenerError(error)
                    }
                }
            }
    }


    // Stops all real-time friendship listeners
    func stopListening() {

        // Remove Firebase listeners
        incomingRequestsListener?.remove()
        outgoingRequestsListener?.remove()
        friendsListener?.remove()

        // Clear listener references
        incomingRequestsListener = nil
        outgoingRequestsListener = nil
        friendsListener = nil

        // Cancel any ongoing friends update
        friendsUpdateTask?.cancel()
        friendsUpdateTask = nil

        // Clear the listening user's ID
        listeningUserID = nil
    }


    // Handles real-time listener failures
    private func handleListenerError(_ error: Error) {

        stopListening()

        hasLoadedFriendshipData = false

        errorMessage = error.localizedDescription

        triggerToast(
            message: errorMessage,
            isSuccess: false
        )
    }


    // Retrieves missing public profiles for friend requests
    private func loadMissingRequestProfiles(
        requests: [FriendRequest],
        isIncoming: Bool,
        userID: String
    ) async throws {

        for request in requests {

            // Stop if the listener is no longer active
            guard listeningUserID == userID,
                  !Task.isCancelled else {
                return
            }

            // Identify the other player
            let playerID = isIncoming
                ? request.senderID
                : request.receiverID

            // Avoid retrieving profiles we already have
            if requestProfiles[playerID] == nil {

                let profile = try await friendshipService
                    .getPublicProfile(userID: playerID)

                // Make sure the update is still valid
                guard listeningUserID == userID,
                      !Task.isCancelled else {
                    return
                }

                // Store the retrieved profile
                requestProfiles[playerID] = profile
            }
        }
    }


    // Updates the friends list using the latest friend IDs
    private func updateFriendsProfiles(
        friendIDs: [String],
        userID: String
    ) async throws {

        // Create a new friends array
        var updatedFriends: [PublicProfile] = []

        for friendID in friendIDs {

            guard !Task.isCancelled,
                  listeningUserID == userID else {
                return
            }

            // Reuse an existing friend's profile
            if let existingFriend = friends.first(where: {
                $0.id == friendID
            }) {

                updatedFriends.append(existingFriend)

            // Reuse a previously retrieved request profile
            } else if let cachedProfile = requestProfiles[friendID] {

                updatedFriends.append(cachedProfile)

            // Retrieve the profile from Firebase
            } else {

                let profile = try await friendshipService
                    .getPublicProfile(userID: friendID)

                updatedFriends.append(profile)
            }
        }

        // Make sure this update is still valid
        guard listeningUserID == userID,
              !Task.isCancelled else {
            return
        }

        // Replace the old friends list
        friends = updatedFriends
    }


    // MARK: - Toast

    // Displays a toast and dismisses it after three seconds
    func triggerToast(message: String, isSuccess: Bool) {

        // Cancel the previous toast timer
        toastTask?.cancel()

        toastMessage = message
        isToastSuccess = isSuccess
        showToast = true

        toastTask = Task {

            do {

                try await Task.sleep(for: .seconds(3))

                showToast = false

            } catch {
                // The previous toast timer was cancelled
            }
        }
    }


    // MARK: - Load Friendship Data

    // Loads all initial friendship data
    func loadFriendshipData(auth: AuthViewModel) async {

        guard !isLoading else {
            return
        }

        guard let player = auth.player else {

            hasLoadedFriendshipData = false
            errorMessage = "Player information is unavailable."

            return
        }

        hasLoadedFriendshipData = false
        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            // Retrieve friends
            friends = try await friendshipService
                .getFriends(userID: player.id)

            // Retrieve incoming requests
            incomingRequests = try await friendshipService
                .getIncomingRequests(userID: player.id)

            // Retrieve outgoing requests
            outgoingRequests = try await friendshipService
                .getOutgoingRequests(userID: player.id)

            // Retrieve incoming request profiles
            for request in incomingRequests {

                try await loadRequestProfile(
                    userID: request.senderID
                )
            }

            // Retrieve outgoing request profiles
            for request in outgoingRequests {

                try await loadRequestProfile(
                    userID: request.receiverID
                )
            }

            // Make sure the same player is still logged in
            guard !Task.isCancelled,
                  auth.player?.id == player.id else {
                return
            }

            // Synchronize the logged-in player's friends
            syncFriends(auth: auth)

            hasLoadedFriendshipData = true

        } catch {

            guard !Task.isCancelled else {
                return
            }

            errorMessage = error.localizedDescription

            triggerToast(
                message: errorMessage,
                isSuccess: false
            )
        }
    }

    // MARK: - Search

    // Searches for players while excluding the current player
    func searchPlayers(
        username: String,
        currentUserID: String
    ) async {

        guard !Task.isCancelled else {
            return
        }

        let searchText = username.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !searchText.isEmpty else {

            searchResults = []
            searchErrorMessage = ""
            isSearchingPlayers = false

            return
        }

        isSearchingPlayers = true
        searchErrorMessage = ""

        do {

            let results = try await friendshipService.searchPlayers(
                username: searchText,
                currentUserID: currentUserID
            )

            guard !Task.isCancelled else {
                return
            }

            searchResults = results

        } catch {

            guard !Task.isCancelled else {
                return
            }

            searchResults = []
            searchErrorMessage = error.localizedDescription
        }

        isSearchingPlayers = false
    }


    // MARK: - Friendship Actions

    // Sends a friend request
    func sendFriendRequest(
        senderID: String,
        receiverID: String
    ) async {

        guard !isLoading,
              hasLoadedFriendshipData,
              listeningUserID == senderID else {
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            try await friendshipService.sendFriendRequest(
                senderID: senderID,
                receiverID: receiverID
            )

            // The listeners automatically update the requests

            guard listeningUserID == senderID,
                  hasLoadedFriendshipData else {
                return
            }

            triggerToast(
                message: "Friend request sent successfully!",
                isSuccess: true
            )

        } catch {

            guard listeningUserID == senderID else {
                return
            }

            errorMessage = error.localizedDescription

            triggerToast(
                message: errorMessage,
                isSuccess: false
            )
        }
    }


    // Accepts a friend request
    func acceptFriendRequest(
        requestID: String,
        auth: AuthViewModel
    ) async {

        guard !isLoading,
              hasLoadedFriendshipData else {
            return
        }

        guard let player = auth.player,
              listeningUserID == player.id else {
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            try await friendshipService.acceptFriendRequest(
                requestID: requestID
            )

            // The listeners automatically update
            // incoming requests and friends

            guard listeningUserID == player.id,
                  hasLoadedFriendshipData else {
                return
            }

            triggerToast(
                message: "Friend request accepted!",
                isSuccess: true
            )

        } catch {

            guard listeningUserID == player.id else {
                return
            }

            errorMessage = error.localizedDescription

            triggerToast(
                message: errorMessage,
                isSuccess: false
            )
        }
    }


    // Declines a friend request
    func declineFriendRequest(
        requestID: String,
        userID: String
    ) async {

        guard !isLoading,
              hasLoadedFriendshipData,
              listeningUserID == userID else {
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            try await friendshipService.declineFriendRequest(
                requestID: requestID
            )

            // The listeners automatically update the requests

            guard listeningUserID == userID,
                  hasLoadedFriendshipData else {
                return
            }

            triggerToast(
                message: "Friend request declined.",
                isSuccess: true
            )

        } catch {

            guard listeningUserID == userID else {
                return
            }

            errorMessage = error.localizedDescription

            triggerToast(
                message: errorMessage,
                isSuccess: false
            )
        }
    }


    // Cancels a friend request
    func cancelFriendRequest(
        requestID: String,
        userID: String
    ) async {

        guard !isLoading,
              hasLoadedFriendshipData,
              listeningUserID == userID else {
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            try await friendshipService.cancelFriendRequest(
                requestID: requestID
            )

            // The listeners automatically update the requests

            guard listeningUserID == userID,
                  hasLoadedFriendshipData else {
                return
            }

            triggerToast(
                message: "Friend request cancelled.",
                isSuccess: true
            )

        } catch {

            guard listeningUserID == userID else {
                return
            }

            errorMessage = error.localizedDescription

            triggerToast(
                message: errorMessage,
                isSuccess: false
            )
        }
    }


    // Removes an existing friend
    func removeFriend(
        auth: AuthViewModel,
        friendID: String
    ) async {

        guard !isLoading,
              hasLoadedFriendshipData else {
            return
        }

        guard let player = auth.player,
              listeningUserID == player.id else {
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            try await friendshipService.removeFriend(
                userID: player.id,
                friendID: friendID
            )

            // The friends listener automatically updates the list

            guard listeningUserID == player.id,
                  hasLoadedFriendshipData else {
                return
            }

            triggerToast(
                message: "Friend removed successfully.",
                isSuccess: true
            )

        } catch {

            guard listeningUserID == player.id else {
                return
            }

            errorMessage = error.localizedDescription

            triggerToast(
                message: errorMessage,
                isSuccess: false
            )
        }
    }


    // MARK: - Friendship Status

    // Checks whether a player is already a friend
    func isFriend(playerID: String) -> Bool {

        return friends.contains { friend in
            friend.id == playerID
        }
    }


    // Checks whether a request was sent to a player
    func hasOutgoingRequest(playerID: String) -> Bool {

        return outgoingRequests.contains { request in
            request.receiverID == playerID
        }
    }


    // Checks whether a request was received from a player
    func hasIncomingRequest(playerID: String) -> Bool {

        return incomingRequests.contains { request in
            request.senderID == playerID
        }
    }


    // MARK: - Helper Functions

    // Synchronizes the logged-in player's friend IDs
    func syncFriends(auth: AuthViewModel) {

        auth.player?.friends = friends.map { friend in
            friend.id
        }
    }


    // Retrieves and stores a public profile
    func loadRequestProfile(userID: String) async throws {

        let profile = try await friendshipService
            .getPublicProfile(userID: userID)

        requestProfiles[userID] = profile
    }
}
