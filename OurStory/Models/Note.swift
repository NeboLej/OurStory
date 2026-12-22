//
//  Note.swift
//  OurStory
//
//  Created by Nebo on 14.09.2026.
//

import Foundation

struct Note: Identifiable, Equatable, Hashable {
      
    let id: UUID
    let title: String?
    let date: Date
    let text: String
    let friends: [Friend]
    let owner: Friend?
    let syncedFriendIDs: Set<UUID>
    
    var baseDate: BaseDate { BaseDate(date: date) }
    
    init(id: UUID = UUID(), title: String? = nil, date: Date, text: String, friends: [Friend], owner: Friend? = nil, syncedFriendIDs: Set<UUID> = []) {
        self.id = id
        self.title = title
        self.date = date
        self.text = text
        self.friends = friends
        self.owner = owner
        self.syncedFriendIDs = syncedFriendIDs
    }
    
    init(from: NoteWithFriends, syncedFriendIDs: Set<UUID> = []) {
        self.id = from.note.id
        self.title = from.note.title
        self.date = from.note.date
        self.text = from.note.text
        self.friends = from.friends.map { Friend(from: $0) }
        if let owner = from.note.owner {
            self.owner = Friend(from: owner)
        } else {
            self.owner = nil
        }
        self.syncedFriendIDs = syncedFriendIDs
    }
    
    var isSyncedWithAllFriends: Bool {
        !friends.isEmpty && friends.allSatisfy(isSynced(with:))
    }
    
    func isSynced(with friend: Friend) -> Bool {
        syncedFriendIDs.contains(friend.id)
    }
    
    func markedSynced(with friendID: UUID) -> Self {
        Note(id: id, title: title, date: date, text: text, friends: friends, owner: owner, syncedFriendIDs: syncedFriendIDs.union([friendID]))
    }
    
    func replacingFriend(_ friend: Friend) -> Self {
        let isOwner = owner?.id == friend.id
        let isTagged = friends.contains { $0.id == friend.id }
        guard isOwner || isTagged else { return self }
        return Note(
            id: id,
            title: title,
            date: date,
            text: text,
            friends: friends.map { $0.id == friend.id ? friend : $0 },
            owner: isOwner ? friend : owner,
            syncedFriendIDs: syncedFriendIDs
        )
    }

    /// Any edit recreates noteFriend links with `isSent = false`, so sync status is reset.
    func copy(title: String? = nil, date: Date? = nil, text: String? = nil, friends: [Friend]? = nil) -> Self {
        Note(id: self.id, title: title ?? self.title, date: date ?? self.date, text: text ?? self.text, friends: friends ?? self.friends, owner: self.owner)
    }
    
    static let tmpNotes = [
        Note(id: UUID(), title: "Бегал марафон", date: Date(), text: "Сегодня проснулся утром и поехал на ежегодный марафон. Прибежал восьмым. Мне вручили медаль за учпстие. Доволбный поехал домой. Завтара ноги отвалятся", friends: [], owner: Friend(name: "Вася", color: "44fd21")),
        
        Note(id: UUID(), title: "Заголовок присутствует", date: Date().getOffsetDate(-3), text: "Делали с саней суши. Получилось очень вкусно. Угостили всех на улице. Наелся весь город. Саня умер от переедания", friends: [Friend(name: "Вася", color: "44fd21")], owner: nil),
        
        Note(id: UUID(), title: nil, date: Date().getOffsetDate(-5), text: "Выучил немецкий язык за 16 часов. Было не так сложно как говорила моя учительница. Оказалось нужно всего лишь запоминать слова и учить грамматику. Теперь я идеально говорю на немецком, думаю написать книгу.", friends: [], owner: nil)
    ]
}
