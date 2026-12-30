//
//  CreatingAQuiz.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-16 on 01/12/2026.
//

import SwiftUI
import FirebaseCore
import FirebaseAuth

struct CreatingAQuiz: View {

    //  Variables

    @Environment(\.dismiss) private var dismiss
    @Environment(ThemeViewModel.self) private var themeViewModel

    @State private var isSubmitting = false
    @State private var showSubmissionAlert = false
    @State private var submissionMessage = ""
    @State private var submissionSuccessful = false

    // Variables for the popups
    @State private var showSaveConfirmation = false
    @State private var showSavedPopup = false
    @State private var didLoadDraft = false

    // Variables that store the player's quiz information
    @State private var quiztitle = ""
    @State private var selectedCategory = ""
    @State private var selectedDifficulty = ""
    @State private var timerEnabled = true
    @State private var timerValue = 5
    @State private var questions: [QuizQuestion] = []
    @State private var showAIChatbot = false
    
    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    private var inputBackground: Color {
        return theme == .light ? .white : theme.surface
    }

    //  Functions

    // Creates a new question with four options
    private func makeQuestion(
        type: QuestionType
    ) -> QuizQuestion {

        var newQuestion = QuizQuestion(type: type)

        if type == .mcq || type == .maq {

            let missingOptions = max(
                0,
                4 - newQuestion.answers.count
            )

            newQuestion.answers.append(
                contentsOf: Array(
                    repeating: "",
                    count: missingOptions
                )
            )
        }

        return newQuestion
    }


    // Returns a separate draft storage key for each player
    private func draftKey() -> String? {

        guard FirebaseApp.app() != nil,
              let userID = Auth.auth().currentUser?.uid else {

            return nil
        }

        return "playerQuizDraft.\(userID)"
    }


    // Saves the player's unfinished quiz
    private func saveQuizDraft() {

        guard let key = draftKey() else {

            submissionMessage =
                "Please log in before saving your quiz."

            showSubmissionAlert = true
            return
        }

        let quiz = AdminQuizItem(
            title: quiztitle,
            category: selectedCategory,
            difficulty: selectedDifficulty,
            timerEnabled: timerEnabled,
            timerValue: timerValue,
            questions: questions
        )

        do {

            let data = try JSONEncoder().encode(quiz)

            UserDefaults.standard.set(
                data,
                forKey: key
            )

            showSavedPopup = true

        } catch {

            submissionMessage = error.localizedDescription
            showSubmissionAlert = true
        }
    }


    // Retrieves the player's saved quiz
    private func loadSavedQuiz() {

        guard let key = draftKey(),
              let data = UserDefaults.standard.data(
                forKey: key
              ) else {

            return
        }

        do {

            let quiz = try JSONDecoder().decode(
                AdminQuizItem.self,
                from: data
            )

            quiztitle = quiz.title
            selectedCategory = quiz.category
            selectedDifficulty = quiz.difficulty
            timerEnabled = quiz.timerEnabled
            timerValue = quiz.timerValue
            questions = quiz.questions

        } catch {

            submissionMessage =
                "Unable to load the saved quiz."

            showSubmissionAlert = true
        }
    }


    // Removes the saved draft after submission
    private func removeSavedQuiz() {

        if let key = draftKey() {

            UserDefaults.standard.removeObject(
                forKey: key
            )
        }
    }


