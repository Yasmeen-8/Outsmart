//
//  CustomColors.swift
//  Outsmart
//
//  Created by Zaherah Kadhem on BP-36-201-16 on 01/12/2026.
//  This file is for storing all the custom colors of the app
//  This allows us to reuse the same colors in different screens across different screens

import Foundation
import SwiftUI


//  Custom color extension to convert hex values into its corresponding RGB components

extension Color {
    
    init(hex: String){
        let scanner = Scanner(string: hex)
        _ = scanner.scanString("#")
        
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        
        let red = Double((rgb >> 16) & 0xFF) / 255.0
        let green = Double((rgb >> 8) & 0xFF) / 255.0
        let blue = Double(rgb & 0xFF) / 255.0
        
        self.init(red: red, green: green, blue: blue)
    }
}



struct AppColors {
    
    //  User side related colors
    
    static let lightBeige = Color(hex: "#FDF3E4")
    
    static let darkRed = Color(hex: "#9B1D1D")
    
    static let lightBlue = Color(hex: "#A5DBFF")
    
    static let darkerBlue = Color(hex: "#8CCAF3")
    
    static let lightRed = Color(hex: "#FF7664")
        
    static let pastelGreen = Color(hex: "#97F4AE")
    
    static let pastelRed = Color(hex: "#FFD4D5")
    
    //  Admin side related colors
    
    static let darkPink = Color(hex: "#A17979")
    
    static let pink = Color(hex: "#ECC6C6")
    
    static let grayishPurple = Color(hex: "#898DC5")
    
    static let darkBeige = Color(hex: "#E2D5C0")
    
    static let pastelBlue = Color(hex: "#CEEAFC")
    
}
