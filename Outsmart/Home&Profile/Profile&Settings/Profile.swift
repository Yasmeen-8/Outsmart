//
//  Profile.swift
//  Outsmart
//
//  Created by Guest User on 01/12/2026.
//

import SwiftUI

struct Profile: View {
    
    var UserName = "name"
    
    
    var body: some View {
        ZStack{
            
            AppColors.lightBeige
                .ignoresSafeArea()
            
            
            VStack{
                Image(systemName: "gearshape")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)
                    .frame(maxWidth: .infinity,alignment: .trailing)
                    .padding(.trailing, 30)
                    .padding(.bottom, -20)
                
                Text(UserName)
                    .font(.title)
                    .fontWeight(.bold)
            }.padding(.top, 20)
                .frame(maxHeight: .infinity, alignment: .top)
            
            
        }//END OF THE Z STACK
    }
}

#Preview {
    Profile()
}
