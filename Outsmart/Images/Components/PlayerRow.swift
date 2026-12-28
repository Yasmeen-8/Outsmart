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
                Text("\(player.firstName) \(player.lastName)")
                    .font(.system(size: 16))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.bodyText)

                Text("@\(player.username)")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.secondaryText)
            }

            Spacer()
        }
    }
}

#Preview {
    @Previewable @State var themeViewModel = ThemeViewModel()

    let player = Player(id: "test123", username: "sara123", firstName: "Sara", lastName: "Ahmed", email: "sara@example.com", profileImage: "avatar_01", bio: "I love quizzes!")

    PlayerRow(player: PublicProfile(player: player))
        .padding()
        .background(themeViewModel.selectedTheme.background)
        .environment(themeViewModel)
}
