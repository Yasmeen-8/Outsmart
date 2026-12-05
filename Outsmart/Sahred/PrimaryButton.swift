//
//  PrimaryButton.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct PrimaryButton: View {

    let title: String
    var color: Color = AppColors.darkRed
    var textColor: Color = AppColors.lightBeige
    let action: () -> Void

    var body: some View {

        Button(action: action) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(textColor)
                .padding(.horizontal, 30)
                .padding(.vertical, 14)
                .background(color)
                .clipShape(Capsule())
        }
    }
}

#Preview {
    PrimaryButton(title: "LOG IN") {
        print("clicked")
    }
}
