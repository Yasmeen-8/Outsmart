//
//  AdminHome.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//
//

import SwiftUI
import FirebaseCore

struct AdminHome: View {

    @Environment(AuthViewModel.self) private var auth
    @Environment(NotificationViewModel.self) private var notificationViewModel
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var showQuizzes = false
    @State private var showQuizRequests = false
    @State private var showCategoriesPage = false
    @State private var showUsersPage = false
    @State private var showLogoutPopup = false
    
    @State private var showReportsPage = false
    
    //notifications
    @State private var showNotifications = false
    @State private var selectedAdminNotification: Notification?


    // Creates a statistics card with temporary values

    private func statisticsCard(title: String) -> some View {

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

                Text("7,932")
                    .font(.system(size: 14, weight: .semibold))

                Spacer()

                Text("+15.0%")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(.white)
        }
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
        .padding(.horizontal, 12)
        .frame(height: 52)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // Button functions

    private func openQuizRequests() {
        showQuizRequests = true
    }

    private func openCategories() {
        showCategoriesPage = true
    }

    private func openQuizzes() {
        showQuizzes = true
    }

    private func openReports() {
        showReportsPage = true    }

    private func openUsers() {
        showUsersPage = true
    }

    private func logout() {
        showLogoutPopup = true
    }

    var body: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 25) {

                // Welcome header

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
                .padding(.top, 30)

                // Statistics

                VStack(spacing: 12) {

                    HStack(spacing: 12) {
                        statisticsCard(title: "Users")
                        statisticsCard(title: "Quizzes hosted")
                    }

                    HStack(spacing: 12) {
                        statisticsCard(title: "Quiz requests")
                        statisticsCard(title: "Quizzes played")
                    }
                }

                // Admin menu

                VStack(spacing: 15) {

                    adminRow(
                        title: "Quiz Requests",
                        icon: "star.circle",
                        backgroundColor: AppColors.pink,
                        action: openQuizRequests
                    )

                    adminRow(
                        title: "Categories",
                        icon: "star.circle",
                        backgroundColor: AppColors.pastelBlue,
                        action: openCategories
                    )

                    adminRow(
                        title: "quizzes",
                        icon: "star.circle",
                        backgroundColor: AppColors.pink,
                        action: openQuizzes
                    )

                    adminRow(
                        title: "Reports & Feedback",
                        icon: "star.circle",
                        backgroundColor: AppColors.pastelBlue,
                        action: openReports
                    )

                    adminRow(
                        title: "Users",
                        icon: "person.3.fill",
                        backgroundColor: AppColors.pink,
                        action: openUsers
                    )
                }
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

        .fullScreenCover(isPresented: $showQuizzes) {
            AdminQuizzes()
        }

        .fullScreenCover(isPresented: $showQuizRequests) {
            AdminQuizRequests()
        }
        
        .fullScreenCover(isPresented: $showReportsPage) {

            AdminReports()
        }

        // Categories and users navigation

        .navigationDestination(isPresented: $showCategoriesPage) {
            AdminCategory()
        }

        .navigationDestination(isPresented: $showUsersPage) {
            AdminUsers()
        }
        
        .navigationDestination(isPresented: $showNotifications) {
            NotificationsView(notificationViewModel: notificationViewModel, selectedNotification: $selectedAdminNotification)
        }
        .onChange(of: notificationViewModel.selectedNotification?.id, initial: true) { _, _ in
            guard let banner = notificationViewModel.selectedNotification,
                  case .notification(let notification) = banner,
                  notification.recipientID == auth.userID else { return }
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
