import SwiftUI

// MARK: - 1. Theme

enum PrivateGameTheme {
    // Colors
    static let background = Color(red: 0.98, green: 0.945, blue: 0.89)
    static let accent = Color(red: 0.56, green: 0.16, blue: 0.13)
    static let avatar = Color(red: 0.80, green: 0.22, blue: 0.43)
    static let joinedBadge = Color.green
    static let waitingBadge = Color.black
    static let border = Color.gray.opacity(0.5)

    // Layout
    static let cornerRadius: CGFloat = 12
    static let screenPadding: CGFloat = 20
    static let playerAvatarSize: CGFloat = 84
    static let friendAvatarSize: CGFloat = 40
    static let hostAvatarSize: CGFloat = 60

    // Copy
    static let title = "Private Game"
    static let pickQuizLabel = "Pick a Quiz"
    static let searchPlaceholder = "Search for a Quiz"
    static let quizLabel = "Quiz"
    static let friendsLabel = "Friends"
    static let playersLabel = "Players:"
    static let invitationLabel = "Invitation Code:"
    static let hostLabel = "Host:"
    static let orLabel = "Or:"
    static let joinButton = "Join Game"
    static let inviteButton = "Invite"
    static let startButton = "Start"
    static let hostWaitingText = "waiting for your friends\nto join the game"
    static let guestWaitingText = "Waiting for the Host to start\nthe game."
    static let joinCodeTitle = "Enter Invitation code"
    static let joinCodePlaceholder = "Write invitation code"
}

// MARK: - 2. Models

struct Quiz: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var ownerUsername: String
}

struct Friend: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var username: String
    var level: Int
    var isOnline: Bool = false
}

enum JoinStatus {
    case joined
    case waiting
}

struct ConnectionLobbyPlayer: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var status: JoinStatus
}

/// Which screen of the flow is showing.
enum PrivateGameStage {
    case pickQuiz
    case inviteFriends
    case hostLobby
    case guestLobby
}

// MARK: - 3. Sample data (replace with real data)

enum PrivateGameSampleData {
    static let quizzes: [Quiz] = [
        Quiz(name: "World Challenge", ownerUsername: "Username"),
        Quiz(name: "Quiz 2", ownerUsername: "Username"),
        Quiz(name: "Quiz 3", ownerUsername: "Username"),
        Quiz(name: "Quiz 4", ownerUsername: "Username"),
        Quiz(name: "Quiz 5", ownerUsername: "Username"),
        Quiz(name: "Quiz 6", ownerUsername: "Username")
    ]

    static let friends: [Friend] = [
        Friend(name: "Maya", username: "Username", level: 20, isOnline: true),
        Friend(name: "Yasmeen", username: "Username", level: 14),
        Friend(name: "Zaherah", username: "Username", level: 20),
        Friend(name: "Nabaa", username: "Username", level: 1),
        Friend(name: "Maya", username: "Username", level: 60, isOnline: true),
        Friend(name: "Yasmeen", username: "Username", level: 20),
        Friend(name: "Zaherah", username: "Username", level: 20),
        Friend(name: "Maya", username: "Username", level: 20)
    ]

    static let players: [ConnectionLobbyPlayer] = [
        ConnectionLobbyPlayer(name: "Maya", status: .joined),
        ConnectionLobbyPlayer(name: "Yasmeen", status: .waiting),
        ConnectionLobbyPlayer(name: "Maya", status: .joined),
        ConnectionLobbyPlayer(name: "Zaherah", status: .waiting),
        ConnectionLobbyPlayer(name: "Nabaa", status: .waiting),
        ConnectionLobbyPlayer(name: "Zahra", status: .joined)
    ]
}

// MARK: - 4. Root view

struct PrivateGameConnection: View {
    // Inputs (all editable from the call site)
    var quizzes: [Quiz] = PrivateGameSampleData.quizzes
    var friends: [Friend] = PrivateGameSampleData.friends
    var players: [ConnectionLobbyPlayer] = PrivateGameSampleData.players
    var hostName = "Yasmeen"
    var invitationCode = "3729921"

