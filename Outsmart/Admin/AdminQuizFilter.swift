//
//  AdminQuizFilter.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 31/12/2026.
//

import SwiftUI

// Quiz creator filter options
enum AdminQuizCreatorFilter: String, CaseIterable {

    case all = "All"
    case players = "Created by other players"
    case admin = "Created by admin"
}


// Quiz timer filter options
enum AdminQuizTimerFilter: String, CaseIterable {

    case all = "All"
    case timed = "Timed"
    case untimed = "Not timed"
}


// Quiz sorting options
enum AdminQuizSortOption: String, CaseIterable {

    case highestDifficulty = "Difficulty (highest to lowest)"

    case lowestDifficulty = "Difficulty (lowest to highest)"

    case newest = "Newest"
}


// Stores the selected filter options
struct AdminQuizFilters {

    var creator: AdminQuizCreatorFilter = .all

    var difficulties: Set<String> = ["Easy", "Hard"]

    var timer: AdminQuizTimerFilter = .all

    var sort: AdminQuizSortOption = .newest


    // Checks whether filters are being used
    var isFiltering: Bool {

        return creator != .all
            || difficulties != Set(["Easy", "Hard"])
            || timer != .all
            || sort != .newest
    }


    // Applies the selected filters to the quizzes
    func apply(
        to quizzes: [AdminQuizItem],
        playerQuizIDs: Set<String>,
        dates: [String: Date]
    ) -> [AdminQuizItem] {

        let filteredQuizzes = quizzes.filter { quiz in

            // Checks who created the quiz
            let creatorMatches: Bool

            switch creator {

            case .all:

                creatorMatches = true

            case .players:

                creatorMatches = playerQuizIDs.contains(
                    quiz.id
                )

            case .admin:

                creatorMatches = !playerQuizIDs.contains(
                    quiz.id
                )
            }

            // Checks the selected difficulty
            let difficultyMatches = difficulties.contains(
                quiz.difficulty
            )

            // Checks whether the quiz has a timer
            let timerMatches: Bool

            switch timer {

            case .all:

                timerMatches = true

            case .timed:

                timerMatches = quiz.timerEnabled

            case .untimed:

                timerMatches = !quiz.timerEnabled
            }

            return creatorMatches
                && difficultyMatches
                && timerMatches
        }


        // Sorts the filtered quizzes
        return filteredQuizzes.sorted { firstQuiz, secondQuiz in

            let firstDifficulty =
                firstQuiz.difficulty == "Hard" ? 2 : 1

            let secondDifficulty =
                secondQuiz.difficulty == "Hard" ? 2 : 1

            switch sort {

            case .highestDifficulty:

                if firstDifficulty != secondDifficulty {

                    return firstDifficulty > secondDifficulty
                }

            case .lowestDifficulty:

                if firstDifficulty != secondDifficulty {

                    return firstDifficulty < secondDifficulty
                }

            case .newest:

                break
            }

            // Sorts quizzes with the same difficulty by date
            let firstDate = dates[firstQuiz.id] ?? Date.distantPast

            let secondDate = dates[secondQuiz.id] ?? Date.distantPast

            if firstDate != secondDate {

                return firstDate > secondDate
            }

            // Sorts quizzes alphabetically when dates are equal
            let comparison = firstQuiz.title
                .localizedCaseInsensitiveCompare(secondQuiz.title)

            if comparison != .orderedSame {

                return comparison == .orderedAscending
            }

            return firstQuiz.id < secondQuiz.id
        }
    }
}


// Displays the admin quiz filter popup
struct AdminQuizFilterPopup: View {

    @Binding var filters: AdminQuizFilters

    let onClose: () -> Void


    // Changes the selected difficulty
    private func toggleDifficulty(_ difficulty: String) {

        if filters.difficulties.contains(difficulty) {

            filters.difficulties.remove(difficulty)

        } else {

            filters.difficulties.insert(difficulty)
        }
    }


    // Selects or deselects all difficulties
    private func toggleAllDifficulties() {

        if filters.difficulties == Set(["Easy", "Hard"]) {

            filters.difficulties.removeAll()

        } else {

            filters.difficulties = ["Easy", "Hard"]
        }
    }


    // Resets all selected filters
    private func resetFilters() {

        filters = AdminQuizFilters()
    }


