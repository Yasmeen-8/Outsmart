//
//  AdminHome.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-15 on 24/12/2026.
//

import SwiftUI

struct AdminHome: View {
    
    //  Connecting AdminQuizzes with AdminHome
    
    @State private var showQuizzes = false
    
    @State private var showQuizRequests = false
    
    @State private var showCategoriesPage = false
    
    @State private var showUsersPage = false
    
    //   Functions
    
    //   Creates a statistics card with *temporary values*
    
    private func statisticsCard(title: String) -> some View {

          VStack(alignment: .leading) {

              HStack(spacing: 5) {

                  Text(title)
                      .font(.system(size: 12, weight: .semibold))
                      .foregroundColor(.white)
                      .lineLimit(1)
                      .minimumScaleFactor(0.7)

                  Spacer(minLength: 0)

                  Image(systemName: "star.circle")
                      .font(.system(size: 20))
                      .foregroundColor(.gray)
                      .frame(width: 35, height: 25)
                      .background(Color.white)
                      .clipShape(Capsule())
              }

              Spacer()

              HStack {

                  // Temporary statistics number
                  Text("7,932")
                      .font(.system(size: 14, weight: .semibold))

                  Spacer()

                  // Temporary statistics percentage
                  Text("+15.0%")
                      .font(.system(size: 13, weight: .semibold))
              }
              .foregroundColor(.white)
          }
          .padding(12)
          .frame(maxWidth: .infinity)
          .frame(height: 95)
          .background(AppColors.darkPink)
          .clipShape(RoundedRectangle(cornerRadius: 20))
      }


      // Creates a reusable admin menu row
      private func adminRow(
          title: String,
          icon: String,
          backgroundColor: Color,
          action: @escaping () -> Void
      ) -> some View {

          HStack(spacing: 10) {

              // Menu icon
              Image(systemName: icon)
                  .font(.system(size: 20))
                  .foregroundColor(AppColors.darkRed)
                  .frame(width: 25)

              // Menu title
              Text(title)
                  .font(.system(size: 17, weight: .semibold))
                  .foregroundColor(.black)
                  .lineLimit(1)
                  .minimumScaleFactor(0.7)

              Spacer(minLength: 5)

              // Enter button
              Button(action: action) {

                  Text("Enter")
                      .font(.system(size: 16, weight: .medium))
                      .foregroundColor(.white)
                      .frame(width: 75, height: 28)
                      .background(AppColors.darkRed)
                      .clipShape(Capsule())
              }
          }
          .padding(.horizontal, 12)
          .frame(height: 52)
          .background(backgroundColor)
          .clipShape(RoundedRectangle(cornerRadius: 10))
      }


      // Button functions

      private func openNotifications() {
          // Add notification functionality later
      }

      private func openQuizRequests() {
          showQuizRequests = true
      }

      private func openCategories() {
          showCategoriesPage = true
          
      }

      private func openQuizzes() {
          showQuizzes = true
      }

      private func openReports() {
          // Open Reports and Feedback page later
      }

      private func openUsers() {
          showUsersPage = true
      }

      private func logout() {
          // Add logout functionality later
      }
    
    var body: some View {
        
        NavigationStack {
        ScrollView(showsIndicators: false){
            
            VStack(spacing: 25){
                
                
                //   Welcome header
                
                HStack{
                    
                    Text("Welcome, Admin")
                        .font(.system(size: 35, weight: .bold))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .foregroundStyle(.black)
                    
                    Spacer()
                    
                    //   Notification Button
                    
                    Button{
                        
                        //   *Add notification functionlaity later*
                    } label: {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(AppColors.darkRed)
                    }
                }
                
                .padding(.top, 30)
                
                //   Statistics
                
                VStack(spacing: 12){
                    
                    //   First row of statistics
                    HStack(spacing: 12){
                        
                        statisticsCard(title: "Users")
                        statisticsCard(title: "Quizzes hosted")
                    }
                    
                    //   Second row of statistics
                    HStack(spacing: 12){
                        
                        statisticsCard(title: "Quiz requests")
                        statisticsCard(title: "Quizzes played")
                    }
                }
                
                //   Admin Menu
                
                VStack(spacing: 15){
                    
                    //   Quiz requests
                    adminRow(
                        title: "Quiz Requests",
                        icon: "star.circle",
                        backgroundColor: AppColors.pink,
                        action: openQuizRequests
                    )
                    
                    //   Categories
                    adminRow(title: "Categories",
                             icon: "star.circle",
                             backgroundColor: AppColors.darkPink,
                             action: openCategories
                    )
                    
                    //   Quizzes
                    adminRow(title: "quizzes",
                             icon: "star.circle",
                             backgroundColor: AppColors.pink,
                             action: openQuizzes
                    )
                    
                    //   Reports abd feedback
                    
                    adminRow(title: "Reports & Feedback",
                             icon: "star.circle",
                             backgroundColor: AppColors.darkPink,
                             action: openReports
                    )
                    
                    //   Users
                    adminRow(title: "Users",
                             icon: "person.3.fill",
                             backgroundColor: AppColors.pink,
                             action: openUsers
                    )
                }
                
                .padding(.top, 10)
                
                //   Log out Button
                
                Button(action: logout){
                    
                    Text("Log out")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 180, height: 50)
                        .background(AppColors.darkRed)
                        .clipShape(Capsule())
                }
                
                .padding(.top, 5)
                .padding(.bottom, 15)
            }
            
            .padding(18)
            .background(AppColors.lightBeige)
            .clipShape(RoundedRectangle(cornerRadius: 40))
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
        }
        
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.lightBeige.ignoresSafeArea())
        
        .fullScreenCover(isPresented: $showQuizzes){
            AdminQuizzes()
        }
        
        .fullScreenCover(isPresented: $showQuizRequests) {
            AdminQuizRequests()
        }
        
        //   Categories and Users are pushed so they get a back button
        .navigationDestination(isPresented: $showCategoriesPage) {
            AdminCategory()
        }
        
        .navigationDestination(isPresented: $showUsersPage) {
            AdminUsers()
        }
        }
    }
}

#Preview {
    AdminHome()
        .environment(ThemeViewModel())
}