    /// Called when the host taps Start.
    var onStart: () -> Void = {}
    /// Called with the selected quiz and invited friends when the host taps Invite.
    var onInvite: (Quiz, [Friend]) -> Void = { _, _ in }
    /// Called with the typed code when a guest taps Join Game.
    var onJoin: (String) -> Void = { _ in }

    // Flow state
    @State private var stage: PrivateGameStage = .pickQuiz
    @State private var selectedQuiz: Quiz?
    @State private var invitedFriendIDs: Set<Friend.ID> = []
    @State private var showJoinSheet = false

    var body: some View {
        Group {
            switch stage {
            case .pickQuiz:
                PickQuizScreen(
                    quizzes: quizzes,
                    onSelect: { quiz in
                        selectedQuiz = quiz
                        stage = .inviteFriends
                    },
                    onJoinTapped: { showJoinSheet = true }
                )

            case .inviteFriends:
                InviteFriendsScreen(
                    quiz: selectedQuiz,
                    friends: friends,
                    selectedFriendIDs: $invitedFriendIDs,
                    onBack: { stage = .pickQuiz },
                    onInvite: {
                        if let quiz = selectedQuiz {
                            onInvite(quiz, friends.filter { invitedFriendIDs.contains($0.id) })
                        }
                        stage = .hostLobby
                    }
                )

            case .hostLobby:
                LobbyScreen(
                    role: .host,
                    hostName: hostName,
                    invitationCode: invitationCode,
                    players: players,
                    onBack: { stage = .inviteFriends },
                    onStart: onStart
                )

            case .guestLobby:
                LobbyScreen(
                    role: .guest,
                    hostName: hostName,
                    invitationCode: invitationCode,
                    players: players,
                    onBack: { stage = .pickQuiz },
                    onStart: {}
                )
            }
        }
        .sheet(isPresented: $showJoinSheet) {
            JoinCodeCard { code in
                onJoin(code)
                showJoinSheet = false
                stage = .guestLobby
            }
            .presentationDetents([.height(260)])
        }
    }
}

// MARK: - 5. Screens

// MARK: Pick quiz

struct PickQuizScreen: View {
    let quizzes: [Quiz]
    var onSelect: (Quiz) -> Void
    var onJoinTapped: () -> Void
    var onBack: (() -> Void)? = nil
    var onFilter: () -> Void = {}

    @State private var searchText = ""

