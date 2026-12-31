import SwiftUI
import Observation
import FirebaseFirestore


// Reads and updates players in the "players" collection for the admin side
class AdminUserService {
    private let db = Firestore.firestore()

    private let playersCollection = "players"

    // Listen for real-time changes in the players collection
    func listenToPlayers(completion: @escaping (Result<[Player], Error>) -> Void) -> ListenerRegistration {
        return db.collection(playersCollection)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else { return }

                // Read fields manually so documents missing a field don't break the whole list
                let players = snapshot.documents.map { document in
                    AdminUserService.player(from: document)
                }
                .sorted { $0.firstName.localizedCaseInsensitiveCompare($1.firstName) == .orderedAscending }

                completion(.success(players))
            }
    }

    // Bans or unbans a player
    func setBanned(
        userID: String,
        durationSeconds: Int?
    ) async throws {

        var data: [String: Any] = [:]

        if let durationSeconds {

            // Validates the ban duration
            guard durationSeconds > 0,
                  durationSeconds <= 35_999_999 else {

                throw NSError(
                    domain: "AdminUserService",
                    code: 1,
                    userInfo: [
                        NSLocalizedDescriptionKey: "Invalid ban duration."
                    ]
                )
            }

            // Calculates when the ban will expire
            let expirationDate = Date().addingTimeInterval(
                TimeInterval(durationSeconds)
            )

            data["isBanned"] = true
            data["banReason"] = "Temporarily banned by an administrator."
            data["bannedUntil"] = Timestamp(date: expirationDate)

        } else {

            // Removes the player's ban
            data["isBanned"] = false
            data["banReason"] = FieldValue.delete()
            data["bannedUntil"] = FieldValue.delete()
        }

        // Updates the player's account in Firebase
        try await db.collection(playersCollection)
            .document(userID)
            .updateData(data)

        // Update the public profile ban
        var publicData: [String: Any] = ["isBanned": data["isBanned"] ?? false]
        publicData["bannedUntil"] = data["bannedUntil"] ?? FieldValue.delete()

        do {
            try await db.collection("publicProfiles")
                .document(userID)
                .setData(publicData, merge: true)
        } catch {
            print("Public profile ban could not be updated: \(error)")
        }
    }


    // Remove friends
    func removeFriends(userID: String, friendIDs: [String]) async throws {
        try await db.collection(playersCollection).document(userID).updateData([
            "friends": FieldValue.arrayRemove(friendIDs)
        ])
    }

    // Delete a player
    func deletePlayer(userID: String) async throws {
        let friendsOf = try await db.collection(playersCollection)
            .whereField("friends", arrayContains: userID)
            .getDocuments()

        let batch = db.batch()

        for document in friendsOf.documents {
            batch.updateData(["friends": FieldValue.arrayRemove([userID])], forDocument: document.reference)
        }

        batch.deleteDocument(db.collection("publicProfiles").document(userID))
        batch.deleteDocument(db.collection(playersCollection).document(userID))

        try await batch.commit()
    }

    // Builds a Player from a Firestore document, falling back to defaults for missing fields
    private static func player(from document: QueryDocumentSnapshot) -> Player {
        let data = document.data()

        var player = Player(
            id: document.documentID,
            username: data["username"] as? String ?? "unknown",
            firstName: data["firstName"] as? String ?? "",
            lastName: data["lastName"] as? String ?? "",
            email: data["email"] as? String ?? "",
            profileImage: data["profileImage"] as? String ?? "",
            bio: data["bio"] as? String ?? ""
        )

        player.level = data["level"] as? Int ?? 1
        player.points = data["points"] as? Int ?? 0
        player.xp = data["xp"] as? Int ?? 0
        player.friends = data["friends"] as? [String] ?? []
        player.achievements = data["achievements"] as? [String] ?? []
        player.unlockedProfileImages = data["unlockedProfileImages"] as? [String] ?? []
        player.isBanned = data["isBanned"] as? Bool ?? false
        player.banReason = data["banReason"] as? String
        player.bannedUntil = (data["bannedUntil"] as? Timestamp)?.dateValue()
        player.isPrivate = data["isPrivate"] as? Bool ?? false

        return player
    }
}


@MainActor
@Observable
class AdminUsersViewModel {
    private let userService = AdminUserService()

    @ObservationIgnored private var playersListener: ListenerRegistration?

    var players: [Player] = []
    var searchText = ""
    var isLoading = false
    
    var banErrorMessage = ""

