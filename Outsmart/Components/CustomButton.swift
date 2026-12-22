//
//  CustomButton.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct CustomButton: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    var color: Color? = nil
    var textColor: Color? = nil
    let action: () -> Void
    var width: CGFloat?

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .foregroundStyle(textColor ?? theme.buttonText)
                .padding(.horizontal, width == nil ? 30 : 10)
                .padding(.vertical, 12)
                .frame(width: width)
                .background(color ?? theme.primary)
                .clipShape(Capsule())
        }
    }
}

#Preview {
    CustomButton(title: "LOG IN") {
        print("clicked")
    }
    .environment(ThemeViewModel())
}
