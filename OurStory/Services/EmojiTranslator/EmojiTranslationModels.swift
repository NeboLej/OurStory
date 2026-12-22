//
//  EmojiTranslationModels.swift
//  OurStory
//
//  Created by Nebo on 21.12.2026.
//

import Foundation

enum EmojiLanguage: CaseIterable, Hashable {
    case russian
    case english

    var resourceName: String {
        switch self {
        case .russian: "emoji-ru"
        case .english: "emoji-en"
        }
    }

    var negations: Set<String> {
        switch self {
        case .russian: ["не"]
        case .english: ["not", "never", "don't", "doesn't", "didn't", "can't", "cannot", "won't", "isn't", "aren't", "wasn't", "weren't"]
        }
    }

    var standaloneFunctionWords: Set<String> {
        switch self {
        case .russian: []
        case .english: ["a", "an", "the", "i", "you", "he", "she", "it", "we", "they",
                        "do", "does", "did", "am", "is", "are", "was", "were", "be", "been",
                        "being", "have", "has", "had", "can", "could", "will", "would",
                        "shall", "should", "may", "might", "must"]
        }
    }

    var negationExceptions: Set<String> {
        switch self {
        case .russian: ["только"]
        case .english: ["only"]
        }
    }

    static func detect(in word: String) -> EmojiLanguage? {
        for scalar in word.unicodeScalars {
            switch scalar.value {
            case 0x0400...0x052F: return .russian
            case 0x0041...0x005A, 0x0061...0x007A, 0x00C0...0x024F: return .english
            default: continue
            }
        }
        return nil
    }
}

struct EmojiToken {
    let range: Range<String.Index>
    let word: String
    let language: EmojiLanguage?

    func isAdjacent(to other: EmojiToken, in text: String) -> Bool {
        let separator = text[range.upperBound..<other.range.lowerBound]
        return !separator.isEmpty && separator.allSatisfy(\.isWhitespace)
            && !separator.contains(where: \.isNewline)
    }
}

struct EmojiPhrase: Decodable {
    let words: [String]
    let emoji: String
    let priority: Int
}

struct EmojiDictionary: Decodable {
    let phrases: [EmojiPhrase]
    let forms: [String: [String]]
}

struct EmojiMatch {
    let end: Int
    let exactCount: Int
    let phrase: EmojiPhrase
}

