import SwiftUI
import FirebaseCore

struct HomeScreenView: View {
    @Environment(NotificationViewModel.self) private var notificationViewModel
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var tabBarViewModel = TabBarViewModel()
    @State private var selectedTab: HomeTab = .home
    @State private var socialNotification: InAppNotification? = nil
    @State private var pageNotification: Notification? = nil

    let username: String

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomePage(UserName: username)
                .toolbar(.hidden, for: .tabBar)
                .tag(HomeTab.home)

            AchievementsView()
                .toolbar(.hidden, for: .tabBar)
                .tag(HomeTab.achievements)

            SocialView(selectedNotification: $socialNotification)
                .toolbar(.hidden, for: .tabBar)
                .tag(HomeTab.friends)

            NotificationsView(notificationViewModel: notificationViewModel, selectedNotification: $pageNotification)
                .toolbar(.hidden, for: .tabBar)
                .tag(HomeTab.notifications)

            ProfileView()
                .toolbar(.hidden, for: .tabBar)
                .tag(HomeTab.profile)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !tabBarViewModel.isHidden {
                CustomTabBar(selectedTab: $selectedTab, unreadCount: notificationViewModel.unreadCount)
            }
        }
        .background(theme.background.ignoresSafeArea())
        .environment(tabBarViewModel)
        .onChange(of: notificationViewModel.selectedNotification?.id, initial: true) { _, _ in
            guard let banner = notificationViewModel.selectedNotification else { return }
            switch banner {
            case .chat:
                selectedTab = .friends
                socialNotification = banner
            case .notification(let notification):
                selectedTab = .notifications
                pageNotification = notification
            }
            notificationViewModel.selectedNotification = nil
        }
    }
}//End of the Home screen View

struct OnBoardingView: View{
    @State private var currentStep = 0
    var body: some View{
        TabView(selection: $currentStep){
            WelcomeView(currentStep: $currentStep)
                .tag(0)
            PlayYourWayView(currentStep: $currentStep)
                .tag(1)
            PlayAndLearnView(currentStep: $currentStep)
                .tag(2)
            AchieveView(currentStep: $currentStep)
                .tag(3)
            GetStartedView(currentStep: $currentStep)
                .tag(4)
        }//END of tab view for the on boarding view
    }
}//End of the onboarding view

struct WelcomeView: View{
    @Binding var currentStep: Int
    var body: some View{
        VStack{
            Text("Welcome!")
                .font(.largeTitle)
            Button("Next"){
                currentStep = 1
            }
        }
    }
}// END OF WELCOME VIEW

struct PlayYourWayView: View{
    @Binding var currentStep: Int
    var body: some View{
        VStack{
            Text("Welcome!")
                .font(.largeTitle)
            Button("Next"){
                currentStep = 1
            }
        }
    }
}//END OF PLAY YOUR WAY VIEW

struct PlayAndLearnView: View{
    @Binding var currentStep: Int
    var body: some View{
        VStack{
            Text("Welcome!")
                .font(.largeTitle)
            Button("Next"){
                currentStep = 1
            }
        }
    }
}//END OF PLAY AND LEARN VIEW

struct AchieveView: View{
    @Binding var currentStep: Int
    var body: some View{
        VStack{
            Text("Welcome!")
                .font(.largeTitle)
            Button("Next"){
                currentStep = 1
            }
        }
    }
}//END OF ACHIEVE

struct GetStartedView: View{
    @Binding var currentStep: Int
    var body: some View{
        VStack{
            Text("Welcome!")
                .font(.largeTitle)
            Button("Next"){
                currentStep = 1
            }
        }
    }
}//END OF GET STARTED



#Preview {
    if FirebaseApp.app() == nil {
        FirebaseApp.configure()
    }

    return HomeScreenView(username: "Test Player")
        .environment(AuthViewModel())
        .environment(NotificationViewModel())
        .environment(ThemeViewModel())
        .environment(ConversationsViewModel())
}
