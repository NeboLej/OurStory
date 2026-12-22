import Foundation

@MainActor
@Observable
final class MemoriesScreenStore: BaseStore {

    private struct CachedMemory {
        let note: Note
        let memory: Memory
    }

    @ObservationIgnored private var cachedMemories: [MemoryPeriod: CachedMemory] = [:]
    private let emojiTranslator = EmojiTranslator()

    var state: MemoriesScreenState {
        MemoriesScreenState(memories: memories())
    }

    func memories(on date: Date = .now) -> [Memory] {
        let calendar = Calendar.current
        let periods: [(MemoryPeriod, Calendar.Component, Int)] = [
            (.week, .day, -7),
            (.month, .month, -1),
            (.twoMonths, .month, -2),
            (.threeMonths, .month, -3),
            (.sixMonths, .month, -6)
        ]
        let notesByDate = appStore.notesByDate
        var result: [MemoryPeriod: [Note]] = [:]

        for (period, component, value) in periods {
            if let target = calendar.date(byAdding: component, value: value, to: date) {
                result[period] = notesByDate[BaseDate(date: target)] ?? []
            } else {
                result[period] = []
            }
        }

        if let earliestDate = appStore.allNotes.map(\.date).min() {
            let years = calendar.component(.year, from: date) - calendar.component(.year, from: earliestDate)
            if years > 0 {
                for year in 1...years {
                    if let target = calendar.date(byAdding: .year, value: -year, to: date) {
                        result[.years(year)] = notesByDate[BaseDate(date: target)] ?? []
                    } else {
                        result[.years(year)] = []
                    }
                }
            }
        }

        let selected = result.compactMap { period, notes -> (MemoryPeriod, Note)? in
            guard let note = notes.max(by: isLowerPriority) else { return nil }
            return (period, note)
        }.sorted { $0.0.priority < $1.0.priority }

        var updatedCache: [MemoryPeriod: CachedMemory] = [:]
        let memories = selected.map { period, note in
            let memory: Memory
            if let cached = cachedMemories[period], cached.note == note {
                memory = cached.memory
            } else {
                memory = Memory(period: period, note: note, gameCase: gameCase(for: note))
            }
            updatedCache[period] = CachedMemory(note: note, memory: memory)
            return memory
        }
        cachedMemories = updatedCache
        return memories
//        return getTmpMock()
    }

    private func isLowerPriority(_ lhs: Note, _ rhs: Note) -> Bool {
        if lhs.friends.count != rhs.friends.count {
            return lhs.friends.count < rhs.friends.count
        }
        if (lhs.owner != nil) != (rhs.owner != nil) {
            return lhs.owner == nil
        }
        if lhs.text.count != rhs.text.count {
            return lhs.text.count < rhs.text.count
        }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private func gameCase(for note: Note) -> MemoryGamePriview {
        if Int.random(in: 0..<4) == 0 {
            let emoji = emojiTranslator.translate(note.text)
            let emojiCount = emoji.filter { !$0.isWhitespace && !".!?…".contains($0) }.count
            if (4...15).contains(emojiCount) {
                return .emojiStory(emoji)
            }
        }
        return .fragment(fragment(from: note.text))
    }

    private func fragment(from text: String) -> String {
        let pattern = #"[^.!?…]+[.!?…]*"#
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return text }
        let range = NSRange(text.startIndex..., in: text)
        let sentences = expression.matches(in: text, range: range).compactMap { match -> String? in
            guard let range = Range(match.range, in: text) else { return nil }
            let sentence = text[range].trimmingCharacters(in: .whitespacesAndNewlines)
            return sentence.isEmpty ? nil : sentence
        }

        let longEnough = sentences.enumerated().filter { $0.element.count >= 20 }
        let preferredLength = longEnough.filter { $0.element.count <= 140 }
        let candidates = preferredLength.isEmpty ? longEnough : preferredLength
        let sentence: String
        if candidates.isEmpty {
            sentence = sentences.randomElement() ?? text.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            // Give the latter two thirds a modest weight while retaining a chance for every sentence.
            let weighted = candidates.flatMap { candidate in
                Array(repeating: candidate.element, count: candidate.offset * 3 >= sentences.count ? 2 : 1)
            }
            sentence = weighted.randomElement() ?? text
        }
        return truncateFragment(sentence)
    }

    private func truncateFragment(_ sentence: String) -> String {
        guard sentence.count > 60 else { return sentence }
        let limit = sentence.index(sentence.startIndex, offsetBy: 60)
        let boundary = sentence[..<limit].lastIndex(where: \.isWhitespace)
            ?? sentence[limit...].firstIndex(where: \.isWhitespace)
            ?? sentence.endIndex
        let fragment = sentence[..<boundary].trimmingCharacters(in: .whitespacesAndNewlines)
        return fragment + "…"
    }

    func send(_ action: MemoriesScreenAction) {
        switch action {
        case .refresh: break
        case .openNotesByDate(let date):
            appStore.send(.toNotesList(title: date.toReadable1(), filter: .byDate(BaseDate(date: date))))
        }
    }
    
    let calendar = Calendar.current
    let date = Date.now
    func getTmpMock() -> [Memory] {
        [
            Memory(
                period: .sixMonths,
                note: Note(
                    title: "Особенный день",
                    date: calendar.date(byAdding: .month, value: -6, to: date) ?? date,
                    text: "Провели весь день вместе и сделали много фотографий jasd jasnd knaskjd jasndjk ansdj ajsdn asbdhas bdhasdkjnas dbahsb dahbsd hasdnjsa ndjhasbd habshjd ajksdn asbdh abjhdaksnd jsdajhsb dajsndkj asdjna kjsdajsn dhabshjd akjsdn ajsnda shjbd ajnsd kjan asn djnals dasbd jhabskjdb ahsdb aksbdj abskdka sydbausb dilausd nasdu   sanjd adjnaskjd janskdjn asjdn ahsdba sbdhasj da msdl dlkamsd jnasd kjnskd nakjsdn hbdja bsda jksdlals mdn jdah nsd.",
                    friends: [],//[Friend.mock[0], Friend.mock[1], Friend.mock[2]],
                    owner: Friend.mock.first!
                ),
                gameCase: .fragment("сделали много фотографий")
            ),
            
        Memory(
            period: .week,
            note: Note(
                title: "Прогулка в парке",
                date: calendar.date(byAdding: .day, value: -7, to: date) ?? date,
                text: "Гуляли в парке, пили кофе и обсуждали планы на лето.",
                friends: [Friend.mock.first!]
            ),
            gameCase: .emojiStory("😇😔☸️\n💔⛎💙🏒🥋\n🛝")
        ),
//        Memory(
//            period: .month,
//            note: Note(
//                title: "Вечер с друзьями",
//                date: calendar.date(byAdding: .month, value: -1, to: date) ?? date,
//                text: "Собрались вместе, приготовили ужин и играли в настольные игры.",
//                friends: []
//            ),
//            gameCase: .emojiStory("")
//            
//        ),
        Memory(
            period: .threeMonths,
            note: Note(
                title: "Поездка за город",
                date: calendar.date(byAdding: .month, value: -3, to: date) ?? date,
                text: "Устроили небольшое путешествие и встретили закат у озера. Потом было безумие",
                friends: []
            ),
            gameCase: .fragment("Потом было безумие")
        ),

        ]
    }
}
