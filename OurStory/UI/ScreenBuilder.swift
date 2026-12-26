//
//  ScreenBuilder.swift
//  OurStory
//
//  Created by Nebo on 30.08.2026.
//

import SwiftUI

enum ScreenType: Identifiable, Hashable {
    
    case home, note(Note?), friendList, friend(Friend), newFriend, setting, editProfile, notes(title: String?, filter: NoteFilter, isShowFriendsList: Binding<Bool>)
    case log, onboarding, calendar, search, helpList, help(Help), notificationSettings
    case syncProgress(SyncProgressConfig)
    case cloudBackups, memories
    
    var id: String {
        switch self {
        case .home: "home"
        case .note: "note"
        case .friendList: "friendList"
        case .friend: "friend"
        case .newFriend: "newFriend"
        case .setting: "setting"
        case .editProfile: "editProfile"
        case .notes: "notes___1"
        case .log: "log"
        case .onboarding: "onboarding"
        case .calendar: "calendar"
        case .search: "search___!"
        case .helpList: "helpList"
        case .help(let help): "help_\(help.id)"
        case .syncProgress: "syncProgress"
        case .notificationSettings: "notificationSettings"
        case .cloudBackups: "cloudBackups"
        case .memories: "memories"
        }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.home, .home): true
        case (.note, .note): true
        case (.friendList, .friendList): true
        case (.friend, .friend): true
        case (.newFriend, .newFriend): true
        case (.setting, .setting): true
        case (.editProfile, .editProfile): true
        case (.notes, .notes): true
        case (.log, .log): true
        case (.onboarding, .onboarding): true
        case (.calendar, .calendar): true
        case (.search, .search): true
        case (.help, .help): true
        case (.helpList, .helpList): true
        case (.syncProgress, .syncProgress): true
        case (.notificationSettings, .notificationSettings): true
        case (.cloudBackups, .cloudBackups): true
        case (.memories, .memories): true
        default: false
        }
    }
}

enum ComponentType: Hashable {
    case horizontalCalendar
    case notesList(filter: NoteFilter, isShowDate: Bool, isShowFriendsList: Binding<Bool>)
    
    func hash(into hasher: inout Hasher) {
        switch self {
        case .horizontalCalendar: hasher.combine("horizontalCalendar")
        case .notesList: hasher.combine("notesList")
        }
    }
    
    static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.horizontalCalendar, .horizontalCalendar): true
        case (.notesList, .notesList): true
        default: false
        }
    }
}

@MainActor
final class ScreenBuilder {
    
    static let previewBuilder: ScreenBuilder = {
        let appStoreMock = AppStoreMock()
        return ScreenBuilder(appStore: appStoreMock, repositoryFactory: RepositoryFactory())
    }()
    
    private let appStore: AppStoreProtocol
    private let repositories: RepositoryFactoryProtocol
    
    init(appStore: AppStoreProtocol, repositoryFactory: RepositoryFactoryProtocol) {
        self.appStore = appStore
        self.repositories = repositoryFactory
    }
    
    @ViewBuilder
    func getScreen(type: ScreenType) -> some View {
        switch type {
        case .home: HomeScreen(store: HomeScreenStore(appStore: appStore), screenBuilder: self)
        case .note(let note): NoteScreen(store: NoteScreenStore(appStore: appStore, note: note))
        case .friendList: FriendListScreen(store: FriendListScreenStore(appStore: appStore))
        case .friend(let friend): FriendScreen(store: FriendScreenStore(appStore: appStore, friend: friend, noteRepositpry: repositories.noteRepository))
        case .newFriend: NewFriendScreen(store: NewFriendScreenStore(appStore: appStore, noteRepository: repositories.noteRepository))
        case .setting: SettingScreen(store: SettingScreenStore(appStore: appStore))
        case .editProfile: EditProfileScreen(store: SettingScreenStore(appStore: appStore))
        case .notes(title: let title, filter: let filter, isShowFriendsList: let isShowFriendsList):
            NoteListScreen(title: title,
                           store: NoteListScreenStore(appStore: appStore, filter: filter),
                           isShowFriendsList: isShowFriendsList)
        case .log: LogScreen()
        case .onboarding: OnboardingScreen(store: OnboardingScreenStore(appStore: appStore))
        case .calendar: CalendarScreen(store: CalendarScreenStore(appStore: appStore), screenBuilder: self)
        case .search: SearchScreen(store: SearchScreenStore(appStore: appStore), screenBuilder: self)
        case .memories: MemoriesScreen(store: MemoriesScreenStore(appStore: appStore, memoriesService: repositories.memoriesService), screenBuilder: self)
        case .helpList: HelpListScreen()
        case .help(let help): HelpScreen(help: help)
        case .syncProgress(let config):
            SyncProgressScreen(store: SyncProgressStore(appStore: appStore, config: config))
        case .notificationSettings:
            NotificationScreen(store: NotificationScreenStore(appStore: appStore))
        case .cloudBackups:
            CloudBackupScreen(store: CloudBackupScreenStore(appStore: appStore))
        }
    }
    
    @ViewBuilder
    func getComponent(type: ComponentType) -> some View {
        switch type {
        case .horizontalCalendar: WeekCalendarView(appStore: appStore)
        case .notesList(filter: let filter, isShowDate: let isShowDate, isShowFriendsList: let isShowFriendsList):
            NoteListContent(store: NoteListScreenStore(appStore: appStore, filter: filter),
                            isShowFriendsList: isShowFriendsList,
                            isShowDate: isShowDate)
        }
    }
}



