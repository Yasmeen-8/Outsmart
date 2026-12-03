/*
 
 HStack{
     VStack{
         //PLAY NOW
         Button(){
             //Take to the page that the play now button should take to
         } label: {
             VStack{
                 Text("⚡")
                     .font(.title)
                 Text("Play Now")
                     .font(.headline)
             }
         }
         .buttonStyle(PlayButtonStyle(backgroundColor: AppColors.lightBlue))
         
         // PLAY A PRIVATE GAME
         Button(){
             //Take to the page that the play now button should take to
         } label: {
             VStack{
                 Text("👥")
                     .font(.title)
                 Text("Private Game")
                     .font(.headline)
             }
         }
         .buttonStyle(PlayButtonStyle(backgroundColor: AppColors.lightRed))
         
         //TOURNAMENTS
         Button(){
             //Take to the page that the play now button should take to
         } label: {
             VStack{
                 Text("🏅")
                     .font(.title)
                 Text("Tournaments")
                     .font(.headline)
             }
         }
         .buttonStyle(PlayButtonStyle(backgroundColor: AppColors.lightBlue))
         
     }//End of Vstack for the first column of buttons
     
     VStack{
         // PLAY SOLO
         Button(){
             //Take to the page that the play solo button should take to
         } label: {
             VStack{
                 Text("🎮")
                     .font(.title)
                 Text("Play Solo")
                     .font(.headline)
             }
         }
         .buttonStyle(PlayButtonStyle(backgroundColor: AppColors.lightRed))
         
         // PLAY A RANDOM GAME
         Button(){
             //Take to the page that the play now button should take to
         } label: {
             VStack{
                 Text("🎲")
                     .font(.title)
                 Text("Join a random Game")
                     .font(.headline)
             }
         }
         .buttonStyle(PlayButtonStyle(backgroundColor: AppColors.lightBlue))
         
         // CREATE A QUIZ
         Button(){
             //Take to the page that the play now button should take to
         } label: {
             VStack{
                 Text("📚")
                     .font(.title)
                 Text("Create a Quiz")
                     .font(.headline)
             }
         }
         .buttonStyle(PlayButtonStyle(backgroundColor: AppColors.lightRed))
     }
 }//End of Vstack for the 2nd column of buttons
}.padding()
 
 */
