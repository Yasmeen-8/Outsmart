//
//  MessageBubble.swift
//  Outsmart
//
//  Created by Zahraa on 23/12/2026.
//

import SwiftUI

struct MessageBubble: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    let message: ChatMessage
    let isSentByMe: Bool

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        HStack {

            if isSentByMe {
                Spacer(minLength: 60)
            }

            VStack(alignment: .trailing, spacing: 5) {
                Text(message.text)
                    .font(.system(size: 16))
                    .foregroundStyle(isSentByMe ? theme.buttonText : theme.bodyText)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(message.createdAt, format: .dateTime.hour().minute())
                    .font(.system(size: 11))
                    .foregroundStyle(isSentByMe ? theme.buttonText.opacity(0.8) : theme.secondaryText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isSentByMe ? theme.primary : theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .fixedSize(horizontal: false, vertical: true)

            if !isSentByMe {
                Spacer(minLength: 60)
            }
        }
        .padding(.horizontal, 16)
    }
}
