import Foundation

@MainActor
@Observable
final class MemoriesScreenStore: BaseStore {
    private let memoriesService: MemoriesServiceProtocol

    init(appStore: AppStoreProtocol, memoriesService: MemoriesServiceProtocol) {
        self.memoriesService = memoriesService
        super.init(appStore: appStore)
    }

    var state: MemoriesScreenState {
        MemoriesScreenState(
            memories: memoriesService.memories,
            isLoading: memoriesService.isLoading,
            hasViewedToday: memoriesService.hasViewedToday
        )
    }

    func send(_ action: MemoriesScreenAction) {
        switch action {
        case .screenAppeared:
            if !memoriesService.isLoading && !memoriesService.memories.isEmpty {
                memoriesService.markViewed()
            }
        case .openNotesByDate(let date):
            appStore.send(.toNotesList(title: date.toReadable1(), filter: .byDate(BaseDate(date: date))))
        }
    }
}
