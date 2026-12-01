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
        
        HStack{
            VStack{
                //PLAY NOW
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
                .buttonStyle(PlayButtonStyle())
                
                // PLAY A PRIVATE GAME
                Button(){
                    //Take to the page that the play now button should take to
                } label: {
                    VStack{
                        Text("👥")
                            .font(.title)
                        Text("Private Game")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle())
                
                //TOURNAMENTS
                Button(){
                    //Take to the page that the play now button should take to
                } label: {
                    VStack{
                        Text("🏅")
                            .font(.title)
                        Text("Tournaments")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle())
                
            }//End of Vstack for the first column of buttons
            
            VStack{
                // PLAY SOLO
                Button(){
                    //Take to the page that the play solo button should take to
                } label: {
                    VStack{
                        Text("🎮")
                            .font(.title)
                        Text("Play Solo")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle(backgroundColor: .purple))
                
                // PLAY A RANDOM GAME
                Button(){
                    //Take to the page that the play now button should take to
                } label: {
                    VStack{
                        Text("🎲")
                            .font(.title)
                        Text("Join a random Game")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle())
                
                // CREATE A QUIZ
                Button(){
                    //Take to the page that the play now button should take to
                } label: {
                    VStack{
                        Text("📚")
                            .font(.title)
                        Text("Create a Quiz")
                            .font(.headline)
                    }
                }
                .buttonStyle(PlayButtonStyle())
            }
            }//End of Vstack for the 2nd column of buttons
        }// H stack for the buttons
        
        
        
        
    
}

struct PlayButtonStyle: ButtonStyle {
    var backgroundColor: Color = .blue
    var borderColor: Color = .white
    var textSize = 30
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: CGFloat(textSize)))
            .foregroundStyle(.white)
            .padding(.vertical, 16)
            .padding(.horizontal, 24)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: 2)
            )//Animation
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}



#Preview {
    HomePage()
}
