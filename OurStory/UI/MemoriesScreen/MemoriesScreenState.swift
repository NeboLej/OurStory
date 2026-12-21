import Foundation

struct MemoriesScreenState {
    let memories: [Memory]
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
    case sixMonths
    case years(Int)
    
    var priority: Int {
        switch self {
        case .week: -4
        case .month: -3
        case .threeMonths: -2
        case .sixMonths: -1
        case .years(let offsetYear): offsetYear
        }
    }
    
    var text: String {
        switch self {
        case .week: "Неделю назад"
        case .month: "Месяц назад"
        case .threeMonths: "3 месяца назад"
        case .sixMonths: "Пол года назад"
        case .years(let offsetYear): "\(offsetYear) лет назад"
        }
    }
}
