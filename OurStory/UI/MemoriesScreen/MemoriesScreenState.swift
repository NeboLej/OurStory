import Foundation

struct MemoriesScreenState {
    let memories: [Memory]
    let isLoading: Bool
    let hasViewedToday: Bool
}

struct Memory: Identifiable, Hashable {
    let id = UUID()
    let period: MemoryPeriod
    let note: Note
    let gameCase: MemoryGamePriview
}

enum MemoryGamePriview: Hashable {
    case emojiStory(String)
    case fragment(String)
    
    var text: String {
        switch self {
        case .emojiStory(let string): string
        case .fragment(let string): string
        }
    }
}

enum MemoryPeriod: Hashable {
    case week
    case month
    case threeMonths
    case twoMonths
    case sixMonths
    case years(Int)
    
    var priority: Int {
        switch self {
        case .week: -5
        case .month: -4
        case .threeMonths: -3
        case .twoMonths: -2
        case .sixMonths: -1
        case .years(let offsetYear): offsetYear
        }
    }
    
    var text: String {
        switch self {
        case .week: L10n.memoriesWeekAgo
        case .month: L10n.memoriesMonthAgo
        case .twoMonths: L10n.memoriesTwoMonthsAgo
        case .threeMonths: L10n.memoriesThreeMonthsAgo
        case .sixMonths: L10n.memoriesSixMonthsAgo
        case .years(let offsetYear): L10n.memoriesYearsAgo(offsetYear)
        }
    }
}
