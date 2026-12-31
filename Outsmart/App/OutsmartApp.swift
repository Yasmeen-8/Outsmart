import SwiftUI
import UIKit
import FirebaseCore
import FirebaseAppCheck
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {

        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {

        return [.banner, .sound]
    }
}


@main
struct OutsmartApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    @AppStorage("showLoginAtLaunch") private var showLoginAtLaunch = true

    @Environment(\.scenePhase) private var scenePhase

    @State private var auth = AuthViewModel()

    @State private var themeViewModel = ThemeViewModel()

    @State private var notificationViewModel: NotificationViewModel

    @State private var conversationsViewModel: ConversationsViewModel

    @State private var hasCheckedSession = false

    // Monitors the player's ban status
    @State private var playerBanMonitor = PlayerBanMonitor()


    // Returns the ID of the currently logged-in player
    private var currentPlayerID: String? {

        guard let userID = auth.userID,
              auth.player?.id == userID,
              auth.admin == nil else {

            return nil
        }

        return userID
    }


    // Checks whether a player should be prevented from using the app
    private var isPlayerAccessBlocked: Bool {

        guard let userID = currentPlayerID else {

            return false
        }

        return playerBanMonitor.checkedUserID != userID
            || playerBanMonitor.isBanActive
            || !playerBanMonitor.errorMessage.isEmpty
    }


    // Returns the authenticated user's ID when app access is allowed
    private var listenerUserID: String? {

        guard !isPlayerAccessBlocked,
              let userID = auth.userID,
              auth.player?.id == userID
                || auth.admin?.id == userID else {

            return nil
        }

        return userID
    }


    // Configures Firebase and App Check for the AI
    init() {

        #if DEBUG

        AppCheck.setAppCheckProviderFactory(
            AppCheckDebugProviderFactory()
        )

        #endif

        FirebaseApp.configure()

        let notifications = NotificationViewModel()

        _notificationViewModel = State(
            initialValue: notifications
        )

        _conversationsViewModel = State(
            initialValue: ConversationsViewModel(
                notificationViewModel: notifications
            )
        )
    }


    var body: some Scene {

        WindowGroup {

            //   Start of stack
            ZStack {

                // Displays the loading screen while restoring the session
                if auth.isCheckingSession {

                    FactLoadingView()

                }

                // Displays an error if the session could not be restored
                else if auth.hasSessionRestoreFailed {

                    //   Start of stack
                    ZStack {

                        AppColors.lightBeige
                            .ignoresSafeArea()

                        CustomPopup(
                            title: "Unable to Restore Session",
                            message: auth.errorMessage,
                            icon: "exclamationmark.triangle.fill",
                            primaryButtonText: "Retry",
                            primaryAction: {

                                Task {

                                    await auth.restoreSession()
                                }
                            }
                        )
                    }
                    //   End of stack
                }

                // Prevents banned players from accessing the application
                else if isPlayerAccessBlocked,
                        let userID = currentPlayerID {

                    // Displays the ban popup if the player is banned
                    if playerBanMonitor.checkedUserID == userID,
                       playerBanMonitor.isBanActive {

                        PlayerBanPopup(
                            remainingSeconds:
                                playerBanMonitor.remainingSeconds
                        )
                    }

                    // Displays an error if Firebase cannot verify the ban status
                    else if !playerBanMonitor.errorMessage.isEmpty {

                        //   Start of stack
                        ZStack {

                            themeViewModel.selectedTheme.background
                                .ignoresSafeArea()

                            CustomPopup(
                                title: "Unable to verify account status",
                                message: playerBanMonitor.errorMessage,
                                primaryButtonText: "Retry",
                                primaryAction: {

                                    playerBanMonitor.startListening(
                                        userID: userID
                                    )
                                }
                            )
                        }
                        //   End of stack
                    }

                    // Waits for Firebase to verify the player's account
                    else {

                        FactLoadingView()
                    }
                }

                // Displays the welcome page
                else if !hasSeenWelcome {

                    AppLaunchView()
                }

                // Opens the admin home page
                else if auth.userID != nil,
                        auth.admin != nil {

                    //   Start of stack
                    NavigationStack {

                        AdminHome()
                    }
                    //   End of stack
                }

                // Opens the player home page
                else if auth.userID != nil,
                        let player = auth.player {

                    // Restore when onboarding is completed

                    // if hasSeenOnboarding {

                    HomeScreenView(
                        username: player.username
                    )

                    // } else {
                    //     OnBoardingView()
                    // }
                }

                // Opens the login page if no user is logged in
                else {

                    LoginView()
                }
            }
            //   End of stack


            // Displays notification banners when app access is allowed
            .overlay(alignment: .top) {

                if let banner = notificationViewModel.activeBanner,
                   auth.userID != nil,
                   !isPlayerAccessBlocked {

                    NotificationBanner(
                        banner: banner,
                        onDismiss: {

                            notificationViewModel.dismissBanner()
                        },
                        onTap: {

                            notificationViewModel.openBanner(banner)
                        }
                    )
                    .id(banner.id)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(
                        .move(edge: .top)
                        .combined(with: .opacity)
                    )
                }
            }

            .animation(
                .easeInOut(duration: 0.25),
                value: notificationViewModel.activeBanner?.id
            )

            .modifier(
                SystemAppearanceModifier(
                    themeViewModel: themeViewModel
                )
            )

            .preferredColorScheme(
                themeViewModel.appearancePreference.colorScheme
            )


            // Restores the previous login session
            .task {

                if !hasCheckedSession {

                    hasCheckedSession = true

                    await auth.restoreSession()
                }
            }


            // Starts monitoring the player's ban status
            .task(id: currentPlayerID) {

                if let userID = currentPlayerID {

                    playerBanMonitor.startListening(
                        userID: userID
                    )

                } else {

                    playerBanMonitor.stopListening()
                }
            }


            // Manages notification and conversation listeners
            .task(id: listenerUserID) {

                // Stops listeners when the player is banned or logged out
                guard let userID = listenerUserID else {

                    notificationViewModel.stopListening()

                    conversationsViewModel.stopListening()

                    return
                }

                // Starts the notification listener
                notificationViewModel.startListening(
                    userID: userID,
                    usesPlayerPreferences: auth.admin == nil
                )

                // Starts the conversation listener for players
                if auth.player?.id == userID {

                    conversationsViewModel.startListening(
                        userID: userID
                    )

                } else {

                    conversationsViewModel.stopListening()
                }

                await notificationViewModel
                    .requestNotificationPermission()
            }
        }

        // Provides the shared view models to the application
        .environment(auth)
        .environment(notificationViewModel)
        .environment(themeViewModel)
        .environment(conversationsViewModel)


        // Detects changes in the application's activity
        .onChange(of: scenePhase, initial: true) { _, newPhase in

            // Updates the ban countdown when the app becomes active
            if newPhase == .active {

                playerBanMonitor.refreshTime()
            }

            // Updates the notification activity status
            notificationViewModel.updateAppActivity(
                isInBackground: newPhase == .background
            )

            // Synchronizes the player's email when the app becomes active
            if newPhase == .active,
               auth.player != nil,
               !auth.isCheckingSession,
               !isPlayerAccessBlocked {

                Task {

                    await auth.syncEmail()
                }
            }
        }
    }
}


// Observes appearance changes inside the window
struct SystemAppearanceModifier: ViewModifier {

    @Environment(\.colorScheme) private var colorScheme

    let themeViewModel: ThemeViewModel

    func body(content: Content) -> some View {

        content

            .onChange(
                of: colorScheme,
                initial: true
            ) { _, newValue in

                themeViewModel.updateSystemColorScheme(
                    newValue
                )
            }
    }
}
