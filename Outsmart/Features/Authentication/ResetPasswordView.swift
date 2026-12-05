import SwiftUI

struct ResetPasswordView: View {
    @State private var newPassword: String = ""
    @State private var confirmPassword: String = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        ZStack {
            AppColors.lightBeige.ignoresSafeArea()
            VStack(spacing: 36) {
                // Title
                VStack(alignment: .leading, spacing: 12) {
                    Text("Reset Password")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppColors.darkRed)
                    Text("Enter your new password. Please enter your new credentials.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // New Password Field
                SecureField("New Password", text: $newPassword)
                    .padding(18)
                    .background(.white)
                    .cornerRadius(12)
                    .padding(.horizontal, 8)
                // Confirm Password Field
                SecureField("Confirm New Password", text: $confirmPassword)
                    .padding(15)
                    .background(.white)
                    .cornerRadius(12)
                    .padding(.horizontal, 8)
                
                // Reset password button
                Button(action: {
                    // Validate inputs
                    if newPassword.isEmpty || confirmPassword.isEmpty {
                        alertMessage = "Please fill out both fields."
                        showingAlert = true
                    } else if newPassword != confirmPassword {
                        alertMessage = "Passwords do not match."
                        showingAlert = true
                    } else {
                        // Your reset password logic here
                        alertMessage = "Your password has been reset."
                        showingAlert = true
                    }
                }) {
                    Text("Reset Password")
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
    ResetPasswordView()
}
