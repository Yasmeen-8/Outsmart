//
//  AdaptiveLayout.swift
//  Outsmart
//
//  Created by Zahraa on 31/12/2026.
//

import SwiftUI

enum AdaptiveLayout {

    // Content widths
    static let contentMaxWidth: CGFloat = 700
    static let wideContentMaxWidth: CGFloat = 900

    // Spacing
    static let horizontalPadding: CGFloat = 25
    static let sectionSpacing: CGFloat = 25
    static let itemSpacing: CGFloat = 10

    // Shared dimensions
    static let cornerRadius: CGFloat = 15
    static let minimumButtonHeight: CGFloat = 44
    
    static func scale(horizontal: UserInterfaceSizeClass?, vertical: UserInterfaceSizeClass?) -> CGFloat {
        return horizontal == .regular && vertical == .regular ? 1.2 : 1.0
    }
}

struct AdaptiveContentModifier: ViewModifier {

    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, AdaptiveLayout.horizontalPadding)
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

extension View {

    func adaptiveContent(maxWidth: CGFloat = AdaptiveLayout.contentMaxWidth) -> some View {
        modifier(AdaptiveContentModifier(maxWidth: maxWidth))
    }
}
