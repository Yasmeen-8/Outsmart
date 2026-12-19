//
//  TextField.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct CustomTextField: View {

    @Environment(\.horizontalSizeClass) private var sizeClass
    
    let title: String
    var placeholder: String = "Enter input here"
    @Binding var text: String
    var isSecure: Bool = false
    var isRequired: Bool = true
    var showValidation: Bool = false

    var borderColor: Color = AppColors.pink
    var textColor: Color = AppColors.darkRed
    var backgroundColor: Color = .white
    var errorMessage: String = ""
    
    private var displayedError: String {
        if showValidation && isRequired && text.isEmpty {
            return "This field is required."
        }

        return errorMessage
    }

    var body: some View {

        VStack(alignment: .leading, spacing: 6) {

            // Field title
            Text(title)
                .font(.system(size: sizeClass == .regular ? 25 : 18))
                .fontWeight(.medium)
                .foregroundStyle(textColor)

            // Input field
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .font(.system(size: sizeClass == .regular ? 25 : 18))
            .foregroundStyle(.black)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        displayedError.isEmpty ? borderColor : .red,
                        lineWidth: 1
                    )
            }
            
            // Display the error message if there is an error
            if !displayedError.isEmpty {
                Text(displayedError)
                    .font(.system(size: 15))
                    .foregroundStyle(.red)
            }
        }
    }
}

#Preview {

    @Previewable @State var username = ""
    @Previewable @State var password = ""

    VStack(spacing: 20) {

        CustomTextField(
            title: "Username",
            placeholder: "Enter your username",
            text: $username,
            errorMessage: "Please enter your username."
        )

        CustomTextField(
            title: "Password",
            placeholder: "Enter your password",
            text: $password,
            isSecure: true
        )
    }
    .padding(30)
    .background(AppColors.lightBeige)
}
