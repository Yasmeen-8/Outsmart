//
//  PrivateGameConnection.swift
//  Outsmart
//

import SwiftUI
import Observation
import FirebaseFirestore

@MainActor
@Observable
final class PrivateGameConnectionViewModel {

    enum Stage: Equatable {
        case pickQuiz
        case inviteFriends
        case lobby
        case playing
    }

    struct LobbySlot: Identifiable, Hashable {
        let id: String
        let username: String
        let profileImage: String
        let hasJoined: Bool
    }

    private(set) var stage: Stage = .pickQuiz
    private(set) var selectedQuiz: AdminQuizItem?
    private(set) var lobby: MatchLobby?

    private(set) var friends: [PublicProfile] = []
    private(set) var isLoadingFriends = false
    private(set) var selectedFriendIDs: Set<String> = []
    private(set) var invitedFriends: [PublicProfile] = []

    private(set) var isLoading = false
    var errorMessage: String?
    var gameWasClosed = false

    @ObservationIgnored private let playService = PlayService()
    @ObservationIgnored private let friendshipService = FriendshipService()
    @ObservationIgnored private let notificationService = NotificationService()
    @ObservationIgnored private var lobbyListener: ListenerRegistration?
    @ObservationIgnored private var myID: String?

    static let minimumPlayers = 2

    func isHost(_ playerID: String?) -> Bool {
        guard let lobby, let playerID else { return false }
        return lobby.hostID == playerID
    }

    var host: MatchPlayer? {
        guard let lobby else { return nil }
        return lobby.players[lobby.hostID]
    }

    var lobbySlots: [LobbySlot] {
        guard let lobby else { return [] }

        let joined = lobby.players.values
            .sorted { $0.joinedAt < $1.joinedAt }
            .map { LobbySlot(id: $0.id, username: $0.username, profileImage: $0.profileImage, hasJoined: true) }

        let waiting = invitedFriends
            .filter { lobby.players[$0.id] == nil }
            .map { LobbySlot(id: $0.id, username: $0.username, profileImage: $0.profileImage, hasJoined: false) }

        return joined + waiting
    }

    var canStart: Bool {
        (lobby?.players.count ?? 0) >= Self.minimumPlayers
    }

    func select(quiz: AdminQuizItem) {
        selectedQuiz = quiz
        errorMessage = nil
        stage = .inviteFriends
    }

    func loadFriends(userID: String?) async {
        guard let userID, friends.isEmpty, !isLoadingFriends else { return }

        isLoadingFriends = true
        do {
            friends = try await friendshipService.getFriends(userID: userID)
                .sorted { $0.username.localizedCaseInsensitiveCompare($1.username) == .orderedAscending }
        } catch {
            print("❌ PrivateGameConnection – loading friends failed: \(error)")
            errorMessage = "Your friends could not be loaded."
        }
        isLoadingFriends = false
    }

    func toggleFriend(_ friendID: String) {
        if selectedFriendIDs.contains(friendID) {
            selectedFriendIDs.remove(friendID)
        } else {
            selectedFriendIDs.insert(friendID)
        }
    }

    func backToPickQuiz() {
        selectedFriendIDs = []
        errorMessage = nil
        stage = .pickQuiz
    }

    func inviteAndCreateLobby(host player: Player?) async {
        guard let player else {
            errorMessage = PlayError.notLoggedIn.localizedDescription
            return
        }
        guard let quiz = selectedQuiz else { return }

        isLoading = true
        defer { isLoading = false }

        let me = MatchPlayer(id: player.id, username: player.username, profileImage: player.profileImage)
        let invited = friends.filter { selectedFriendIDs.contains($0.id) }

        do {
            let lobby = try await playService.createLobby(
                quiz: quiz,
                host: me,
                isPrivate: true,
                maxPlayers: max(8, invited.count + 1)
            )

            myID = player.id
            invitedFriends = invited
            errorMessage = nil
            enter(lobby)

            let code = lobby.joinCode ?? ""
            for friend in invited {
                do {
                    try await notificationService.sendNotification(
                        recipientID: friend.id,
                        senderID: player.id,
                        type: .gameInvite,
                        title: "Private Game Invite",
                        message: "@\(player.username) invited you to play \"\(quiz.title)\". Join with code \(code)",
                        relatedID: lobby.id
                    )
                } catch {
                    print("❌ PrivateGameConnection – invite to \(friend.username) failed: \(error)")
                }
            }
        } catch {
            print("❌ PrivateGameConnection – creating the lobby failed: \(error)")
            errorMessage = error.localizedDescription
        }
    }

