//
//  PlayFlowView.swift
//  Outsmart
//

import SwiftUI

extension EnvironmentValues {
    @Entry var closePlayFlow: () -> Void = {}

    @Entry var pickPrivateGameQuiz: ((AdminQuizItem) -> Void)? = nil
}

struct PlayFlowView: View {
    @Environment(\.dismiss) private var dismiss

    let mode: PlayMode

    var body: some View {
        Group {
            switch mode {
            case .playNow, .solo:
                NavigationStack {
                    ChooseCategoryView(mode: mode)
                }

            case .random:
                NavigationStack {
                    GameSessionView(mode: .random, quiz: nil)
                }

            case .privateGame:
                PrivateGameConnection()

            case .tournament:
                TournamentsView()
            }
        }
        .environment(\.closePlayFlow, { dismiss() })
    }
}

#Preview {
    PlayFlowView(mode: .playNow)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
