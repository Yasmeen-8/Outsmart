//
//  Profile.swift
//  Outsmart
//
//  Created by Guest User on 01/12/2026.
//

import SwiftUI

struct Profile: View {
    
    var UserName = "name"
    @State private var currentStep = 0
    
    var body: some View {
        ZStack{
            
            AppColors.lightBeige
                .ignoresSafeArea()
            
               
               
        }//END OF THE Z STACK
    }// END OF THE BODY VIEW
}// END OF THE PROFILE VIEW 

struct EditProfile: View{ //STEP TAGGED WITH 1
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
}//END OF EDIT PROFILE VIEW

struct AboutApp: View{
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
}//END OF ABOUTAPP VIEW


struct ProfilePage: View{ //STEP TAGGED WITH 0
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
}//END OF PROFILEPAGE VIEW



/*
 VStack{
     Image(systemName: "gearshape")
         .resizable()
         .scaledToFit()
         .frame(width: 40, height: 40)
         .frame(maxWidth: .infinity,alignment: .trailing)
         .padding(.trailing, 30)
         .padding(.bottom, -20)
     
     Text(UserName)
         .font(.title)
         .fontWeight(.bold)
 }.padding(.top, 20)
     .frame(maxHeight: .infinity, alignment: .top)*/



#Preview {
    Profile()
}
