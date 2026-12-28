//
//  TabBar.swift
//  Outsmart
//
//  Created by Zahraa on 21/12/2026.
//

import SwiftUI

enum HomeTab: String, CaseIterable {
    case home = "Home"
    case achievements = "Achievements"
    case friends = "Friends"
    case notifications = "Notifications"
    case profile = "Profile"

    // Unselected tab icons
    var icon: String {
        switch self {
        case .home:
            return "house"
        case .achievements:
            return "trophy"
        case .friends:
            return "person.3"
        case .notifications:
            return "bell"
        case .profile:
            return "person"
        }
    }

    // Selected tab icons
    var selectedIcon: String {
        switch self {
        case .home:
            return "house.fill"
        case .achievements:
            return "trophy.fill"
        case .friends:
            return "person.3.fill"
        case .notifications:
            return "bell.fill"
        case .profile:
            return "person.fill"
        }
    }
}

@MainActor
@Observable
class TabBarViewModel {
    private var hiddenScreens: Set<UUID> = []

    var isHidden: Bool {
        return !hiddenScreens.isEmpty
    }

    func hide(screenID: UUID) {
        hiddenScreens.insert(screenID)
    }

    func show(screenID: UUID) {
        hiddenScreens.remove(screenID)
    }
}

struct CustomTabBar: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    @Binding var selectedTab: HomeTab
    var unreadCount: Int = 0

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HomeTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                } label: {
                    ZStack(alignment: .topTrailing) {
                        // Tab icon
                        Image(systemName: selectedTab == tab ? tab.selectedIcon : tab.icon)
                            .font(.system(size: 28))
                            .foregroundStyle(theme.tabBarIcon)
                            .frame(width: 46, height: 44)

                        // Unread notification badge
                        if tab == .notifications && unreadCount > 0 {
                            Text(unreadCount > 99 ? "99+" : "\(unreadCount)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(theme.tabBarBackground)
                                .padding(.horizontal, 4)
                                .frame(minWidth: 17, minHeight: 17)
                                .background(theme.tabBarIcon)
                                .clipShape(Capsule())
                                .offset(x: -6, y: 6)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.rawValue)
                .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(theme.tabBarBackground)
        .clipShape(RoundedRectangle(cornerRadius: 25))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
        .padding(.horizontal, 15)
        .padding(.bottom, 5)
    }
}

struct HideCustomTabBarModifier: ViewModifier {
    @Environment(TabBarViewModel.self) private var tabBarViewModel
    @State private var screenID = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear {
                tabBarViewModel.hide(screenID: screenID)
            }
            .onDisappear {
                tabBarViewModel.show(screenID: screenID)
            }
    }
}

extension View {
    func hideCustomTabBar() -> some View {
        self
            .toolbar(.hidden, for: .tabBar)
            .modifier(HideCustomTabBarModifier())
    }
}

#Preview {
    @Previewable @State var selectedTab: HomeTab = .home
    @Previewable @State var themeViewModel = ThemeViewModel()

    CustomTabBar(selectedTab: $selectedTab, unreadCount: 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .background(themeViewModel.selectedTheme.background.ignoresSafeArea())
        .environment(themeViewModel)
}
