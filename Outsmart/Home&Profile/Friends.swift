import SwiftUI

enum FriendsTab: String, CaseIterable {
    case myFriends = "My Friends"
    case requests = "Requests"
}

private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

struct Friends: View {
    @State private var selectedTab: FriendsTab = .myFriends

    var body: some View {
        
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Friends View", selection: $selectedTab) {
                    ForEach(FriendsTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                switch selectedTab {
                case .myFriends:
                    MyFriendsSubView()
                case .requests:
                    FriendRequestsSubView()
                }

                Spacer()
            }// End of Vstack
            .navigationTitle("Friends")
        }//END OF NAVIGATION STACK
    }
}//End of the Friend Struct

private struct MyFriendsSubView: View {
    var body: some View {
        Text("Friends List")
        LazyVGrid(columns: columns, spacing: 16){
            /*
            ForEach(names, id: \.self) { name in
                                friendCardButton(imageName: "person.crop.circle", title: name) {
                                    print("Tapped \(name)")
                                } //For each loop end for the Friend list
             */
            
            // we need to connect the firebase to this add the friends as a list
        }
        
        
    }
}

private struct FriendRequestsSubView: View {
    var body: some View {
        Text("Pending Requests")
    }
}


struct FriendCardButton: View {
    let imageName: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(Circle())

                Text(title)
                    .font(.subheadline)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}// End of the Friend Card button view Struct


#Preview {
    Friends()
}