    // Sends the created quiz to the admin
    @MainActor
    private func sendForApproval() async {

        guard !isSubmitting,
              !submissionSuccessful else {

            return
        }

        // Validates the quiz details
        guard !quiztitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty,
              !selectedCategory.isEmpty,
              !selectedDifficulty.isEmpty,
              !questions.isEmpty else {

            submissionMessage =
                "Please complete all quiz details."

            showSubmissionAlert = true
            return
        }


        // Validates the questions and answers
        for question in questions {

            guard !question.question.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty else {

                submissionMessage =
                    "Please complete all questions."

                showSubmissionAlert = true
                return
            }


            // Validates the answer options
            if question.type == .mcq ||
                question.type == .maq {

                guard question.answers.count >= 2,
                      question.answers.allSatisfy({

                          !$0.trimmingCharacters(
                              in: .whitespacesAndNewlines
                          ).isEmpty

                      }) else {

                    submissionMessage =
                        "Please complete all answer options."

                    showSubmissionAlert = true
                    return
                }
            }


            // Validates MCQ answers2w
            if question.type == .mcq {

                guard question.answers.indices.contains(
                    question.correctAnswer
                ) else {

                    submissionMessage =
                        "Please select a correct MCQ answer."

                    showSubmissionAlert = true
                    return
                }
            }


            // Validates MAQ answers
            if question.type == .maq {

                guard question.correctAnswers.count >= 2,
                      question.correctAnswers.allSatisfy({

                          question.answers.indices.contains($0)

                      }) else {

                    submissionMessage =
                        "Please select at least two correct answers for MAQ questions."

                    showSubmissionAlert = true
                    return
                }
            }


            // Validates written answers
            if question.type == .input &&
                !question.openAnswer {

                guard !question.correctText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty else {

                    submissionMessage =
                        "Please enter the correct written answer."

                    showSubmissionAlert = true
                    return
                }
            }
        }


        isSubmitting = true

        defer {

            isSubmitting = false
        }


        // Creates the quiz using the existing structure
        let quiz = AdminQuizItem(
            title: quiztitle,
            category: selectedCategory,
            difficulty: selectedDifficulty,
            timerEnabled: timerEnabled,
            timerValue: timerValue,
            questions: questions
        )


        // Submits the quiz to Firebase
        do {

            try await QuizService().submitQuizRequest(
                quiz: quiz
            )

            // Removes the draft after successful submission
            removeSavedQuiz()

            submissionSuccessful = true

            submissionMessage =
                "Your quiz was submitted."

            showSubmissionAlert = true

        } catch {

            submissionMessage = error.localizedDescription
            showSubmissionAlert = true
        }
    }


    //  Reusable UI Elements

