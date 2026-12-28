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
    case lavender = "Lavender"
    case rosePink = "Rose Pink"
    case skyBlue = "Sky Blue"
    case peach = "Peach"
    case midnightBlue = "Midnight Blue"
    case butterYellow = "Butter Yellow"

    var id: String {
        rawValue
    }

    var colorScheme: ColorScheme {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .lavender: return .light
        case .rosePink: return .light
        case .skyBlue: return .light
        case .peach: return .light
        case .midnightBlue: return .dark
        case .butterYellow: return .light
        }
    }

    // MARK: - Page Colors

    var background: Color {
        switch self {
        case .light: return AppColors.lightBeige
        case .dark: return Color(hex: "#191516")
        case .lavender: return Color(hex: "#F0EDFF")
        case .rosePink: return Color(hex: "#FCE8EF")
        case .skyBlue: return Color(hex: "#EAF5FF")
        case .peach: return Color(hex: "#FFF0E5")
        case .midnightBlue: return Color(hex: "#101B35")
        case .butterYellow: return Color(hex: "#FFF8D9")
        }
    }

    var primary: Color {
        switch self {
        case .light: return AppColors.darkRed
        case .dark: return AppColors.darkRed
        case .lavender: return Color(hex: "#6654A3")
        case .rosePink: return Color(hex: "#A62D60")
        case .skyBlue: return Color(hex: "#245A91")
        case .peach: return Color(hex: "#A44C35")
        case .midnightBlue: return Color(hex: "#284D85")
        case .butterYellow: return Color(hex: "#927018")
        }
    }

    var surface: Color {
        switch self {
        case .light: return Color(hex: "#FFF9F0")
        case .dark: return Color(hex: "#2C2224")
        case .lavender: return Color(hex: "#FCFAFF")
        case .rosePink: return Color(hex: "#FFF6F9")
        case .skyBlue: return Color(hex: "#F7FBFF")
        case .peach: return Color(hex: "#FFFAF5")
        case .midnightBlue: return Color(hex: "#1B2B49")
        case .butterYellow: return Color(hex: "#FFFDF0")
        }
    }

    // MARK: - Text Colors

    var text: Color {
        switch self {
        case .light: return AppColors.darkRed
        case .dark: return Color(hex: "#E05252")
        case .lavender: return Color(hex: "#514084")
        case .rosePink: return Color(hex: "#91234F")
        case .skyBlue: return Color(hex: "#204C7B")
        case .peach: return Color(hex: "#8B3D2A")
        case .midnightBlue: return Color(hex: "#A9C9FF")
        case .butterYellow: return Color(hex: "#694A08")
        }
    }

    var bodyText: Color {
        switch self {
        case .light: return .black
        case .dark: return AppColors.lightBeige
        case .lavender: return Color(hex: "#302844")
        case .rosePink: return Color(hex: "#39202C")
        case .skyBlue: return Color(hex: "#172D45")
        case .peach: return Color(hex: "#412B24")
        case .midnightBlue: return Color(hex: "#F1F5FF")
        case .butterYellow: return Color(hex: "#352B16")
        }
    }

    var secondaryText: Color {
        switch self {
        case .light: return .gray
        case .dark: return Color(hex: "#C4A9A9")
        case .lavender: return Color(hex: "#75698D")
        case .rosePink: return Color(hex: "#8B5B70")
        case .skyBlue: return Color(hex: "#59738D")
        case .peach: return Color(hex: "#91695C")
        case .midnightBlue: return Color(hex: "#A0B3D0")
        case .butterYellow: return Color(hex: "#827044")
        }
    }

    // MARK: - Border Colors

    var border: Color {
        switch self {
        case .light: return AppColors.darkRed
        case .dark: return Color(hex: "#E05252")
        case .lavender: return Color(hex: "#6654A3")
        case .rosePink: return Color(hex: "#A62D60")
        case .skyBlue: return Color(hex: "#245A91")
        case .peach: return Color(hex: "#A44C35")
        case .midnightBlue: return Color(hex: "#7399D4")
        case .butterYellow: return Color(hex: "#927018")
        }
    }

    var textFieldBorder: Color {
        switch self {
        case .light: return AppColors.pink
        case .dark: return AppColors.darkPink
        case .lavender: return Color(hex: "#BDB0E9")
        case .rosePink: return Color(hex: "#ECA0BF")
        case .skyBlue: return Color(hex: "#91C5EA")
        case .peach: return Color(hex: "#F5B39F")
        case .midnightBlue: return Color(hex: "#526E9C")
        case .butterYellow: return Color(hex: "#E3C46B")
        }
    }

    // MARK: - Button Colors

    var buttonText: Color {
        switch self {
        case .light: return AppColors.lightBeige
        case .dark: return AppColors.lightBeige
        case .lavender: return .white
        case .rosePink: return .white
        case .skyBlue: return .white
        case .peach: return .white
        case .midnightBlue: return .white
        case .butterYellow: return .white
        }
    }

    // MARK: - Tab Bar Colors

    var tabBarBackground: Color {
        switch self {
        case .light: return AppColors.darkRed
        case .dark: return AppColors.darkRed
        case .lavender: return Color(hex: "#6654A3")
        case .rosePink: return Color(hex: "#A62D60")
        case .skyBlue: return Color(hex: "#245A91")
        case .peach: return Color(hex: "#A44C35")
        case .midnightBlue: return Color(hex: "#284D85")
        case .butterYellow: return Color(hex: "#927018")
        }
    }

    var tabBarIcon: Color {
        switch self {
        case .light: return AppColors.lightBeige
        case .dark: return AppColors.lightBeige
        case .lavender: return .white
        case .rosePink: return .white
        case .skyBlue: return .white
        case .peach: return .white
        case .midnightBlue: return .white
        case .butterYellow: return .white
        }
    }

    // MARK: - Highlight Colors

    var rowHighlight: Color {
        switch self {
        case .light: return AppColors.pink
        case .dark: return Color(hex: "#49292C")
        case .lavender: return Color(hex: "#DAD2FA")
        case .rosePink: return Color(hex: "#F6C4D7")
        case .skyBlue: return Color(hex: "#B5DDF7")
        case .peach: return Color(hex: "#FFD7BD")
        case .midnightBlue: return Color(hex: "#294D79")
        case .butterYellow: return Color(hex: "#FBE9A2")
        }
    }

    // MARK: - Game Button Colors

    var gameButtonBlue: Color {
        switch self {
        case .light: return AppColors.lightBlue
        case .dark: return Color(hex: "#245D80")
        case .lavender: return Color(hex: "#DAD2FA")
        case .rosePink: return Color(hex: "#F6C4D7")
        case .skyBlue: return Color(hex: "#B5DDF7")
        case .peach: return Color(hex: "#FFD7BD")
        case .midnightBlue: return Color(hex: "#294D79")
        case .butterYellow: return Color(hex: "#FBE9A2")
        }
    }

    var gameButtonRed: Color {
        switch self {
        case .light: return AppColors.lightRed
        case .dark: return Color(hex: "#963D40")
        case .lavender: return Color(hex: "#BDB0E9")
        case .rosePink: return Color(hex: "#ECA0BF")
        case .skyBlue: return Color(hex: "#91C5EA")
        case .peach: return Color(hex: "#F5B39F")
        case .midnightBlue: return Color(hex: "#3C6394")
        case .butterYellow: return Color(hex: "#F4D36B")
        }
    }

    var gameButtonText: Color {
        switch self {
        case .light: return .black
        case .dark: return .white
        case .lavender: return Color(hex: "#302844")
        case .rosePink: return Color(hex: "#39202C")
        case .skyBlue: return Color(hex: "#172D45")
        case .peach: return Color(hex: "#412B24")
        case .midnightBlue: return Color(hex: "#F1F5FF")
        case .butterYellow: return Color(hex: "#352B16")
        }
    }

    var gameButtonBorder: Color {
        switch self {
        case .light: return .white
        case .dark: return .clear
        case .lavender: return .clear
        case .rosePink: return .clear
        case .skyBlue: return .clear
        case .peach: return .clear
        case .midnightBlue: return .clear
        case .butterYellow: return .clear
        }
    }
}

