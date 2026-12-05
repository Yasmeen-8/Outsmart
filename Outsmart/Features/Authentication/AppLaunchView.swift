//
//  welcomeView.swift
//  Outsmart
//
//  Created by Zahraa on 05/12/2026.
//

import SwiftUI

struct AppLaunchView: View {
    
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    
    var body: some View {
        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Text("outsmart")
                    .font(.system(size: 40))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)
                
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 250, height: 250)
                    .cornerRadius(25)
                
                Text("Put your knowledge to the test, challenge yourself and compete with friends. Every question is a chance to learn something new and become a little smarter.")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.darkRed)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                
                PrimaryButton(title: "Get Started") {
                    hasSeenWelcome = true
                }
                .padding(.top, 20)
            }
        }
    }
}

#Preview {
    AppLaunchView()
}
