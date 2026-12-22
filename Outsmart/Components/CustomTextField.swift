//
//  TextField.swift
//  Outsmart
//
//  Created by Zahraa on 04/12/2026.
//

import SwiftUI

struct CustomTextField: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var isPasswordVisible = false

    let title: String
    var placeholder: String = "Enter input here"
    @Binding var text: String
    var isSecure: Bool = false
    var isRequired: Bool = true
    var showValidation: Bool = false
    var borderColor: Color? = nil
    var textColor: Color? = nil
    var backgroundColor: Color? = nil
    var errorMessage: String = ""
    var inputTextColor: Color? = nil

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var displayedError: String {
        if showValidation && isRequired && text.isEmpty {
            return "This field is required."
        }
        return errorMessage
    }

    private var fieldBackground: Color {
        return backgroundColor ?? (theme == .light ? .white : theme.surface)
    }

    private var fieldBorder: Color {
        return borderColor ?? theme.textFieldBorder
    }

    private var fieldText: Color {
        return inputTextColor ?? theme.bodyText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Field title
            Text(title)
                .font(.system(size: sizeClass == .regular ? 25 : 18))
                .fontWeight(.medium)
                .foregroundStyle(textColor ?? theme.text)

            // Input field
            HStack(spacing: 10) {
                Group {
                    if isSecure && !isPasswordVisible {
                        SecureField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(theme.secondaryText))
                    } else {
                        TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(theme.secondaryText))
                    }
                }
                .font(.system(size: sizeClass == .regular ? 25 : 18))
                .foregroundStyle(fieldText)
                .tint(theme.text)
                .textInputAutocapitalization(isSecure ? .never : nil)
                .autocorrectionDisabled(isSecure)
                
                // Password visibility toggle
                if isSecure {
                    Button {
                        isPasswordVisible.toggle()
                    } label: {
                        Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                            .font(.system(size: sizeClass == .regular ? 22 : 18))
                            .foregroundStyle(textColor ?? theme.text)
                            .frame(width: 30)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPasswordVisible ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(fieldBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(displayedError.isEmpty ? fieldBorder : .red, lineWidth: 1)
            }

            // Display validation error
            if !displayedError.isEmpty {
                Text(displayedError)
                    .font(.system(size: 15))
                    .foregroundStyle(.red)
            }
        }
        .onDisappear {
            isPasswordVisible = false
        }
    }
}

#Preview {
    @Previewable @State var username = ""
    @Previewable @State var password = ""
    @Previewable @State var themeViewModel = ThemeViewModel()

    VStack(spacing: 20) {
        CustomTextField(title: "Username", placeholder: "Enter your username", text: $username, errorMessage: "Please enter your username.")

        CustomTextField(title: "Password", placeholder: "Enter your password", text: $password, isSecure: true)
    }
    .padding(30)
    .background(themeViewModel.selectedTheme.background)
    .environment(themeViewModel)
    .preferredColorScheme(themeViewModel.selectedTheme.colorScheme)
}
