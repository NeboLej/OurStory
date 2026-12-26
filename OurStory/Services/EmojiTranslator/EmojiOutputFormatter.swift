//
//  EmojiOutputFormatter.swift
//  OurStory
//
//  Created by Nebo on 21.12.2026.
//

import Foundation

/// Preserves line breaks and sentence punctuation only for translated sentences.
struct EmojiOutputFormatter {
    private(set) var output = ""
    private var sentenceHasEmoji = false
    private var sentenceEnded = false

    mutating func appendIgnoredText(_ text: Substring) {
        for character in text {
            if character.isNewline {
                output.append(character)
            } else if ".!?…".contains(character) {
                if sentenceHasEmoji { output.append(character) }
                sentenceEnded = true
            }
        }
    }

    mutating func beginToken(_ token: EmojiToken) {
        if sentenceEnded && token.word.contains(where: { $0.isLetter || $0.isNumber }) {
            sentenceHasEmoji = false
            sentenceEnded = false
        }
    }

    mutating func appendEmoji(_ emoji: String, countsAsTranslation: Bool = true) {
        if let last = output.last, !last.isNewline { output.append(" ") }
        output += emoji
        if countsAsTranslation { sentenceHasEmoji = true }
    }
}
