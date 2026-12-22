//
//  ProfilePictureSelectionView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct ProfilePictureSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ThemeViewModel.self) private var themeViewModel

    @Binding var newProfilePicture: String

    private let profileImages = ProfilePictures.starter

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Select a profile picture")
                    .font(.system(size: 24))
                    .fontWeight(.bold)
                    .foregroundStyle(theme.bodyText)

                // Profile pictures
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(profileImages, id: \.self) { image in
                        Button {
                            newProfilePicture = image
                            dismiss()
                        } label: {
                            Image(image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(newProfilePicture == image ? theme.border : theme.bodyText, lineWidth: 3)
                                )
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 50)
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }
}

#Preview {
    ProfilePictureSelectionView(newProfilePicture: .constant("avatar_01"))
        .environment(ThemeViewModel())
}
