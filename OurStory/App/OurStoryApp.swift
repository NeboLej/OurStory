//
//  OurStoryApp.swift
//  OurStory
//
//  Created by Nebo on 30.08.2026.
//

import SwiftUI
import UIKit

@main
struct OurStoryApp: App {
    
    var screenBuilder: ScreenBuilder
    var appStore: AppStore
    
    @Environment(\.scenePhase) private var scenePhase
    @State private var isLaunchCompleted = false
    @State private var themeManager = ThemeManager.shared
    @State private var localeManager = LocaleManager.shared
    
    init() {
        #if DEBUG && targetEnvironment(simulator)
        PromoDataSeeder.seedIfRequested()
        #endif
        let repositoryFactory: RepositoryFactoryProtocol = RepositoryFactory()
        let appStore = AppStore(repositoryFactory: repositoryFactory)
        screenBuilder = ScreenBuilder(appStore: appStore, repositoryFactory: repositoryFactory)
        self.appStore = appStore
    }
    
    
    var body: some Scene {
        WindowGroup {
            Group {
                if isLaunchCompleted {
                    content()
                        .transition(.opacity)
                } else {
                    LaunchScreen {
                        withAnimation {
                            isLaunchCompleted = true
                        }
                    }
                }
            }
            .onOpenURL { url in
                isLaunchCompleted = true
                appStore.openBackup(url)
            }
            .environment(themeManager)
            .environment(localeManager)
            .preferredColorScheme(themeManager.currentTheme.colorScheme)
        }
    }
    
    
    @ViewBuilder
    private func content() -> some View {
        let coordinator = Bindable(appStore.appCoordinator)
        ZStack {
            NavigationStack(path: coordinator.path) {
                screenBuilder.getScreen(type: .home)
                    .navigationDestination(for: ScreenType.self) {
                        screenBuilder.getScreen(type: $0)
                    }
            }
        }
        .sheet(item: coordinator.activeSheet) { screenType in
            screenBuilder.getScreen(type: screenType)
        }
        .fullScreenCover(item: coordinator.fullScreenCover) { screenType in
            screenBuilder.getScreen(type: screenType)
        }
        .task {
            // Initial sync on first launch (onChange doesn't fire for the initial scenePhase value)
            appStore.syncDownloadAndUpload()
            NotificationService.shared.rescheduleIfNeeded()
            do {
                try await BackupService.shared.createIfNeeded()
            } catch {
                Logger.log("Automatic backup failed: \(error)", location: .GRDB, event: .error(error))
            }
        }
        .onChange(of: scenePhase, { oldValue, newValue in
            switch newValue {
            case .active:
                appStore.syncDownloadAndUpload()
                NotificationService.shared.rescheduleIfNeeded()
                NotificationService.shared.scheduleMemoriesIfNeeded(notes: appStore.allNotes, memoriesService: appStore.memoriesService)
                Task {
                    do {
                        try await BackupService.shared.createIfNeeded()
                    } catch {
                        Logger.log("Automatic backup failed: \(error)", location: .GRDB, event: .error(error))
                    }
                }
            case .background:
                guard !appStore.isSyncing else { break }
                let backgroundTask = UIApplication.shared.beginBackgroundTask()
                appStore.isSyncing = true
                Task {
                    await appStore.cloudKitService.uploadAll()
                    appStore.isSyncing = false
                    UIApplication.shared.endBackgroundTask(backgroundTask)
                }
            default:
                break
            }
        })
    }
}