    private var filteredQuizzes: [Quiz] {
        guard !searchText.isEmpty else { return quizzes }
        return quizzes.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        PrivateGameScaffold(
            title: PrivateGameTheme.title,
            onBack: onBack,
            trailing: AnyView(
                Button(action: onFilter) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Color.gray.opacity(0.15)))
                }
            )
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Text(PrivateGameTheme.pickQuizLabel)
                    .font(.caption.weight(.medium))

                SearchField(text: $searchText, placeholder: PrivateGameTheme.searchPlaceholder)
            }

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(filteredQuizzes) { quiz in
                        QuizRow(quiz: quiz) { onSelect(quiz) }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(PrivateGameTheme.orLabel)
                    .font(.subheadline.weight(.semibold))
                PrimaryButton(title: PrivateGameTheme.joinButton, action: onJoinTapped)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: Invite friends

struct InviteFriendsScreen: View {
    let quiz: Quiz?
    let friends: [Friend]
    @Binding var selectedFriendIDs: Set<Friend.ID>
    var onBack: () -> Void
    var onInvite: () -> Void

    var body: some View {
        PrivateGameScaffold(title: PrivateGameTheme.title, onBack: onBack) {
            VStack(alignment: .leading, spacing: 6) {
                Text(PrivateGameTheme.quizLabel)
                    .font(.caption.weight(.medium))

                SelectedQuizCard(quiz: quiz)
            }

            Text(PrivateGameTheme.friendsLabel)
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView {
                // Single row type, driven entirely by `friends`
                LazyVStack(spacing: 8) {
                    ForEach(friends) { friend in
                        FriendRow(
                            friend: friend,
                            isSelected: selectedFriendIDs.contains(friend.id),
                            onToggle: { toggle(friend) }
                        )
                    }
                }
            }

            PrimaryButton(title: PrivateGameTheme.inviteButton, action: onInvite)
        }
    }

    private func toggle(_ friend: Friend) {
        if selectedFriendIDs.contains(friend.id) {
            selectedFriendIDs.remove(friend.id)
        } else {
            selectedFriendIDs.insert(friend.id)
        }
    }
}

// MARK: Lobby (host + guest)

struct LobbyScreen: View {
    enum Role { case host, guest }

    let role: Role
    let hostName: String
    let invitationCode: String
    let players: [ConnectionLobbyPlayer]
    var onBack: () -> Void
    var onStart: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    private var allPlayersJoined: Bool {
        !players.isEmpty && players.allSatisfy { $0.status == .joined }
    }

    var body: some View {
        PrivateGameScaffold(title: PrivateGameTheme.title, onBack: onBack) {
            if role == .guest {
                HostHeader(name: hostName)
            }

            VStack(spacing: 6) {
                Text(PrivateGameTheme.invitationLabel)
                    .font(.title2)
                Text(invitationCode)
                    .font(.system(size: 36, weight: .semibold))
                    .monospacedDigit()
            }
            .padding(.top, role == .host ? 12 : 0)

            Text(PrivateGameTheme.playersLabel)
                .font(.title2.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(players) { player in
                        PlayerAvatar(player: player)
                    }
                }
            }

            Text(role == .host ? PrivateGameTheme.hostWaitingText : PrivateGameTheme.guestWaitingText)
                .font(.footnote)
                .multilineTextAlignment(.center)

            if role == .host {
                PrimaryButton(
                    title: PrivateGameTheme.startButton,
                    isEnabled: allPlayersJoined,
                    action: onStart
                )
            }
        }
    }
}

// MARK: Join with code (shown as a sheet)

struct JoinCodeCard: View {
    var onJoin: (String) -> Void
    @State private var code = ""

    var body: some View {
        VStack(spacing: 20) {
            Text(PrivateGameTheme.joinCodeTitle)
                .font(.title3.weight(.medium))

            TextField(PrivateGameTheme.joinCodePlaceholder, text: $code)
                .keyboardType(.numberPad)
                .padding(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(PrivateGameTheme.border, lineWidth: 1)
                )

            PrimaryButton(
                title: PrivateGameTheme.joinButton,
                isEnabled: !code.isEmpty,
                action: { onJoin(code) }
            )
        }
        .padding(24)
    }
}

// MARK: - 6. Components

/// Shared screen chrome: back button, centered title, optional trailing item, cream background.
struct PrivateGameScaffold<Content: View>: View {
    let title: String
    var onBack: (() -> Void)? = nil
    var trailing: AnyView? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Text(title)
                    .font(.title3.weight(.semibold))

                HStack {
                    Button { onBack?() } label: {
                        Image(systemName: "chevron.left")
                            .font(.title3)
                            .foregroundStyle(.primary)
                    }
                    .opacity(onBack == nil ? 0 : 1)

                    Spacer()
                    trailing
                }
            }

            content
        }
        .padding(PrivateGameTheme.screenPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(PrivateGameTheme.background.ignoresSafeArea())
    }
}

struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title3)
                .foregroundStyle(isEnabled ? Color.white : Color.gray)
                .frame(maxWidth: 220)
                .padding(.vertical, 12)
                .background(
                    Capsule().fill(isEnabled ? PrivateGameTheme.accent : Color.gray.opacity(0.15))
                )
        }
        .disabled(!isEnabled)
        .frame(maxWidth: .infinity)
    }
}

