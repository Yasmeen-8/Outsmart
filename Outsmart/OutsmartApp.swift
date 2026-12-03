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
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false // saves within the app if the user have seen the on boarding process

    var body: some Scene {
        WindowGroup {
            if hasSeenOnboarding{
                HomeScreenView()
            }else{
                OnBoardingView()
            }
            
        }
    }
}
