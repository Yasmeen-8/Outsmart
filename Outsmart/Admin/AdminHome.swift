//
//  AdminHome.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//

import SwiftUI
import FirebaseCore
import FirebaseFirestore

struct AdminHome: View {

    @Environment(AuthViewModel.self) private var auth
    @Environment(NotificationViewModel.self) private var notificationViewModel
    @Environment(ThemeViewModel.self) private var themeViewModel

    // Navigation variables
    @State private var showQuizzes = false
    @State private var showQuizRequests = false
    @State private var showCategoriesPage = false
    @State private var showUsersPage = false
    @State private var showLogoutPopup = false
    @State private var showReportsPage = false

    // Notifications
    @State private var showNotifications = false
    @State private var selectedAdminNotification: Notification?

    // Dashboard statistics
    @State private var usersCount: Int? = nil
    @State private var quizzesHostedCount: Int? = nil
    @State private var quizRequestsCount: Int? = nil
    @State private var quizzesPlayedCount: Int? = nil

    // Statistics percentage changes
    @State private var hostedPercentage = "—"
    @State private var requestsPercentage = "—"
    @State private var playedPercentage = "—"

    @State private var statisticsError = ""


    // Calculates percentage changes between two 30-day periods
    private func calculatePercentage(dates: [Date]) -> String {

        let today = Date()

        let lastMonth = today.addingTimeInterval(
            -30 * 24 * 60 * 60
        )

        let previousMonth = today.addingTimeInterval(
            -60 * 24 * 60 * 60
        )

        // Counts activity from the last 30 days
        let currentCount = dates.filter {
            $0 >= lastMonth && $0 <= today
        }.count

        // Counts activity from the previous 30 days
        let previousCount = dates.filter {
            $0 >= previousMonth && $0 < lastMonth
        }.count

        // Prevents division by zero
        if previousCount == 0 {
            return currentCount > 0 ? "New" : "—"
        }

        let percentage =
            Double(currentCount - previousCount)
            / Double(previousCount) * 100

        return String(format: "%+.1f%%", percentage)
    }


    // Loads all dashboard statistics from Firebase
    @MainActor
    private func loadStatistics() async {

        guard auth.userID != nil else { return }

        let db = Firestore.firestore()

        statisticsError = ""


        // Total registered players
        do {

            let users = try await db.collection("players")
                .count
                .getAggregation(source: .server)

            usersCount = users.count.intValue

        } catch {

            statisticsError = "Some statistics could not be loaded."

            print("Users statistics error: \(error)")
        }


        // Total hosted multiplayer quizzes
        do {

            let hostedQuizzes = try await db
                .collection("hostedQuizzes")
                .getDocuments(source: .server)

            quizzesHostedCount = hostedQuizzes.documents.count

            let hostedDates = hostedQuizzes.documents.compactMap {
                ($0.data()["startedAt"] as? Timestamp)?.dateValue()
            }

            hostedPercentage = calculatePercentage(
                dates: hostedDates
            )

        } catch {

            statisticsError = "Some statistics could not be loaded."

            print("Hosted quizzes statistics error: \(error)")
        }


        // Total submitted quiz requests
        do {

            let requests = try await db
                .collection("quizRequests")
                .getDocuments(source: .server)

            quizRequestsCount = requests.documents.count

            let requestDates = requests.documents.compactMap {
                ($0.data()["submittedAt"] as? Timestamp)?.dateValue()
            }

            requestsPercentage = calculatePercentage(
                dates: requestDates
            )

        } catch {

            statisticsError = "Some statistics could not be loaded."

            print("Quiz requests statistics error: \(error)")
        }


        // Total completed quiz attempts from players' histories
        do {

            let playedQuizzes = try await db
                .collectionGroup("history")
                .getDocuments(source: .server)

            quizzesPlayedCount = playedQuizzes.documents.count

            let playedDates = playedQuizzes.documents.compactMap {
                ($0.data()["playedAt"] as? Timestamp)?.dateValue()
            }

            playedPercentage = calculatePercentage(
                dates: playedDates
            )

        } catch {

            statisticsError = "Some statistics could not be loaded."

            print("Played quizzes statistics error: \(error)")
        }
    }


    // Creates a reusable statistics card
    private func statisticsCard(
        title: String,
        count: Int?,
        percentage: String
    ) -> some View {

        //   Start of stack
        VStack(alignment: .leading) {

            HStack(spacing: 5) {

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Spacer(minLength: 0)

                Image(systemName: "star.circle")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.darkRed)
                    .frame(width: 35, height: 25)
                    .background(.white)
                    .clipShape(Capsule())
            }

            Spacer()

            HStack {

                // Displays the actual Firebase count
                Text(count?.formatted() ?? "—")
                    .font(.system(size: 14, weight: .semibold))

                Spacer()

                // Displays the calculated percentage change
                Text(percentage)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(.white)
        }
        //   End of stack

        .padding(12)
        .frame(maxWidth: .infinity)
        .frame(height: 95)
        .background(AppColors.darkRed)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }


    // Creates a reusable admin menu row
    private func adminRow(
        title: String,
        icon: String,
        backgroundColor: Color,
        action: @escaping () -> Void
    ) -> some View {

        //   Start of stack
        HStack(spacing: 10) {

            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(.black)
                .frame(width: 25)

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer(minLength: 5)

            Button(action: action) {

                Text("Enter")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 75, height: 28)
                    .background(AppColors.darkRed)
                    .clipShape(Capsule())
            }
        }
        //   End of stack

