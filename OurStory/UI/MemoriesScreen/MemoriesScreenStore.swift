import Foundation

@MainActor
@Observable
final class MemoriesScreenStore: BaseStore {

    var state: MemoriesScreenState {
        MemoriesScreenState(memories: memories())
    }
    
    override init(appStore: any AppStoreProtocol) {
        super.init(appStore: appStore)
        
        print(memories())
    }

    func memories(on date: Date = .now.getOffsetDate(1)) -> [Memory] {
        let calendar = Calendar.current
        let periods: [(MemoryPeriod, Calendar.Component, Int)] = [
            (.week, .day, -7),
            (.month, .month, -1),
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

//        return result.filter { !$0.value.isEmpty }.map{ Memory(period: $0.key, note: $0.value.first!) }
        return getTmpMock()
    }

    func send(_ action: MemoriesScreenAction) {
        switch action {
        case .refresh: break
        case .openNote(let note): break
        }
    }
    
    let calendar = Calendar.current
    let date = Date.now
    func getTmpMock() -> [Memory] {
        [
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
        Memory(
            period: .month,
            note: Note(
                title: "Вечер с друзьями",
                date: calendar.date(byAdding: .month, value: -1, to: date) ?? date,
                text: "Собрались вместе, приготовили ужин и играли в настольные игры.",
                friends: []
            ),
            gameCase: .emojiStory("")
            
        ),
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
        Memory(
            period: .sixMonths,
            note: Note(
                title: "Особенный день",
                date: calendar.date(byAdding: .month, value: -6, to: date) ?? date,
                text: "Провели весь день вместе и сделали много фотографий.",
                friends: [Friend.mock.first!]
            ),
            gameCase: .fragment("")
        )
        ]
    }
}
