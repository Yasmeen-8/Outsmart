//
//  CustomToast.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct CustomToast: View {

    let message: String
    var icon: String = "checkmark.circle.fill"
    var textColor: Color = .white
    var backgroundColor: Color = AppColors.lightBlue

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)

            Text(message)
                .font(.system(size: 15))
                .fontWeight(.medium)
        }
        .foregroundStyle(textColor)
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(backgroundColor)
        .cornerRadius(10)
        .padding(.horizontal, 20)
    }
}

#Preview {
    CustomToast(message: "Profile updated successfully!")
}
