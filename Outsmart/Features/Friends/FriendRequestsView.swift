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
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var selectedTab: FriendRequestTab = .received
    @State private var highlightedRequestID: String? = nil
    @State private var hasHighlightedRequest = false
    @State private var friendshipViewModel: FriendshipViewModel
    @State private var friendToRemove: PublicProfile? = nil
    @State private var isRemovingFriend = false
    @State private var selectedPlayer: PublicProfile? = nil
    @State private var showPlayerProfile = false

    private let managesFriendshipData: Bool
    private let onUnfriend: ((PublicProfile) -> Void)?
    private let targetRequestID: String?
    private let unavailableRequestMessage: String?

    init(friendshipViewModel: FriendshipViewModel? = nil, onUnfriend: ((PublicProfile) -> Void)? = nil, targetRequestID: String? = nil, unavailableRequestMessage: String? = nil) {
        _friendshipViewModel = State(initialValue: friendshipViewModel ?? FriendshipViewModel())
        self.managesFriendshipData = friendshipViewModel == nil
        self.onUnfriend = onUnfriend
        self.targetRequestID = targetRequestID
        self.unavailableRequestMessage = unavailableRequestMessage
    }

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    // Determines which requests should be displayed.
    private var displayedRequests: [FriendRequest] {
        if selectedTab == .received {
            return friendshipViewModel.incomingRequests
        } else {
            return friendshipViewModel.outgoingRequests
        }
    }

    // Checks whether the requested row is ready to be displayed.
    private var isTargetRequestReady: Bool {
        guard let targetRequestID = targetRequestID,
              selectedTab == .received,
              friendshipViewModel.hasLoadedFriendshipData else {
            return false
        }

        guard let request = displayedRequests.first(where: { $0.id == targetRequestID }) else {
            return false
        }

        return friendshipViewModel.requestProfiles[request.senderID] != nil
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // MARK: - Header
                Text("Friend Requests")
                    .font(.system(size: 30))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.text)

                // MARK: - Request Tabs
                HStack(spacing: 10) {
                    tabButton(title: "Received (\(friendshipViewModel.incomingRequests.count))", tab: .received)
                    tabButton(title: "Sent (\(friendshipViewModel.outgoingRequests.count))", tab: .sent)
                }
                .padding(.horizontal, 25)

                // MARK: - Requests List
                if friendshipViewModel.hasLoadedFriendshipData {
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(spacing: 0) {
                                if displayedRequests.isEmpty {
                                    Text(selectedTab == .received ? "No received friend requests." : "No sent friend requests.")
                                        .foregroundStyle(theme.secondaryText)
                                        .padding(.top, 30)
                                        .padding(.horizontal, 25)
                                } else {
                                    ForEach(displayedRequests) { request in
                                        let playerID = selectedTab == .received ? request.senderID : request.receiverID

                                        if let player = friendshipViewModel.requestProfiles[playerID] {
                                            HStack {
                                                Button {
                                                    selectedPlayer = player
                                                    showPlayerProfile = true
                                                } label: {
                                                    PlayerRow(player: player)
                                                        .frame(maxWidth: .infinity, alignment: .leading)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.plain)

                                                FriendshipActions(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in handleUnfriend(player: selectedPlayer) })
                                            }
                                            .padding(.horizontal, 25)
                                            .padding(.vertical, 15)
                                            .frame(maxWidth: .infinity)
                                            .background(highlightedRequestID == request.id && selectedTab == .received ? theme.rowHighlight : Color.clear)
                                            .id(request.id)

                                            if request.id != displayedRequests.last?.id {
                                                Divider()
                                                    .padding(.horizontal, 25)
                                            }
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .scrollIndicators(.hidden)
                        .task(id: isTargetRequestReady) {
                            await highlightTargetRequest(proxy: proxy)
                        }
                    }

                // MARK: - Error State
                } else if !friendshipViewModel.errorMessage.isEmpty && !friendshipViewModel.isLoading {
                    VStack(spacing: 15) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.system(size: 45))
                            .foregroundStyle(theme.text)

                        Text(friendshipViewModel.errorMessage)
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)

                        CustomButton(title: "Retry") {
                            Task {
                                await friendshipViewModel.initializeFriendshipData(auth: auth)
                            }
                        }
                    }
                    .padding(.horizontal, 25)

                    Spacer()
                } else {
                    CustomLoadingView()
                    Spacer()
                }
            }
            .frame(maxWidth: 450)
            .frame(maxWidth: .infinity)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .tint(theme.text)
        .navigationBarTitleDisplayMode(.inline)
        .hideCustomTabBar()
        .navigationDestination(isPresented: $showPlayerProfile) {
            if let player = selectedPlayer {
                FriendProfileView(player: player, friendshipViewModel: friendshipViewModel, onUnfriend: { selectedPlayer in handleUnfriend(player: selectedPlayer) })
                    .allowsHitTesting(friendToRemove == nil && !isRemovingFriend)
                    .overlay {
                        unfriendPopup
                    }
                    .overlay {
                        removalLoadingView
                    }
                    .overlay(alignment: .top) {
                        friendshipToast
                    }
            }
        }
        .allowsHitTesting(friendToRemove == nil && !isRemovingFriend)
        .overlay {
            unfriendPopup
        }
        .overlay {
            removalLoadingView
        }
        .overlay(alignment: .top) {
            if !showPlayerProfile {
                friendshipToast
            }
        }

        // MARK: - Initialization
        .task(id: auth.player?.id) {
            if managesFriendshipData {
                await friendshipViewModel.initializeFriendshipData(auth: auth)

                if let unavailableRequestMessage = unavailableRequestMessage {
                    friendshipViewModel.triggerToast(message: unavailableRequestMessage, isSuccess: false)
                }
            }
        }

        // MARK: - Cleanup
        .onDisappear {
            highlightedRequestID = nil

            if managesFriendshipData && !showPlayerProfile {
                friendshipViewModel.stopListening()
            }
        }
    }

    // MARK: - Reusable Tab Button
    private func tabButton(title: String, tab: FriendRequestTab) -> some View {
        Button {
            selectedTab = tab
            highlightedRequestID = nil
        } label: {
            Text(title)
                .font(.system(size: 16))
                .fontWeight(.semibold)
                .foregroundStyle(selectedTab == tab ? theme.buttonText : theme.text)
                .frame(maxWidth: .infinity)
                .frame(height: 45)
                .background(selectedTab == tab ? theme.primary : (theme == .light ? Color.white : theme.surface))
                .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Scroll and Highlight Request
    private func highlightTargetRequest(proxy: ScrollViewProxy) async {
        guard let targetRequestID = targetRequestID,
              isTargetRequestReady,
              !hasHighlightedRequest else {
            return
        }

        do {
            // Allow SwiftUI to finish displaying the request rows.
            try await Task.sleep(for: .milliseconds(200))

            guard !Task.isCancelled,
                  isTargetRequestReady else {
                return
            }

            hasHighlightedRequest = true

            withAnimation(.easeInOut(duration: 0.3)) {
                proxy.scrollTo(targetRequestID, anchor: .center)
                highlightedRequestID = targetRequestID
            }
            try await Task.sleep(for: .seconds(0.5))

            withAnimation(.easeOut(duration: 0.5)) {
                highlightedRequestID = nil
            }
        } catch {
            highlightedRequestID = nil
        }
    }

    // MARK: - Unfriend Handling
    private func handleUnfriend(player: PublicProfile) {
        if let onUnfriend = onUnfriend {
            onUnfriend(player)
        } else {
            friendToRemove = player
        }
    }

    // MARK: - Unfriend Confirmation
    @ViewBuilder
    private var unfriendPopup: some View {
        if let player = friendToRemove {
            CustomPopup(
                title: "Remove Friend?",
                message: "Are you sure you want to remove @\(player.username) from your friends list?",
                icon: "person.fill.xmark",
                primaryButtonText: "Remove",
                secondaryButtonText: "Cancel",
                primaryAction: {
                    friendToRemove = nil
                    isRemovingFriend = true

                    Task {
                        defer {
                            isRemovingFriend = false
                        }

                        await friendshipViewModel.removeFriend(auth: auth, friendID: player.id)
                    }
                },
                secondaryAction: {
                    friendToRemove = nil
                }
            )
        }
    }

    // MARK: - Removal Loading
    @ViewBuilder
    private var removalLoadingView: some View {
        if isRemovingFriend {
            CustomLoadingView(isFullScreen: true)
        }
    }

    // MARK: - Friendship Toast
    @ViewBuilder
    private var friendshipToast: some View {
        if managesFriendshipData && friendshipViewModel.showToast && !isRemovingFriend {
            CustomToast(message: friendshipViewModel.toastMessage, icon: friendshipViewModel.isToastSuccess ? "checkmark.circle.fill" : "xmark.circle.fill", textColor: friendshipViewModel.isToastSuccess ? .black : theme.buttonText, backgroundColor: friendshipViewModel.isToastSuccess ? AppColors.lightBlue : theme.primary)
                .padding(.horizontal, 25)
                .padding(.top, 10)
                .allowsHitTesting(false)
        }
    }
}
