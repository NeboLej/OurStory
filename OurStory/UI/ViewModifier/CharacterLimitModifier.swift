//
//  CharacterLimitModifier.swift
//  OurStory
//
//  Created by Nebo on 23.12.2026.
//

import SwiftUI


private struct CharacterLimitModifier: ViewModifier {
    @Binding var text: String
    let limit: Int

    func body(content: Content) -> some View {
        content.onChange(of: text) {
            if text.count > limit {
                text = String(text.prefix(limit))
            }
        }
    }
}
extension View {
    func characterLimit(_ limit: Int, text: Binding<String>) -> some View {
        modifier(CharacterLimitModifier(text: text, limit: limit))
    }
}

