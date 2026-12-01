import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView{
            HomePage()
                .tabItem(){
                    Label("Home",
                systemImage:"house")
                }
            achivements()
                .tabItem(){Label("Achivements", systemImage: "trophy")}
            Friends()
                .tabItem(){
                    Label("Friends", systemImage: "person.3.fill")
                }
            Notifications()
                .tabItem(){
                    Label("Notifications",
                    systemImage: "bell.fill")
                }
            Profile()
                .tabItem(){
                    Label("Profile", systemImage: "person.crop.circle.fill")
                }
        }
        
        .padding()
    }
}

#Preview {
    ContentView()
}
