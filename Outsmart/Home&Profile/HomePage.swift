//
//  HomePage.swift
//  Outsmart
//
//  Created by Guest User on 01/12/2026.
//

import SwiftUI

struct HomePage: View {
    var body: some View {
        var UserName = "name"
        
        
        Image(systemName: "questionmark.circle")
        Text("Welcome, " + UserName)
        
        Button(){
            //Take to the page that the play now button should take to
        } label: {
            VStack{
                Text("⚡")
                    .font(.title)
                Text("Play Now")
                    .font(.headline)
            }
        }
    }
}

#Preview {
    HomePage()
}
