import SwiftUI
import UIKit
import FirebaseCore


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
    
    // Temporary development flag to show login screen at launch.
    // Set this to false to skip login and go directly to onboarding/home in production.
    @AppStorage("showLoginAtLaunch") private var showLoginAtLaunch: Bool = true

    var body: some Scene {
        WindowGroup {
            if !hasSeenWelcome {
                AppLaunchView()
            } else if hasSeenOnboarding {
                HomeScreenView()
            } else {
                OnBoardingView()
            }
        }
    }
}

