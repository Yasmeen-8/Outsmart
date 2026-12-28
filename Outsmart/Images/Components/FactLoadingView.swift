//
//  FactLoadingView.swift
//  Outsmart
//
//  Created by Zahraa on 25/12/2026.
//

import SwiftUI

struct FactLoadingView: View {

    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var fact = FunFacts.randomFact()

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            VStack(spacing: 30) {

                VStack(spacing: 8) {
                    Text("OUTSMART")
                        .font(.largeTitle)
                        .fontWeight(.heavy)
                        .foregroundStyle(theme.text)
                }

                VStack(spacing: 18) {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 25))

                    Text("Did you know?")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(theme.text)

                    Text(fact)
                        .font(.title3)
                        .foregroundStyle(theme.bodyText)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 15) {
                    ProgressView()
                        .tint(theme.text)
                        .scaleEffect(1.3)

                    Text("Loading...")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(30)
        }
    }
}

#Preview {
    FactLoadingView()
        .environment(ThemeViewModel())
}
