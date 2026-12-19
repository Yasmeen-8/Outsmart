//
//  CustomLoadingView.swift
//  Outsmart
//
//  Created by Zahraa on 14/12/2026.
//

import SwiftUI

struct CustomLoadingView: View {
    var isFullScreen: Bool = false

    var body: some View {
        ZStack {
            AppColors.lightBeige
                .opacity(isFullScreen ? 1.0 : 0.85)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                ProgressView()
                    .tint(AppColors.darkRed)
                    .scaleEffect(1.5)

                Text("Loading...")
                    .font(.system(size: 16))
                    .foregroundStyle(AppColors.darkRed)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    CustomLoadingView(isFullScreen: true)
}

#Preview {
    CustomLoadingView()
}
