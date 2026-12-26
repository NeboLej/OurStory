//
//  AppStore.swift
//  OurStory
//
//  Created by Nebo on 30.08.2026.
//

import SwiftUI

@MainActor
protocol AppStoreProtocol: AnyObject {
    var selectedDate: Date { get }
    var currentNotes: [Note] { get }
    var allNotes: [Note] { get }
    var allFriends: [Friend] { get }
    var user: User { get }
    var notesByDate: [BaseDate: [Note]] { get }
    var cloudSyncState: CloudSyncState { get }
    var cloudLastSuccessDate: Date? { get }
    var cloudLastAttemptSucceeded: Bool { get }
    var cloudHasAttempt: Bool { get }
    var hasMemories: Bool { get }
    
    var appCoordinator: AppCoordinator { get }
    
    func send(_ action: AppAction)
    func send(_ action: NavigateAction)
    func notes(for filter: NoteFilter) -> [Note]
    func syncDownload()
    func syncUpload()
    func syncDownloadAndUpload(force: Bool)
    func takePendingBackupImport() -> URL?
    func restoreBackup(_ backup: DatabaseBackup, policy: BackupConflictPolicy?) async throws
    func analyticEvent(_ event: AnalyticsEvent)
}

@MainActor
@Observable
final class AppStoreMock: AppStoreProtocol {
    var selectedDate: Date = .now
    var currentNotes: [Note] = Note.tmpNotes
    
    var allNotes: [Note] = [] {
        didSet {
            notesByDate = Dictionary(grouping: allNotes, by: \.baseDate)
                .mapValues { $0.sorted { $0.date > $1.date } }
        }
    }
    
    var allFriends: [Friend] = Friend.mock
    var user: User = User.init(name: "Nebo", color: "fc33dd")
    
    var notesByDate: [BaseDate : [Note]] = [:]
    
    var cloudSyncState: CloudSyncState = .completed
    var cloudLastSuccessDate: Date? = nil
    var cloudLastAttemptSucceeded = false
    var cloudHasAttempt = false
    var hasMemories = false
    
    var appCoordinator: AppCoordinator = AppCoordinator()
    
    func send(_ action: AppAction) {
        
    }
    
    func send(_ action: NavigateAction) {
        
    }
    
    func notes(for filter: NoteFilter) -> [Note] {
        Note.tmpNotes
    }
    
    func syncDownload() { }
    func syncUpload() { }
    func syncDownloadAndUpload(force: Bool) { }
    func takePendingBackupImport() -> URL? { nil }
    func restoreBackup(_ backup: DatabaseBackup, policy: BackupConflictPolicy?) async throws { }
    func analyticEvent(_ event: any AnalyticsEvent) { }
}


@MainActor
@Observable
final class AppStore: AppStoreProtocol {
    
    var selectedDate: Date = .now
    
    var currentNotes: [Note] {
        notesByDate[BaseDate(date: selectedDate)] ?? []
    }

    var hasMemories: Bool {
        !memoriesService.memories.isEmpty
    }
    
    private(set) var notesByDate: [BaseDate: [Note]] = [:]
    
    var allFriends: [Friend] = []
    var user: User
    var sortedNotes: [Note] = []
    var isShowNoteFriendsList: Bool = false
    
    var allNotes: [Note] = [] {
        didSet {
            notesByDate = Dictionary(grouping: allNotes, by: \.baseDate)
                .mapValues { $0.sorted { $0.date > $1.date } }
        }
    }
    
    var appCoordinator: AppCoordinator = AppCoordinator()
    private var pendingBackupImportURL: URL?
    private var hasLoadedMemories = false
    var cloudSyncState: CloudSyncState = .idle
    private(set) var cloudLastSuccessDate: Date?
    private(set) var cloudLastAttemptSucceeded = false
    private(set) var cloudHasAttempt = false
    
    @ObservationIgnored
    let cloudKitService = CloudKitService.shared
    @ObservationIgnored
    let userRepository: UserRepositoryProtocol
    @ObservationIgnored
    let friendsRepository: FriendRepositoryProtocol
    @ObservationIgnored
    let noteRepository: NoteRepositoryProtocol
    @ObservationIgnored
    let userDefaultsManager: UserDefaultsManager = UserDefaultsManager()
    @ObservationIgnored
    let analyticsService: AnalyticsServiceProtocol
    @ObservationIgnored
    let memoriesService: MemoriesServiceProtocol
    
    @ObservationIgnored
    var isSyncing = false
    @ObservationIgnored
    var lastSyncDate: Date?
    /// Minimum interval between cloud syncs (seconds)
    @ObservationIgnored
    let syncCooldown: TimeInterval = 120
    
