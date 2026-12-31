//
//  BanPopups.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//


import SwiftUI

// Checks whether a player's ban is still active
extension Player {

    func isBanActive(at date: Date = Date()) -> Bool {

        guard isBanned else {
            return false
        }

        // Supports players previously banned without an expiration date
        guard let bannedUntil else {
            return true
        }

        return bannedUntil > date
    }
}


// Formats a duration into hours, minutes and seconds
func formattedBanTime(_ totalSeconds: Int) -> String {

    let remaining = max(0, totalSeconds)

    let hours = remaining / 3600
    let minutes = (remaining % 3600) / 60
    let seconds = remaining % 60

    return String(
        format: "%02d:%02d:%02d",
        hours,
        minutes,
        seconds
    )
}


// Admin ban duration and confirmation popups
struct AdminBanPopup: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let player: Player
    let onCancel: () -> Void
    let onConfirm: (Int?) -> Void

    @State private var hours = ""
    @State private var minutes = ""
    @State private var seconds = ""

    @State private var confirmedDuration: Int?
    @State private var errorMessage = ""
    @State private var unbanMode: Bool

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }


    init(
        player: Player,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping (Int?) -> Void
    ) {

        self.player = player
        self.onCancel = onCancel
        self.onConfirm = onConfirm

        _unbanMode = State(
            initialValue: player.isBanActive()
        )
    }


    // Converts the entered duration into seconds
    private func validateDuration() {

        guard let hourValue = Int(hours.isEmpty ? "0" : hours),
              let minuteValue = Int(minutes.isEmpty ? "0" : minutes),
              let secondValue = Int(seconds.isEmpty ? "0" : seconds),

              (0...9999).contains(hourValue),
              (0...59).contains(minuteValue),
              (0...59).contains(secondValue) else {

            errorMessage = "Please enter a valid duration."

            return
        }

        let totalSeconds =
            hourValue * 3600 +
            minuteValue * 60 +
            secondValue

        guard totalSeconds > 0 else {

            errorMessage = "The ban duration must be greater than zero."

            return
        }

        errorMessage = ""

        confirmedDuration = totalSeconds
    }


    // Creates a reusable duration input box
    private func timeField(
        title: String,
        text: Binding<String>
    ) -> some View {

        //   Start of stack
        VStack(spacing: 8) {

            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(theme.bodyText)

            TextField("00", text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(theme.bodyText)
                .frame(height: 55)
                .background(theme.background)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(

                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.4))
                )
        }
        //   End of stack
    }


    var body: some View {

        // Unban confirmation
        if unbanMode {

            ConfirmationPopup(
                message: "Are you sure you want to unban @\(player.username)?",
                confirmTitle: "Unban",
                onCancel: onCancel,
                onConfirm: {

                    onConfirm(nil)
                }
            )

        // Ban confirmation after entering a duration
        } else if let duration = confirmedDuration {

            ConfirmationPopup(
                message: "Are you sure you want to ban @\(player.username) for \(formattedBanTime(duration))?",
                confirmTitle: "Ban",
                onCancel: onCancel,
                onConfirm: {

                    onConfirm(duration)
                }
            )

        } else {

            //   Start of stack
            ZStack {

                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                //   Start of stack
                VStack(spacing: 22) {

                    Text("Ban User")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(theme.bodyText)

                    Text("How long do you want to ban @\(player.username)?")
                        .font(.system(size: 16))
                        .foregroundStyle(theme.bodyText)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 10) {

                        timeField(
                            title: "Hours",
                            text: $hours
                        )

                        Text("|")
                            .foregroundStyle(.gray)

                        timeField(
                            title: "Minutes",
                            text: $minutes
                        )

                        Text("|")
                            .foregroundStyle(.gray)

                        timeField(
                            title: "Seconds",
                            text: $seconds
                        )
                    }

                    if !errorMessage.isEmpty {

                        Text(errorMessage)
                            .font(.system(size: 13))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    HStack(spacing: 15) {

                        Button(action: onCancel) {

                            Text("Cancel")
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 45)
                                .background(AppColors.lightBlue)
                                .clipShape(Capsule())
                        }

                        Button {

                            validateDuration()

                        } label: {

                            Text("Continue")
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 45)
                                .background(AppColors.darkRed)
                                .clipShape(Capsule())
                        }
                    }
                    .font(.system(size: 16, weight: .semibold))
                }
                //   End of stack

                .padding(25)
                .frame(maxWidth: 350)
                .background(theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 25))
                .padding(.horizontal, 20)
            }
            //   End of stack
        }
    }
}


// Displays a non-dismissible popup to the banned player
struct PlayerBanPopup: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let remainingSeconds: Int?

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {

        //   Start of stack
        ZStack {

            theme.background
                .ignoresSafeArea()

            Color.black.opacity(0.4)
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 22) {

                Image(systemName: "exclamationmark.octagon.fill")
                    .font(.system(size: 45))
                    .foregroundStyle(AppColors.darkRed)

                Text("You have been banned")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                Text("Your access to Outsmart has been temporarily restricted.")
                    .font(.system(size: 16))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                if let remainingSeconds {

                    Text("Time remaining")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.secondaryText)

                    Text(formattedBanTime(remainingSeconds))
                        .font(.system(size: 36, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppColors.darkRed)

                    Text("Hours | Minutes | Seconds")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.secondaryText)

                    Text("You can continue using the app when your ban ends.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.bodyText)
                        .multilineTextAlignment(.center)

                } else {

                    Text("Your account will be available again when an administrator unbans you.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.bodyText)
                        .multilineTextAlignment(.center)
                }
            }
            //   End of stack

            .padding(25)
            .frame(maxWidth: 340)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 25))
            .padding(.horizontal, 20)
        }
        //   End of stack
    }
}


#Preview {

    PlayerBanPopup(remainingSeconds: 3665)
        .environment(ThemeViewModel())
}
