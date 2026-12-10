//
//  welcomeView.swift
//  Outsmart
//
//  Created by Zahraa on 05/12/2026.
//

import SwiftUI

struct AppLaunchView: View {
    
    
    var body: some View {
        NavigationStack {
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
                    
                    NavigationLink {
                        SignupView()
                    } label: {
                        Text("Get Started")
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 12)
                            .background(AppColors.darkRed)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 20)
                }
            }
        }
    }
}

#Preview {
    AppLaunchView()
            .environment(AuthViewModel())
}
