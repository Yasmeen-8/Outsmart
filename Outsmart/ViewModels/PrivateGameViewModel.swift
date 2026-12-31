//
//  PrivateGameViewModel.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  Holds the current private lobby and keeps it updated live.
//  Uses the same PlayService lobbies as Play Now, so when the host
//  presses start the real quiz opens in GameSessionView.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class PrivateGameViewModel {

    private let service = PlayService()
    private var listener: ListenerRegistration?

    var quizzes: [AdminQuizItem] = []      // quizzes the host can choose from
    var lobby: MatchLobby? = nil           // the waiting room
    var startedLobby: MatchLobby? = nil    // set once the host starts the game
    var isLoading = false
    var errorMessage = ""
    var gameWasClosed = false              // true when the host closes the lobby

    // MARK: - Quizzes

    func loadQuizzes() async {
        guard quizzes.isEmpty else { return }

        do {
            quizzes = try await service.fetchAllQuizzes()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Host

    func createGame(host: Player?, quizID: String?, maxPlayers: Int) async {

        guard let host else {
            errorMessage = "Player not found."
            return
        }

        guard let quiz = quizzes.first(where: { $0.id == quizID }) else {
            errorMessage = "Please choose a quiz."
            return
        }

        isLoading = true
        errorMessage = ""

        do {
            let newLobby = try await service.createLobby(
                quiz: quiz,
                host: matchPlayer(from: host),
                isPrivate: true,
                maxPlayers: maxPlayers
            )
            lobby = newLobby
            startListening(lobbyID: newLobby.id)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // The listener below opens the quiz for everyone, including the host
    func startGame() async {
        guard let lobby else { return }
        errorMessage = ""

        do {
            if try await service.startLobby(id: lobby.id) == false {
                errorMessage = "The game could not be started."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Join

    func joinGame(code: String, player: Player?) async {

        guard let player else {
            errorMessage = "Player not found."
            return
        }

        guard code.count == 6 else {
            errorMessage = "Game codes are 6 characters long."
            return
        }

        isLoading = true
        errorMessage = ""

        do {
            let joinedLobby = try await service.joinPrivateLobby(code: code, player: matchPlayer(from: player))
            lobby = joinedLobby
            startListening(lobbyID: joinedLobby.id)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Leave

    // If the host leaves the waiting room, the lobby is closed for everyone
    func leaveGame(playerID: String?) async {
        guard let lobby, let playerID else { return }

        stopListening()
        self.lobby = nil
        try? await service.leaveLobby(id: lobby.id, playerID: playerID)
    }

    // MARK: - Live updates

    private func startListening(lobbyID: String) {
        stopListening()

        listener = service.listenToLobby(id: lobbyID) { [weak self] updatedLobby in
            Task { @MainActor in
                self?.handleUpdate(updatedLobby)
            }
        }
    }

    private func handleUpdate(_ updatedLobby: MatchLobby?) {
        // Ignore late updates after leaving or starting
        guard lobby != nil, startedLobby == nil else { return }

        guard let updatedLobby else {
            // The host deleted the lobby
            stopListening()
            lobby = nil
            gameWasClosed = true
            return
        }

        lobby = updatedLobby

        if updatedLobby.status == .inProgress {
            // GameSessionView has its own listener from here on
            stopListening()
            startedLobby = updatedLobby
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }

    private func matchPlayer(from player: Player) -> MatchPlayer {
        MatchPlayer(id: player.id, username: player.username, profileImage: player.profileImage)
    }
}
