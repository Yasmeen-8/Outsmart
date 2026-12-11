//
//  ProfilePictureSelectionView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//

import SwiftUI

struct ProfilePictureSelectionView: View {
    
    @Binding var newProfilePicture: String
    @Environment(\.dismiss) private var dismiss
    
    private let profileImages = ProfilePictures.starter
    
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        ZStack {
            AppColors.lightBeige
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Select a profile picture")
                    .font(.system(size: 24))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)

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
                                        .stroke(
                                            newProfilePicture == image
                                                ? AppColors.darkRed : Color.black,
                                            lineWidth: 3
                                        )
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
    ProfilePictureSelectionView(
        newProfilePicture: .constant("avatar_01")
    )
}
