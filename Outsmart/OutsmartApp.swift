import SwiftUI
import UIKit
import FirebaseCore
import FirebaseAppCheck

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions:
                     [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseApp.configure()   // Connect the app to Firebase
        return true
    }
}

@main
struct OutsmartApp: App {
   @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false // saves within the app if the user have seen the on boarding process
    
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var auth = AuthViewModel()
    @State private var hasCheckedSession = false
    
    // Temporary development flag to show login screen at launch.
    // Set this to false to skip login and go directly to onboarding/home in production.
    @AppStorage("showLoginAtLaunch") private var showLoginAtLaunch: Bool = true
    
    
    //  App check for the AI
    init() {
            #if DEBUG
            AppCheck.setAppCheckProviderFactory(
                AppCheckDebugProviderFactory()
            )
            #endif

            FirebaseApp.configure()
        }
    
    
    var body: some Scene {
        WindowGroup {
            Group {
                
                CreatingAQuiz()
               if auth.isCheckingSession {
                    CustomLoadingView(isFullScreen: true)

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
                    AdminDashboardView()
                    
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
            .task {
                if !hasCheckedSession {
                    hasCheckedSession = true
                    await auth.restoreSession()
                }
            }
        }
       .environment(auth)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active && auth.player != nil && !auth.isCheckingSession {
                Task {
                    await auth.syncEmail()
                }
            }
        }
    }
}

