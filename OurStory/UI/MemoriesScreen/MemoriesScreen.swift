import SwiftUI

struct MemoriesScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: MemoriesScreenStore
    private var screenBuilder: ScreenBuilder
    
    @State private var currentMemoryIndex: Int = 0
    @State private var isShowFullStory: Bool = false
    @State private var isShowGameSatate: Bool = true
    
    init(store: MemoriesScreenStore, screenBuilder: ScreenBuilder) {
        self.store = store
        self.screenBuilder = screenBuilder
    }
    
    var body: some View {
        
        if isShowGameSatate, store.state.memories.count > currentMemoryIndex {
            gameState()
        } else {
            EmptyView()
        }
    }
    
    @ViewBuilder
    private func gameState() -> some View {
        VStack {
            pageController()
                .padding(.top, 12)
            
            Spacer()
            
            ScrollView {
                let currentMemory = store.state.memories[currentMemoryIndex]
                memoryPage(currentMemory)
            }.padding(.top, 150)
            
            nextButton()
            
        }.padding(.horizontal, 12)
            .background {
                FluidGradient(color: .myAccentColor1)
            }
    }
    
    @ViewBuilder
    private func nextButton() -> some View {
        Button {
            withAnimation {
                if isShowFullStory {
                    currentMemoryIndex += 1
                    isShowFullStory = false
                } else {
                    isShowFullStory = true
                }
            }
        } label: {
            Text(isShowFullStory ? "Далее": "Открыть историю")
                .foregroundStyle(.titleDark)
                .font(.myMedium(size: 20))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }.buttonStyle(.glassProminent)
            .tint(.myPrimary)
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
        VStack(spacing: 0) {
            ZStack {
                Text(memory.period.text)
                    .font(.mySemiBoldItalic(size: 24))
                    .foregroundStyle(.textMulticolor)
                
                Text(memory.period.text)
                    .font(.mySemiBoldItalic(size: 24))
                    .foregroundStyle(.myAccentColor1.opacity(0.9))
            }
            
            if isShowFullStory {
                screenBuilder.getComponent(type: .notesList(filter: .every(noteID: [memory.note.id]), isShowDate: false, isShowFriendsList: .constant(false)))
            } else {
                gamePageView(memoryGame: memory.gameCase)
            }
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
            Text("Поймешь, что за история тут зашифрована?")
                .font(.myMedium(size: 18))
                .foregroundStyle(.textMulticolor)
                .multilineTextAlignment(.center)
                .padding(.top, 32)
        case .fragment(let string):
            Text(string)
        }
    }
}


struct FluidGradient: View {
    let color: Color
    var intensity: Double = 0.75
    
    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            
            ZStack {
                Color.backgroundFill
                
                Ellipse()
                    .fill(
                        RadialGradient(
                            stops: [.init(color: color.opacity(intensity), location: 0),
                                    .init(color: color.opacity(intensity * 0.7), location: 0.35),
                                    .init(color: color.opacity(intensity * 0.25), location: 0.7),
                                    .init(color: color.opacity(0), location: 1)],
                            center: .center,
                            startRadius: 0,
                            endRadius: width * 0.85
                        )
                    )
                    .frame(width: width * 1.7, height: width * 1.7)
                    .scaleEffect(x: animate ? 1.12 : 1,
                                 y: animate ? 1.05 : 0.9)
                    .position(x: width * (animate ? 0.57 : 0.43),
                              y: height * (animate ? 0.38 : 0.31))
                    .opacity(animate ? 1 : 0.85)
            }
            .clipped()
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

#Preview {
    ScreenBuilder.previewBuilder.getScreen(type: .memories)
}
