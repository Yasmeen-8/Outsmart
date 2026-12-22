//
//  AboutView.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import SwiftUI

struct AboutView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 25) {
                    Text("About OUTSMART")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.text)

                    aboutSection(
                        title: "Our Purpose",
                        content: "OUTSMART is a multiplayer knowledge and challenge platform designed to make learning interactive, enjoyable and competitive."
                    )

                    aboutSection(
                        title: "Our Mission",
                        content: "We aim to encourage independent thinking, improve memory and concentration, and promote meaningful social interaction through knowledge-based challenges."
                    )

                    aboutSection(
                        title: "What You Can Do",
                        content: "Challenge your friends, participate in quizzes and tournaments, create quizzes, earn achievements and track your progress."
                    )

                    aboutSection(
                        title: "Development",
                        content: "OUTSMART was developed as a university mobile programming project by a team of students passionate about technology, education and interactive learning."
                    )
                }
                .padding(25)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
        }
        .tint(theme.text)
        .navigationBarTitleDisplayMode(.inline)
        .hideCustomTabBar()
    }

    private func aboutSection(title: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.text)

            Text(content)
                .font(.system(size: 16))
                .foregroundStyle(theme.bodyText)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
    .environment(ThemeViewModel())
    .environment(TabBarViewModel())
}
