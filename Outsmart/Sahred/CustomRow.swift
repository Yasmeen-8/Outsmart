import SwiftUI

struct CustomRow: View {

    let title: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 15) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .frame(width: 30)
            }

            Text(title)
                .font(.system(size: 21))
                .fontWeight(.medium)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 19))
        }
        .foregroundStyle(.black)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

#Preview {
    CustomRow(title: "Change Password", icon: "lock")
}
