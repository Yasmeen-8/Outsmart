//
//  LeaderboardViewModel.swift
//  Outsmart
//
//  Created by Zahraa on 30/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
class LeaderboardViewModel {
    private let friendshipService = FriendshipService()
    var entries: [Leaderboard] = []
    var isLoading = false
    var errorMessage = ""

    /// Loads the friends leaderboard.
    /// - Parameter currentPlayer: the signed-in player. Their row uses these in-memory values so a
    ///   quiz that was just finished shows up immediately, even if their public profile is missing.
    func loadLeaderboard(userID: String, currentPlayer: Player? = nil) async {
        // Only show the full loading state the first time; later refreshes update in place.
        isLoading = entries.isEmpty
        errorMessage = ""
        defer { isLoading = false }
        do {
            let friends = try await friendshipService.getFriends(userID: userID)

            let me: Leaderboard
            if let currentPlayer, currentPlayer.id == userID {
                me = Leaderboard(id: currentPlayer.id, username: currentPlayer.username, profileImage: currentPlayer.profileImage, points: currentPlayer.points)
            } else {
                let profile = try await friendshipService.getPublicProfile(userID: userID)
                me = Leaderboard(id: profile.id, username: profile.username, profileImage: profile.profileImage, points: profile.points ?? 0)
            }

            let friendEntries = friends
                .filter { $0.id != userID }
                .map { Leaderboard(id: $0.id, username: $0.username, profileImage: $0.profileImage, points: $0.points ?? 0) }

            guard !Task.isCancelled else { return }
            entries = Self.ranked([me] + friendEntries)
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }

    /// Highest points first; ties broken alphabetically so the order is stable.
    static func ranked(_ entries: [Leaderboard]) -> [Leaderboard] {
        entries.sorted {
            if $0.points == $1.points {
                return $0.username.lowercased() < $1.username.lowercased()
            }
            return $0.points > $1.points
        }
    }
}
