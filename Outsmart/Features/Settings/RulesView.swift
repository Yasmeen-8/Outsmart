//
//  RulesView.swift
//  Outsmart
//
//  Created by Zahraa on 22/12/2026.
//

import SwiftUI

struct RulesView: View {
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
                    Text("Rules & Guidelines")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.center)

                    ruleSection(title: "Fair Play", icon: "gamecontroller.fill", rules: [
                        "Do not cheat or use unauthorized tools to gain an advantage.",
                        "Do not exploit bugs or manipulate game results.",
                        "Compete honestly and respect the rules of each challenge."
                    ])

                    ruleSection(title: "Respect Other Players", icon: "person.2.fill", rules: [
                        "Treat all players with respect.",
                        "Do not engage in bullying, harassment or discrimination.",
                        "Avoid offensive usernames, profile descriptions and inappropriate behavior."
                    ])

                    ruleSection(title: "Quiz Content", icon: "doc.text.fill", rules: [
                        "Create accurate, appropriate and meaningful quiz questions.",
                        "Do not publish offensive, harmful or misleading content.",
                        "Respect the intellectual property of others.",
                        "Follow the quiz approval process before publishing content."
                    ])

                    ruleSection(title: "Account Responsibility", icon: "person.crop.circle.fill", rules: [
                        "Keep your account credentials private.",
                        "Do not impersonate other players.",
                        "Do not access another player's account without permission."
                    ])

                    ruleSection(title: "Reporting Violations", icon: "flag.fill", rules: [
                        "Report players or quizzes that violate these guidelines.",
                        "Provide accurate and relevant information when submitting a report.",
                        "Do not misuse the reporting system or submit false reports."
                    ])

                    ruleSection(title: "Account Penalties", icon: "exclamationmark.shield.fill", rules: [
                        "Violations may result in account restrictions or temporary bans.",
                        "Inappropriate quizzes may be rejected or removed.",
                        "Administrators may review reported content and behavior."
                    ])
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

    private func ruleSection(title: String, icon: String, rules: [String]) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundStyle(theme.text)

                Text(title)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(theme.text)
            }

            ForEach(rules, id: \.self) { rule in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(theme.text)
                        .frame(width: 6, height: 6)
                        .padding(.top, 7)

                    Text(rule)
                        .font(.system(size: 16))
                        .foregroundStyle(theme.bodyText)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}

#Preview {
    NavigationStack {
        RulesView()
    }
    .environment(ThemeViewModel())
    .environment(TabBarViewModel())
}
