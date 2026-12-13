//
//  QuestionPage.swift
//  Outsmart
//
//  Created by BP-36-201-06 on 13/12/2026.
//

import SwiftUI


var question = "Question text"

// Questions could be in a json file format with each question in one line with the answers for the question and it indicate which iteration is the answer for the question, the system is supposed to be able to loop throw the json file after making it into an array

// after getting the array the quiz goes on one by one by reading the array as it gets by, getting the data to fill the array from the json file,

// when the answer is given by a player it writes it down and stores it, here it can also caluclate the score the player is collecting,

// after all the questions were done, the page takes the score and displays it in the results page.

// this will need 3 structures for the questions and the json file would have the mentions of the last comment

// Array will contain the number of the question first it checks if the question is 1 : multiple choice with one answer or
//  question is 2 : multiple choice with more than one answer
//  question is 3 : it has an input

// the system will check the input in different capitalizations and it wont be cap related cause it shouldnt matter

// Json contains , Question, Answers, Correct answer, type of question as a number,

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
