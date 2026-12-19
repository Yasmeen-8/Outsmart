//
//  FriendRequestsView.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//

import SwiftUI
import FirebaseCore

enum FriendRequestTab {

    case received
    case sent
}

struct FriendRequestsView: View {

    @Environment(AuthViewModel.self) private var auth

    @State private var selectedTab: FriendRequestTab = .received

    let friendshipViewModel: FriendshipViewModel

    // Passes the selected friend to the parent view.
    var onUnfriend: (PublicProfile) -> Void


    // Determines which requests should be displayed.
    private var displayedRequests: [FriendRequest] {

        if selectedTab == .received {

            return friendshipViewModel.incomingRequests

        } else {

            return friendshipViewModel.outgoingRequests
        }
    }


    var body: some View {

        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()

            VStack(spacing: 20) {

                // MARK: - Header

                Text("Friend Requests")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)


                // MARK: - Request Tabs

                HStack(spacing: 10) {

                    tabButton(title: "Received (\(friendshipViewModel.incomingRequests.count))", tab: .received)

                    tabButton(title: "Sent (\(friendshipViewModel.outgoingRequests.count))", tab: .sent)
                }


                // MARK: - Requests List

                if friendshipViewModel.hasLoadedFriendshipData {

                    ScrollView {

                        VStack(spacing: 15) {

                            // Display a message if there are no requests.
                            if displayedRequests.isEmpty {

                                Text(selectedTab == .received ? "No received friend requests." : "No sent friend requests.")
                                    .foregroundStyle(.gray)
                                    .padding(.top, 30)

                            } else {

                                ForEach(displayedRequests) { request in

                                    // Determine which player's profile to display.
                                    let playerID = selectedTab == .received ? request.senderID : request.receiverID

                                    // Retrieve the player's cached profile.
                                    if let player = friendshipViewModel.requestProfiles[playerID] {

                                        HStack {

                                            // Open the selected player's profile.
                                            NavigationLink {

                                                FriendProfileView(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: onUnfriend)

                                            } label: {

                                                PlayerRow(player: player)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .contentShape(Rectangle())
                                            }
                                            .buttonStyle(.plain)


                                            // Display the appropriate friendship actions.
                                            FriendshipActions(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: onUnfriend)
                                        }

                                    }
                                    if request.id != displayedRequests.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }


                // MARK: - Error State

                } else if !friendshipViewModel.errorMessage.isEmpty && !friendshipViewModel.isLoading {

                    VStack(spacing: 15) {

                        Image(systemName: "exclamationmark.circle")
                            .font(.system(size: 45))
                            .foregroundStyle(AppColors.darkRed)

                        Text(friendshipViewModel.errorMessage)
                            .foregroundStyle(.gray)
                            .multilineTextAlignment(.center)

                        CustomButton(title: "Retry") {

                            Task {

                                await friendshipViewModel.initializeFriendshipData(auth: auth)
                            }
                        }
                    }

                    Spacer()

                } else {
                    CustomLoadingView()
                    Spacer()
                }
            }
            .frame(maxWidth: 450)
            .padding(.horizontal, 25)
            .frame(maxWidth: .infinity)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }


    // MARK: - Reusable Button

    private func tabButton(title: String, tab: FriendRequestTab) -> some View {

        Button {

            selectedTab = tab

        } label: {

            Text(title)
                .font(.system(size: 16))
                .fontWeight(.semibold)
                .foregroundStyle(selectedTab == tab ? .white : AppColors.darkRed)
                .frame(maxWidth: .infinity)
                .frame(height: 45)
                .background(selectedTab == tab ? AppColors.darkRed : .white)
                .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }
}
