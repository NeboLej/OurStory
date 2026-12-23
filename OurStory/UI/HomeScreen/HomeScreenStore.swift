//
//  HomeScreenStore.swift
//  OurStory
//
//  Created by Nebo on 31.08.2026.
//

import SwiftUI

@Observable
final class HomeScreenStore: BaseStore {
    
    var state: HomeScreenState {
        let currentDate = appStore.selectedDate
        let notes = appStore.currentNotes
//        let hasNotes = notes != nil && !notes.isEmpty
        return HomeScreenState(selectedNotes: notes, selectedDate: currentDate,
                               cloudSyncState: appStore.cloudSyncState, emptyStateText: emptyTextByDate(for: currentDate),
                               hasMemories: appStore.hasMemories)
    }
    
    private var emptyTextByDateDict: [BaseDate: String] = [:]
    private let calendar = Calendar.current
    
    func retryCloudSync() {
        appStore.syncUpload()
    }

    func clearEmptyTextCache() {
        emptyTextByDateDict.removeAll()
    }
    
    private func emptyTextByDate(for date: Date) -> String {
        let baseDate = BaseDate(date: date)
        if let text = emptyTextByDateDict[baseDate] {
            return text
        } else {
            let text = TextFactory.shared.getEmptyDayText(date: date)
            emptyTextByDateDict[baseDate] = text
            return text
        }
    }
    
    func send(_ action: HomeScreenAction, animation: Animation? = .default) {
        withAnimation(animation) {
            switch action {
            case .createNewNote: appStore.send(.toNote(nil))
            case .toFriendsList: appStore.send(.toFriendsList)
            case .toSettings: appStore.send(.toSettings)
            case .toCalendar: appStore.send(.toCalendar)
            case .toSearch: appStore.send(.toSearch)
            case .toMemories: appStore.send(.toMemories)
            case .swipeDate(let days):
                let newDate = calendar.date(byAdding: .day, value: days, to: appStore.selectedDate) ?? appStore.selectedDate
                appStore.send(.selectedDate(newDate))
            }
        }
    }
}
