//
//  PlayFlowView.swift
//  Outsmart
//
//  Root of the whole "Play" flow, opened as a full screen cover from HomePage.
//

import SwiftUI

// Lets any screen inside the flow close the whole flow and go back to Home
extension EnvironmentValues {
    @Entry var closePlayFlow: () -> Void = {}
}
/*
 HOW IT WORKS:
 The flow is several screens deep (category → quiz list → preview → game → results).
 Instead of passing a "close" closure through every initializer, PlayFlowView puts
 one into the environment and any screen can call `closePlayFlow()` (e.g. the Done
 button on the results page or the X button during a quiz).
 */

struct PlayFlowView: View {
    @Environment(\.dismiss) private var dismiss

    let mode: PlayMode

    var body: some View {
        NavigationStack {
            switch mode {
            case .playNow, .solo:
                // Play Now / Play Solo: category → quiz → preview → loading → quiz
                ChooseCategoryView(mode: mode)

            case .random:
                // Join a random Game: straight to the "Starting Quiz..." screen
                GameSessionView(mode: .random, quiz: nil)
            }
        }
        .environment(\.closePlayFlow, { dismiss() })
    }
}
/*
 HOW IT WORKS:
 HomePage sets a `PlayMode` and presents this view. One NavigationStack hosts every
 screen of the flow, so the back buttons pop naturally between them. The ThemeViewModel
 and AuthViewModel environment objects are inherited from HomePage automatically.
 */

#Preview {
    PlayFlowView(mode: .playNow)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
