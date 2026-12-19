import SwiftUI

struct HomeScreenView: View {
    
    let username: String
    
    var body: some View {
        TabView{
            HomePage(UserName: username)
                .tabItem(){
                    Label("Home",
                systemImage:"house")
                }
            achivements()
                .tabItem(){
                    Label("Achivements", systemImage: "trophy")
                }
            FriendsView()
                .tabItem(){
                    Label("Friends", systemImage: "person.3.fill")
                }
            Notifications()
                .tabItem(){
                    Label("Notifications",
                    systemImage: "bell.fill")
                }
            ProfileView()
                .tabItem(){
                    Label("Profile", systemImage: "person.crop.circle.fill")
                }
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
    HomeScreenView(username: "Test Player")
}
