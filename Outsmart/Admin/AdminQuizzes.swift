//
//  AdminQuizzes.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//

import SwiftUI
import AppIntents
import FirebaseCore


struct AdminQuizzes: View {
    
    //   Variables
    
    @State private var showCreatingQuiz = false
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var previewQuiz: AdminQuizItem? = nil
    
    @State private var searchText = ""
    @State private var showDeleteAlert = false
    @State private var selectedQuiz: AdminQuizItem? = nil

    // Stores the quiz selected for editing
    @State private var editingQuiz: AdminQuizItem? = nil
    
    // Stores quizzes retrieved from Firebase
    @State private var quizzes: [AdminQuizItem] = []

    // Firebase quiz service
    private let quizService = QuizService()

    // Error message
    @State private var errorMessage = ""
    @State private var showError = false
    
    //  Functions
    
    // Retrieves quizzes from Firebase
    @MainActor
    private func loadQuizzes() async {

        do {
            quizzes = try await quizService.getQuizzes()

        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    //   Returns quizzes matching the search text
    private func searchQuizzes() -> [AdminQuizItem]{
        
        if searchText.isEmpty{
            return quizzes
        }
        
        return quizzes.filter{
            $0.title.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    //   Returns to the Admin Homepage
    private func goBack(){
        dismiss()
    }
    
    // Displays the delete confirmation message
       private func confirmDelete(quiz: AdminQuizItem) {
           selectedQuiz = quiz
           showDeleteAlert = true
       }

    // Deletes the selected quiz from Firebase
    private func deleteQuiz() {

        guard let quiz = selectedQuiz else {
            return
        }

        Task { @MainActor in

            do {
                try await quizService.deleteQuiz(id: quiz.id)

                quizzes.removeAll {
                    $0.id == quiz.id
                }

                selectedQuiz = nil

            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }

       // Opens the Edit Quiz page
       private func editQuiz(quiz: AdminQuizItem) {
           editingQuiz = quiz       }

       // Opens the quiz details page
       private func viewQuiz(quiz: AdminQuizItem) {
           previewQuiz = quiz
       }

       // Opens the Create Quiz page
       private func addQuiz() {
           showCreatingQuiz = true
       }

       // Opens the filter options
       private func filterQuizzes() {
           // Add filter functionality later
       }

    
    //   UI elements
    
    // Creates the red Delete and Edit buttons
       private func redButton(
           title: String,
           action: @escaping () -> Void
       ) -> some View {

           Button(action: action) {

               Text(title)
                   .font(.system(size: 14, weight: .medium))
                   .foregroundColor(.white)
                   .frame(width: 60, height: 30)
                   .background(AppColors.darkRed)
                   .clipShape(Capsule())
           }
       }

       // Creates a row for each quiz
       private func quizRow(quiz: AdminQuizItem) -> some View {

           VStack(spacing: 0) {

               HStack(spacing: 8) {

                   // Quiz information
                   VStack(alignment: .leading, spacing: 5) {

                       Text(quiz.title)
                           .font(.system(size: 15, weight: .semibold))
                           .foregroundColor(.black)
                           .lineLimit(1)

                       Text("\(quiz.questionCount) questions")
                           .font(.system(size: 13))
                           .foregroundColor(.gray)
                   }

                   Spacer(minLength: 5)

                   // Delete button
                   redButton(title: "Delete") {
                       confirmDelete(quiz: quiz)
                   }

                   // Edit button
                   redButton(title: "Edit") {
                       editQuiz(quiz: quiz)
                   }

                   // View quiz details button
                   Button {
                       viewQuiz(quiz: quiz)
                   } label: {

                       Image(systemName: "chevron.right")
                           .font(.system(size: 22))
                           .foregroundColor(.black)
                   }
               }
               .padding(.horizontal, 10)
               .padding(.vertical, 12)

               Divider()
                   .background(Color.gray.opacity(0.4))
           }
       }
    
    
    //   Main UI elements
    
    var body: some View {
        
        VStack(spacing: 15){
            
            //  Header
            
            ZStack{
                
                //   Page title
                Text("Quizzes")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.black)
                
                HStack{
                    
                    //   Back button
                    Button(action: goBack){
                        
                        Image(systemName: "chevron.left")
                            .font(.system(size: 28))
                            .foregroundStyle(.black)
                    }
                    
                    Spacer()
                    
                    
                    //   Filter button
                    Button(action: filterQuizzes){
                        
                        Image(systemName: "line.3.horizontal.decrease")
                            .font(.system(size: 25))
                            .foregroundStyle(.black)
                            .frame(width: 48, height: 48)
                            .background(Color.gray.opacity(0.18))
                            .clipShape(Circle())
                        
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
            
            //  Search bar
            
            HStack{
                
                Spacer()
                
                HStack(spacing: 10){
                    
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 22))
                        .foregroundStyle(.black)
                    
                    TextField("Search Quizzes", text: $searchText)
                        .font(.system(size: 18))
                        .foregroundStyle(.black)
                    
                
                }
                
                .padding(.horizontal, 12)
                .frame(width: 340, height: 45)
                .background(AppColors.darkBeige)
                .clipShape(Capsule())
            }
            
            .padding(.top, 15)
            
            //   Divider
            
            Rectangle()
                .fill(Color.black)
                .frame(height: 1)
            
            //   Quiz list
            ScrollView(showsIndicators: false){
                
                VStack(spacing: 0){
                    
                    ForEach(searchQuizzes()){ quiz in
                        
                        quizRow(quiz: quiz)
                    }
                }
            }
            
            //   Add quiz buttons
            
            HStack{
                
                Button(action: addQuiz){
                    
                    Image(systemName: "plus")
                        .font(.system(size: 25, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(AppColors.darkRed)
                        .clipShape(Circle())
                }
                
                Spacer()
            }
            
            .padding(.leading, 15)
            .padding(.bottom, 10)
        }
        
        .padding(.horizontal, 15)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.lightBeige.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .task {
            await loadQuizzes()
        }

        .fullScreenCover(
            isPresented: $showCreatingQuiz,
            onDismiss: {
                Task {
                    await loadQuizzes()
                }
            }
        ) {
            CreatingAQuizAdmin()
        }
        
        // Opens the selected published quiz
        .fullScreenCover(item: $previewQuiz) { quiz in

            AdminQuizPreview(quiz: quiz)
        }
        
        // Opens the Edit Quiz page
        .fullScreenCover(
            item: $editingQuiz,
            onDismiss: {

                Task {
                    await loadQuizzes()
                }
            }
        ) { quiz in

            AdminEditQuiz(quiz: quiz)
        }
        
        
        //  Delete confirmation
        
        //   Prevents interaction with the page while a popup is open

        .allowsHitTesting(!showDeleteAlert && !showError)

        //   Displays the custom popups

        .overlay {

            if showDeleteAlert {

                CustomPopup(
                    title: "Delete Quiz",
                    message: "Are you sure you want to delete this quiz?",
                    primaryButtonText: "Delete",
                    secondaryButtonText: "Cancel",

                    primaryAction: {
                        showDeleteAlert = false
                        deleteQuiz()
                    },

                    secondaryAction: {
                        showDeleteAlert = false
                        selectedQuiz = nil
                    }
                )

            } else if showError {

                CustomPopup(
                    title: "Error",
                    message: errorMessage,
                    primaryButtonText: "OK",

                    primaryAction: {
                        showError = false
                    }
                )
            }
        }
        
    }
}



#Preview {
    if FirebaseApp.app() == nil {
        FirebaseApp.configure()
    }

    return AdminQuizzes()
        .environment(ThemeViewModel())
}
