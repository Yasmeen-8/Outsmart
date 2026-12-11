import SwiftUI

struct ProfileView: View {

    @Environment(AuthViewModel.self) private var auth
    @State private var showSuccessToast = false

    var body: some View {

        NavigationStack {

            ZStack {

                AppColors.lightBeige
                    .ignoresSafeArea()

                VStack(spacing: 13) {

                    // Settings Icon
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 34))
                            .foregroundStyle(.black)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)

                    if let player = auth.player {

                        //Name

                        Text(player.firstName)
                            .font(.system(size: 32))
                            .fontWeight(.bold)
                            .foregroundStyle(.black)

                        // Profile Picture & Edit

                        ZStack(alignment: .bottomTrailing) {

                            Image(player.profileImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 160, height: 160)
                                .clipShape(Circle())

                            NavigationLink {
                                EditProfileView(showSuccessToast: $showSuccessToast)
                            } label: {
                                Image(systemName: "square.and.pencil")
                                    .font(.system(size: 28))
                                    .foregroundStyle(.black)
                                    .padding(6)
                                    .background(AppColors.lightBeige)
                                    .clipShape(Circle())
                            }
                            .offset(x: 5, y: -15)
                        }

                        // Username

                        Text("@\(player.username)")
                            .font(.system(size: 22))
                            .fontWeight(.semibold)
                            .foregroundStyle(.black)

                        // Bio

                        Text(player.bio)
                            .font(.system(size: 20))
                            .foregroundStyle(.black)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)

                        // Level and XP

                        VStack(spacing: 10) {

                            HStack {

                                Text("Level 0")

                                Spacer()

                                Text("50/100 XP")
                            }
                            .font(.system(size: 17))
                            .fontWeight(.semibold)
                            .foregroundStyle(.black)

                            ProgressView(value: 50, total: 100)
                                .tint(AppColors.lightBlue)
                                .scaleEffect(x: 1, y: 2)
                        }

                        // Badges

                        VStack(alignment: .leading, spacing: 12) {

                            Text("Badges")
                                .font(.system(size: 25))
                                .fontWeight(.bold)
                                .foregroundStyle(AppColors.darkRed)

                            HStack(spacing: 30) {
                                Image(systemName: "medal.fill")
                                Image(systemName: "medal.fill")
                                Image(systemName: "medal.fill")
                            }
                            .font(.system(size: 40))
                            .foregroundStyle(.gray)
                            .frame(maxWidth: .infinity)
                            .padding(18)
                            .background(.white.opacity(0.5))
                            .cornerRadius(15)
                        }

                        VStack(spacing: 5) {
                            
                            // My Quizzes
                            NavigationLink {
                                MyQuizzesView()
                            } label: {
                                HStack {
                                    Text("My Quizzes")
                                        .font(.system(size: 21))
                                        .fontWeight(.medium)
                                    
                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 19))
                                }
                                .foregroundStyle(.black)
                                .padding(.vertical, 12)
                            }
                            Divider()

                            // History
                            NavigationLink {
                                HistoryView()
                            } label: {
                                HStack {
                                    Text("History")
                                        .font(.system(size: 21))
                                        .fontWeight(.medium)

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 19))
                                }
                                .foregroundStyle(.black)
                                .padding(.vertical, 12)
                            }
                            Divider()

                            // Statistics

                            NavigationLink {
                                StatisticsView()
                            } label: {
                                HStack {
                                    Text("Statistics")
                                        .font(.system(size: 21))
                                        .fontWeight(.medium)

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 19))
                                }
                                .foregroundStyle(.black)
                                .padding(.vertical, 12)
                            }
                        }
                    }
                }
                .frame(maxWidth: 450)
                .padding(.horizontal, 25)
                .padding(.top, -10)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .overlay(alignment: .top) {
                if showSuccessToast {
                    CustomToast(message: "Profile updated successfully!")
                        .padding(.top, 10)
                        .task {
                            do {
                                try await Task.sleep(for: .seconds(3))
                                showSuccessToast = false
                            } catch {
                                // Timer cancelled
                            }
                        }
                }
            }
        }
    }
}

#Preview {

    let auth = AuthViewModel()

    auth.player = Player(
        id: "test123",
        username: "Zahraa123",
        firstName: "Zahraa",
        lastName: "Ahmed",
        email: "test@example.com",
        profileImage: "avatar_01",
        bio: "I love quizzes!"
    )

    return ProfileView()
        .environment(auth)
}