struct SearchField: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
            TextField(placeholder, text: $text)
                .font(.footnote)
            Image(systemName: "mic.fill")
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: PrivateGameTheme.cornerRadius)
                .fill(Color.gray.opacity(0.15))
        )
    }
}

struct QuizRow: View {
    let quiz: Quiz
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(quiz.name)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text("Created by @\(quiz.ownerUsername)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.primary)
                }
                .padding(.vertical, 10)

                Divider()
            }
        }
        .buttonStyle(.plain)
    }
}

struct SelectedQuizCard: View {
    let quiz: Quiz?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(quiz?.name ?? "No quiz selected")
                .font(.subheadline.weight(.medium))
            Text("Created by @\(quiz?.ownerUsername ?? "-")")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(PrivateGameTheme.border, lineWidth: 1)
        )
    }
}

struct FriendRow: View {
    let friend: Friend
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 10) {
                AvatarCircle(size: PrivateGameTheme.friendAvatarSize, presenceDot: friend.isOnline)

                VStack(alignment: .leading, spacing: 0) {
                    Text(friend.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text("@\(friend.username)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("Lvl. \(friend.level)")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.primary)

                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(PrivateGameTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

/// Pink profile circle with an optional presence dot (friends list).
struct AvatarCircle: View {
    var size: CGFloat
    var presenceDot: Bool = false

    var body: some View {
        Image(systemName: "person.circle.fill")
            .resizable()
            .scaledToFit()
            .foregroundStyle(PrivateGameTheme.avatar)
            .frame(width: size, height: size)
            .overlay(alignment: .bottomTrailing) {
                Circle()
                    .fill(presenceDot ? Color.green : Color.gray)
                    .frame(width: size * 0.25, height: size * 0.25)
            }
    }
}

/// Lobby avatar with a joined / waiting badge and the player's name underneath.
struct PlayerAvatar: View {
    let player: ConnectionLobbyPlayer
    var size: CGFloat = PrivateGameTheme.playerAvatarSize

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "person.circle.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(PrivateGameTheme.avatar)
                .frame(width: size, height: size)
                .overlay(alignment: .bottomTrailing) { badge }

            Text(player.name)
                .font(.subheadline)
        }
    }

    private var badge: some View {
        let isJoined = player.status == .joined
        return Image(systemName: isJoined ? "checkmark" : "minus")
            .font(.system(size: size * 0.16, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size * 0.28, height: size * 0.28)
            .background(
                Circle().fill(isJoined ? PrivateGameTheme.joinedBadge : PrivateGameTheme.waitingBadge)
            )
    }
}

struct HostHeader: View {
    let name: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(PrivateGameTheme.hostLabel)
                .font(.caption.weight(.medium))
            AvatarCircle(size: PrivateGameTheme.hostAvatarSize)
            Text(name)
                .font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 7. Previews

#Preview("Flow") {
    PrivateGameConnection()
}

#Preview("Pick quiz") {
    PickQuizScreen(
        quizzes: PrivateGameSampleData.quizzes,
        onSelect: { _ in },
        onJoinTapped: {}
    )
}

#Preview("Invite friends") {
    InviteFriendsScreen(
        quiz: PrivateGameSampleData.quizzes.first,
        friends: PrivateGameSampleData.friends,
        selectedFriendIDs: .constant([]),
        onBack: {},
        onInvite: {}
    )
}

#Preview("Host lobby") {
    LobbyScreen(
        role: .host,
        hostName: "Yasmeen",
        invitationCode: "3729921",
        players: PrivateGameSampleData.players,
        onBack: {},
        onStart: {}
    )
}

#Preview("Guest lobby") {
    LobbyScreen(
        role: .guest,
        hostName: "Yasmeen",
        invitationCode: "352352",
        players: PrivateGameSampleData.players,
        onBack: {},
        onStart: {}
    )
}

#Preview("Join code") {
    JoinCodeCard { _ in }
}
