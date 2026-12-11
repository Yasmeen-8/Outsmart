//
//  CustomPopup.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct CustomPopup: View {
    
    let title: String
    let message: String
    
    var icon: String?
    var iconColor: Color = AppColors.darkRed
    
    var primaryButtonText: String
    var secondaryButtonText: String?
    
    var primaryAction: () -> Void
    var secondaryAction: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 20) {
            
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 45))
                    .foregroundStyle(iconColor)
            }
            
            Text(title)
                .font(.system(size: 22))
                .fontWeight(.bold)
                .foregroundStyle(.black)
            
            Text(message)
                .font(.system(size: 17))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
            
            //buttons
            HStack(spacing: 15) {
                if let secondaryButtonText = secondaryButtonText {
                    CustomButton(
                        title: secondaryButtonText,
                        color: AppColors.darkRed,
                        action: {
                            secondaryAction?()
                        },
                        width: 110
                    )
                }

                CustomButton(
                    title: primaryButtonText,
                    color: AppColors.lightBlue,
                    textColor: .black,
                    action: {
                        primaryAction()
                    },
                    width: 110
                )
            }
        }
        .padding(25)
        .frame(maxWidth: 320)
        .background(AppColors.lightBeige)
        .cornerRadius(20)
    }
}

#Preview {
    CustomPopup(
        title: "Save Changes?",
        message: "Are you sure you want to save your changes?",
        primaryButtonText: "Confirm",
        secondaryButtonText: "Cancel",
        primaryAction: {
            print("Confirmed")
        },
        secondaryAction: {
            print("Cancelled")
        }
    )
}
