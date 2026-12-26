//
//  EmojiTokenizing.swift
//  OurStory
//
//  Created by Nebo on 21.12.2026.
//

import Foundation
import NaturalLanguage

protocol EmojiTokenizing {
    func tokens(in text: String) -> [EmojiToken]
}

struct NaturalLanguageEmojiTokenizer: EmojiTokenizing {
    func tokens(in text: String) -> [EmojiToken] {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        var tokens: [EmojiToken] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let word = String(text[range])
                .lowercased()
                .replacingOccurrences(of: "ё", with: "е")
                .replacingOccurrences(of: "’", with: "'")
            tokens.append(EmojiToken(range: range, word: word, language: EmojiLanguage.detect(in: word)))
            return true
        }
        return tokens
    }
}
