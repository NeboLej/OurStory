import Foundation

struct MemoryCollection: Identifiable {
    enum Kind: String {
        case onThisDayInPastYears, recentMonth, thisMonth, archive

        func filter(for note: Note) -> NoteFilter {
            switch self {
            case .onThisDayInPastYears, .recentMonth, .thisMonth, .archive:
                return .byDate(note.baseDate)
            }
        }
    }

    let kind: Kind
    let notes: [Note]
    let sharedEmoji: String?
    var id: String { kind.rawValue }

    init(kind: Kind, notes: [Note]) {
        self.kind = kind
        self.notes = notes
        self.sharedEmoji = Self.findSharedEmoji(in: notes)
    }

    private static func findSharedEmoji(in notes: [Note]) -> String? {
        var counts: [String: Int] = [:]
        for note in notes {
            let text = (note.title ?? "") + " " + note.text
            let emojis = Set(text.compactMap { character -> String? in
                let scalars = character.unicodeScalars
                let hasEmojiPresentation = scalars.contains { $0.properties.isEmojiPresentation }
                let hasEmojiVariation = scalars.contains { $0.value == 0xFE0F }
                    && scalars.contains { $0.properties.isEmoji }
                return hasEmojiPresentation || hasEmojiVariation ? String(character) : nil
            })
            for emoji in emojis {
                counts[emoji, default: 0] += 1
            }
        }
        return counts.filter { $0.value >= 2 }
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .first?.key
    }
}

enum MemoriesSelector {
    static func collections(from notes: [Note], on date: Date, calendar: Calendar = .current) -> [MemoryCollection] {
        let today = calendar.startOfDay(for: date)
        let current = calendar.dateComponents([.year, .month, .day], from: today)
        let past = notes.filter { $0.date < today }.sorted {
            if $0.date != $1.date { return $0.date > $1.date }
            return $0.id.uuidString < $1.id.uuidString
        }
        let anniversaries = past.filter {
            let parts = calendar.dateComponents([.year, .month, .day], from: $0.date)
            return parts.year != current.year && parts.month == current.month && parts.day == current.day
        }
        let sameMonth = past.filter {
            let parts = calendar.dateComponents([.year, .month, .day], from: $0.date)
            return parts.year != current.year && parts.month == current.month && parts.day != current.day
        }
        // Use calendar days so the selection stays stable within a day, including across DST.
        let dayIndex = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date(timeIntervalSince1970: 0)), to: today).day ?? 0
        var usedDays = Set<Date>()
        var result: [MemoryCollection] = []

        func add(_ kind: MemoryCollection.Kind, candidates: [Note], limit: Int, spread: Bool = false) {
            let grouped = Dictionary(grouping: candidates.filter {
                !usedDays.contains(calendar.startOfDay(for: $0.date))
            }) { calendar.startOfDay(for: $0.date) }
            let days = grouped.keys.sorted(by: >)
            guard !days.isEmpty else { return }
            let offset = ((dayIndex % days.count) + days.count) % days.count
            let count = min(limit, days.count)
            let selectedDays = (0..<count).map { index in
                let step = spread ? index * days.count / count : index
                return days[(offset + step) % days.count]
            }
            let selected = selectedDays.compactMap { day -> Note? in
                guard let entries = grouped[day], !entries.isEmpty else { return nil }
                let index = ((dayIndex % entries.count) + entries.count) % entries.count
                return entries[index]
            }
            usedDays.formUnion(selectedDays)
            result.append(MemoryCollection(kind: kind, notes: selected))
        }

        add(.onThisDayInPastYears, candidates: anniversaries, limit: 3)
        if let monthAgo = calendar.date(byAdding: .month, value: -1, to: today) {
            let nearby = past.filter {
                let day = calendar.startOfDay(for: $0.date)
                return abs(calendar.dateComponents([.day], from: monthAgo, to: day).day ?? Int.max) <= 1
                    && !usedDays.contains(day)
            }
            let grouped = Dictionary(grouping: nearby) { calendar.startOfDay(for: $0.date) }
            let days = grouped.keys.sorted { lhs, rhs in
                let left = abs(calendar.dateComponents([.day], from: monthAgo, to: lhs).day ?? Int.max)
                let right = abs(calendar.dateComponents([.day], from: monthAgo, to: rhs).day ?? Int.max)
                return left == right ? lhs > rhs : left < right
            }
            let selectedDays = Array(days.prefix(2))
            let selected = selectedDays.compactMap { day -> Note? in
                guard let entries = grouped[day], !entries.isEmpty else { return nil }
                return entries[((dayIndex % entries.count) + entries.count) % entries.count]
            }
            if !selected.isEmpty {
                usedDays.formUnion(selectedDays)
                result.append(MemoryCollection(kind: .recentMonth, notes: selected))
            }
        }
        add(.thisMonth, candidates: sameMonth, limit: 2, spread: true)

        add(.archive, candidates: past, limit: 3, spread: true)
        return result
    }
}

@MainActor
@Observable
final class MemoriesScreenStore: BaseStore {
    private var collections: [MemoryCollection] = []

    var state: MemoriesScreenState {
        MemoriesScreenState(collections: collections, notes: appStore.allNotes)
    }

    func send(_ action: MemoriesScreenAction) {
        switch action {
        case .refresh:
            collections = MemoriesSelector.collections(from: appStore.allNotes, on: .now)
        case .openNote(let note, let kind):
            appStore.send(.toNotesList(title: L10n.memories, filter: kind.filter(for: note)))
        }
    }
}
