import SwiftUI

struct ForgotPasswordView: View {
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var email: String = ""
    @State private var showValidation = false
    
    var body: some View {
        ZStack(alignment: .top){
            AppColors.lightBeige
                .ignoresSafeArea()
            
            VStack(spacing: 20){
                
                Text("Find your account")
                    .font(.system(size:30))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)
                    .frame(maxWidth: .infinity, alignment: .leading)

                CustomTextField(
                    title: "Enter Your Email",
                    placeholder: "Enter your email",
                    text: $email,
                    showValidation: showValidation,
                    errorMessage: showValidation && !isValidEmail()
                            ? "Please enter a valid email address."
                            : ""
                )
                PrimaryButton(title: "Send Reset Code") {
                    showValidation = true
                }
                .padding(.top,10)
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 20)
            .padding(.top,20)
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
    ForgotPasswordView()
}
