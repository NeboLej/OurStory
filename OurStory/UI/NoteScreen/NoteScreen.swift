//
//  NoteScreen.swift
//  OurStory
//
//  Created by Nebo on 01.09.2026.
//

import SwiftUI

struct NoteScreen: View {
    
    @State private var store: NoteScreenStore
    
    @State private var title = ""
    @State private var story = ""
    
    @State private var selectedDate = Date()
    @State private var isShowCalendar = false
    @State private var isShowFriendsList = false
    @State private var isShowNotificationPrompt = false
    
    @Environment(\.dismiss) var dismiss
    @FocusState private var focusedField: Field?
    
    private let userDefaultsManager = UserDefaultsManager()
    private let notificationService = NotificationService.shared
    
    init(store: NoteScreenStore) {
        self.store = store
    }
    
    enum Field {
        case title
        case story
    }
    
    private var canSave: Bool {
        !story.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        ZStack {
            Color(Color.backgroundFill)
                .ignoresSafeArea()
                .onTapGesture {
                    if isShowFriendsList || isShowCalendar {
                        withAnimation(.spring(response: 0.3)) {
                            isShowFriendsList = false
                            isShowCalendar = false
                        }
                    }
                }
            
            VStack(spacing: 0) {
                header()
                
                Divider()
                    .overlay(Color.textMulticolor.opacity(0.15))
                
                friendsIndicatorView(store.state.selectedFriends)
                
                titleTextField()
                storyTextEditor()
                
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
                .onChange(of: focusedField) { oldValue, newValue in
                    if newValue != nil {
                        withAnimation {
                            isShowCalendar = false
                            isShowFriendsList = false
                        }
                    }
                }
                .onChange(of: isShowCalendar) { oldValue, newValue in
                    if isShowCalendar {
                        withAnimation {
                            focusedField = nil
                            isShowFriendsList = false
                        }
                    }
                }
                .onChange(of: isShowFriendsList) { oldValue, newValue in
                    if isShowFriendsList {
                        withAnimation {
                            focusedField = nil
                            isShowCalendar = false
                        }
                    }
                }
                .onChange(of: story) { _, newValue in
                    store.send(.updateStoryText(newValue), animation: .easeInOut(duration: 0.2))
                }
                .onChange(of: title) { _, newValue in
                    store.send(.updateTitle(newValue), animation: nil)
                }
                .onAppear {
                    story = store.state.text
                    title = store.state.title ?? ""
                    selectedDate = store.state.date
                }
        }
        .onAppear {
            focusedField = .story
        }
        .alert(L10n.notificationPromptTitle, isPresented: $isShowNotificationPrompt) {
            Button(L10n.enableNotifications) {
                enableNotifications()
            }
            Button(L10n.notNow, role: .cancel) {
                dismiss()
            }
        } message: {
            Text(L10n.notificationPromptMessage)
        }
    }
    
    
    @ViewBuilder
    private func header() -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(store.state.isEditing ? L10n.editStory : L10n.newStory)
                    .font(.mySemiBold(size: 14))
                    .tracking(2)
                    .foregroundStyle(.textMulticolor)
                Text(store.state.date.toReadableDate())
                    .font(.myRegular(size: 12))
                    .tracking(2)
                    .foregroundStyle(.textMulticolor.opacity(0.7))
            }
            
            Spacer()
            
