import SwiftUI

struct VerifyResetCodeView: View {
    @State private var code: String = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        ZStack {
            AppColors.lightBeige.ignoresSafeArea()
            VStack(spacing: 36) {
                // Title
                VStack(alignment: .leading, spacing: 12) {
                    Text("Verify your email")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppColors.darkRed)
                    Text("We sent a 6-digit verification code to your email. Enter it below to continue.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button(action: {
                        alertMessage = "A new reset code has been sent to your email."
                        showingAlert = true
                    }) {
                        Text("Didn't receive a code? Resend Code.")
                            .font(.caption)
                            .foregroundStyle(AppColors.darkRed)
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Code Field
                TextField("Enter code", text: $code)
                    .keyboardType(.numberPad)
                    .padding(18)
                    .background(.white)
                    .cornerRadius(12)
                    .padding(.horizontal, 8)
                    .autocapitalization(.none)
                
                // Verify code button
                Button(action: {
                    if code.isEmpty {
                        alertMessage = "Please enter the code."
                        showingAlert = true
                    } else {
                        // Your verify code logic here
                        alertMessage = "Code verified!"
                        showingAlert = true
                    }
                }) {
                    Text("Verify Code")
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
    VerifyResetCodeView()
}
