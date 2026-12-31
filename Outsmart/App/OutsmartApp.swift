import SwiftUI
import UIKit
import FirebaseCore
import FirebaseAppCheck
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        return [.banner, .sound]
    }
}

@main
struct OutsmartApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false
    @AppStorage("showLoginAtLaunch") private var showLoginAtLaunch: Bool = true

    @Environment(\.scenePhase) private var scenePhase

    @State private var auth = AuthViewModel()
    @State private var themeViewModel = ThemeViewModel()
    @State private var notificationViewModel: NotificationViewModel
    @State private var conversationsViewModel: ConversationsViewModel
    @State private var hasCheckedSession = false

    // App Check for the AI
    init() {

        #if DEBUG
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        #endif

        FirebaseApp.configure()

        let notifications = NotificationViewModel()

        _notificationViewModel = State(initialValue: notifications)
        _conversationsViewModel = State(initialValue: ConversationsViewModel(notificationViewModel: notifications))
    }

    var body: some Scene {

        WindowGroup {

            Group {

                if auth.isCheckingSession {

                    FactLoadingView()

                } else if auth.hasSessionRestoreFailed {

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

                } else if !hasSeenWelcome {

                    AppLaunchView()

                } else if auth.userID != nil, auth.admin != nil {

                    NavigationStack {
                           AdminHome()
                       }

                } else if auth.userID != nil, let player = auth.player {

                    // Restore when onboarding is completed
                    // if hasSeenOnboarding {

                    HomeScreenView(username: player.username)

                    // } else {
                    //     OnBoardingView()
                    // }

                } else {

                    LoginView()
                }
            }
            .overlay(alignment: .top) {
                if let banner = notificationViewModel.activeBanner, auth.userID != nil {
                    NotificationBanner(banner: banner, onDismiss: {
                        notificationViewModel.dismissBanner()
                    }, onTap: {
                        notificationViewModel.openBanner(banner)
                    })
                    .id(banner.id)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: notificationViewModel.activeBanner?.id)
            .modifier(SystemAppearanceModifier(themeViewModel: themeViewModel))
            .preferredColorScheme(themeViewModel.appearancePreference.colorScheme)
            .task {

                if !hasCheckedSession {
                    hasCheckedSession = true
                    await auth.restoreSession()
                }
            }
            .task(id: auth.player?.id ?? auth.admin?.id) {
                if let userID = auth.userID, auth.player != nil || auth.admin != nil {
                    notificationViewModel.startListening(userID: userID, usesPlayerPreferences: auth.admin == nil)

                    await notificationViewModel.requestNotificationPermission()
                } else {
                    notificationViewModel.stopListening()
                }
            }
            .task(id: auth.player?.id == auth.userID ? auth.userID : nil) {
                if let playerID = auth.player?.id, playerID == auth.userID {
                    conversationsViewModel.startListening(userID: playerID)
                } else {
                    conversationsViewModel.stopListening()
                }
            }
        }
        .environment(auth)
        .environment(notificationViewModel)
        .environment(themeViewModel)
        .environment(conversationsViewModel)
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            notificationViewModel.updateAppActivity(isInBackground: newPhase == .background)

            if newPhase == .active && auth.player != nil && !auth.isCheckingSession {
                Task {
                    await auth.syncEmail()
                }
            }
        }    }
}

// Observes appearance changes inside the window
struct SystemAppearanceModifier: ViewModifier {

    @Environment(\.colorScheme) private var colorScheme

    let themeViewModel: ThemeViewModel

    func body(content: Content) -> some View {

        content
            .onChange(of: colorScheme, initial: true) { _, newValue in

                themeViewModel.updateSystemColorScheme(newValue)
            }
    }
}
