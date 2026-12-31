//
//  QuestionPage.swift
//  Outsmart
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

    private var scoreLabel: some View {
        Text("+\(viewModel.lastPointsEarned) Score")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(viewModel.lastAnswerCorrect ? .green : .red)
            .opacity(viewModel.hasAnswered ? 1 : 0)
            .accessibilityHidden(!viewModel.hasAnswered)
    }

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

    private func singleAnswerStyle(question: QuizQuestion, index: Int) -> AnswerOptionStyle {
        guard viewModel.hasAnswered else { return .idle }
        guard viewModel.selectedIndexes.contains(index) else { return .faded }

        return viewModel.lastAnswerCorrect ? .correct : .wrong
    }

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

    private func multipleAnswerStyle(question: QuizQuestion, index: Int) -> AnswerOptionStyle {
        let isSelected = viewModel.selectedIndexes.contains(index)

        guard viewModel.hasAnswered else { return isSelected ? .selected : .idle }

        if question.correctAnswers.contains(index) { return .correct }
        return isSelected ? .wrong : .faded
    }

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

            if viewModel.hasAnswered && !viewModel.lastAnswerCorrect && !question.openAnswer && !question.correctText.isEmpty {
                Text("Correct answer: \(question.correctText)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.bodyText)
                    .padding(.horizontal, 10)
            }
        }
        .onAppear { isTextFieldFocused = true }
    }

    private var typedAnswerColor: Color {
        guard viewModel.hasAnswered else { return AppColors.lightBlue }
        return viewModel.lastAnswerCorrect ? AnswerOptionStyle.correctColor : AppColors.pastelRed
    }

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

    private func visibleOptionIndexes(_ question: QuizQuestion) -> [Int] {
        question.answers.indices.filter {
            !question.answers[$0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private func optionTitle(_ answer: String, index: Int) -> String {
        let letter = String(UnicodeScalar(UInt8(65 + index % 26)))
        return "\(letter). \(answer)"
    }
}

enum AnswerOptionStyle {
    case idle
    case selected
    case correct
    case wrong
    case faded

    static let correctColor = Color(hex: "#C5E5C6")
}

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
