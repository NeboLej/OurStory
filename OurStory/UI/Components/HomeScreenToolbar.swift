//
//  HomeScreenToolbar.swift
//  OurStory
//
//  Created by Nebo on 09.09.2026.
//

import SwiftUI

struct HomeScreenToolbar: View {
    
    @Environment(LocaleManager.self) private var localeManager
    
    enum MenuItem {
        case friends, calendar, search, memories
        
        var iconName: String {
            switch self {
            case .friends: return "person.3.sequence"
            case .calendar: return "calendar"
            case .search: return "magnifyingglass"
            case .memories: return "sparkles"
            }
        }
        
        var name: String {
            switch self {
            case .friends: return L10n.friends
            case .calendar: return L10n.calendar
            case .search: return L10n.search
            case .memories: return L10n.memories
            }
        }
    }
    
    var hasMemories = false
    let onFriends: () -> Void
    let onCalendar: () -> Void
    let onSearch: () -> Void
    let onMemories: () -> Void
    let onNewNote: () -> Void
    
    var body: some View {
        let _ = localeManager.currentLanguage
        HStack {
            GlassEffectContainer(spacing: 8) {

                HStack(alignment: .bottom, spacing: 12) {
                    munuItem(.friends, action: onFriends)
                    munuItem(.calendar, action: onCalendar)
                    munuItem(.memories, action: onMemories)
                    munuItem(.search, action: onSearch)
                }
                .padding(.horizontal, 20)
                .glassEffect()
            }
            
            Spacer()
            
            
            Button {
                onNewNote()
            } label: {
                Image(systemName: "plus")
                    .font(Font.myRegular(size: 24))
                    .foregroundStyle(.black)
                    .padding(8)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .tint(.myPrimary)
        }
        .padding(.horizontal, 16)
    }
    
    @ViewBuilder
    private func munuItem(_ item: MenuItem, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .center, spacing: 3) {
                Image(systemName: item.iconName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(item == .memories && hasMemories ? Color.myAccentColor2 : Color.textMulticolor)
                
                if !item.name.isEmpty {
                    Text(item.name)
                        .font(.myMedium(size: 10))
                        .foregroundStyle(.textMulticolor)
                }

            }
            .frame(height: 64)
        }
    }
}


#Preview {
    HomeScreenToolbar {
        
    } onCalendar: {
        
    } onSearch: {
        
    } onMemories: {

    } onNewNote: {
        
    }

}
