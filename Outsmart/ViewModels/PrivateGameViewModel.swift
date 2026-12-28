//
//  PrivateGameViewModel.swift
//  Outsmart
//
//  Created by Nabaa Hamza on 15/12/2026.
//  Holds the current private game and keeps it updated live.
//

import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class PrivateGameViewModel {

    private let service = PrivateGameService()
    private var listener: ListenerRegistration?

    var game: PrivateGame? = nil
    var isLoading = false
    var errorMessage = ""
    var gameWasClosed = false      // true when the host closes the lobby

    // MARK: - Host

    func createGame(host: Player?, quizTitle: String, maxPlayers: Int) async {

        guard let host else {
            errorMessage = "Player not found."
            return
        }

        let title = quizTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else {
            errorMessage = "Please enter a quiz name."
            return
        }

        isLoading = true
        errorMessage = ""

        do {
            let newGame = try await service.createGame(host: host, quizTitle: title, maxPlayers: maxPlayers)
            game = newGame
            startListening(gameID: newGame.id)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func startGame() async {
        guard let game else { return }

        do {
            try await service.startGame(gameID: game.id)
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
            let joinedGame = try await service.joinGame(code: code, player: player)
            game = joinedGame
            startListening(gameID: joinedGame.id)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Leave

    func leaveGame(playerID: String?) async {
        guard let game, let playerID else { return }

        stopListening()
        try? await service.leaveGame(game, playerID: playerID)
        self.game = nil
    }

    // MARK: - Live updates

    private func startListening(gameID: String) {
        stopListening()

        listener = service.listenToGame(gameID: gameID) { [weak self] updatedGame in
            Task { @MainActor in
                guard let self else { return }

                if let updatedGame {
                    self.game = updatedGame
                } else {
                    // The host deleted the game
                    self.stopListening()
                    self.game = nil
                    self.gameWasClosed = true
                }
            }
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }
}
