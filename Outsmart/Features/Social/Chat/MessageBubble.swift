//
//  MessageBubble.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

struct MessageBubble: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    let message: ChatMessage
    let isSentByMe: Bool

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var maximumBubbleWidth: CGFloat {
        return sizeClass == .regular ? 400 : 280
    }

    var body: some View {
        HStack {
            if isSentByMe {
                Spacer(minLength: 44)
            }

            VStack(alignment: isSentByMe ? .trailing : .leading, spacing: 5) {
                Text(message.text)
                    .font(.system(size: 16))
                    .foregroundStyle(isSentByMe ? theme.buttonText : theme.bodyText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(message.createdAt, style: .time)
                    .font(.system(size: 10))
                    .foregroundStyle(isSentByMe ? theme.buttonText.opacity(0.7) : theme.secondaryText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isSentByMe ? theme.primary : theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .frame(maxWidth: maximumBubbleWidth, alignment: isSentByMe ? .trailing : .leading)

            if !isSentByMe {
                Spacer(minLength: 44)
            }
        }
        .padding(.horizontal, 16)
    }
}
