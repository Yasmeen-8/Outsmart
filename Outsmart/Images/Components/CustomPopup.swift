//
//  CustomPopup.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct CustomPopup: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    let message: String
    var icon: String?
    var iconColor: Color? = nil
    var primaryButtonText: String
    var secondaryButtonText: String?
    var primaryAction: () -> Void
    var secondaryAction: (() -> Void)?

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            // Darkened background
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            // Popup content
            VStack(spacing: 20) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 27))
                        .foregroundStyle(iconColor ?? theme.text)
                }

                Text(title)
                    .font(.system(size: 20))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.bodyText)

                Text(message)
                    .font(.system(size: 17))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                // Buttons
                HStack(spacing: 15) {
                    if let secondaryButtonText = secondaryButtonText {
                        CustomButton(title: secondaryButtonText, action: { secondaryAction?() }, width: 110)
                    }

                    CustomButton(title: primaryButtonText, color: AppColors.lightBlue, textColor: .black, action: { primaryAction() }, width: 110)
                }
            }
            .padding(25)
            .frame(maxWidth: 320)
            .background(theme.background)
            .cornerRadius(20)
            .padding(.horizontal, 25)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ZStack {
        AppColors.lightBeige.ignoresSafeArea()

        VStack(spacing: 20) {
            Text("Settings")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Edit Profile")
            Text("Change Password")
            Text("Log Out")
        }

        CustomPopup(
            title: "Save Changes?",
            message: "Are you sure you want to save your changes?",
            icon: "questionmark.circle",
            primaryButtonText: "Confirm",
            secondaryButtonText: "Cancel",
            primaryAction: { print("Confirmed") },
            secondaryAction: { print("Cancelled") }
        )
    }
    .environment(ThemeViewModel())
}
