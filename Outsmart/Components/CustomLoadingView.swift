//
//  CustomLoadingView.swift
//  Outsmart
//
//  Created by Zahraa on 14/12/2026.
//

import SwiftUI

struct CustomLoadingView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    var isFullScreen: Bool = false

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .opacity(isFullScreen ? 1.0 : 0.85)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                ProgressView()
                    .tint(theme.text)
                    .scaleEffect(1.5)

                Text("Loading...")
                    .font(.system(size: 16))
                    .foregroundStyle(theme.text)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    CustomLoadingView(isFullScreen: true)
        .environment(ThemeViewModel())
}

#Preview {
    CustomLoadingView()
        .environment(ThemeViewModel())
}
