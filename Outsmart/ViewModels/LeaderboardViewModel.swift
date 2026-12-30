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

    func loadLeaderboard(userID: String) async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }
        do {
            let friends = try await friendshipService.getFriends(userID: userID)
            let currentPlayer = try await friendshipService.getPublicProfile(userID: userID)
            let players = [currentPlayer] + friends.filter { $0.id != userID }
            guard !Task.isCancelled else { return }
            entries = players.map { player in
                Leaderboard(id: player.id, username: player.username, profileImage: player.profileImage, points: player.points ?? 0)
            }.sorted {
                if $0.points == $1.points {
                    return $0.username.lowercased() < $1.username.lowercased()
                }
                return $0.points > $1.points
            }
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }
}
