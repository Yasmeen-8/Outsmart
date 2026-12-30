//
//  AdminEditQuiz.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 29/12/2026.
//
//


import SwiftUI

struct AdminEditQuiz: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss

    // Stores the original selected quiz
    let quiz: AdminQuizItem

    @State private var quiztitle: String
    @State private var selectedCategory: String
    @State private var selectedDifficulty: String
    @State private var timerEnabled: Bool
    @State private var timerValue: Int
    @State private var questions: [QuizQuestion]

    @State private var showAIChatbot = false
    @State private var isSaving = false

    // Popup variables
    @State private var showSaveConfirmation = false
    @State private var showSavedPopup = false
    @State private var showError = false
    @State private var errorMessage = ""


    //  Constructor

    // Loads the information of the selected quiz
    init(quiz: AdminQuizItem) {

        self.quiz = quiz

        _quiztitle = State(initialValue: quiz.title)

        _selectedCategory = State(
            initialValue: quiz.category
        )

        _selectedDifficulty = State(
            initialValue: quiz.difficulty
        )

        _timerEnabled = State(
            initialValue: quiz.timerEnabled
        )

        _timerValue = State(
            initialValue: quiz.timerValue
        )

        _questions = State(
            initialValue: quiz.questions
        )
    }


    //  Functions

    // Returns to the quizzes page
    private func goBack() {

        dismiss()
    }


    // Creates a new question
    private func makeQuestion(
        type: QuestionType
    ) -> QuizQuestion {

        var newQuestion = QuizQuestion(type: type)

        if type == .mcq || type == .maq {

            newQuestion.answers = ["", "", "", ""]
        }

        return newQuestion
    }


    // Adds another answer option
    private func addOption(index: Int) {

        questions[index].answers.append("")
    }


    // Selects the correct answer
    private func selectAnswer(
        questionIndex: Int,
        optionIndex: Int
    ) {

        if questions[questionIndex].type == .mcq {

            questions[questionIndex].correctAnswer =
                optionIndex

        } else {

            if questions[questionIndex]
                .correctAnswers.contains(optionIndex) {

                questions[questionIndex]
                    .correctAnswers.remove(optionIndex)

            } else {

                questions[questionIndex]
                    .correctAnswers.insert(optionIndex)
            }
        }
    }


    // Returns the correct answer symbol
    private func answerSymbol(
        questionIndex: Int,
        optionIndex: Int
    ) -> String {

        if questions[questionIndex].type == .mcq {

            return questions[questionIndex].correctAnswer
                == optionIndex
                ? "circle.fill"
                : "circle"

        } else {

            return questions[questionIndex]
                .correctAnswers.contains(optionIndex)
                ? "checkmark.square.fill"
                : "square"
        }
    }


    // Displays error messages
    private func displayError(_ message: String) {

        errorMessage = message
        showError = true
    }


    // Validates changes before saving
    private func validateQuiz() -> Bool {

        guard !quiztitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty,
              !selectedCategory.isEmpty,
              !selectedDifficulty.isEmpty,
              !questions.isEmpty else {

            displayError("Please complete all quiz details.")
            return false
        }

        for question in questions {

            guard !question.question.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty else {

                displayError("Please complete all questions.")
                return false
            }

            if question.type == .mcq ||
                question.type == .maq {

                guard question.answers.count >= 2,
                      question.answers.allSatisfy({
                          !$0.trimmingCharacters(
                              in: .whitespacesAndNewlines
                          ).isEmpty
                      }) else {

                    displayError(
                        "Please complete all answer options."
                    )
                    return false
                }
            }

            if question.type == .mcq {

                guard question.answers.indices.contains(
                    question.correctAnswer
                ) else {

                    displayError(
                        "Please select a correct MCQ answer."
                    )
                    return false
                }
            }

            if question.type == .maq {

                guard question.correctAnswers.count >= 2,
                      question.correctAnswers.allSatisfy({
                          question.answers.indices.contains($0)
                      }) else {

                    displayError(
                        "Please select at least two correct MAQ answers."
                    )
                    return false
                }
            }

            if question.type == .input &&
                !question.openAnswer {

                guard !question.correctText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty else {

                    displayError(
                        "Please enter the correct written answer."
                    )
                    return false
                }
            }
        }

        return true
    }


    // Updates the selected quiz in Firebase
    @MainActor
    private func saveChanges() async {

        guard !isSaving else {
            return
        }

        guard validateQuiz() else {
            return
        }

        isSaving = true

        defer {
            isSaving = false
        }

        // Copies the original quiz and keeps its ID
        var updatedQuiz = quiz

        updatedQuiz.title = quiztitle
        updatedQuiz.category = selectedCategory
        updatedQuiz.difficulty = selectedDifficulty
        updatedQuiz.timerEnabled = timerEnabled
        updatedQuiz.timerValue = timerValue
        updatedQuiz.questions = questions

        do {

            try await QuizService().updateQuiz(
                quiz: updatedQuiz
            )

            showSavedPopup = true

        } catch {

            displayError(error.localizedDescription)
        }
    }


    //  Reusable UI Elements

    // Creates rounded buttons
    private func roundedButton(
        title: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }


    // Creates the popup design
    private func quizPopup(
        title: String,
        onConfirm: @escaping () -> Void,
        onCancel: (() -> Void)? = nil
    ) -> some View {

        //   Start of stack
        ZStack {

            Color.black.opacity(0.3)
                .ignoresSafeArea()

            //   Start of stack
            VStack(spacing: 25) {

                Text(title)
                    .font(.system(
                        size: 20,
                        weight: .semibold
                    ))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                //   Start of stack
                HStack(spacing: 20) {

                    if let onCancel = onCancel {

                        roundedButton(
                            title: "Cancel",
                            color: AppColors.lightBlue,
                            action: onCancel
                        )
                    }

                    roundedButton(
                        title: "Confirm",
                        color: AppColors.darkRed,
                        action: onConfirm
                    )

                }
                //   End of stack

                .frame(
                    maxWidth: onCancel == nil
                    ? 180 : .infinity
                )

            }
            //   End of stack

            .padding(25)
            .frame(maxWidth: 320)
            .background(Color(hex: "#E7E7E7"))
            .clipShape(
                RoundedRectangle(cornerRadius: 28)
            )
            .padding(.horizontal, 25)

        }
        //   End of stack
    }


    // Displays the corresponding popup
    @ViewBuilder
    private var quizPopups: some View {

        // Save confirmation
        if showSaveConfirmation {

            quizPopup(
                title: "Are you sure you want to save changes?",
                onConfirm: {

                    showSaveConfirmation = false

                    Task {
                        await saveChanges()
                    }
                },
                onCancel: {

                    showSaveConfirmation = false
                }
            )

        } else if showSavedPopup {

            quizPopup(
                title: "Your changes have been saved.",
                onConfirm: {

                    showSavedPopup = false
                    dismiss()
                }
            )

        } else if showError {

            quizPopup(
                title: errorMessage,
                onConfirm: {

                    showError = false
                }
            )
        }
    }


    // Creates the category and difficulty menus
    private func selectionMenu(
        title: String,
        options: [String],
        selection: Binding<String>
    ) -> some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 12) {

            Text(title)
                .font(.title2)

            Menu {

                ForEach(options, id: \.self) { option in

                    Button(option) {

                        selection.wrappedValue = option
                    }
                }

            } label: {

                //   Start of stack
                HStack {

                    Image(systemName: "star.circle.fill")

                    Text(selection.wrappedValue)

                    Image(systemName: "chevron.down")

                }
                //   End of stack

                .font(.system(size: 14))
                .foregroundStyle(.black)
                .padding(12)
                .background(Color.white)
                .clipShape(Capsule())
            }

        }
        //   End of stack
    }


    // Creates editable question cards
    private func questionCard(
        index: Int
    ) -> some View {

        //   Start of stack
        VStack(alignment: .leading, spacing: 12) {

            //   Start of stack
            HStack {

                Text("Question \(index + 1):")
                    .font(.headline)

                Spacer()

                if questions[index].type == .input {

                    Text("Input Question")
                        .font(.caption)
                }

            }
            //   End of stack


            // Existing editable question
            TextField(
                "Question",
                text: $questions[index].question
            )
            .padding(10)
            .background(Color.white)
            .overlay {

                Rectangle()
                    .stroke(Color.gray.opacity(0.6))
            }


            // MCQ and MAQ questions
            if questions[index].type == .mcq ||
                questions[index].type == .maq {

                Text("Answers:")
                    .font(.subheadline)
                    .foregroundStyle(.gray)

                //   Start of stack
                VStack(spacing: 10) {

                    ForEach(
                        questions[index].answers.indices,
                        id: \.self
                    ) { optionIndex in

                        //   Start of stack
                        HStack {

                            // Existing editable answer
                            TextField(
                                "Answer \(optionIndex + 1)",
                                text: $questions[index]
                                    .answers[optionIndex]
                            )
                            .padding(8)
                            .background(Color.white)
                            .overlay {

                                Rectangle()
                                    .stroke(
                                        Color.gray.opacity(0.6)
                                    )
                            }

                            // Correct answer selection
                            Button {

                                selectAnswer(
                                    questionIndex: index,
                                    optionIndex: optionIndex
                                )

                            } label: {

                                Image(
                                    systemName: answerSymbol(
                                        questionIndex: index,
                                        optionIndex: optionIndex
                                    )
                                )
                                .font(.system(size: 22))
                                .foregroundStyle(
                                    questions[index].type == .mcq
                                    ? Color.black
                                    : AppColors.darkRed
                                )
                            }

                        }
                        //   End of stack
                    }

                }
                //   End of stack


                // Adds another answer option
                Button {

                    addOption(index: index)

                } label: {

                    //   Start of stack
                    HStack {

                        Spacer()

                        Image(systemName: "plus.circle")
                            .font(.system(size: 22))

                        Text("Add an Option")
                            .font(.system(size: 14))

                        Spacer()

                    }
                    //   End of stack

                    .foregroundStyle(.black)
                    .padding(.top, 5)
                }
            }


            // Input questions
            else if questions[index].type == .input {

                Text("Correct answer:")
                    .font(.subheadline)
                    .foregroundStyle(.gray)

                TextField(
                    "Answer",
                    text: $questions[index].correctText
                )
                .padding(10)
                .background(Color.white)
                .overlay {

                    Rectangle()
                        .stroke(Color.gray.opacity(0.6))
                }
                .disabled(questions[index].openAnswer)

                Toggle(
                    "Open Answer",
                    isOn: $questions[index].openAnswer
                )
                .tint(AppColors.darkRed)
            }

        }
        //   End of stack

        .foregroundStyle(.black)
        .padding(15)
        .background(Color.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 12)
        )
        .overlay {

            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.5))
        }
        .padding(.horizontal, 20)
    }


    //  Main UI Elements

    var body: some View {

        //   Start of stack
        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()

            ScrollView(showsIndicators: true) {

                //   Start of stack
                VStack(spacing: 20) {

                    // Header

                    //   Start of stack
                    HStack {

                        Button(action: goBack) {

                            Image(
                                systemName: "chevron.backward"
                            )
                            .font(.system(
                                size: 25,
                                weight: .semibold
                            ))
                            .foregroundStyle(.black)
                            .padding(10)
                        }

                        Spacer()

                        Text("Edit your quiz")
                            .font(.title2)
                            .fontWeight(.semibold)

                        Spacer()

                        // Opens the AI chatbot
                        Button {

                            showAIChatbot = true

                        } label: {

                            Image(systemName: "brain.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.black)
                                .padding(10)
                        }

                    }
                    //   End of stack

                    .padding(.horizontal, 20)
                    .padding(.top, 10)


                    // Existing quiz title

                    //   Start of stack
                    VStack(alignment: .leading, spacing: 8) {

                        Text("Title")
                            .font(.headline)

                        TextField(
                            "Quiz title",
                            text: $quiztitle
                        )
                        .padding()
                        .frame(height: 50)
                        .background(Color.white)
                        .overlay {

                            Rectangle()
                                .stroke(Color.gray.opacity(0.6))
                        }

                    }
                    //   End of stack

                    .padding(.horizontal, 25)


                    // Category and Difficulty

                    //   Start of stack
                    HStack(spacing: 20) {

                        selectionMenu(
                            title: "Category",
                            options: [
                                "General Knowledge",
                                "Mathematics",
                                "History",
                                "Geography",
                                "Science",
                                "Technology"
                            ],
                            selection: $selectedCategory
                        )

                        Spacer()

                        selectionMenu(
                            title: "Difficulty",
                            options: ["Easy", "Hard"],
                            selection: $selectedDifficulty
                        )

                    }
                    //   End of stack

                    .padding(.horizontal, 25)


                    // Displays the existing questions
                    ForEach(
                        questions.indices,
                        id: \.self
                    ) { index in

                        questionCard(index: index)
                    }


                    // Add question buttons

                    //   Start of stack
                    HStack(spacing: 15) {

                        Button {

                            questions.append(
                                makeQuestion(type: .mcq)
                            )

                        } label: {

                            Label(
                                "Add MCQ",
                                systemImage: "plus.circle.fill"
                            )
                        }

                        Button {

                            questions.append(
                                makeQuestion(type: .input)
                            )

                        } label: {

                            Label(
                                "Add Input",
                                systemImage: "plus.circle.fill"
                            )
                        }

                        Button {

                            questions.append(
                                makeQuestion(type: .maq)
                            )

                        } label: {

                            Label(
                                "Add MAQ",
                                systemImage: "plus.circle.fill"
                            )
                        }

                    }
                    //   End of stack

                    .font(.system(size: 14))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 12)
                    .background(Color.gray.opacity(0.25))
                    .clipShape(Capsule())


                    // Timer and Save Changes button

                    //   Start of stack
                    VStack(spacing: 15) {

                        Divider()
                            .overlay(Color.black)

                        //   Start of stack
                        HStack {

                            Text("Set a timer")
                                .font(.title3)

                            Spacer()

                            if timerEnabled {

                                //   Start of stack
                                HStack(spacing: 5) {

                                    Text("\(timerValue)")
                                        .font(.system(size: 30))
                                        .bold()

                                    Stepper(
                                        "",
                                        value: $timerValue,
                                        in: 1...60
                                    )
                                    .labelsHidden()
                                    .fixedSize()

                                }
                                //   End of stack
                            }

                            Toggle("", isOn: $timerEnabled)
                                .labelsHidden()
                                .fixedSize()
                                .tint(AppColors.darkRed)

                        }
                        //   End of stack

                        .padding(.vertical, 10)

                        Divider()
                            .overlay(Color.black)


                        // Save Changes button
                        roundedButton(
                            title: isSaving
                                ? "Saving..."
                                : "Save Changes",
                            color: AppColors.darkRed
                        ) {

                            showSaveConfirmation = true
                        }
                        .disabled(isSaving)

                        Divider()
                            .overlay(Color.black)

                    }
                    //   End of stack

                    .padding(.horizontal, 20)

                }
                //   End of stack

                .padding(.bottom, 30)
            }

            .disabled(
                isSaving ||
                showSaveConfirmation ||
                showSavedPopup ||
                showError
            )


            // Displays the popups
            quizPopups

        }
        //   End of stack

        .sheet(isPresented: $showAIChatbot) {

            AIChatBot { newQuestion in

                questions.append(contentsOf: newQuestion)
            }
        }
        .preferredColorScheme(.light)
    }
}


#Preview {

    AdminEditQuiz(
        quiz: AdminQuizItem(
            title: "Quiz Preview",
            category: "Mathematics",
            difficulty: "Easy",
            timerEnabled: true,
            timerValue: 5,
            questions: []
        )
    )
}