    // Creates the popup buttons
    private func popupButton(title: String,
                             color: Color, textColor: Color,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity)
                .frame(height: 45)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }


    // Creates the reusable popup design
    private func quizPopup(
        title: String,
        message: String = "",
        onConfirm: @escaping () -> Void,
        onCancel: (() -> Void)? = nil
    ) -> some View {

        //   Start of stack
        ZStack {

            // Darkened background
            Color.black.opacity(0.3)
                .ignoresSafeArea()


            //   Start of stack
            VStack(spacing: 25) {

                // Popup title
                Text(title)
                    .font(.system(
                        size: 20,
                        weight: .semibold
                    ))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)


                // Additional message
                if !message.isEmpty {

                    Text(message)
                        .font(.system(size: 15))
                        .foregroundStyle(theme.bodyText)
                        .multilineTextAlignment(.center)
                }


                //   Start of stack
                HStack(spacing: 20) {
                    // Cancel button
                    if let onCancel = onCancel {
                        popupButton(
                            title: "Cancel",
                            color: theme.gameButtonBlue,
                            textColor: theme.bodyText,
                            action: onCancel
                        )
                    }

                    // Confirm button
                    popupButton(
                        title: "Confirm",
                        color: theme.primary,
                        textColor: theme.buttonText,
                        action: onConfirm
                    )
                }
                //   End of stack

                .frame(
                    maxWidth: onCancel == nil
                    ? 180
                    : .infinity
                )

            }
            //   End of stack

            .padding(25)
            .frame(maxWidth: 320)
            .background(theme.surface)
            .clipShape(
                RoundedRectangle(cornerRadius: 28)
            )
            .padding(.horizontal, 25)

        }
        //   End of stack

        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }


    // Displays the corresponding popup
    @ViewBuilder
    private var quizPopups: some View {

        // Save confirmation popup
        if showSaveConfirmation {

            quizPopup(
                title: "Save Changes?",
                onConfirm: {

                    showSaveConfirmation = false
                    saveQuizDraft()
                },
                onCancel: {

                    showSaveConfirmation = false
                }
            )
        }


        // Successful save popup
        else if showSavedPopup {

            quizPopup(
                title: "Your quiz has been saved.",
                onConfirm: {

                    showSavedPopup = false
                }
            )
        }


        // Submission result popup
        else if showSubmissionAlert {

            quizPopup(
                title: submissionSuccessful
                    ? "Your quiz was submitted."
                    : "Error",

                message: submissionSuccessful
                    ? ""
                    : submissionMessage,

                onConfirm: {

                    showSubmissionAlert = false

                    if submissionSuccessful {

                        dismiss()
                    }
                }
            )
        }
    }


    //  Main UI Elements

    var body: some View {

        //   Start of stack
        ZStack {

            theme.background
                .ignoresSafeArea()


            ScrollView(showsIndicators: true) {

                //   Start of stack
                VStack(spacing: 25) {

                    //  Header

                    //   Start of stack
                    HStack {

                        // Back button
                        Button {

                            dismiss()

                        } label: {

                            Image(
                                systemName: "chevron.backward"
                            )
                            .font(.system(
                                size: 22,
                                weight: .semibold
                            ))
                            .foregroundStyle(theme.bodyText)
                            .padding(10)
                        }

                        Spacer()

                        Text("Create a quiz")
                            .font(.title)
                            .fontWeight(.semibold)
                            .foregroundStyle(theme.text)

                        Spacer()


                        // AI chatbot button
                        Button {

                            showAIChatbot = true

                        } label: {

                            Image(systemName: "brain.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(theme.text)
                                .padding(10)
                        }
                        .foregroundStyle(theme.bodyText)

                    }
                    //   End of stack

                    .padding(.horizontal, 20)
                    .padding(.top, 10)


                    //  Quiz Title

                    //   Start of stack
                    VStack(alignment: .leading, spacing: 8) {

                        Text("Title")
                            .font(.headline)

                        TextField(
                            "Quiz title",
                            text: $quiztitle,
                            prompt: Text("Quiz title").foregroundStyle(theme.secondaryText)
                        )
                        .foregroundStyle(theme.bodyText)
                        .tint(theme.text)
                        .padding()
                        .frame(height: 55)
                        .background(inputBackground)
                        .overlay {
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(theme.textFieldBorder, lineWidth: 1)
                        }

                    }
                    //   End of stack

                    .padding(.horizontal, 25)


                    //  Category and Difficulty

                    //   Start of stack
                    HStack(alignment: .top, spacing: 25) {

                        // Category

                        //   Start of stack
                        VStack(
                            alignment: .leading,
                            spacing: 12
                        ) {

                            Text("Category")
                                .font(.title2)

                            Menu {

                                Button("General Knowledge") {

                                    selectedCategory =
                                        "General Knowledge"
                                }

                                Button("Mathematics") {

                                    selectedCategory =
                                        "Mathematics"
                                }

                                Button("History") {

                                    selectedCategory =
                                        "History"
                                }

                                Button("Geography") {

                                    selectedCategory =
                                        "Geography"
                                }

                                Button("Science") {

                                    selectedCategory =
                                        "Science"
                                }

                                Button("Technology") {

                                    selectedCategory =
                                        "Technology"
                                }

                            } label: {

                                //   Start of stack
                                HStack {

                                    Image(
                                        systemName:
                                            "star.circle.fill"
                                    )
                                    .foregroundStyle(theme.text)

                                    Text(
                                        selectedCategory.isEmpty
                                        ? "Select"
                                        : selectedCategory
                                    )
                                    .foregroundStyle(theme.bodyText)

                                    Image(
                                        systemName:
                                            "chevron.down"
                                    )
                                    .foregroundStyle(theme.text)

                                }
                                //   End of stack

                                .tint(theme.text)
                            }

                        }
                        //   End of stack


                        // Difficulty

                        //   Start of stack
                        VStack(
                            alignment: .leading,
                            spacing: 12
                        ) {

                            Text("Difficulty")
                                .font(.title2)

                            Menu {

                                Button("Easy") {

                                    selectedDifficulty =
                                        "Easy"
                                }

                                Button("Hard") {

                                    selectedDifficulty =
                                        "Hard"
                                }

                            } label: {

                                //   Start of stack
                                HStack {

                                    Image(
                                        systemName:
                                            "star.circle.fill"
                                    )
                                    .foregroundStyle(theme.text)

                                    Text(
                                        selectedDifficulty.isEmpty
                                        ? "Select"
                                        : selectedDifficulty
                                    )
                                    .foregroundStyle(theme.bodyText)

                                    Image(
                                        systemName:
                                            "chevron.down"
                                    )
                                    .foregroundStyle(theme.text)

                                }
                                //   End of stack

                                .tint(theme.text)
                            }

                        }
                        //   End of stack

                    }
                    //   End of stack

                    .padding(.horizontal, 25)


                    //  Add Question Buttons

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
                            .foregroundStyle(theme.bodyText)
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
                            .foregroundStyle(theme.bodyText)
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
                            .foregroundStyle(theme.bodyText)
                        }

                    }
                    //   End of stack

                    .buttonStyle(.plain)
                    .font(.system(size: 14))
                    .padding(.horizontal, 15)
                    .padding(.vertical, 12)
                    .background(theme.rowHighlight)
                    .clipShape(Capsule())


                    //  Questions

                    ForEach(
                        questions.indices,
                        id: \.self
                    ) { index in

                        //   Start of stack
                        VStack(
                            alignment: .leading,
                            spacing: 12
                        ) {

                            // Question number

                            //   Start of stack
                            HStack {

                                Text("Question \(index + 1):")
                                    .font(.headline)

                                Spacer()

                                if questions[index].type == .input {

                                    Text("Input question")
                                        .font(.caption)
                                }

                            }
                            //   End of stack


                            // Question text
                            TextField("Question", text: $questions[index].question, prompt: Text("Question").foregroundStyle(theme.secondaryText))
                                .foregroundStyle(theme.bodyText)
                                .tint(theme.text)
                                .padding()
                                .background(theme.background)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(theme.textFieldBorder, lineWidth: 1)
                                }


                            //  MCQ Questions

                            if questions[index].type == .mcq {

                                Text("Answers:")
                                    .font(.subheadline)

                                //   Start of stack
                                VStack(spacing: 8) {

                                    ForEach(
                                        questions[index].answers.indices,
                                        id: \.self
                                    ) { optionIndex in

                                        //   Start of stack
                                        HStack {

                                            TextField(
                                                "Answer \(optionIndex + 1)",
                                                text:
                                                    $questions[index]
                                                    .answers[optionIndex]
                                            )
                                            .padding(8)
                                            .background(theme.background)


                                            // Selects the correct answer
                                            Button {

                                                questions[index]
                                                    .correctAnswer =
                                                    optionIndex

                                            } label: {

                                                Image(
                                                    systemName:
                                                        questions[index]
                                                        .correctAnswer ==
                                                        optionIndex
                                                        ? "largecircle.fill.circle"
                                                        : "circle"
                                                )
                                                .foregroundStyle(
                                                    theme.primary
                                                )
                                            }

                                        }
                                        //   End of stack
                                    }

                                }
                                //   End of stack
                            }


                            //  MAQ Questions

                            else if questions[index].type == .maq {

                                Text("Answers:")
                                    .font(.subheadline)

                                //   Start of stack
                                VStack(spacing: 8) {

                                    ForEach(
                                        questions[index].answers.indices,
                                        id: \.self
                                    ) { optionIndex in

                                        //   Start of stack
                                        HStack {

                                            TextField(
                                                "Answer \(optionIndex + 1)",
                                                text:
                                                    $questions[index]
                                                    .answers[optionIndex]
                                            )
                                            .padding(8)
                                            .background(theme.background)


                                            // Selects multiple answers
                                            Button {

                                                if questions[index]
                                                    .correctAnswers
                                                    .contains(optionIndex) {

                                                    questions[index]
                                                        .correctAnswers
                                                        .remove(optionIndex)

                                                } else {

                                                    questions[index]
                                                        .correctAnswers
                                                        .insert(optionIndex)
                                                }

                                            } label: {

                                                Image(
                                                    systemName:
                                                        questions[index]
                                                        .correctAnswers
                                                        .contains(optionIndex)
                                                        ? "checkmark.square.fill"
                                                        : "square"
                                                )
                                                .foregroundStyle(
                                                    theme.primary
                                                )
                                            }

                                        }
                                        //   End of stack
                                    }

                                }
                                //   End of stack
                            }


                            //  Input Questions

                            else if questions[index].type == .input {

                                Text("Correct answer:")
                                    .font(.subheadline)

                                TextField(
                                    "Answer",
                                    text:
                                        $questions[index].correctText
                                )
                                .padding(10)
                                .background(theme.background)

                                Toggle(
                                    "Open Answer",
                                    isOn:
                                        $questions[index].openAnswer
                                )
                                .tint(theme.primary)
                            }

                        }
                        //   End of stack

                        .padding()
                        .background(
                            theme.surface
                        )
                        .clipShape(
                            RoundedRectangle(cornerRadius: 12)
                        )
                        .padding(.horizontal, 20)
                    }


                    //  Timer and Save Buttons

                    //   Start of stack
                    VStack(spacing: 15) {

                        //   Start of stack
                        HStack {

                            Text("Set Timer")
                                .font(.title3)

                            Spacer()

                            if timerEnabled {

                                //   Start of stack
                                HStack(spacing: 5) {

                                    Text("\(timerValue)")
                                        .font(
                                            .system(size: 30)
                                        )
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


                            // Enables or disables the timer
                            Toggle(
                                "",
                                isOn: $timerEnabled
                            )
                            .labelsHidden()
                            .fixedSize()
                            .tint(theme.primary)

                        }
                        //   End of stack

                        .padding(.vertical, 10)


                        Divider()
                            .overlay(theme.border)


                        //   Start of stack
                        HStack(spacing: 15) {

                            // Save button
                            Button {

                                showSaveConfirmation = true

                            } label: {

                                Text("Save")
                                    .font(.title3)
                                    .foregroundStyle(theme.buttonText)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 18)
                                    .background(theme.primary)
                                    .clipShape(Capsule())
                            }


                            // Sends the quiz for admin approval
                            Button {

                                Task {

                                    await sendForApproval()
                                }

                            } label: {

                                Text(
                                    isSubmitting
                                    ? "Sending..."
                                    : "Send for Approval"
                                )
                                .font(.title3)
                                .foregroundStyle(theme.buttonText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(theme.primary)
                                .clipShape(Capsule())
                            }
                            .disabled(
                                isSubmitting ||
                                submissionSuccessful
                            )

                        }
                        //   End of stack


                        Divider()
                            .overlay(theme.border)

                    }
                    //   End of stack

                    .padding(.horizontal, 20)

                }
                //   End of stack

                .foregroundStyle(theme.bodyText)
                .padding(.bottom, 30)

            }

            // Prevents interaction with the page
            // while a popup is displayed
            .disabled(
                showSaveConfirmation ||
                showSavedPopup ||
                showSubmissionAlert ||
                isSubmitting
            )


            // Displays the custom quiz popups
            quizPopups

        }
        //   End of stack
        
        .tint(theme.text)
        .hideCustomTabBar()

        // Loads the player's saved draft
        .onAppear {

            if !didLoadDraft {

                didLoadDraft = true
                loadSavedQuiz()
            }
        }


        // Opens the AI chatbot
        .sheet(isPresented: $showAIChatbot) {

            AIChatBot { newQuestion in

                questions.append(
                    contentsOf: newQuestion
                )
            }
        }
    }
}


#Preview {
    CreatingAQuiz()
        .environment(ThemeViewModel())
        .environment(TabBarViewModel())
}
