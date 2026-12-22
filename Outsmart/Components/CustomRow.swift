import SwiftUI

struct CustomRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    var icon: String? = nil

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        HStack(spacing: 15) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .frame(width: 30)
                    .foregroundStyle(theme.text)
            }

            Text(title)
                .font(.system(size: 21))
                .fontWeight(.medium)
                .foregroundStyle(theme.bodyText)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 19))
                .foregroundStyle(theme.text)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

#Preview {
    CustomRow(title: "Change Password", icon: "lock")
        .environment(ThemeViewModel())
}
