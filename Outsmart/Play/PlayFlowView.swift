//
//  PlayFlowView.swift
//  Outsmart
//
//  Root of the whole "Play" flow, opened as a full screen cover from HomePage.
//

import SwiftUI

extension EnvironmentValues {
    // Lets any screen inside the flow close the whole flow and go back to Home
    @Entry var closePlayFlow: () -> Void = {}

    // Set by the Private Game flow: tapping a quiz in PickAQuiz hands it back here
    // instead of opening QuizPreviewView (nil = normal Play Now / Solo behaviour)
    @Entry var pickPrivateGameQuiz: ((AdminQuizItem) -> Void)? = nil
}
/*
 HOW IT WORKS:
 The flow is several screens deep (category → quiz list → preview → game → results).
 Instead of passing closures through every initializer, they live in the environment:
 - `closePlayFlow()` is called by e.g. the Done button on the results page or the X
   button during a quiz.
 - `pickPrivateGameQuiz` lets the Private Game reuse ChooseCategoryView and PickAQuiz
   unchanged; only the final tap on a quiz behaves differently.
 */

struct PlayFlowView: View {
    @Environment(\.dismiss) private var dismiss

    let mode: PlayMode

    var body: some View {
        Group {
            switch mode {
            case .playNow, .solo:
                // Play Now / Play Solo: category → quiz → preview → loading → quiz
                NavigationStack {
                    ChooseCategoryView(mode: mode)
                }

            case .random:
                // Join a random Game: straight to the "Starting Quiz..." screen
                NavigationStack {
                    GameSessionView(mode: .random, quiz: nil)
                }

            case .privateGame:
                // Private Game: category → quiz → invite friends → lobby → quiz
                PrivateGameConnection()

            case .tournament:
                // Tournaments: list → details (+ rules) → scheduled lobby → quiz
                TournamentsView()
            }
        }
        .environment(\.closePlayFlow, { dismiss() })
    }
}
/*
 HOW IT WORKS:
 HomePage sets a `PlayMode` and presents this view. One NavigationStack hosts the
 screens of each flow, so the back buttons pop naturally between them. The Private
 Game manages its own stack (see PrivateGameConnection). The ThemeViewModel and
 AuthViewModel environment objects are inherited from HomePage automatically.
 */

#Preview {
    PlayFlowView(mode: .playNow)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
