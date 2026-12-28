//
//  AppearanceView.swift
//  Outsmart
//
//  Created by Zahraa on 21/12/2026.
//

import SwiftUI

struct AppearanceView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 25) {
                    Text("Appearance")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.text)

                    VStack(spacing: 15) {
                        ForEach(AppearancePreference.allCases) { preference in
                            Button {
                                themeViewModel.changeAppearance(to: preference)
                            } label: {
                                HStack(spacing: 15) {
                                    Image(systemName: preference.icon)
                                        .font(.system(size: 22))
                                        .foregroundStyle(preference.iconColor)
                                        .frame(width: 30)

                                    Text(preference.rawValue)
                                        .font(.system(size: 18))

                                    Spacer()

                                    if themeViewModel.appearancePreference == preference {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 22, weight: .semibold))
                                    }
                                }
                                .foregroundStyle(theme.text)
                                .padding(15)
                                .background(theme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(theme.border, lineWidth: 1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text("System automatically follows your device's appearance settings.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(25)
                .frame(maxWidth: 450)
                .frame(maxWidth: .infinity)
            }
        }
        .tint(theme.text)
        .navigationBarTitleDisplayMode(.inline)
        .hideCustomTabBar()
    }
}

#Preview {
    NavigationStack {
        AppearanceView()
    }
    .environment(ThemeViewModel())
    .environment(TabBarViewModel())
}
