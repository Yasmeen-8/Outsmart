//
//  HideNotificationBanners.swift
//  Outsmart
//
//  Created by Zahraa on 29/12/2026.
//

import SwiftUI

struct HideNotificationBannersModifier: ViewModifier {

    @Environment(NotificationViewModel.self) private var notificationViewModel

    @State private var pageID = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear {
                notificationViewModel.suppressBanners(pageID: pageID)
            }
            .onDisappear {
                notificationViewModel.resumeBanners(pageID: pageID)
            }
    }
}

extension View {

    func hideNotificationBanners() -> some View {
        return modifier(HideNotificationBannersModifier())
    }
}
