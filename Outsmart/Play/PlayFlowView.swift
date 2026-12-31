//
//  PlayFlowView.swift
//  Outsmart
//

import SwiftUI

/// Environment action that closes the whole play flow, similar to `DismissAction`.
/// Wrapping the closure in an `Equatable` struct prevents SwiftUI from invalidating
/// every dependent view whenever a new closure instance is stored in the environment.
struct ClosePlayFlowAction: Equatable {
    private let action: () -> Void

    init(_ action: @escaping () -> Void = {}) {
        self.action = action
    }

    func callAsFunction() {
        action()
    }

    // The action's identity doesn't affect rendering, so all instances compare equal.
    static func == (lhs: ClosePlayFlowAction, rhs: ClosePlayFlowAction) -> Bool {
        true
    }
}

extension EnvironmentValues {
    @Entry var closePlayFlow: ClosePlayFlowAction = ClosePlayFlowAction()

    @Entry var pickPrivateGameQuiz: PickPrivateGameQuizAction? = nil
}

/// Environment action for choosing a quiz in a private game.
/// Wrapping the closure in an `Equatable` type stops SwiftUI from invalidating
/// dependents on every update. All instances compare equal because the handler
/// only forwards to a stable view model, so its behavior never changes.
struct PickPrivateGameQuizAction: Equatable {
    private let handler: (AdminQuizItem) -> Void

    init(_ handler: @escaping (AdminQuizItem) -> Void) {
        self.handler = handler
    }

    func callAsFunction(_ quiz: AdminQuizItem) {
        handler(quiz)
    }

    static func == (lhs: Self, rhs: Self) -> Bool { true }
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
        .environment(\.closePlayFlow, ClosePlayFlowAction { dismiss() })
    }
}

#Preview {
    PlayFlowView(mode: .playNow)
        .environment(ThemeViewModel())
        .environment(AuthViewModel())
}
