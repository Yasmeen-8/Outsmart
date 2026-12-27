//
//  PlayerRow.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//

import SwiftUI

struct PlayerRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let player: PublicProfile
    var subtitle: String? = nil
    var timestamp: String? = nil
    var hasUnreadMessages: Bool = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(player.profileImage)
                .resizable()
                .scaledToFill()
                .frame(width: 55, height: 55)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("\(player.firstName) \(player.lastName)")
                        .font(.system(size: 16))
                        .fontWeight(.bold)
                        .foregroundStyle(theme.bodyText)
                        .lineLimit(1)

                    Spacer()

                    if let timestamp {
                        Text(timestamp)
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryText)
                            .fixedSize()
                    }
                }

                HStack {
                    Text(subtitle ?? "@\(player.username)")
                        .font(.system(size: 14))
                        .fontWeight(hasUnreadMessages ? .semibold : .regular)
                        .foregroundStyle(hasUnreadMessages ? theme.bodyText : theme.secondaryText)
                        .lineLimit(1)

                    Spacer()

                    if hasUnreadMessages {
                        Circle()
                            .fill(theme.primary)
                            .frame(width: 9, height: 9)
                    }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var themeViewModel = ThemeViewModel()

    let player = Player(id: "test123", username: "sara123", firstName: "Sara", lastName: "Ahmed", email: "sara@example.com", profileImage: "avatar_01", bio: "I love quizzes!")

    VStack(spacing: 20) {
        PlayerRow(player: PublicProfile(player: player))

        Divider()

        PlayerRow(player: PublicProfile(player: player), subtitle: "Do you want to play?", timestamp: "10:42 AM", hasUnreadMessages: true)

        Divider()

        PlayerRow(player: PublicProfile(player: player), subtitle: "You: Thank you!", timestamp: "Yesterday")
    }
    .padding()
    .background(themeViewModel.selectedTheme.background)
    .environment(themeViewModel)
}
