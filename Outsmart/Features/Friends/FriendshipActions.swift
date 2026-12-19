
//
//  FriendshipActionView.swift
//  Outsmart
//
//  Created by Zahraa on 16/12/2026.
//
import SwiftUI
import FirebaseCore

enum FriendshipStatus {
    case notFriends
    case outgoingRequest
    case incomingRequest
    case friends
}

enum FriendshipActionStyle {
    case compact
    case fullWidth
}

struct FriendshipActions: View {
    
    @Environment(AuthViewModel.self) private var auth
    @State private var isProcessing = false
    @State private var showFriendMenu = false

    let player: PublicProfile
    let friendshipViewModel: FriendshipViewModel
    var style: FriendshipActionStyle = .compact
    var onUnfriend: (PublicProfile) -> Void

    // Determine the current friendship status.
    private var status: FriendshipStatus {
        if friendshipViewModel.isFriend(playerID: player.id) {
            return .friends
        } else if friendshipViewModel.hasOutgoingRequest(playerID: player.id) {
            return .outgoingRequest
        } else if friendshipViewModel.hasIncomingRequest(playerID: player.id) {
            return .incomingRequest
        } else {
            return .notFriends
        }
    }

    var body: some View {
        Group {
            if isProcessing {
                if style == .fullWidth {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 45)
                        .background(AppColors.darkRed)
                        .cornerRadius(10)
                } else {
                    ProgressView()
                        .tint(AppColors.darkRed)
                        .frame(width: 30, height: 30)
                }
            } else {
                switch status {

                // MARK: - Add Friend

                case .notFriends:
                    Button {
                        sendRequest()
                    } label: {
                        if style == .fullWidth {
                            fullWidthLabel(title: "Add Friend", color: AppColors.darkRed)
                        } else {
                            Image(systemName: "person.badge.plus")
                                .font(.system(size: 22))
                                .foregroundStyle(AppColors.darkRed)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                    }

                // MARK: - Cancel Request

                case .outgoingRequest:
                    Button {
                        cancelRequest()
                    } label: {
                        if style == .fullWidth {
                            fullWidthLabel(title: "Cancel Request", color: AppColors.darkRed, outlined: true)
                        } else {
                            Text("Cancel Request")
                                .font(.system(size: 12))
                                .fontWeight(.medium)
                                .foregroundStyle(AppColors.darkRed)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(AppColors.darkRed, lineWidth: 1)
                                )
                                .fixedSize()
                                .padding(2)
                        }
                    }

                // MARK: - Accept and Decline Request

                case .incomingRequest:
                    HStack(spacing: style == .compact ? 8 : 15) {
                        Button {
                            acceptRequest()
                        } label: {
                            if style == .fullWidth {
                                fullWidthLabel(title: "Accept", color: AppColors.darkRed)
                            } else {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 36, height: 36)
                                    .background(AppColors.darkRed)
                                    .clipShape(Circle())
                                    .padding(2)
                            }
                        }
                        Button {
                            declineRequest()
                        } label: {
                            if style == .fullWidth {
                                fullWidthLabel(title: "Decline", color: AppColors.darkRed, outlined: true)
                            } else {
                                Image(systemName: "xmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(AppColors.darkRed)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .stroke(AppColors.darkRed, lineWidth: 1)
                                    )
                                    .padding(2)
                            }
                        }
                    }

                // MARK: - Remove Friend

                case .friends:
                    if style == .fullWidth {
                        Button {
                            removeFriend()
                        } label: {
                            fullWidthLabel(title: "Unfriend", color: AppColors.darkRed, outlined: true)
                        }
                    } else {
                        Button {
                            showFriendMenu.toggle()
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 22))
                                .foregroundStyle(AppColors.darkRed)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .overlay(alignment: .topTrailing) {
                            if showFriendMenu {
                                Button {
                                    showFriendMenu = false
                                    removeFriend()
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "person.badge.minus")
                                            .font(.system(size: 18))
                                        Text("Remove Friend")
                                            .font(.system(size: 15))
                                            .fontWeight(.medium)
                                    }
                                    .foregroundStyle(AppColors.darkRed)
                                    .padding(15)
                                    .background(.white)
                                    .cornerRadius(10)
                                    .shadow(color: .black.opacity(0.1), radius: 5)
                                    .fixedSize()
                                }
                                .buttonStyle(.plain)
                                .offset(y: 45)
                            }
                        }
                        .zIndex(showFriendMenu ? 1 : 0)
                    }
                }
                }
                }
                .buttonStyle(.plain)
                .disabled(isProcessing || friendshipViewModel.isLoading)
                }

    // MARK: - Full Width Button Design

    private func fullWidthLabel(title: String, color: Color, outlined: Bool = false) -> some View {
        Text(title)
            .font(.system(size: 16))
            .fontWeight(.semibold)
            .foregroundStyle(outlined ? color : .white)
            .frame(maxWidth: .infinity)
            .frame(height: 45)
            .background(outlined ? Color.clear : color)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(color, lineWidth: outlined ? 1 : 0)
            )
    }

    // MARK: - Send Friend Request

    private func sendRequest() {
        guard let currentPlayer = auth.player else { return }

        isProcessing = true

        Task {
            defer {
                isProcessing = false
            }

            await friendshipViewModel.sendFriendRequest(senderID: currentPlayer.id, receiverID: player.id)
        }
    }

    // MARK: - Cancel Friend Request

    private func cancelRequest() {
        guard let currentPlayer = auth.player else { return }

        guard let request = friendshipViewModel.outgoingRequests.first(where: { $0.receiverID == player.id }) else {
            return
        }

        isProcessing = true

        Task {
            defer {
                isProcessing = false
            }

            await friendshipViewModel.cancelFriendRequest(requestID: request.id, userID: currentPlayer.id)
        }
    }

    // MARK: - Accept Friend Request

    private func acceptRequest() {
        guard let request = friendshipViewModel.incomingRequests.first(where: { $0.senderID == player.id }) else {
            return
        }

        isProcessing = true

        Task {
            defer {
                isProcessing = false
            }

            await friendshipViewModel.acceptFriendRequest(requestID: request.id, auth: auth)
        }
    }

    // MARK: - Decline Friend Request

    private func declineRequest() {
        guard let currentPlayer = auth.player else { return }

        guard let request = friendshipViewModel.incomingRequests.first(where: { $0.senderID == player.id }) else {
            return
        }

        isProcessing = true

        Task {
            defer {
                isProcessing = false
            }

            await friendshipViewModel.declineFriendRequest(requestID: request.id, userID: currentPlayer.id)
        }
    }

    // MARK: - Remove Friend

    private func removeFriend() {
        onUnfriend(player)
    }
}
