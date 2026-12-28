

import SwiftUI


var question = "Question text"


struct QuestionPage: View {
    var body: some View {
        Text("QuestionPage")
    }
}//End of main Question

struct LoadingQuiz: View{
    @Binding var currentStep: Int
    var body: some View{
        Text("")
        }
    }//END OF Quiz Loading



#Preview {
    QuestionPage()
}