    func join(code: String, player: Player?) async -> Bool {
        guard let player else {
            errorMessage = PlayError.notLoggedIn.localizedDescription
            return false
        }

        isLoading = true
        defer { isLoading = false }

        let me = MatchPlayer(id: player.id, username: player.username, profileImage: player.profileImage)

        do {
            let lobby = try await playService.joinPrivateLobby(code: code, player: me)
            myID = player.id
            invitedFriends = []
            errorMessage = nil
            enter(lobby)
            return true
        } catch {
            print("❌ PrivateGameConnection – joining with code \(code) failed: \(error)")
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func enter(_ lobby: MatchLobby) {
        self.lobby = lobby
        stage = .lobby

        lobbyListener?.remove()
        lobbyListener = playService.listenToLobby(id: lobby.id) { [weak self] updatedLobby in
            Task { @MainActor in
                self?.handleLobbyUpdate(updatedLobby)
            }
        }
    }

    private func handleLobbyUpdate(_ updatedLobby: MatchLobby?) {
        guard stage == .lobby else { return }

        guard let updatedLobby else {
            let wasHost = isHost(myID)
            resetToStart()
            gameWasClosed = !wasHost
            return
        }

        lobby = updatedLobby

        if updatedLobby.status == .inProgress {
            stopListening()
            stage = .playing
        }
    }

    func startGame() async {
        guard let lobby, isHost(myID), canStart else { return }

        do {
            try await playService.startLobby(id: lobby.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func leaveLobby() async {
        guard let lobby, let myID else {
            resetToStart()
            return
        }

        stopListening()
        let wasHost = isHost(myID)
        try? await playService.leaveLobby(id: lobby.id, playerID: myID)

        self.lobby = nil
        invitedFriends = []
        stage = wasHost ? .inviteFriends : .pickQuiz
    }

    func close() async {
        if stage == .lobby {
            await leaveLobby()
        }
        stopListening()
    }

    func stopListening() {
        lobbyListener?.remove()
        lobbyListener = nil
    }

    private func resetToStart() {
        stopListening()
        lobby = nil
        invitedFriends = []
        selectedFriendIDs = []
        stage = .pickQuiz
    }
}

struct PrivateGameConnection: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var viewModel = PrivateGameConnectionViewModel()
    @State private var showJoinSheet = false

    var initialJoinCode: String? = nil
    @State private var hasHandledInvitation = false

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            switch viewModel.stage {
            case .pickQuiz:
                NavigationStack {
                    ChooseCategoryView(mode: .privateGame, onJoinWithCode: {
                        viewModel.errorMessage = nil
                        showJoinSheet = true
                    })
                }
                .environment(\.pickPrivateGameQuiz, PickPrivateGameQuizAction { quiz in viewModel.select(quiz: quiz) })

            case .inviteFriends:
                InviteFriendsScreen(viewModel: viewModel)

            case .lobby:
                PrivateLobbyScreen(viewModel: viewModel)

            case .playing:
                if let lobby = viewModel.lobby {
                    GameSessionView(privateLobby: lobby, quiz: viewModel.selectedQuiz)
                }
            }

            if viewModel.isLoading {
                CustomLoadingView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.stage)
        .tint(theme.text)
        .task {
            guard let code = initialJoinCode, !hasHandledInvitation else {
                return
            }

            hasHandledInvitation = true

            if !(await viewModel.join(code: code, player: auth.player)) {
                showJoinSheet = true
            }
        }
        .sheet(isPresented: $showJoinSheet) {
            JoinCodeCard(errorMessage: viewModel.errorMessage) { code in
                if await viewModel.join(code: code, player: auth.player) {
                    showJoinSheet = false
                }
            }
            .presentationDetents([.height(300)])
        }
        .alert("Game closed", isPresented: $viewModel.gameWasClosed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The host closed this game.")
        }
        .onDisappear {
            Task { await viewModel.close() }
        }
    }
}

struct InviteFriendsScreen: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: PrivateGameConnectionViewModel

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 15) {
            PlayHeader(title: "Private Game", onBack: viewModel.backToPickQuiz)

            VStack(alignment: .leading, spacing: 6) {
                Text("Quiz")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(theme.bodyText)

                SelectedQuizCard(quiz: viewModel.selectedQuiz)
            }
            .padding(.horizontal, 25)

            Text("Friends")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.bodyText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 25)

            ScrollView {
                LazyVStack(spacing: 8) {
                    if viewModel.isLoadingFriends {
                        ProgressView()
                            .padding(.top, 30)
                    } else if viewModel.friends.isEmpty {
                        CategoryEmptyState(message: "No friends yet. You can still share the invitation code.")
                    }

                    ForEach(viewModel.friends) { friend in
                        FriendInviteRow(
                            friend: friend,
                            isSelected: viewModel.selectedFriendIDs.contains(friend.id),
                            onToggle: { viewModel.toggleFriend(friend.id) }
                        )
                    }
                }
                .padding(.horizontal, 25)
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 25)
            }

            CustomButton(title: "Invite", action: invite, width: 190)
                .padding(.bottom, 20)
        }
        .task { await viewModel.loadFriends(userID: auth.player?.id) }
    }

    private func invite() {
        Task { await viewModel.inviteAndCreateLobby(host: auth.player) }
    }
}

