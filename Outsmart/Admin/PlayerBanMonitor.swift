//
//  PlayerBanMonitor.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//


import Foundation
import Observation
import FirebaseFirestore

@MainActor
@Observable
class PlayerBanMonitor {

    private(set) var isBanned = false
    private(set) var bannedUntil: Date?
    private(set) var checkedUserID: String?

    private(set) var currentTime = Date()

    var errorMessage = ""

    @ObservationIgnored
    private var listener: ListenerRegistration?

    @ObservationIgnored
    private var countdownTask: Task<Void, Never>?

    @ObservationIgnored
    private var sessionID = UUID()


    // Checks whether the current ban is active
    var isBanActive: Bool {

        guard isBanned else {
            return false
        }

        guard let bannedUntil else {
            return true
        }

        return bannedUntil > currentTime
    }


    // Calculates the remaining seconds of the ban
    var remainingSeconds: Int? {

        guard let bannedUntil else {
            return nil
        }

        return max(
            0,
            Int(ceil(bannedUntil.timeIntervalSince(currentTime)))
        )
    }


    // Updates the current time
    func refreshTime() {

        currentTime = Date()
    }


    // Starts listening to the logged-in player's ban status
    func startListening(userID: String?) {

        stopListening()

        guard let userID else {
            return
        }

        let currentSession = sessionID

        listener = Firestore.firestore()
            .collection("players")
            .document(userID)
            .addSnapshotListener(
                includeMetadataChanges: true
            ) { [weak self] snapshot, error in

                Task { @MainActor in

                    guard let self,
                          self.sessionID == currentSession else {
                        return
                    }

                    if let error {

                        self.errorMessage =
                            error.localizedDescription

                        return
                    }

                    guard let snapshot else {
                        return
                    }

                    // Waits for confirmed Firebase data
                    guard !snapshot.metadata.isFromCache,
                          !snapshot.metadata.hasPendingWrites else {
                        return
                    }

                    guard let data = snapshot.data() else {

                        self.errorMessage =
                            "Your player account could not be found."

                        return
                    }

                    // Retrieves the player's current ban status
                    self.isBanned =
                        data["isBanned"] as? Bool ?? false

                    self.bannedUntil =
                        (data["bannedUntil"] as? Timestamp)?.dateValue()

                    self.checkedUserID = userID

                    self.errorMessage = ""

                    self.refreshTime()

                    self.startCountdown()
                }
            }
    }


    // Updates the remaining ban time every second
    private func startCountdown() {

        countdownTask?.cancel()

        guard isBanActive,
              bannedUntil != nil else {
            return
        }

        countdownTask = Task { [weak self] in

            while !Task.isCancelled {

                guard let self else {
                    return
                }

                self.refreshTime()

                // Ends the countdown when the ban expires
                if !self.isBanActive {

                    return
                }

                do {

                    try await Task.sleep(for: .seconds(1))

                } catch {

                    return
                }
            }
        }
    }


    // Stops listening when the player logs out
    func stopListening() {

        sessionID = UUID()

        listener?.remove()
        listener = nil

        countdownTask?.cancel()
        countdownTask = nil

        checkedUserID = nil

        isBanned = false
        bannedUntil = nil

        errorMessage = ""

        currentTime = Date()
    }
}
