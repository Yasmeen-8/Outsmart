import SwiftUI

struct ForgotPasswordView: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(AuthViewModel.self) private var auth
    
    @State private var email: String = ""
    @State private var showValidation = false
    @State private var showCheckInbox = false
    
    var body: some View {
        ZStack(alignment: .top) {
            AppColors.lightBeige
                .ignoresSafeArea()
            
            VStack(spacing: 20){
                
                Text("Find your account")
                    .font(.system(size:30))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical,20)

                CustomTextField(title: "Enter Your Email", placeholder: "Enter your email", text: $email, showValidation: showValidation,
                                errorMessage: showValidation && !isValidEmail() ? "Please enter a valid email address." : "")
                
                if !auth.errorMessage.isEmpty {
                    Text(auth.errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                
                CustomButton(title: "Send Reset Link") {
                    auth.errorMessage = ""
                    showValidation = true

                    if !email.isEmpty && isValidEmail() {
                        Task {
                            await auth.resetPassword(email: email.lowercased())

                            if auth.errorMessage.isEmpty {
                                showCheckInbox = true
                            }
                        }
                    }
                }
                .padding(.top, 10)
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .disabled(auth.isLoading)
            
            //LOADING
            if auth.isLoading {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            auth.errorMessage = ""
        }
        .navigationDestination(isPresented: $showCheckInbox) {
            CheckInboxView(email: email.lowercased(), onBackToLogin: {
                dismiss()
            })
        }
    }
    private func isValidEmail() -> Bool {

        let emailPattern = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"

        return email.range(
            of: emailPattern,
            options: .regularExpression
        ) != nil
    }
}

#Preview {
    NavigationStack {
        ForgotPasswordView()
    }
    .environment(AuthViewModel())
}