    // Players filtered by the search bar text (matches name or username)
    var filteredPlayers: [Player] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return players }

        return players.filter { player in
            player.fullName.localizedCaseInsensitiveContains(query) ||
            player.username.localizedCaseInsensitiveContains(query)
        }
    }

    // Returns the latest copy of a player so pushed pages stay in sync
    func player(withID id: String) -> Player? {
        return players.first { $0.id == id }
    }

    // Count active friends
    func activeFriendCount(for player: Player, at date: Date = Date()) -> Int {
        return player.friends.filter { friendID in
            guard let friend = self.player(withID: friendID) else { return false }
            return !friend.isBanActive(at: date)
        }.count
    }

    func startListening() {
        guard playersListener == nil else { return }

        isLoading = true
        playersListener = userService.listenToPlayers { [weak self] result in
            Task { @MainActor in
                guard let self = self else { return }
                self.isLoading = false

                if case .success(let players) = result {
                    self.players = players
                }
            }
        }
    }

    func stopListening() {
        playersListener?.remove()
        playersListener = nil
    }

    // Applies or removes a player's ban
    func updateBan(
        _ player: Player,
        durationSeconds: Int?
    ) async {

        isLoading = true
        banErrorMessage = ""

        defer {
            isLoading = false
        }

        do {

            try await userService.setBanned(
                userID: player.id,
                durationSeconds: durationSeconds
            )

        } catch {

            banErrorMessage = error.localizedDescription

            print("Ban update failed: \(error)")
        }
    }

    // Remove deleted friends
    func removeMissingFriends(of playerID: String) async {
        guard !players.isEmpty, let player = player(withID: playerID) else { return }

        let missingIDs = player.friends.filter { self.player(withID: $0) == nil }
        guard !missingIDs.isEmpty else { return }

        do {
            try await userService.removeFriends(userID: playerID, friendIDs: missingIDs)
        } catch {
            print("Missing friends could not be removed: \(error)")
        }
    }

    // Deletes a player's document; the listener removes them from the list
    func deletePlayer(_ player: Player) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await userService.deletePlayer(userID: player.id)
        } catch {
            // The listener keeps the list unchanged if the delete fails
        }
    }
}

extension Player {
    // First and last name combined, used for display and search
    var fullName: String {
        return "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
    }
}


struct AdminUsers: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = AdminUsersViewModel()
    @State private var playerToBan: Player?
    @State private var playerToDelete: Player?
    @State private var selectedPlayerID: String?

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Users")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.bodyText)

                CategorySearchBar(text: $viewModel.searchText, placeholder: "Search Users")
                    .padding(.horizontal, 25)

                ScrollView {
                    LazyVStack(spacing: 20) {
                        if viewModel.filteredPlayers.isEmpty && !viewModel.isLoading {
                            CategoryEmptyState(message: viewModel.searchText.isEmpty ? "No users yet." : "No users match your search.")
                        } else {
                            ForEach(viewModel.filteredPlayers) { player in
                                AdminUserCard(
                                    player: player,
                                    onBan: { playerToBan = player },
                                    onViewProfile: { selectedPlayerID = player.id },
                                    onDelete: { playerToDelete = player }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 25)
                    .padding(.bottom, 30)
                }
            }

            // Ban duration and confirmation popups
            if let player = playerToBan {

                AdminBanPopup(
                    player: player,
                    onCancel: {

                        playerToBan = nil
                    },
                    onConfirm: { duration in

                        playerToBan = nil

                        Task {

                            await viewModel.updateBan(
                                player,
                                durationSeconds: duration
                            )
                        }
                    }
                )
            }

            // Delete user confirmation popup
            if let player = playerToDelete {
                ConfirmationPopup(
                    message: "Are you sure you want to delete @\(player.username)? This can't be undone.",
                    confirmTitle: "Delete",
                    onCancel: { playerToDelete = nil },
                    onConfirm: {
                        playerToDelete = nil
                        Task { await viewModel.deletePlayer(player) }
                    }
                )
            }

            if viewModel.isLoading {
                CustomLoadingView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: playerToBan?.id)
        .animation(.easeInOut(duration: 0.2), value: playerToDelete?.id)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                AdminBackButton { dismiss() }
            }
        }
        .navigationDestination(item: $selectedPlayerID) { playerID in
            AdminUserProfileView(viewModel: viewModel, playerID: playerID)
        }
        .onAppear {
            viewModel.startListening()
        }
        .onDisappear {
            // Keep listening while a user profile is pushed on top
            if selectedPlayerID == nil {
                viewModel.stopListening()
            }
        }
    }
}


