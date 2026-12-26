//
//  EmojiLexicon.swift
//  OurStory
//
//  Created by Nebo on 21.12.2026.
//

import Foundation

protocol EmojiMatching {
    func bestMatch(startingAt start: Int, tokens: [EmojiToken], text: String) -> EmojiMatch?
}

protocol EmojiLexiconProviding {
    func lexicon(for language: EmojiLanguage) -> (any EmojiMatching)?
}

final class EmojiLexicon: EmojiMatching {
    private final class Node {
        var children: [String: Node] = [:]
        var phrase: EmojiPhrase?
    }

    private let root = Node()
    private let forms: [String: [String]]

    init(dictionary: EmojiDictionary) {
        forms = dictionary.forms
        for phrase in dictionary.phrases {
            var node = root
            for word in phrase.words {
                if node.children[word] == nil {
                    node.children[word] = Node()
                }
                guard let next = node.children[word] else { continue }
                node = next
            }
            node.phrase = phrase
        }
    }

    func bestMatch(startingAt start: Int, tokens: [EmojiToken], text: String) -> EmojiMatch? {
        var states: [(node: Node, exactCount: Int)] = [(root, 0)]
        var best: EmojiMatch?
        var position = start

        while position < tokens.count && position - start < 8 && !states.isEmpty {
            if position > start && !tokens[position - 1].isAdjacent(to: tokens[position], in: text) {
                break
            }

            let word = tokens[position].word
            let candidates = forms[word] ?? [word]
            var next: [(node: Node, exactCount: Int)] = []
            for state in states {
                for candidate in candidates {
                    guard let child = state.node.children[candidate] else { continue }
                    let exactCount = state.exactCount + (candidate == word ? 1 : 0)
                    next.append((child, exactCount))
                    if let phrase = child.phrase {
                        let match = EmojiMatch(end: position, exactCount: exactCount, phrase: phrase)
                        if isBetter(match, than: best) { best = match }
                    }
                }
            }
            states = next
            position += 1
        }
        return best
    }

    private func isBetter(_ candidate: EmojiMatch, than current: EmojiMatch?) -> Bool {
        guard let current else { return true }
        if candidate.end != current.end { return candidate.end > current.end }
        if candidate.phrase.priority != current.phrase.priority {
            return candidate.phrase.priority < current.phrase.priority
        }
        if candidate.exactCount != current.exactCount { return candidate.exactCount > current.exactCount }
        return candidate.phrase.emoji < current.phrase.emoji
    }
}

/// Loads each bundled dictionary once. A missing language does not prevent
/// the other dictionaries from being used.
final class BundleEmojiLexicons: EmojiLexiconProviding {
    private final class ResourceBundleToken {}
    static let shared = BundleEmojiLexicons()

    private let lexicons: [EmojiLanguage: EmojiLexicon]

    init(bundle: Bundle = Bundle(for: ResourceBundleToken.self)) {
        var loaded: [EmojiLanguage: EmojiLexicon] = [:]
        for language in EmojiLanguage.allCases {
            guard let url = bundle.url(forResource: language.resourceName, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let dictionary = try? JSONDecoder().decode(EmojiDictionary.self, from: data)
            else { continue }
            loaded[language] = EmojiLexicon(dictionary: dictionary)
        }
        lexicons = loaded
    }

    func lexicon(for language: EmojiLanguage) -> (any EmojiMatching)? {
        lexicons[language]
    }
}