    init(repositoryFactory: RepositoryFactoryProtocol) {
        self.userRepository = repositoryFactory.userRepository
        self.friendsRepository = repositoryFactory.friendRepository
        self.noteRepository = repositoryFactory.noteRepository
        self.analyticsService = repositoryFactory.analyticService
        self.memoriesService = repositoryFactory.memoriesService
        
        user = userDefaultsManager.getCurrentUser()
        cloudLastSuccessDate = userDefaultsManager.cloudLastSuccessDate
        cloudLastAttemptSucceeded = userDefaultsManager.cloudLastAttemptSucceeded
        cloudHasAttempt = userDefaultsManager.cloudHasAttempt
        
        memoriesService.onUpdate = { [weak self] memories in
            if memories.isEmpty {
                self?.send(.memoryEmptyEvent)
            }
        }

        cloudKitService.onStateChange = { [weak self] state in
            guard let self else { return }
            self.cloudSyncState = state
            switch state {
            case .completed:
                self.cloudLastSuccessDate = Date()
                self.cloudLastAttemptSucceeded = true
                self.cloudHasAttempt = true
                self.userDefaultsManager.cloudLastSuccessDate = self.cloudLastSuccessDate
                self.userDefaultsManager.cloudLastAttemptSucceeded = true
                self.userDefaultsManager.cloudHasAttempt = true
            case .error:
                self.cloudLastAttemptSucceeded = false
                self.cloudHasAttempt = true
                self.userDefaultsManager.cloudLastAttemptSucceeded = false
                self.userDefaultsManager.cloudHasAttempt = true
            default:
                break
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.loadData()
        }
        
        analyticEvent(AppEvent.appOpened)
    }
    
    func send(_ action: AppAction) {
        switch action {
        case .selectedDate(let date):
            selectedDate = date
        case .addNewNote(let newNote):
            addNewNote(newNote)
            analyticEvent(AppEvent.newNote)
        case .editNote(let note):
            if let index = allNotes.firstIndex(where: { $0.id == note.id }) {
                allNotes[index] = note
            }
            updateNote(note)
        case .deleteNote(let note):
            deleteNote(note)
        case .syncNotes(let notes, let friend):
            syncNotes(notes, friend: friend)
            analyticsService.log(event: AppEvent.noteSyncSuccess(count: notes.count))
        case .markNotesSynced(let noteIDs, let friendID):
            markNotesSynced(noteIDs: noteIDs, friendID: friendID)
        case .addNewFriend(let friend):
            addNewFriend(friend)
            analyticEvent(AppEvent.newFriend)
        case .editFriend(let friend):
            editFriend(friend)
        case .deleteFriend(let friend):
            deleteFriend(friend)
        case .deleteFriendWithNotes(let friend):
            deleteFriendWithNotes(friend)
        case .hideFriend(let friend):
            hideFriend(friend)
        case .editProfile(name: let name, color: let color):
            user = userDefaultsManager.editUser(name: name, color: color)
            createWelcomeMessageIfNeeded()
        case .memoryEmptyEvent:
            analyticEvent(AppEvent.memoryEmpty)
        }
    }
    
    func notes(for filter: NoteFilter) -> [Note] {
        switch filter {
        case .byDate(let baseDate):
            return notesByDate[baseDate] ?? []
        case .byFriend(let friendID):
            return allNotes
                .filter { $0.friends.contains(where: { $0.id == friendID }) || $0.owner?.id == friendID }
                .sorted { $0.date > $1.date }
        case .every(noteID: let noteIDs):
            let idSet = Set(noteIDs)
            return allNotes
                .filter { idSet.contains($0.id) }
                .sorted { $0.date > $1.date }
        case .ranked(noteIDs: let noteIDs):
            let notesByID = Dictionary(allNotes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            return noteIDs.compactMap { notesByID[$0] }
        }
    }
    
    func send(_ action: NavigateAction) {
        switch action {
        case .toNote(let note):
            appCoordinator.navigate(to: .note(note))
        case .toFriendsList:
            appCoordinator.navigate(to: .friendList)
            if !userDefaultsManager.isShowSupportEvent(.addFriend) {
                appCoordinator.navigate(to: .help(HelpType.addedFriend))
                userDefaultsManager.setShowSupportEvent(.addFriend)
            }
        case .toFriend(let friend):
            appCoordinator.navigate(to: .friend(friend))
            if !userDefaultsManager.isShowSupportEvent(.exchangeStory) {
                appCoordinator.navigate(to: .help(HelpType.exhangeStory))
                userDefaultsManager.setShowSupportEvent(.exchangeStory)
            }
        case .toNewFriend:
            appCoordinator.navigate(to: .newFriend)
        case .toSettings:
            appCoordinator.navigate(to: .setting)
        case .toEditProfile:
            appCoordinator.navigate(to: .editProfile)
        case .toNotesList(title: let title, filter: let filter):
            appCoordinator.navigate(to: .notes(title: title, filter: filter, isShowFriendsList: Binding(get: { self.isShowNoteFriendsList }, set: { self.isShowNoteFriendsList = $0 })))
        case .toLogs:
            appCoordinator.navigate(to: .log)
        case .toCalendar:
            appCoordinator.navigate(to: .calendar)
            analyticEvent(AppEvent.calendarOpened)
        case .toSearch:
            appCoordinator.navigate(to: .search)
        case .toMemories:
            appCoordinator.navigate(to: .memories)
            analyticEvent(AppEvent.memoryOpened)
        case .toHelpListScreen:
            appCoordinator.navigate(to: .helpList)
            analyticEvent(AppEvent.helpOpened)
        case .toNotificationSettings:
            appCoordinator.navigate(to: .notificationSettings)
        case .toCloudBackups:
            appCoordinator.navigate(to: .cloudBackups)
        }
    }
    
    func openBackup(_ url: URL) {
        guard url.isFileURL, url.pathExtension.lowercased() == "ourstory" else { return }
        pendingBackupImportURL = url
        appCoordinator.navigate(to: .cloudBackups)
    }

    func takePendingBackupImport() -> URL? {
        defer { pendingBackupImportURL = nil }
        return pendingBackupImportURL
    }

    func analyticEvent(_ event: AnalyticsEvent) {
        analyticsService.log(event: event)
    }
    
    func loadData() {
        Task {
            allFriends = await friendsRepository.getAllFriends()
            allNotes = await noteRepository.getAllNotes()
            NotificationService.shared.scheduleMemoriesIfNeeded(notes: allNotes, memoriesService: memoriesService)
            if !hasLoadedMemories {
                hasLoadedMemories = true
                memoriesService.refresh(notes: allNotes)
            }
        }
    }
}