// A single user card in the users list
struct AdminUserCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let player: Player
    let onBan: () -> Void
    let onViewProfile: () -> Void
    let onDelete: () -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 15) {
            HStack(alignment: .top, spacing: 15) {
                AdminUserAvatar(imageName: player.profileImage, size: 75)

                VStack(alignment: .leading, spacing: 2) {
                    Text(player.fullName.isEmpty ? player.username : player.fullName)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(theme.bodyText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text("@\(player.username)")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(theme.bodyText.opacity(0.8))

                    if !player.bio.isEmpty {
                        Text(player.bio)
                            .font(.system(size: 13))
                            .foregroundStyle(theme.bodyText)
                            .lineLimit(2)
                            .padding(.top, 8)
                    }
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                // Updates the button automatically when a ban expires
                TimelineView(.periodic(from: .now, by: 1)) { context in

                    Button(action: onBan) {

                        AdminCardButtonLabel(
                            title: player.isBanActive(at: context.date)
                                ? "Unban user"
                                : "Ban user"
                        )
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onViewProfile) {
                    AdminCardButtonLabel(title: "View profile")
                }
                .buttonStyle(.plain)

                Button(action: onDelete) {
                    AdminCardButtonLabel(title: "Delete user", isDestructive: true)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(theme.rowHighlight)
        .clipShape(RoundedRectangle(cornerRadius: 25))
    }
}

// Capsule label used for the buttons on a user card
struct AdminCardButtonLabel: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    var isDestructive: Bool = false

    var body: some View {
        Text(title)
            .font(.system(size: 16, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(isDestructive ? .white : themeViewModel.selectedTheme.buttonText)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 45)
            .background(isDestructive ? Color.red : themeViewModel.selectedTheme.primary)
            .clipShape(Capsule())
    }
}

// Circular profile picture, falls back to a person icon when the player has no image
struct AdminUserAvatar: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let imageName: String
    var size: CGFloat = 75

    var body: some View {
        Group {
            if !imageName.isEmpty, UIImage(named: imageName) != nil {
                Image(imageName)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(themeViewModel.selectedTheme.bodyText)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}


// A player's profile as seen by the admin
struct AdminUserProfileView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    var viewModel: AdminUsersViewModel
    let playerID: String

    @State private var showBanConfirmation = false

    @State private var progress: PlayerProgress?

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            if let storedPlayer = viewModel.player(withID: playerID) {
                let player = withProgress(storedPlayer)
                ScrollView {
                    profileContent(for: player)
                        .frame(maxWidth: 450)
                        .padding(.horizontal, 25)
                        .padding(.bottom, 30)
                }

                // Ban duration and confirmation popups
                if showBanConfirmation {

                    AdminBanPopup(
                        player: player,
                        onCancel: {

                            showBanConfirmation = false
                        },
                        onConfirm: { duration in

                            showBanConfirmation = false

                            Task {

                                await viewModel.updateBan(
                                    player,
                                    durationSeconds: duration
                                )
                            }
                        }
                    )
                }
            } else {
                CategoryEmptyState(message: "This user could not be found.")
            }

            if viewModel.isLoading {
                CustomLoadingView()
            }
            
            // Displays any errors when banning or unbanning a player
            if !viewModel.banErrorMessage.isEmpty {

                CustomPopup(
                    title: "Error",
                    message: viewModel.banErrorMessage,
                    primaryButtonText: "OK",
                    primaryAction: {

                        viewModel.banErrorMessage = ""
                    }
                )
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showBanConfirmation)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                AdminBackButton { dismiss() }
            }
        }
        .task(id: playerID) {
            await syncProgress()
        }
        .task(id: viewModel.players.count) {
            await viewModel.removeMissingFriends(of: playerID)
        }
    }

    private func withProgress(_ player: Player) -> Player {
        guard let progress else { return player }

        var updated = player
        updated.points = progress.points
        updated.level = progress.level
        updated.xp = progress.xp
        return updated
    }

    // Sync points from game history
    private func syncProgress() async {
        let historyService = HistoryService()

        do {
            let calculated = try await historyService.calculateProgress(userID: playerID)
            progress = calculated

            if let stored = viewModel.player(withID: playerID),
               stored.points != calculated.points || stored.level != calculated.level || stored.xp != calculated.xp {
                try await historyService.saveProgress(calculated, userID: playerID)
            }
        } catch {
            print("Player progress could not be synced: \(error)")
        }
    }

    private func profileContent(for player: Player) -> some View {
        VStack(spacing: 13) {
            // Name
            Text(player.fullName.isEmpty ? player.username : player.fullName)
                .font(.system(size: 32))
                .fontWeight(.bold)
                .foregroundStyle(theme.bodyText)
                .multilineTextAlignment(.center)

            // Profile Picture
            AdminUserAvatar(imageName: player.profileImage, size: 160)

            // Username
            Text("@\(player.username)")
                .font(.system(size: 22))
                .fontWeight(.semibold)
                .foregroundStyle(theme.bodyText)

            // Bio
            if !player.bio.isEmpty {
                Text(player.bio)
                    .font(.system(size: 20))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

            // Ban and unban button
            TimelineView(.periodic(from: .now, by: 1)) { context in

                CustomButton(
                    title: player.isBanActive(at: context.date)
                        ? "Unban"
                        : "Ban",
                    action: {

                        showBanConfirmation = true
                    },
                    width: 180
                )

                .font(.system(size: 22, weight: .medium))
                .padding(.vertical, 5)
            }

            // Level and XP
            VStack(spacing: 10) {
                HStack {
                    Text("Level \(player.level)")

                    Spacer()

                    Text("\(player.xp)/\(PlayerProgress.xpPerLevel) XP")
                }
                .font(.system(size: 17))
                .fontWeight(.semibold)
                .foregroundStyle(theme.bodyText)

                ProgressView(
                    value: Double(min(max(player.xp, 0), PlayerProgress.xpPerLevel)),
                    total: Double(PlayerProgress.xpPerLevel)
                )
                .tint(AppColors.lightBlue)
                .scaleEffect(x: 1, y: 2)

                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(AppColors.lightRed)

                    Text("Total Points")

                    Spacer()

                    Text("\(player.points) pts")
                        .fontWeight(.bold)
                }
                .font(.system(size: 17))
                .foregroundStyle(theme.bodyText)
                .padding(.top, 4)
            }

            // Account
            accountDetails(for: player)

            // Badges
            badgesSection(for: player)

            // Quizzes
            VStack(spacing: 5) {
                Divider()

                NavigationLink {
                    AdminUserQuizzesView()
                } label: {
                    CustomRow(title: "Quizzes")
                }
                .buttonStyle(.plain)

                Divider()
            }
            .padding(.top, 10)
        }
    }

    private func accountDetails(for player: Player) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Account")
                .font(.system(size: 25))
                .fontWeight(.bold)
                .foregroundStyle(theme.text)

            VStack(spacing: 12) {
                detailRow(icon: "envelope.fill", title: "Email", value: player.email.isEmpty ? "Not set" : player.email)
                detailRow(icon: player.isPrivate ? "lock.fill" : "lock.open.fill", title: "Account", value: player.isPrivate ? "Private" : "Public")

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    VStack(spacing: 12) {
                        detailRow(icon: "person.2.fill", title: "Friends", value: "\(viewModel.activeFriendCount(for: player, at: context.date))")
                        detailRow(icon: "nosign", title: "Status", value: banStatus(for: player, at: context.date))
                    }
                }
            }
            .padding(18)
            .background(theme == .light ? Color.white.opacity(0.5) : theme.surface)
            .cornerRadius(15)
        }
        .padding(.top, 10)
    }

    private func detailRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .frame(width: 24)
                .foregroundStyle(theme.secondaryText)

            Text(title)
                .fontWeight(.semibold)

            Spacer(minLength: 10)

            Text(value)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.system(size: 16))
        .foregroundStyle(theme.bodyText)
    }

    private func banStatus(for player: Player, at date: Date) -> String {
        guard player.isBanActive(at: date) else { return "Active" }

        if let bannedUntil = player.bannedUntil {
            return "Banned until \(bannedUntil.formatted(date: .abbreviated, time: .shortened))"
        }
        return "Banned"
    }

    @ViewBuilder
    private func badgesSection(for player: Player) -> some View {
        let badges = Achievement.all.filter { player.achievements.contains($0.id) }

        VStack(alignment: .leading, spacing: 12) {
            Text("Badges")
                .font(.system(size: 25))
                .fontWeight(.bold)
                .foregroundStyle(theme.text)

            if badges.isEmpty {
                Text("No badges unlocked yet.")
                    .font(.system(size: 16))
                    .foregroundStyle(theme.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(18)
                    .background(theme == .light ? Color.white.opacity(0.5) : theme.surface)
                    .cornerRadius(15)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(badges) { achievement in
                            AchievementBadge(achievement: achievement)
                        }
                    }
                    .padding(.vertical, 5)
                }
            }
        }
    }
}


// Placeholder page for a player's quizzes
struct AdminUserQuizzesView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            themeViewModel.selectedTheme.background
                .ignoresSafeArea()

            Text("Quizzes")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(themeViewModel.selectedTheme.bodyText)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                AdminBackButton { dismiss() }
            }
        }
    }
}

#Preview {
    NavigationStack {
        AdminUsers()
    }
    .environment(ThemeViewModel())
}