            Button {
                saveStory()
            } label: {
                Text(L10n.save)
                    .font(.mySemiBold(size: 11))
                    .tracking(1.5)
                    .foregroundStyle(canSave ? Color.textMulticolor.opacity(0.85) : Color.textMulticolor.opacity(0.25))
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .overlay {
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(canSave ? Color.textMulticolor.opacity(0.35) : Color.textMulticolor.opacity(0.12), lineWidth: 1)
                    }
            }
            .disabled(!canSave)
        }
        .padding(.top, 18)
        .padding(.bottom, 20)
    }
    
    @ViewBuilder
    private func titleTextField() -> some View {
        HStack {
            TextField("", text: $title,
                      prompt: Text(L10n.storyTitlePlaceholder)
                .font(.myRegular(size: 17))
                .foregroundStyle(.textMulticolor.opacity(0.32)), axis: .vertical)
            .characterLimit(300, text: $title)
            .lineLimit(1...4)
            .foregroundStyle(.textMulticolor.opacity(0.88))
            .focused($focusedField, equals: .title)
            .font(.myMedium(size: 20))
            .submitLabel(.next)
            .onSubmit {
                focusedField = .story
            }
            .padding(.top, 28)
            .padding(.bottom, 18)
            
            if title.isEmpty {
                Image(systemName: "pencil.and.scribble")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.textMulticolor.opacity(0.32))
                    .padding(.top, 8)
            }
            
            Spacer()
        }
    }
    
    @ViewBuilder
    private func friendsIndicatorView(_ friends: [Friend]) -> some View {
        let colors = friends.map {  Color(hex: $0.color) }
        Rectangle()
            .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
            .frame(height: 16)
    }
    
    @ViewBuilder
    private func storyTextEditor() -> some View {
        HStack {
            Text(L10n.textLabel)
                .font(.mySemiBold(size: 11))
                .tracking(2)
                .foregroundStyle(.textMulticolor)
            
            Spacer()
            
            if !story.isEmpty {
                Text(L10n.charCount(story.count))
                    .font(.myRegular(size: 14))
                    .foregroundStyle(.textMulticolor)
            }
        }
        .padding(.top, 18)
        .padding(.bottom, 8)
        
        
        TextEditor(text: $story)
            .characterLimit(5000, text: $story)
            .font(.myMedium(size: 16))
            .scrollContentBackground(.hidden)
            .foregroundStyle(.textMulticolor.opacity(0.7))
            .focused($focusedField, equals: .story)
        //            .focused($isTextEditorFocused)
            .overlay(alignment: .topLeading) {
                if story.isEmpty {
                    Text(L10n.storyPlaceholder)
                        .font(.myRegular(size: 17))
                        .foregroundStyle(.textMulticolor.opacity(0.32))
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                }
            }
            .padding(.leading, -5)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if store.state.isShowDraftHint {
                        draftHintChip()
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else if let suggested = store.state.suggestedFriend {
                        friendSuggestionChip(friend: suggested)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    
                    if isShowCalendar {
                        DatePicker("",selection: $selectedDate, displayedComponents: [.date , .hourAndMinute])
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .padding(12)
                            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .transition(.scale(scale: 0.75).combined(with: .opacity))
                            .onChange(of: selectedDate) { oldValue, newValue in
                                store.send(.selectDate(newValue))
                            }
                    } else if isShowFriendsList {
                        FriendsListModalView(allFriends: store.state.allFriends, selectedFriends: store.state.selectedFriends) { friend in
                            store.send(.selectFriend(friend))
                        } onAddFriend: {
                            isShowFriendsList = false
                            store.send(.addNewFriend)
                        } onExit: {
                            isShowFriendsList = false
                        }
                    }
                    
                    NewNoteToolbar(
                        circleColors: store.state.selectedFriends.map { Color(hex: $0.color) },
                        onAddFriend: {
                            withAnimation(.spring(response: 0.3)) {
                                isShowFriendsList.toggle()
                            }
                        },
                        onCalendar: {
                            withAnimation(.spring(response: 0.3)) {
                                isShowCalendar.toggle()
                            }
                        }
                    )
                }
            }
    }
    
    @ViewBuilder
    private func draftHintChip() -> some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.text")
                .font(.system(size: 12))
                .foregroundStyle(.textMulticolor.opacity(0.6))
            
            Text(L10n.draftRestoredClear)
                .font(.myMedium(size: 13))
                .foregroundStyle(.textMulticolor.opacity(0.85))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(Color.textMulticolor.opacity(0.06))
                .overlay {
                    Capsule()
                        .stroke(Color.textMulticolor.opacity(0.12), lineWidth: 0.5)
                }
        }
        .contentShape(Capsule())
        .onTapGesture {
            store.send(.clearDraft)
            story = ""
            title = ""
            selectedDate = store.state.date
        }
    }
    
    @ViewBuilder
    private func friendSuggestionChip(friend: Friend) -> some View {
        HStack(spacing: 8) {
            Circle()
                .foregroundStyle(Color(hex: friend.color))
                .frame(width: 14, height: 14)
                .overlay {
                    Circle()
                        .stroke(Color.textMulticolor.opacity(0.15), lineWidth: 0.5)
                }
            
            Text(L10n.tagFriend(friend.name))
                .font(.myMedium(size: 13))
                .foregroundStyle(.textMulticolor.opacity(0.85))
            
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(Color.textMulticolor.opacity(0.06))
                .overlay {
                    Capsule()
                        .stroke(Color.textMulticolor.opacity(0.12), lineWidth: 0.5)
                }
        }
        .contentShape(Capsule())
        .onTapGesture {
            store.send(.acceptSuggestion)
        }
    }

    
    private func saveStory() {
        guard canSave else { return }
        
        store.send(.saveNote(title: title, text: story))
        focusedField = nil
        
        if !store.state.isEditing && !userDefaultsManager.isNotificationPromptShown {
            userDefaultsManager.isNotificationPromptShown = true
            Task {
                let status = await notificationService.currentAuthorizationStatus()
                if status == .notDetermined {
                    isShowNotificationPrompt = true
                } else {
                    dismiss()
                }
            }
        } else {
            dismiss()
        }
    }
    
    private func enableNotifications() {
        Task {
            let granted = await notificationService.requestPermission()
            if granted {
                userDefaultsManager.isNotificationsEnabled = true
                userDefaultsManager.isDailyReminderEnabled = true
                userDefaultsManager.dailyReminderHour = 21
                userDefaultsManager.dailyReminderMinute = 0
                notificationService.scheduleDailyReminder(hour: 21, minute: 0)
            }
            dismiss()
        }
    }
}

#Preview {
    ScreenBuilder.previewBuilder.getScreen(type: .note(nil))
}
