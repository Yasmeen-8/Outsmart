//
//  AppTheme.swift
//  Outsmart
//
//  Created by Zahraa on 21/12/2026.
//

import SwiftUI
import Observation

enum AppTheme: String, CaseIterable, Identifiable {
    case light = "Light"
    case dark = "Dark"

    var id: String {
        rawValue
    }

    var colorScheme: ColorScheme {
        switch self {
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }

    var background: Color {
        switch self {
        case .light:
            return AppColors.lightBeige
        case .dark:
            return Color(hex: "#191516")
        }
    }

    var primary: Color {
        AppColors.darkRed
    }

    var text: Color {
        switch self {
        case .light:
            return AppColors.darkRed
        case .dark:
            return Color(hex: "#E05252")
        }
    }

    var bodyText: Color {
        switch self {
        case .light:
            return .black
        case .dark:
            return AppColors.lightBeige
        }
    }

    var secondaryText: Color {
        switch self {
        case .light:
            return .gray
        case .dark:
            return Color(hex: "#C4A9A9")
        }
    }

    var surface: Color {
        switch self {
        case .light:
            return Color(hex: "#FFF9F0")
        case .dark:
            return Color(hex: "#2C2224")
        }
    }

    var border: Color {
        switch self {
        case .light:
            return AppColors.darkRed
        case .dark:
            return Color(hex: "#E05252")
        }
    }

    var textFieldBorder: Color {
        switch self {
        case .light:
            return AppColors.pink
        case .dark:
            return AppColors.darkPink
        }
    }

    var buttonText: Color {
        AppColors.lightBeige
    }

    var tabBarBackground: Color {
        AppColors.darkRed
    }

    var tabBarIcon: Color {
        AppColors.lightBeige
    }

    var rowHighlight: Color {
        switch self {
        case .light:
            return AppColors.pink
        case .dark:
            return Color(hex: "#49292C")
        }
    }
}

// Available appearance options
enum AppearancePreference: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String {
        rawValue
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }

    var icon: String {
        switch self {
        case .system:
            return "iphone"
        case .light:
            return "sun.max.fill"
        case .dark:
            return "moon.fill"
        }
    }
}

// Manages and saves the selected appearance
@MainActor
@Observable
class ThemeViewModel {
    private var systemColorScheme: ColorScheme = .light

    private(set) var appearancePreference: AppearancePreference {
        didSet {
            UserDefaults.standard.set(appearancePreference.rawValue, forKey: "selectedTheme")
        }
    }

    var selectedTheme: AppTheme {
        switch appearancePreference {
        case .system:
            return systemColorScheme == .dark ? .dark : .light
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }

    init() {
        let savedTheme = UserDefaults.standard.string(forKey: "selectedTheme")
        appearancePreference = AppearancePreference(rawValue: savedTheme ?? "") ?? .system
    }

    // Changes the user's appearance preference
    func changeAppearance(to preference: AppearancePreference) {
        appearancePreference = preference
    }

    // Updates the detected device appearance
    func updateSystemColorScheme(_ colorScheme: ColorScheme) {
        systemColorScheme = colorScheme
    }

    // Supports existing theme selection code
    func changeTheme(to theme: AppTheme) {
        appearancePreference = theme == .dark ? .dark : .light
    }
}
