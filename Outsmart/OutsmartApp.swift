import SwiftUI
import UIKit
import FirebaseCore
import FirebaseAppCheck

class AppDelegate: NSObject, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {

        return true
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

        _notificationViewModel = State(initialValue: NotificationViewModel())
        _conversationsViewModel = State(initialValue: ConversationsViewModel())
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
            .modifier(SystemAppearanceModifier(themeViewModel: themeViewModel))
            .preferredColorScheme(themeViewModel.appearancePreference.colorScheme)
            .task {

                if !hasCheckedSession {
                    hasCheckedSession = true
                    await auth.restoreSession()
                }
            }
            .task(id: auth.userID) {

                if let userID = auth.userID {
                    notificationViewModel.startListening(userID: userID)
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
        .onChange(of: scenePhase) { _, newPhase in

            if newPhase == .active && auth.player != nil && !auth.isCheckingSession {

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
            .onChange(of: colorScheme, initial: true) { _, newValue in

                themeViewModel.updateSystemColorScheme(newValue)
            }
    }
}
