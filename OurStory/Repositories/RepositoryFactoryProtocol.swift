//
//  RepositoryFactoryProtocol.swift
//  OurStory
//
//  Created by Nebo on 14.09.2026.
//

import Foundation
import GRDB

protocol RepositoryFactoryProtocol {
    var userRepository: UserRepositoryProtocol { get }
    var friendRepository: FriendRepositoryProtocol { get }
    var noteRepository: NoteRepositoryProtocol { get }
    var analyticService: AnalyticsServiceProtocol { get }
    var memoriesService: MemoriesServiceProtocol { get }
}

@MainActor
class RepositoryFactory: RepositoryFactoryProtocol {
    let userRepository: UserRepositoryProtocol
    let friendRepository: FriendRepositoryProtocol
    let noteRepository: NoteRepositoryProtocol
    let analyticService: AnalyticsServiceProtocol
    let memoriesService: MemoriesServiceProtocol
    
    init() {
        let dbPool: DatabasePool = DatabaseManager.shared.dbPool
        
        self.userRepository = UserRepository(dbPool: dbPool)
        self.friendRepository = FriendRepository(dbPool: dbPool)
        self.noteRepository = NoteRepository(dbPool: dbPool)
        self.memoriesService = MemoriesService()
        
        #if DEBUG
        self.analyticService = MockAnalyticsService()
        #else
        self.analyticService = AppMetricaAnalyticsService(apiKey: Secrets.metricaKey)
        #endif
    }
}


//try await dbPool.read { db in
//    let seeds = try SeedModelGRDB.fetchAll(db).map { Seed(from: $0) }
//    Logger.log("get \(seeds.count) Seeds", location: .GRDB, event: .success)
//    return seeds
//}
