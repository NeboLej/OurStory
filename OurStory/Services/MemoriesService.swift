import Foundation

@MainActor
protocol MemoriesServiceProtocol: AnyObject {
    var memories: [Memory] { get }
    var isLoading: Bool { get }
    var hasViewedToday: Bool { get }
    var onUpdate: (([Memory]) -> Void)? { get set }

    func markViewed()
    func refresh(notes: [Note])
    func memories(notes: [Note], on date: Date) async -> [Memory]
}

@MainActor
@Observable
final class MemoriesService: MemoriesServiceProtocol {
    private(set) var memories: [Memory] = []
    private(set) var isLoading = true
    private let defaults = UserDefaultsManager()
    private var refreshTask: Task<Void, Never>?
    var onUpdate: (([Memory]) -> Void)?

    var hasViewedToday: Bool {
        guard let date = defaults.memoriesLastViewedDate else { return false }
        return Calendar.current.isDateInToday(date)
    }

    func markViewed() {
        defaults.memoriesLastViewedDate = .now
    }

    func memories(notes: [Note], on date: Date) async -> [Memory] {
        await Task.detached(priority: .utility) {
            MemorySelector(previousMemories: []).memories(notes: notes, on: date)
        }.value
    }

    func refresh(notes: [Note]) {
        refreshTask?.cancel()
        let previousMemories = memories
        let date = Date()
        isLoading = true
        refreshTask = Task {
            let result = await Task.detached(priority: .utility) {
                MemorySelector(previousMemories: previousMemories).memories(notes: notes, on: date)
            }.value
            guard !Task.isCancelled else { return }
            memories = result
            isLoading = false
            onUpdate?(result)
        }
    }
}

private final class MemorySelector {
    private struct CachedMemory {
        let note: Note
        let memory: Memory
    }

    private var cachedMemories: [MemoryPeriod: CachedMemory]
    private let emojiTranslator = EmojiTranslator()

    init(previousMemories: [Memory]) {
        cachedMemories = Dictionary(uniqueKeysWithValues: previousMemories.map {
            ($0.period, CachedMemory(note: $0.note, memory: $0))
        })
    }

    func memories(notes: [Note], on date: Date) -> [Memory] {
        let calendar = Calendar.current
        let periods: [(MemoryPeriod, Calendar.Component, Int)] = [
            (.week, .day, -7),
            (.month, .month, -1),
            (.twoMonths, .month, -2),
            (.threeMonths, .month, -3),
            (.sixMonths, .month, -6)
        ]
        let notesByDate = Dictionary(grouping: notes, by: \.baseDate)
        var result: [MemoryPeriod: [Note]] = [:]

        for (period, component, value) in periods {
            if let target = calendar.date(byAdding: component, value: value, to: date) {
                result[period] = notesByDate[BaseDate(date: target)] ?? []
            } else {
                result[period] = []
            }
        }

        if let earliestDate = notes.map(\.date).min() {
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
        }.sorted { $0.0.priority > $1.0.priority }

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
}
