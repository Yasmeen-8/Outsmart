import SwiftUI

struct ForgotPasswordView: View {
    @State private var email: String = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        ZStack {
            AppColors.lightBeige.ignoresSafeArea()
            VStack(spacing: 36) {
                // Title
                VStack(alignment: .leading, spacing: 12) {
                    Text("Find your account")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppColors.darkRed)
                    Text("Enter account Mail")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Email Field
                TextField("Email", text: $email)
                    .padding(18)
                    .background(.white)
                    .cornerRadius(12)
                    .overlay(
                        HStack {
                            Spacer()
                            Image(systemName: "envelope")
                                .foregroundColor(AppColors.darkRed)
                                .padding(.trailing, 12)
                        }
                    )
                    .padding(.horizontal, 8)
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)
                
                // Send reset code button
                Button(action: {
                    // Placeholder action
                    if email.isEmpty {
                        alertMessage = "Please enter your email."
                        showingAlert = true
                    } else {
                        // Your password reset code logic here
                        alertMessage = "If the email exists, a reset code has been sent."
                        showingAlert = true
                    }
                }) {
                    Text("Send reset code")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppColors.darkRed)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                }
                .padding(.top, 8)
                
                Spacer()
            }
            .padding(.horizontal, 32)
            .padding(.top, 80)
        }
        .alert("Info", isPresented: $showingAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }
}

#Preview {
    ForgotPasswordView()
}
