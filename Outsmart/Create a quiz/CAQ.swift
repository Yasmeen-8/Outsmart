//
//  CAQ.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-224-09 on 03/12/2026.
//

import Foundation
import SwiftUI

// Question Types

enum QuestionType: String, Codable {
case mcq
case input
case maq
}

// Question Structure

struct QuizQuestion: Identifiable, Codable {
var id = UUID()

var type: QuestionType
var question = ""

var answers = ["", "", ""]

// MCQ
var correctAnswer = 0

// MAQ
var correctAnswers: Set<Int> = []

// Input
var correctText = ""
var openAnswer = false
}
