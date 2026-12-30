//
//  QuestionPage.swift
//  Outsmart
//
//  The question screen for all 3 question types: MCQ, MAQ and Input.
//

import SwiftUI

struct QuestionPage: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let viewModel: GameSessionViewModel
    let onQuit: () -> Void

    @State private var showQuitPopup = false
    @FocusState private var isTextFieldFocused: Bool

    private var theme: AppTheme {
        themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            VStack(spacing: 25) {
                topBar

                if let question = viewModel.currentQuestion {
                    questionCard(question)

                    VStack(alignment: .trailing, spacing: 10) {
                        scoreLabel

                        // ⭐️ Different answer UI for each question type
                        switch question.type {
                        case .mcq: singleAnswerOptions(question)
                        case .maq: multipleAnswerOptions(question)
                        case .input: typedAnswerField(question)
                        }
                    }
                    .padding(.horizontal, 30)

                    Spacer()

                    bottomArea(question)
                }
            }
            .padding(.top, 10)

            // Confirm before leaving a running quiz
            if showQuitPopup {
                CustomPopup(
                    title: "Leave quiz?",
                    message: "Your progress in this game will be lost.",
                    icon: "xmark.circle",
                    primaryButtonText: "Stay",
                    secondaryButtonText: "Leave",
                    primaryAction: { showQuitPopup = false },
                    secondaryAction: onQuit
                )
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.hasAnswered)
        .animation(.easeInOut(duration: 0.2), value: viewModel.currentIndex)
    }
    /*
     HOW IT WORKS:
     The page is fully driven by GameSessionViewModel: it reads the current question
     and answer state, and every tap calls a view model method. When the view model
     moves to the next question, `currentIndex` changes and the page redraws itself
     with the new question (no navigation needed).
     */


    // MARK: - Top Bar

    // X (quit) on the left, timer on the right
    private var topBar: some View {
        HStack {
            Button {
                showQuitPopup = true
            } label: {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 30))
                    .foregroundStyle(theme.bodyText)
            }
            .accessibilityLabel("Leave quiz")

            Spacer()

            if let timeRemaining = viewModel.timeRemaining {
                HStack(spacing: 6) {
                    Text("\(timeRemaining)s")
                        .font(.system(size: 20, weight: .medium))
                        .monospacedDigit()
                    Image(systemName: "timer")
                        .font(.system(size: 26))
                }
                .foregroundStyle(timeRemaining <= 3 ? .red : theme.bodyText)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(timeRemaining) seconds left")
            }
        }
        .padding(.horizontal, 30)
    }


    // MARK: - Question Card

    private func questionCard(_ question: QuizQuestion) -> some View {
        VStack(spacing: 25) {
            Text("Question \(viewModel.currentIndex + 1) of \(viewModel.totalQuestions)")
                .font(.system(size: 15))

            Text(question.question)
                .font(.system(size: 20, weight: .medium))
                .multilineTextAlignment(.center)

            if question.type == .maq && !viewModel.hasAnswered {
                Text("Select all correct answers")
                    .font(.system(size: 13))
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .foregroundStyle(theme.bodyText)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 220)
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .stroke(theme.bodyText, lineWidth: 1)
        }
        .padding(.horizontal, 30)
    }


    // MARK: - Score Feedback

    // "+42 Score" (green) or "+0 Score" (red) after answering
    private var scoreLabel: some View {
        Text("+\(viewModel.lastPointsEarned) Score")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(viewModel.lastAnswerCorrect ? .green : .red)
            .opacity(viewModel.hasAnswered ? 1 : 0)
            .accessibilityHidden(!viewModel.hasAnswered)
    }


    // MARK: - MCQ

    // Tapping an option answers straight away
    private func singleAnswerOptions(_ question: QuizQuestion) -> some View {
        VStack(spacing: 18) {
            ForEach(visibleOptionIndexes(question), id: \.self) { index in
                AnswerOptionButton(
                    title: optionTitle(question.answers[index], index: index),
                    style: singleAnswerStyle(question: question, index: index)
                ) {
                    viewModel.selectSingleAnswer(index)
                }
                .disabled(viewModel.hasAnswered)
            }
        }
    }

    // ⭐️ MCQ colours: only the picked option is coloured (green right / red wrong)
    private func singleAnswerStyle(question: QuizQuestion, index: Int) -> AnswerOptionStyle {
        guard viewModel.hasAnswered else { return .idle }
        guard viewModel.selectedIndexes.contains(index) else { return .faded }

        return viewModel.lastAnswerCorrect ? .correct : .wrong
    }
    /*
     HOW IT WORKS (matches the MCQ designs):
     Before answering every option is blue. After answering, the picked option turns
     green or red and the rest fade out. If the timer runs out nothing was picked,
     so every option fades and the label shows "+0 Score".
     */


    // MARK: - MAQ

    // Tapping toggles options; Confirm submits them all at once
    private func multipleAnswerOptions(_ question: QuizQuestion) -> some View {
        VStack(spacing: 18) {
            ForEach(visibleOptionIndexes(question), id: \.self) { index in
                AnswerOptionButton(
                    title: optionTitle(question.answers[index], index: index),
                    style: multipleAnswerStyle(question: question, index: index)
                ) {
                    viewModel.toggleMultipleAnswer(index)
                }
                .disabled(viewModel.hasAnswered)
            }
        }
    }

    // ⭐️ MAQ colours: reveals every correct option in green, wrong picks in red
    private func multipleAnswerStyle(question: QuizQuestion, index: Int) -> AnswerOptionStyle {
        let isSelected = viewModel.selectedIndexes.contains(index)

        guard viewModel.hasAnswered else { return isSelected ? .selected : .idle }

        if question.correctAnswers.contains(index) { return .correct }
        return isSelected ? .wrong : .faded
    }
    /*
     HOW IT WORKS (matches the MAQ designs):
     While choosing, selected options get a darker blue with a border. After Confirm,
     all correct options turn green (so players learn which ones they missed), any
     wrong option they picked turns red, and the rest fade.
     */


    // MARK: - Input

    private func typedAnswerField(_ question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Type your answer", text: Binding(
                get: { viewModel.typedAnswer },
                set: { viewModel.typedAnswer = $0 }
            ))
            .focused($isTextFieldFocused)
            .submitLabel(.done)
            .onSubmit { viewModel.confirmTypedAnswer() }
            .autocorrectionDisabled()
            .disabled(viewModel.hasAnswered)
            .foregroundStyle(.black)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(typedAnswerColor)
            .clipShape(Capsule())

            // Shows the expected answer when the player got it wrong
            if viewModel.hasAnswered && !viewModel.lastAnswerCorrect && !question.openAnswer && !question.correctText.isEmpty {
                Text("Correct answer: \(question.correctText)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.bodyText)
                    .padding(.horizontal, 10)
            }
        }
        .onAppear { isTextFieldFocused = true }
    }
    /*
     HOW IT WORKS:
     The typed text lives in the view model (`typedAnswer`) so it is reset with every new
     question. AnswerChecker compares it ignoring capitals/accents/extra spaces, and
     `openAnswer` questions accept any non-empty answer.
     */

    private var typedAnswerColor: Color {
        guard viewModel.hasAnswered else { return AppColors.lightBlue }
        return viewModel.lastAnswerCorrect ? AnswerOptionStyle.correctColor : AppColors.pastelRed
    }


    // MARK: - Bottom Area

    // Confirm (MAQ/Input) → then Next (solo) or "Waiting for other players.." (multiplayer)
    @ViewBuilder
    private func bottomArea(_ question: QuizQuestion) -> some View {
        Group {
            if viewModel.hasAnswered {
                if viewModel.isMultiplayer {
                    Text("Waiting for other players..")
                        .font(.system(size: 17))
                        .foregroundStyle(theme.bodyText)
                } else {
                    QuestionActionButton(title: viewModel.isLastQuestion ? "See Results" : "Next") {
                        Task { await viewModel.nextQuestion() }
                    }
                }
            } else if question.type == .maq {
                QuestionActionButton(title: "Confirm", isEnabled: !viewModel.selectedIndexes.isEmpty) {
                    viewModel.confirmMultipleAnswers()
                }
            } else if question.type == .input {
                QuestionActionButton(
                    title: "Confirm",
                    isEnabled: !viewModel.typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ) {
                    isTextFieldFocused = false
                    viewModel.confirmTypedAnswer()
                }
            }
        }
        .padding(.bottom, 40)
    }
    /*
     HOW IT WORKS:
     - MCQ needs no Confirm (tapping is the answer).
     - Solo: after answering, "Next" lets the player read the result at their own pace.
     - Multiplayer: there is no Next button; the view model moves everyone on together
       once all players in the lobby have answered.
     */


    // MARK: - Helpers

    // Option indexes to show, skipping blank options (indexes stay the same as in Firestore)
    private func visibleOptionIndexes(_ question: QuizQuestion) -> [Int] {
        question.answers.indices.filter {
            !question.answers[$0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    // "A. Paris", "B. London", ...
    private func optionTitle(_ answer: String, index: Int) -> String {
        let letter = String(UnicodeScalar(UInt8(65 + index % 26)))
        return "\(letter). \(answer)"
    }
}


// MARK: - Answer Option Button

// Visual states of an answer option
enum AnswerOptionStyle {
    case idle       // Not answered yet
    case selected   // MAQ: picked but not confirmed
    case correct
    case wrong
    case faded      // Answered, and this option is not relevant

    static let correctColor = Color(hex: "#C5E5C6")
}

// One capsule-shaped answer option
struct AnswerOptionButton: View {
    let title: String
    let style: AnswerOptionStyle
    let action: () -> Void

    private var background: Color {
        switch style {
        case .idle: return AppColors.lightBlue
        case .selected: return AppColors.darkerBlue
        case .correct: return AnswerOptionStyle.correctColor
        case .wrong: return AppColors.darkRed
        case .faded: return Color(hex: "#F6F1EA")
        }
    }

    private var textColor: Color {
        switch style {
        case .wrong: return .white
        case .faded: return .gray
        default: return .black
        }
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(textColor)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .padding(.horizontal, 15)
                .background(background)
                .clipShape(Capsule())
                .overlay {
                    Capsule()
                        .stroke(style == .selected ? Color.black.opacity(0.6) : .white.opacity(0.6), lineWidth: style == .selected ? 2 : 1)
                }
                .shadow(color: .black.opacity(0.08), radius: 3, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(style == .selected ? .isSelected : [])
    }
}
/*
 HOW IT WORKS:
 The button only knows HOW to look for a given style; QuestionPage decides WHICH style
 each option gets. Answer colours are fixed (blue/green/red) instead of themed, so
 right and wrong always read the same no matter which app theme is chosen.
 */


// MARK: - Bottom Action Button

// Light blue "Confirm" / "Next" button
struct QuestionActionButton: View {
    let title: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.black)
                .frame(width: 240)
                .padding(.vertical, 16)
                .background(AppColors.lightBlue)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.5)
        .disabled(!isEnabled)
    }
}
