//
//  QuizRejectionPopup.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//

import SwiftUI

struct QuizRejectionPopup: View {

    // Variables

    @State private var reason = ""

    let onConfirm: (String) -> Void
    let onCancel: () -> Void

    // Removes unnecessary spaces
    private var cleanReason: String {

        reason.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    // Creates the popup buttons
    private func popupButton(
        title: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 45)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // Main UI elements

    var body: some View {

        //   Start of stack
        ZStack {

            Color.black.opacity(0.3)
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 20) {

                Text("Reject Quiz?")
                    .font(.system(size: 22, weight: .bold))

                Text("Please provide a reason for rejecting this quiz.")
                    .font(.system(size: 15))
                    .multilineTextAlignment(.center)

                // Rejection reason text box
                SupportTextBox(
                    text: $reason,
                    placeholder: "Enter rejection reason...",
                    height: 130
                )

                Text("\(reason.count)/2000")
                    .font(.system(size: 12))
                    .foregroundStyle(.gray)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .trailing
                    )

                //   Start of stack
                HStack(spacing: 15) {

                    popupButton(
                        title: "Cancel",
                        color: AppColors.lightBlue,
                        action: onCancel
                    )

                    popupButton(
                        title: "Discard",
                        color: AppColors.darkRed
                    ) {

                        onConfirm(cleanReason)
                    }
                    .disabled(
                        cleanReason.isEmpty ||
                        cleanReason.count > 2000
                    )
                    .opacity(
                        cleanReason.isEmpty ||
                        cleanReason.count > 2000
                        ? 0.5 : 1
                    )

                }
                //   End of stack

            }
            //   End of stack

            .foregroundStyle(.black)
            .padding(25)
            .frame(maxWidth: 340)
            .background(Color(hex: "#E7E7E7"))
            .clipShape(
                RoundedRectangle(cornerRadius: 28)
            )
            .padding(.horizontal, 25)

        }
        //   End of stack
    }
}

#Preview {

    QuizRejectionPopup(
        onConfirm: { reason in

            print(reason)
        },

        onCancel: {

            print("Cancelled")
        }
    )
}