// MARK: - Appearance Preference

enum AppearancePreference: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    case lavender = "Lavender"
    case rosePink = "Rose Pink"
    case skyBlue = "Sky Blue"
    case peach = "Peach"
    case midnightBlue = "Midnight Blue"
    case butterYellow = "Butter Yellow"

    var id: String {
        rawValue
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        case .lavender: return .light
        case .rosePink: return .light
        case .skyBlue: return .light
        case .peach: return .light
        case .midnightBlue: return .dark
        case .butterYellow: return .light
        }
    }

    var icon: String {
        switch self {
        case .system: return "iphone"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .lavender: return "camera.macro"
        case .rosePink: return "heart.fill"
        case .skyBlue: return "cloud.fill"
        case .peach: return "sun.horizon.fill"
        case .midnightBlue: return "moon.stars.fill"
        case .butterYellow: return "star.fill"
        }
    }
    
    var iconColor: Color {
        switch self {
        case .system: return Color(hex: "#85858F")
        case .light: return Color(hex: "#E9A125")
        case .dark: return Color(hex: "#9295B5")
        case .lavender: return Color(hex: "#9975D4")
        case .rosePink: return Color(hex: "#E05D91")
        case .skyBlue: return Color(hex: "#559CD6")
        case .peach: return Color(hex: "#E58A68")
        case .midnightBlue: return Color(hex: "#648BCB")
        case .butterYellow: return Color(hex: "#D5A51D")
        }
    }
}

// MARK: - Theme ViewModel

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
        case .lavender:
            return .lavender
        case .rosePink:
            return .rosePink
        case .skyBlue:
            return .skyBlue
        case .peach:
            return .peach
        case .midnightBlue:
            return .midnightBlue
        case .butterYellow:
            return .butterYellow
        }
    }

    init() {
        let savedTheme = UserDefaults.standard.string(forKey: "selectedTheme")
        appearancePreference = AppearancePreference(rawValue: savedTheme ?? "") ?? .system
    }

    func changeAppearance(to preference: AppearancePreference) {
        appearancePreference = preference
    }

    func updateSystemColorScheme(_ colorScheme: ColorScheme) {
        systemColorScheme = colorScheme
    }

    func changeTheme(to theme: AppTheme) {
        switch theme {
        case .light:
            appearancePreference = .light
        case .dark:
            appearancePreference = .dark
        case .lavender:
            appearancePreference = .lavender
        case .rosePink:
            appearancePreference = .rosePink
        case .skyBlue:
            appearancePreference = .skyBlue
        case .peach:
            appearancePreference = .peach
        case .midnightBlue:
            appearancePreference = .midnightBlue
        case .butterYellow:
            appearancePreference = .butterYellow
        }
    }
}
