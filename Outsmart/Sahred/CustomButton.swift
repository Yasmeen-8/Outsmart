//
//  PrimaryButton.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct CustomButton: View { 

    let title: String
    var color: Color = AppColors.darkRed
    var textColor: Color = AppColors.lightBeige
    let action: () -> Void
    var width: CGFloat?

    var body: some View {

        Button(action: action) {
            Text(title)
                .foregroundStyle(textColor)
                .padding(.horizontal, width == nil ? 30 : 10)
                .padding(.vertical, 12)
                .frame(width: width)
                .background(color)
                .clipShape(Capsule())
        }
    }
}

#Preview {
    CustomButton(title: "LOG IN") {
        print("clicked")
    }
}
