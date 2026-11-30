import SwiftUI

struct MemoriesScreen: View {
    @Environment(LocaleManager.self) private var localeManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: MemoriesScreenStore

    init(store: MemoriesScreenStore) {
        self.store = store
    }

    var body: some View {
        let _ = localeManager.currentLanguage
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                MemoriesHeader()
                if store.state.collections.isEmpty {
                    MemoriesEmptyState()
                } else {
                    ForEach(store.state.collections) { collection in
                        MemorySection(collection: collection) { note in
                            store.send(.openNote(note, kind: collection.kind))
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 18)
            .padding(.bottom, 48)
        }
        .background(.backgroundFill)
        .navigationTitle(L10n.memories)
        .scrollIndicators(.hidden)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: store.state.notes, initial: true) { store.send(.refresh) }
        .onChange(of: scenePhase) {
            if scenePhase == .active { store.send(.refresh) }
        }
        .task {
            while !Task.isCancelled {
                let calendar = Calendar.current
                guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) else { return }
                do {
                    try await Task.sleep(for: .seconds(max(1, tomorrow.timeIntervalSinceNow)))
                    store.send(.refresh)
                } catch {
                    return
                }
            }
        }
    }
}

private struct MemoriesHeader: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sparkleAppeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(.myPrimary)
                .frame(width: 48, height: 48)
                .background(.myPrimary.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                .rotationEffect(.degrees(-8))
                .symbolEffect(.bounce, value: sparkleAppeared)
                .accessibilityHidden(true)
            Text(L10n.memories)
                .font(.mySemiBold(size: 30))
                .foregroundStyle(.textMulticolor)
            Text(L10n.memoriesIntro)
                .font(.myRegular(size: 16))
                .foregroundStyle(.textMulticolor.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            if !reduceMotion { sparkleAppeared = true }
        }
    }
}

private struct MemoriesEmptyState: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "book.closed")
                .font(.largeTitle)
                .foregroundStyle(.myPrimary)
                .accessibilityHidden(true)
            Text(L10n.memoriesEmpty)
                .font(.mySemiBold(size: 20))
            Text(L10n.memoriesEmptyHint)
                .font(.myRegular(size: 16))
                .foregroundStyle(.textMulticolor.opacity(0.7))
        }
        .foregroundStyle(.textMulticolor)
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.myPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct MemorySection: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    let collection: MemoryCollection
    let open: (Note) -> Void

    private var title: String {
        switch collection.kind {
        case .onThisDayInPastYears: L10n.memoriesOnThisDayInPastYears
        case .recentMonth: L10n.memoriesMonthAgo
        case .thisMonth: L10n.memoriesThisMonth
        case .archive: L10n.memoriesFromArchive
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.mySemiBold(size: 20))
                    .foregroundStyle(.textMulticolor)
                    .fixedSize(horizontal: false, vertical: true)
                if let emoji = collection.sharedEmoji {
                    Text(emoji)
                        .font(.system(size: 20))
                        .accessibilityHidden(true)
                }
                Image(systemName: "sparkle")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.myPrimary.opacity(0.8))
                    .accessibilityHidden(true)
            }
            ForEach(collection.notes) { note in
                MemoryCard(note: note) { open(note) }
            }
        }
        .opacity(reduceMotion || appeared ? 1 : 0)
        .offset(y: reduceMotion || appeared ? 0 : 8)
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.easeOut(duration: 0.35)) { appeared = true }
            }
        }
    }
}


private struct MemoryAuthorMark: View {
    let note: Note

    var body: some View {
        if let owner = note.owner {
            WavyLine(amplitude: 6, wavelength: 20)
                .stroke(Color(hex: owner.color), lineWidth: 2)
                .accessibilityHidden(true)
        } else if !note.friends.isEmpty {
            Rectangle()
                .fill(LinearGradient(colors: note.friends.map { Color(hex: $0.color) }, startPoint: .top, endPoint: .bottom))
                .accessibilityHidden(true)
        } else {
            Color.clear.accessibilityHidden(true)
        }
    }
}

private struct MemoryCard: View {
    let note: Note
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(alignment: .top, spacing: 12) {
                MemoryAuthorMark(note: note)
                    .frame(width: 16)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(note.date, format: .dateTime.day().month(.wide).year())
                            .font(.myItalic(size: 14))
                            .foregroundStyle(.textMulticolor.opacity(0.7))
                        Spacer(minLength: 8)
                        Image(systemName: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.textMulticolor.opacity(0.6))
                            .accessibilityHidden(true)
                    }
                    if let title = note.title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(title)
                            .font(.mySemiBold(size: 16))
                            .lineLimit(2)
                    }
                    Text(note.text)
                        .font(.myRegular(size: 16))
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                    if let owner = note.owner {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: owner.color))
                                .frame(width: 14, height: 14)
                                .overlay { Circle().stroke(.textMulticolor, lineWidth: 1) }
                                .accessibilityHidden(true)
                            Text(owner.name)
                        }
                        .font(.myRegular(size: 14))
                        .foregroundStyle(.textMulticolor.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    } else if !note.friends.isEmpty {
                        Text(note.friends.map(\.name).formatted(.list(type: .and)))
                            .font(.myRegular(size: 14))
                            .foregroundStyle(.textMulticolor.opacity(0.7))
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(.textMulticolor)
            .padding(16)
            .background(.myPrimary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                if note.owner != nil {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.textMulticolor.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(MemoryCardButtonStyle())
    }
}

private struct MemoryCardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

#Preview {
    ScreenBuilder.previewBuilder.getScreen(type: .memories)
}