    // Creates a selectable radio button row
    private func radioRow(
        title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            //   Start of stack
            HStack {

                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.black)

                Spacer()

                Image(
                    systemName: selected
                        ? "circle.fill"
                        : "circle"
                )
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.black)
            }
            //   End of stack

            .frame(minHeight: 34)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }


    // Creates the difficulty checkbox buttons
    private func difficultyButton(
        title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            //   Start of stack
            HStack(spacing: 6) {

                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.black)

                Image(
                    systemName: selected
                        ? "checkmark.square.fill"
                        : "square"
                )
                .font(.system(size: 24))
                .foregroundStyle(AppColors.darkRed)
            }
            //   End of stack

            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }


    // Creates the section headings
    private func sectionTitle(_ title: String) -> some View {

        Text(title)
            .font(.system(size: 19, weight: .semibold))
            .foregroundStyle(.black)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
    }


    // Creates the reusable popup buttons
    private func popupButton(
        title: String,
        color: Color,
        textColor: Color,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity)
                .frame(height: 43)
                .background(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }


    var body: some View {

        //   Start of stack
        ZStack {

            // Darkens the quizzes page behind the popup
            Color.black.opacity(0.30)
                .ignoresSafeArea()
                .onTapGesture {
                    onClose()
                }


            // Filter popup
            //   Start of stack
            VStack(alignment: .leading, spacing: 15) {

                // Popup header
                //   Start of stack
                HStack {

                    Text("Filter")
                        .font(.system(size: 27, weight: .bold))
                        .foregroundStyle(.black)

                    Spacer()

                    Button(action: onClose) {

                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.gray)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close filters")
                }
                //   End of stack


                ScrollView(showsIndicators: false) {

                    //   Start of stack
                    VStack(alignment: .leading, spacing: 12) {

                        // Creator filter
                        ForEach(
                            AdminQuizCreatorFilter.allCases,
                            id: \.self
                        ) { option in

                            radioRow(
                                title: option.rawValue,
                                selected: filters.creator == option
                            ) {

                                filters.creator = option
                            }
                        }

                        Divider()


                        // Difficulty filter
                        sectionTitle("Difficulty")

                        //   Start of stack
                        HStack {

                            difficultyButton(
                                title: "Easy",
                                selected: filters.difficulties
                                    .contains("Easy")
                            ) {

                                toggleDifficulty("Easy")
                            }

                            Spacer()

                            difficultyButton(
                                title: "Hard",
                                selected: filters.difficulties
                                    .contains("Hard")
                            ) {

                                toggleDifficulty("Hard")
                            }

                            Spacer()

                            difficultyButton(
                                title: "All",
                                selected: filters.difficulties
                                    == Set(["Easy", "Hard"])
                            ) {

                                toggleAllDifficulties()
                            }
                        }
                        //   End of stack

                        Divider()


                        // Timer filter
                        sectionTitle("Timer")

                        ForEach(
                            AdminQuizTimerFilter.allCases,
                            id: \.self
                        ) { option in

                            radioRow(
                                title: option.rawValue,
                                selected: filters.timer == option
                            ) {

                                filters.timer = option
                            }
                        }

                        Divider()


                        // Sorting options
                        sectionTitle("Sort by")

                        ForEach(
                            AdminQuizSortOption.allCases,
                            id: \.self
                        ) { option in

                            radioRow(
                                title: option.rawValue,
                                selected: filters.sort == option
                            ) {

                                filters.sort = option
                            }
                        }
                    }
                    //   End of stack
                }
                .frame(maxHeight: 490)


                // Reset and Done buttons
                //   Start of stack
                HStack(spacing: 15) {

                    popupButton(
                        title: "Reset",
                        color: AppColors.lightBlue,
                        textColor: .black,
                        action: resetFilters
                    )

                    popupButton(
                        title: "Done",
                        color: AppColors.darkRed,
                        textColor: .white,
                        action: onClose
                    )
                }
                //   End of stack
            }
            //   End of stack

            .padding(22)
            .frame(maxWidth: 340)
            .background(.white)
            .clipShape(
                RoundedRectangle(cornerRadius: 35)
            )
            .shadow(
                color: .black.opacity(0.15),
                radius: 20,
                y: 10
            )
            .padding(20)
        }
        //   End of stack
    }
}


#Preview {

    @Previewable @State var filters = AdminQuizFilters()

    AdminQuizFilterPopup(
        filters: $filters,
        onClose: {}
    )
}
