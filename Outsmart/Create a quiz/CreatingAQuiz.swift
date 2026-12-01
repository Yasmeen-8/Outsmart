//
//  CreatingAQuiz.swift
//  Outsmart
//
//  Created by BP-36-201-16 on 01/12/2026.
//

import SwiftUI

struct CreatingAQuiz: View {
    var body: some View {
        VStack{
            HStack{
                Image(systemName: "chevron.backward")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 180)
                    .frame(alignment: .center)
                    .padding(20)
               
                
                Text("Create a quiz")
                    .multilineTextAlignment(.center)
                    .font(.title)
                    .padding(20)
                
                Image(systemName: "brain.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 43, height: 100)
                    .padding()
            }
            
            VStack(alignment: .leading, spacing: 6){
                Text("Title")
                    .font(.headline)
            
            }
            Spacer()
        }
        .ignoresSafeArea(edges: .top)
    }
}

#Preview {
    CreatingAQuiz()
}
