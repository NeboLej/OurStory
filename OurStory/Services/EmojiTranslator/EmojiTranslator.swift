//
//  EmojiTranslator.swift
//  OurStory
//
//  Created by Nebo on 21.12.2026.
//

import Foundation

/// Coordinates tokenization, dictionary matching, negation and output.
struct EmojiTranslator {
    private let lexicons: any EmojiLexiconProviding
    private let tokenizer: any EmojiTokenizing

    init(
        lexicons: any EmojiLexiconProviding = BundleEmojiLexicons.shared,
        tokenizer: any EmojiTokenizing = NaturalLanguageEmojiTokenizer()
    ) {
        self.lexicons = lexicons
        self.tokenizer = tokenizer
    }

    var isAvailable: Bool {
        EmojiLanguage.allCases.allSatisfy { lexicons.lexicon(for: $0) != nil }
    }

    func translate(_ text: String) -> String {
        guard !text.isEmpty else { return "" }
        let tokens = tokenizer.tokens(in: text)
        var formatter = EmojiOutputFormatter()
        var cursor = text.startIndex
        var position = 0

        while position < tokens.count {
            let token = tokens[position]
            formatter.appendIgnoredText(text[cursor..<token.range.lowerBound])
            formatter.beginToken(token)

            let lexicon = token.language.flatMap { lexicons.lexicon(for: $0) }
            let match = lexicon.flatMap { usableMatch(at: position, tokens: tokens, text: text, lexicon: $0) }
            if let match {
                formatter.appendEmoji(match.phrase.emoji)
                cursor = tokens[match.end].range.upperBound
                position = match.end + 1
            } else if let language = token.language,
                      language.negations.contains(token.word),
                      position + 1 < tokens.count,
                      tokens[position + 1].language == language,
                      !language.negationExceptions.contains(tokens[position + 1].word),
                      token.isAdjacent(to: tokens[position + 1], in: text),
                      let lexicon,
                      usableMatch(at: position + 1, tokens: tokens, text: text, lexicon: lexicon) != nil {
                formatter.appendEmoji("🚫", countsAsTranslation: false)
                cursor = token.range.upperBound
                position += 1
            } else {
                formatter.appendIgnoredText(text[token.range])
                cursor = token.range.upperBound
                position += 1
            }
        }
        formatter.appendIgnoredText(text[cursor..<text.endIndex])
        return formatter.output
    }

    private func usableMatch(
        at position: Int,
        tokens: [EmojiToken],
        text: String,
        lexicon: any EmojiMatching
    ) -> EmojiMatch? {
        guard let match = lexicon.bestMatch(startingAt: position, tokens: tokens, text: text) else { return nil }
        if match.end == position,
           tokens[position].language?.standaloneFunctionWords.contains(tokens[position].word) == true {
            return nil
        }
        return match
    }
}
