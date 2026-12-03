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
    @State private var timerEnabled = true
    @State private var timerValue = 5
    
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
            .padding(.vertical, -67)
         
            
            //  This horizontal stack is for creating the drop down menus for selecting category and difficulty
            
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
            } .padding(47)
            
            /////////////////////////////////////////////////
            
            
            //  This vertical stack is for creating the timer functionality
            
            VStack(spacing: 15){
                
                // Setting timer
                HStack{
                    Text("Set Timer")
                        .font(.title3)
                    
                    Spacer()
                    
                // Number and arrow disappear when timer is disabled
                    if timerEnabled {
                        HStack(spacing: 5){
                            Text("\(timerValue) ")

                                .font(.system(size: 30))
                                .bold()
                            
                            Stepper("", value: $timerValue, in: 1...60)
                                .labelsHidden()
                                .fixedSize()
    
                        }
                    }
                    
                    // Toggle staying visible
                    Toggle("", isOn: $timerEnabled)
                        .labelsHidden()
                        .fixedSize()
                        .tint(AppColors.darkRed)
                    
                  
                }
                
                .padding(.vertical, 10)
                
                Divider()
                    .overlay(Color.black)
                
                // This horizontal stack is for creating the saving and Sending approval buttons
                
                HStack(spacing: 15){
                    Button(action: {
                        // Will add functionality later
                    }) {
                        Text("Save")
                            .font(.title3)
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(AppColors.darkRed)
                            .clipShape(Capsule())
                    }
                    
                    Button(action: {
                        //  Will add functionality later
                    }) {
                        Text("Send for Approval")
                            .font(.title3)
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(AppColors.darkRed)
                            .clipShape(Capsule())
                    }
                }
                
                Divider()
                    .overlay(Color.black)
                
            }
            
            .padding(.horizontal, 20)
            
            
            
            
            
            
            
            
            
            
            
            
            /////////////////////////////////////////////////
            
            
            //  This horizontal stack is for creating the bar which contains all actions the user can intract with to create a quiz or
            
            HStack(spacing: 15){
                
                //MCQ button
                Button(action: {
                    print("Add MCQ")
                }){
                    HStack(spacing:10){
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 24))
                        
                        Text("Add MCQ")
                            .font(.system(size: 17))
                    }
                    
                    .foregroundStyle(Color.black)
                }
                
                // Input button
                Button(action: {
                    print("Add Input")
                }) {
                    HStack(spacing: 10){
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size:24))
                        
                        Text("Add Input")
                            .font(.system(size: 17))
                    }
                    .foregroundStyle(Color.black)
                }
                
                // MAQ button
                Button(action: {
                    print("Add MAQ")
                }){
                    HStack(spacing: 10){
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 24))
                        
                        Text("Add MAQ")
                            .font(.system(size: 17))
                    }
                    .foregroundStyle(Color.black)
                }
            }
            
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .background(Color.gray.opacity(0.25))
            .clipShape(Capsule())
            
        }
        .ignoresSafeArea(edges: .top)
    }
}

#Preview {
    CreatingAQuiz()
}
