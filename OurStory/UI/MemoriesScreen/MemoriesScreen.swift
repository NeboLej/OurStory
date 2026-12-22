import SwiftUI

struct MemoriesScreen: View {
    
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: MemoriesScreenStore
    private var screenBuilder: ScreenBuilder
    
    @State private var currentMemoryIndex: Int = 0
    @State private var isShowFullStory: Bool = false
    @State private var isShowGameSatate: Bool = true
    
    @State var currentColor = Color.myAccentColor1
    
    init(store: MemoriesScreenStore, screenBuilder: ScreenBuilder) {
        self.store = store
        self.screenBuilder = screenBuilder
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if isShowGameSatate, store.state.memories.count > currentMemoryIndex {
                gameState()
                    .padding(.top, 16)
            } else if store.state.memories.count > 0 {
                memoryList()
            } else {
                MemoryStarTrail(count: 1,
                                colors: Color.pickerColors,
                                currentIndex: currentMemoryIndex)
                .padding(.horizontal, 32)
                
                Text("Прошлое сегодня молчит")
                    .foregroundStyle(.textMulticolor)
                    .font(.mySemiBoldItalic(size: 20))
                    .padding(12)
                Text("Как насчёт прожить этот день так, чтобы было что вспомнить?")
                    .foregroundStyle(.textMulticolor)
                    .font(.myRegular(size: 16))
                    .multilineTextAlignment(.center)
                    .padding(12)
                    .padding(.bottom, 148)
                
                Spacer()
            }
        }
        .frame(maxWidth: .infinity)
        .background {
            FluidGradient(color: currentColor)
                .ignoresSafeArea()
        }
        .overlay(alignment: .topTrailing) {
            if isShowGameSatate {
                Button {
                    withAnimation {
                        isShowGameSatate = false
                    }
                } label: {
                    HStack {
                        Text("Пропустить")
                            .foregroundStyle(.myPrimatyMulticolor)
                            .font(.myRegular(size: 13))
                        Image(systemName: "chevron.right")
                            .font(.myRegular(size: 13))
                            .padding(.trailing, 12)
                            .foregroundStyle(.myPrimatyMulticolor)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .onAppear {
            if store.state.memories.isEmpty {
                isShowGameSatate = false
            }
        }
        .navigationTitle("Воспоминания")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    
    @ViewBuilder
    private func memoryList() -> some View {
        ScrollView {
            VStack(spacing: 0) {
                
                MemoryStarTrail(count: store.state.memories.count,
                                colors: Color.pickerColors,
                                currentIndex: currentMemoryIndex)
                .frame(height: 100)
                .padding(.horizontal, 32)
                
                Text("Сегодня есть что вспомнить")
                    .font(.mySemiBold(size: 22))
                    .foregroundStyle(.textMulticolor)
                    .padding(.bottom, 42)
                    .padding(.top, 12)
                
                ForEach(store.state.memories) { memory in
                    memoryRow(memory)
                        .background(.red.opacity(0.004))
                        .onTapGesture {
                            store.send(.openNotesByDate(memory.note.date))
                        }
                    Rectangle()
                        .frame(height: 1)
                        .padding(.vertical)
                        .foregroundStyle(.textMulticolor.opacity(0.1))
                }
            }
            .padding(.horizontal, 12)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            currentColor = .myPrimary.opacity(0.5)
        }
        .background {
            VStack {
                Spacer()
                Text("Хорошо, что мы это записали")
                    .font(.mySemiBoldItalic(size: 16))
                    .foregroundStyle(.myPrimatyMulticolor)
                    .padding(.bottom, 16)
            }
        }
    }
    
    @ViewBuilder
    private func memoryRow(_ memory: Memory) -> some View {
        HStack(spacing: 12) {
            friendsOrOwnerIndicatorView(memory.note)
            
            VStack(alignment: .leading, spacing: 0) {
                
                Text(memory.period.text + " /  " + memory.note.date.toReadable1())
                    .foregroundStyle(.textMulticolor.opacity(0.8))
                    .font(.myRegular(size: 12))
                
                Spacer(minLength: 6)
                
                if let title = memory.note.title {
                    Text(title)
                        .foregroundStyle(.textMulticolor)
                        .font(.mySemiBold(size: 18))
                }
                
                let text = switch memory.gameCase {
                case .emojiStory(let string): string.replacingOccurrences(of: "\n", with: "")
                case .fragment(let string): "«" + string + "»"
                }
                
                Text(text)
                    .font(.myRegular(size: 16))
                    .foregroundStyle(.textMulticolor)
                    .lineLimit(2)
                    .padding(.top, 6)

            }
            Spacer()
            Image(systemName: "chevron.right")
                .padding(.trailing, 12)
        }
    }
    
    
    @ViewBuilder
    private func gameState() -> some View {
        VStack(spacing: 0) {
            let currentMemory = store.state.memories[currentMemoryIndex]
            memoryPage(currentMemory)
            Spacer()
            footer()
        }
        .padding(.horizontal, 12)
        .onChange(of: currentMemoryIndex) { _, _ in
            currentColor = Color.pickerColors.randomElement()?.opacity(0.7) ?? currentColor
        }
        .onAppear {
            currentColor = Color.pickerColors.randomElement()?.opacity(0.7) ?? currentColor
        }
    }
    
    @ViewBuilder
    private func pageController() -> some View {
        HStack {
            ForEach(0..<store.state.memories.count, id: \.self) { index in
                Rectangle()
                    .frame(height: 4)
                    .cornerRadius(2)
                    .foregroundStyle( index <= currentMemoryIndex ? .myPrimary : .textMulticolor.opacity(0.3))
            }
        }
    }
    
    @ViewBuilder
    private func memoryPage(_ memory: Memory) -> some View {
        ScrollView {
            MemoryStarTrail(count: store.state.memories.count,
                            colors: Color.pickerColors,
                            currentIndex: currentMemoryIndex)
            .frame(height: 150)
            
            ZStack {
                Text(memory.period.text)
                    .font(.mySemiBoldItalic(size: 20))
                    .foregroundStyle(currentColor)
                
                Text(memory.period.text)
                    .font(.mySemiBoldItalic(size: 20))
                    .foregroundStyle(currentColor.opacity(0.9))
            }
            
            Text(memory.note.date.toReadable1())
                .foregroundStyle(.textMulticolor)
                .font(.mySemiBold(size: 26))
                .padding(.top, 6)
            
            if isShowFullStory {

                switch memory.gameCase {
                case .emojiStory(let string):
                    Text(string)
                        .multilineTextAlignment(.center)
                        .font(.myRegular(size: 24))
                case .fragment: EmptyView()
                }
                
                noteView(memory.note)
            } else {
                gamePageView(memoryGame: memory.gameCase)
                Spacer()
            }
        }.scrollIndicators(.hidden)
    }
    
    @ViewBuilder
    private func noteView(_ note: Note) -> some View {
        if let owner = note.owner {
            HStack {
                Circle()
                    .fill(Color(hex: owner.color))
                    .frame(height: 16)
                Group {
                    Text("Автор:")
                    Text(owner.name)
                }
                .font(.myMedium(size: 16))
                .foregroundStyle(.textMulticolor.opacity(0.8))
                Spacer()
            }.padding(.top, 32)
        } else if !note.friends.isEmpty {
            HStack {
                Group {
                    Text("Друзья:")
                    Text(note.friends.map { $0.name }.joined(separator: ", "))
                }
                .font(.myMedium(size: 16))
                .foregroundStyle(.textMulticolor.opacity(0.8))
                
                Spacer()
            }.padding(.top, 32)
        }
        
        VStack(alignment: .leading, spacing: 16) {
            if let title = note.title {
                Text(title)
                    .font(.mySemiBold(size: 20))
                    .foregroundStyle(.textMulticolor)
            }
            HStack {
                Text(note.text)
                    .font(.myRegular(size: 18))
                    .foregroundStyle(.textMulticolor)
                Spacer()
            }
        }
        .padding(12)
        .padding(.leading, note.owner != nil || !note.friends.isEmpty ? 20 : 0)
        .overlay(alignment: .leading) {
            friendsOrOwnerIndicatorView(note)
        }
        .padding(.top, 8)
    }
    
    @ViewBuilder
    private func friendsOrOwnerIndicatorView(_ note: Note) -> some View {
        if let owner = note.owner {
            WavyLine(amplitude: 8, wavelength: 32)
                .stroke(Color(hex: owner.color), lineWidth: 3)
                .frame(width: 16)
        } else if !note.friends.isEmpty {
            let colors = note.friends.map { Color(hex: $0.color) }
            Rectangle()
                .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                .frame(width: 16)
        }
    }
    
    @ViewBuilder
    private func footer() -> some View {
        VStack {
            if isShowFullStory {
                
                Button {
                    store.send(.openNotesByDate(store.state.memories[currentMemoryIndex].note.date))
                } label: {
                    HStack {
                        Text("Вспомнить этот день")
                            .font(.myMedium(size: 14))
                            .foregroundStyle(.myPrimatyMulticolor)
                        Image(systemName: "chevron.right")
                            .font(.myRegular(size: 12))
                            .padding(.trailing, 12)
                            .foregroundStyle(.myPrimatyMulticolor)
                    }
                }
                .padding(.bottom, 6)
                .padding(.leading, 16)
                
            }
            
            Button {
                withAnimation {
                    if isShowFullStory {
                        currentMemoryIndex += 1
                        if currentMemoryIndex == store.state.memories.count {
                            isShowGameSatate = false
                        }
                    }
                    
                    isShowFullStory.toggle()
                }
            } label: {
                Text(isShowFullStory ? "Далее" : "Открыть историю")
                    .foregroundStyle(.titleDark)
                    .font(.myMedium(size: 16))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }.buttonStyle(.glassProminent)
                .tint(.myPrimary)
        }
    }
    
    @ViewBuilder
    private func gamePageView(memoryGame: MemoryGamePriview) -> some View {
        switch memoryGame {
        case .emojiStory(let string):
            Text(string)
                .multilineTextAlignment(.center)
                .font(.myRegular(size: 24))
                .padding(.top, 32)
            Spacer()
            Text("Поймешь, что за история тут зашифрована?")
                .font(.myMedium(size: 16))
                .foregroundStyle(.textMulticolor.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.top, 32)
        case .fragment(let string):
            Text("«" + string + "»")
                .multilineTextAlignment(.center)
                .font(.mySemiBoldItalic(size: 22))
                .padding(.top, 32)
            Spacer()
            Text("Помнишь, что тогда случилось?")
                .font(.myMedium(size: 16))
                .foregroundStyle(.textMulticolor.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.top, 32)
        }
    }
}


#Preview {
    NavigationStack {
        ScreenBuilder.previewBuilder.getScreen(type: .memories)
    }
}
