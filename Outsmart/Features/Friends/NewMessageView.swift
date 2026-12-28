//
//  NewMessageView.swift
//  Outsmart
//
//  Created by Zahraa on 28/12/2026.
//

import SwiftUI

struct NewMessageView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(FriendshipViewModel.self) private var friendshipViewModel
    @State private var searchText = ""

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var filteredFriends: [PublicProfile] {
        let search = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return friendshipViewModel.friends.filter { friend in
            search.isEmpty ||
            friend.username.localizedCaseInsensitiveContains(search) ||
            "\(friend.firstName) \(friend.lastName)".localizedCaseInsensitiveContains(search)
        }.sorted {
            $0.username.localizedCaseInsensitiveCompare($1.username) == .orderedAscending
        }
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            VStack(spacing: 20) {
                Text("New Message")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)
                    .padding(.top, -10)

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(theme.secondaryText)

                    TextField("Search friends", text: $searchText)
                        .foregroundStyle(theme.bodyText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                .padding(15)
                .background(theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                if friendshipViewModel.isLoading {
                    CustomLoadingView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredFriends.isEmpty {
                    Text(searchText.isEmpty ? "No friends yet" : "No matching friends")
                        .foregroundStyle(theme.secondaryText)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            ForEach(filteredFriends) { friend in
                                NavigationLink {
                                    ChatView(friend: friend, friendshipViewModel: friendshipViewModel)
                                } label: {
                                    PlayerRow(player: friend)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if friend.id != filteredFriends.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 650)
            .padding(.horizontal, 25)
        }
        .tint(theme.text)
        .hideCustomTabBar()
    }
}
