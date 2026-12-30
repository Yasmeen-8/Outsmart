//
//  NotificationBanner.swift
//  Outsmart
//
//  Created by Zahraa on 29/12/2026.
//

import SwiftUI

struct NotificationBanner: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var dragOffset: CGFloat = 0

    let banner: InAppNotification
    let onDismiss: () -> Void
    let onTap: () -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        Group {
            switch banner {
            case .notification(let notification):
                NotificationRow(notification: notification, showsTime: false)
            case .chat(let conversation, let sender):
                NotificationRow(title: sender.map { "\($0.firstName) \($0.lastName)" } ?? "New Message", message: conversation.lastMessage, icon: "bubble.left.fill", profileImage: sender?.profileImage)
            }
        }
        .padding(.horizontal, 14)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
        .frame(maxWidth: 500)
        .offset(y: dragOffset)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    dragOffset = min(0, value.translation.height)
                }
                .onEnded { value in
                    if value.translation.height < -40 {
                        onDismiss()
                    } else {
                        withAnimation(.easeOut(duration: 0.2)) {
                            dragOffset = 0
                        }
                    }
                }
        )
    }
}
