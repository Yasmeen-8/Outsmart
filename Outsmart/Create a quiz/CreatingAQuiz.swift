//
//  CreatingAQuiz.swift
//  Outsmart
//
//  Created by BP-36-201-16 on 01/12/2026.
//

import SwiftUI

struct CreatingAQuiz: View {
    
    //  Variable that stores the corresponding data inputted or chosed by the user
    
    @State private var quiztitle = "";
    @State private var selectedCategory = ""
    @State private var selectedDifficulty = ""
    
    var body: some View {
        VStack{
            HStack{
                
                //  Basic formatting of the page header
                
                Image(systemName: "chevron.backward")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 180)
                    .frame(alignment: .center)
                    .padding(20)
               
                
                Text("Create a quiz")
                    .multilineTextAlignment(.center)
                    .font(.title)
                    .padding(20)
                
                Image(systemName: "brain.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 43, height: 100)
                    .padding()
            }
            
            VStack(alignment: .leading, spacing: 6){
                Text("Title")
                    .font(.headline)
                
                //  A text field for the user to input their quiz title
                TextField("Quiz title", text: $quiztitle)
                    .padding()
                    .frame(height: 55)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Color.gray, lineWidth: 1))
            
            }
            .padding(.horizontal, 25)
            .padding(.vertical, -50)
         
            
            //  This Horizontial stack is for creating the drop down menus for selecting category and difficulty
            
            HStack(alignment: .top, spacing: 29){
                
                // category drop down
                
                VStack(alignment: .leading){
                    
                    Text("Category")
                        .font(.title2)
                    
                    Menu{
                        Button("General Knowledge"){
                            selectedCategory = "General Knowledge"
                        }
                        
                        Button("Mathematics"){
                            selectedCategory = "Mathematics"
                        }
                        
                        Button("History"){
                            selectedCategory = "History"
                        }
                        
                        Button("Geography"){
                            selectedCategory = "Geography"
                        }
                        
                        Button("Science"){
                            selectedCategory = "Science"
                        }
                        
                        Button("Technology"){
                            selectedCategory = "Technology"
                        }
                    } label: {
                        HStack{
                            Image(systemName: "star.circle.fill")
                            
                            Text(selectedCategory)
                            
                            Image(systemName: "chevron.down")
                        }
                        .foregroundStyle(Color.black)
                    }
                }
                
                VStack(alignment: .leading){
                Text("Diffeculty")
                    .font(.title2)
                
                Menu{
                    Button("Easy"){
                        selectedDifficulty = "Easy"
                    }
                    
                    Button("Hard"){
                        selectedDifficulty = "hard"
                    }
                    
               
                } label: {
                    HStack{
                        Image(systemName: "star.circle.fill")
                        
                        Text(selectedDifficulty)
                        
                        Image(systemName: "chevron.down")
                    }
                    .foregroundStyle(Color.black)
                }
            }
            } .padding(65)
                
            
            
        }
        .ignoresSafeArea(edges: .top)
    }
}

#Preview {
    CreatingAQuiz()
}