        .padding(.horizontal, 12)
        .frame(height: 52)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }


    // Opens the quiz requests page
    private func openQuizRequests() {
        showQuizRequests = true
    }


    // Opens the categories page
    private func openCategories() {
        showCategoriesPage = true
    }


    // Opens the quizzes page
    private func openQuizzes() {
        showQuizzes = true
    }


    // Opens the reports and feedback page
    private func openReports() {
        showReportsPage = true
    }


    // Opens the users page
    private func openUsers() {
        showUsersPage = true
    }


    // Displays the logout confirmation popup
    private func logout() {
        showLogoutPopup = true
    }


    var body: some View {

        ScrollView(showsIndicators: false) {

            //   Start of stack
            VStack(spacing: 25) {

                // Welcome header

                //   Start of stack
                HStack {

                    Text("Welcome, Admin")
                        .font(.system(size: 35, weight: .bold))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .foregroundStyle(.black)

                    Spacer()

                    // Notification button
                    Button {

                        showNotifications = true

                    } label: {

                        Image(systemName: "bell.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(AppColors.darkRed)
                    }
                    .buttonStyle(.plain)
                }
                //   End of stack

                .padding(.top, 30)


                // Statistics section

                //   Start of stack
                VStack(spacing: 12) {

                    HStack(spacing: 12) {

                        statisticsCard(
                            title: "Users",
                            count: usersCount,
                            percentage: "Total"
                        )

                        statisticsCard(
                            title: "Quizzes hosted",
                            count: quizzesHostedCount,
                            percentage: hostedPercentage
                        )
                    }

                    HStack(spacing: 12) {

                        statisticsCard(
                            title: "Quiz requests",
                            count: quizRequestsCount,
                            percentage: requestsPercentage
                        )

                        statisticsCard(
                            title: "Quizzes played",
                            count: quizzesPlayedCount,
                            percentage: playedPercentage
                        )
                    }

                    // Displays an error if statistics could not load
                    if !statisticsError.isEmpty {

                        Text(statisticsError)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                    }
                }
                //   End of stack


                // Admin menu

                //   Start of stack
                VStack(spacing: 15) {

                    // Quiz requests
                    adminRow(
                        title: "Quiz Requests",
                        icon: "star.circle",
                        backgroundColor: AppColors.pink,
                        action: openQuizRequests
                    )

                    // Categories
                    adminRow(
                        title: "Categories",
                        icon: "star.circle",
                        backgroundColor: AppColors.pastelBlue,
                        action: openCategories
                    )

                    // Quizzes
                    adminRow(
                        title: "Quizzes",
                        icon: "star.circle",
                        backgroundColor: AppColors.pink,
                        action: openQuizzes
                    )

                    // Reports and feedback
                    adminRow(
                        title: "Reports & Feedback",
                        icon: "star.circle",
                        backgroundColor: AppColors.pastelBlue,
                        action: openReports
                    )

                    // Users
                    adminRow(
                        title: "Users",
                        icon: "person.3.fill",
                        backgroundColor: AppColors.pink,
                        action: openUsers
                    )
                }
                //   End of stack

                .padding(.top, 10)


                // Log out button
                Button(action: logout) {

                    Text("Log out")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 180, height: 50)
                        .background(AppColors.darkRed)
                        .clipShape(Capsule())
                }
                .padding(.top, 5)
                .padding(.bottom, 15)
            }
            //   End of stack

            .padding(18)
            .background(AppColors.lightBeige)
            .clipShape(RoundedRectangle(cornerRadius: 40))
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
        }

        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.lightBeige.ignoresSafeArea())
        .tint(.white)
        .disabled(showLogoutPopup)


        // Loads statistics when the admin opens the homepage
        .task(id: auth.userID) {

            await loadStatistics()
        }


        // Allows the admin to refresh by pulling the screen down
        .refreshable {

            await loadStatistics()
        }


        // Quizzes navigation
        .fullScreenCover(isPresented: $showQuizzes) {

            AdminQuizzes()
        }


        // Quiz requests navigation
        .fullScreenCover(
            isPresented: $showQuizRequests,
            onDismiss: {

                Task {
                    await loadStatistics()
                }
            }
        ) {

            AdminQuizRequests()
        }


        // Reports and feedback navigation
        .fullScreenCover(isPresented: $showReportsPage) {

            AdminReports()
        }


        // Categories navigation
        .navigationDestination(isPresented: $showCategoriesPage) {

            AdminCategory()
        }


        // Users navigation
        .navigationDestination(isPresented: $showUsersPage) {

            AdminUsers()
        }


        // Notifications navigation
        .navigationDestination(isPresented: $showNotifications) {

            NotificationsView(
                notificationViewModel: notificationViewModel,
                selectedNotification: $selectedAdminNotification
            )
        }

        .onChange(
            of: notificationViewModel.selectedNotification?.id,
            initial: true
        ) { _, _ in

            guard let banner = notificationViewModel.selectedNotification,
                  case .notification(let notification) = banner,
                  notification.recipientID == auth.userID else {
                return
            }

            selectedAdminNotification = notification

            showNotifications = true

            notificationViewModel.selectedNotification = nil
        }


        // Logout confirmation popup
        .overlay {

            if showLogoutPopup {

                CustomPopup(
                    title: "Log Out?",
                    message: "Are you sure you want to log out?",
                    icon: "rectangle.portrait.and.arrow.right",
                    primaryButtonText: "Log Out",
                    secondaryButtonText: "Cancel",
                    primaryAction: {

                        showLogoutPopup = false
                        auth.signOut()
                    },
                    secondaryAction: {

                        showLogoutPopup = false
                    }
                )
            }
        }
    }
}


#Preview {

    if FirebaseApp.app() == nil {

        FirebaseApp.configure()
    }

    return NavigationStack {

        AdminHome()
    }

    .environment(AuthViewModel())
    .environment(NotificationViewModel())
    .environment(ThemeViewModel())
}