struct PrivateLobbyScreen: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: PrivateGameConnectionViewModel

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    private var isHost: Bool {
        viewModel.isHost(auth.player?.id)
    }

    var body: some View {
        VStack(spacing: 16) {
            PlayHeader(title: "Private Game", onBack: { Task { await viewModel.leaveLobby() } })

            VStack(spacing: 16) {
                if !isHost, let host = viewModel.host {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Host:")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(theme.bodyText)

                        PlayerAvatarView(profileImage: host.profileImage, size: 60)

                        Text(host.username)
                            .font(.system(size: 13))
                            .foregroundStyle(theme.bodyText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(spacing: 6) {
                    Text("Invitation Code:")
                        .font(.system(size: 26))
                        .foregroundStyle(theme.bodyText)

                    Button {
                        UIPasteboard.general.string = viewModel.lobby?.joinCode
                    } label: {
                        Text(viewModel.lobby?.joinCode ?? "------")
                            .font(.system(size: 34, weight: .bold, design: .monospaced))
                            .kerning(3)
                            .foregroundStyle(theme.bodyText)
                    }
                    .accessibilityHint("Copies the invitation code")
                }
                .padding(.top, isHost ? 20 : 0)

                Text("Players:")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(theme.bodyText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.lobbySlots) { slot in
                            LobbyPlayerTile(slot: slot)
                        }
                    }
                }

                Text(isHost ? "waiting for your friends\nto join the game" : "Waiting for the Host to start\nthe game.")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                if isHost {
                    CustomButton(
                        title: "Start",
                        color: viewModel.canStart ? theme.primary : theme.secondaryText.opacity(0.2),
                        textColor: viewModel.canStart ? theme.buttonText : theme.secondaryText,
                        action: { Task { await viewModel.startGame() } },
                        width: 190
                    )
                    .disabled(!viewModel.canStart)
                }
            }
            .padding(.horizontal, 25)
            .padding(.bottom, 20)
        }
    }
}

struct JoinCodeCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    var errorMessage: String?
    var onJoin: (String) async -> Void

    @State private var code = ""
    @State private var isJoining = false

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Enter Invitation code")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(theme.bodyText)

            TextField("Write invitation code", text: $code)
                .font(.system(size: 18, design: .monospaced))
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .foregroundStyle(theme.bodyText)
                .padding(12)
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(theme.secondaryText.opacity(0.5), lineWidth: 1)
                }
                .onChange(of: code) { _, newValue in
                    let cleaned = String(newValue.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
                    if cleaned != newValue { code = cleaned }
                }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            CustomButton(title: "Join Game", action: join, width: 190)
                .opacity(code.count == 6 ? 1 : 0.45)
                .disabled(code.count != 6 || isJoining)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background.ignoresSafeArea())
    }

    private func join() {
        isJoining = true
        Task {
            await onJoin(code)
            isJoining = false
        }
    }
}

struct SelectedQuizCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let quiz: AdminQuizItem?

    var body: some View {
        let theme = themeViewModel.selectedTheme

        VStack(alignment: .leading, spacing: 2) {
            Text(quiz?.title ?? "No quiz selected")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(theme.bodyText)

            if let quiz {
                Text("\(quiz.category) · \(quiz.questionCount) question\(quiz.questionCount == 1 ? "" : "s")")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .stroke(theme.secondaryText.opacity(0.5), lineWidth: 1)
        }
    }
}

struct FriendInviteRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let friend: PublicProfile
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        let theme = themeViewModel.selectedTheme

        Button(action: onToggle) {
            HStack(spacing: 10) {
                PlayerAvatarView(profileImage: friend.profileImage, size: 40)

                VStack(alignment: .leading, spacing: 0) {
                    Text(friend.firstName.isEmpty ? friend.username : friend.firstName)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(theme.bodyText)

                    Text("@\(friend.username)")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Text("Lvl. \(friend.level)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.bodyText)

                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22))
                    .foregroundStyle(theme.bodyText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(theme.secondaryText.opacity(0.5), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct LobbyPlayerTile: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let slot: PrivateGameConnectionViewModel.LobbySlot
    var size: CGFloat = 80

    var body: some View {
        VStack(spacing: 4) {
            PlayerAvatarView(profileImage: slot.profileImage, size: size)
                .opacity(slot.hasJoined ? 1 : 0.6)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: slot.hasJoined ? "checkmark" : "minus")
                        .font(.system(size: size * 0.15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: size * 0.28, height: size * 0.28)
                        .background(Circle().fill(slot.hasJoined ? Color.green : Color.black))
                }

            Text(slot.username)
                .font(.system(size: 16))
                .foregroundStyle(themeViewModel.selectedTheme.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(slot.username), \(slot.hasJoined ? "joined" : "invited")")
    }
}

struct PlayerAvatarView: View {
    let profileImage: String
    let size: CGFloat

    var body: some View {
        Group {
            if !profileImage.isEmpty, UIImage(named: profileImage) != nil {
                Image(profileImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(AppColors.darkPink)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

#Preview {
    PlayFlowView(mode: .privateGame)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
