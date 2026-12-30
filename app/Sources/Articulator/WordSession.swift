import SwiftUI

@MainActor
final class WordSession: ObservableObject {
    struct Page {
        let anchor: String?
        var words: [String] = []
        var selected = 0
        var meanings: [String: WordMeaning] = [:]
        var error: String?
        var needsContext = false
        var current: String? { words.indices.contains(selected) ? words[selected] : nil }
    }

    @Published private(set) var page = Page(anchor: nil)
    @Published private(set) var loading = false
    enum Definition: Equatable {
        case loading
        case failed(String)
        case ready(WordMeaning)
    }
    @Published private(set) var definition: Definition?
    @Published private(set) var kind = WordKind.any
    @Published private(set) var reach: Reach
    private var history: [Page] = []
    private var listTask: Task<Void, Never>?
    private var meaningTask: Task<Void, Never>?
    let passage: Passage
    let phrases: Bool
    let provider: any WordProvider
    let preferences: UserDefaults
    let focus: () -> Void
    let insert: (String) -> Void
    var canGoBack: Bool { !history.isEmpty }

    init(passage: Passage, provider: any WordProvider, preferences: UserDefaults, phrases: Bool,
         focus: @escaping () -> Void, insert: @escaping (String) -> Void) {
        self.passage = passage
        self.phrases = phrases
        self.provider = provider
        self.preferences = preferences
        reach = Reach(rawValue: preferences.string(forKey: phrases ? "phraseReach" : "wordReach") ?? "") ?? .precise
        self.focus = focus
        self.insert = insert
    }

    func cancel() {
        listTask?.cancel()
        meaningTask?.cancel()
        loading = false
        definition = nil
    }

    func load(anchor: String? = nil) {
        cancel()
        page = Page(anchor: anchor)
        loading = true
        let excluded = history.flatMap(\.words)
        let query = WordQuery(passage: passage, kind: kind, reach: reach, anchor: anchor, exclude: excluded, phrases: phrases)
        listTask = Task { [weak self, provider] in
            do {
                try await provider.stream(.suggestions(query)) { [weak self] word in
                    guard !Task.isCancelled, let self,
                          !excluded.contains(where: { $0.caseInsensitiveCompare(word) == .orderedSame }) else { return }
                    self.page.words.append(word)
                }
                guard !Task.isCancelled, let self else { return }
                if self.page.words.isEmpty { self.page.error = "No new matches. Try another direction." }
            } catch WordError.insufficientContext {
                guard !Task.isCancelled else { return }
                self?.page.needsContext = true
            } catch {
                guard !Task.isCancelled else { return }
                self?.page.error = error.localizedDescription
            }
            self?.loading = false
        }
        focus()
    }

    func filter(_ value: WordKind) {
        kind = value
        history.removeAll()
        load()
    }

    func style(_ value: Reach) {
        reach = value
        preferences.set(value.rawValue, forKey: phrases ? "phraseReach" : "wordReach")
        history.removeAll()
        load()
    }

    func select(_ index: Int) {
        guard page.words.indices.contains(index) else { return }
        meaningTask?.cancel()
        definition = nil
        page.selected = index
    }

    func more(_ index: Int) {
        guard page.words.indices.contains(index) else { return }
        select(index)
        history.append(page)
        load(anchor: page.current)
    }

    func back() {
        guard let previous = history.popLast() else { return }
        cancel()
        page = previous
        focus()
    }

    func meaning(_ index: Int) {
        guard page.words.indices.contains(index) else { return }
        let close = page.selected == index && definition != nil
        select(index)
        focus()
        guard !close, let word = page.current else { return }
        if let saved = page.meanings[word] { definition = .ready(saved); return }
        definition = .loading
        meaningTask = Task { [weak self, provider, passage] in
            do {
                try await provider.stream(.meaning(passage, word)) { [weak self] answer in
                    guard !Task.isCancelled else { return }
                    do {
                        let meaning = try WordMeaning.parse(answer, for: word)
                        self?.page.meanings[word] = meaning
                        self?.definition = .ready(meaning)
                    } catch { self?.definition = .failed(error.localizedDescription) }
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.definition = .failed(error.localizedDescription)
            }
        }
    }

    func handle(_ command: Selector) -> Bool {
        switch command {
        case #selector(NSResponder.moveUp(_:)): select(page.selected - 1)
        case #selector(NSResponder.moveDown(_:)): select(page.selected + 1)
        case #selector(NSResponder.moveRight(_:)): more(page.selected)
        case #selector(NSResponder.moveLeft(_:)):
            guard canGoBack else { return false }
            back()
        case #selector(NSResponder.insertTab(_:)): meaning(page.selected)
        case #selector(NSResponder.insertNewline(_:)):
            if let word = page.current { insert(word) }
        default: return false
        }
        return true
    }
}

struct WordPanel: View {
    @Environment(\.colorScheme) private var colorScheme
    private var selectedColor: Color {
        colorScheme == .light ? Color(red: 0.72, green: 0.1, blue: 0.24) : Color(pink)
    }
    @ObservedObject var session: WordSession
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if session.canGoBack {
                    Button("Back", systemImage: "chevron.left", action: session.back)
                        .labelStyle(.iconOnly).help("Back (←)")
                }
                Text(session.page.anchor.map { "Like “\($0)”" } ??
                     (session.phrases ? "Idioms and phrases" : session.passage.description.isEmpty ? "Next word" : "For your selection"))
                    .font(.headline).lineLimit(2)
                Spacer()
            }
            HStack {
                if !session.phrases {
                    Picker("Part of speech", selection: Binding(get: { session.kind }, set: session.filter)) {
                        ForEach(WordKind.allCases, id: \.self) { Text($0.rawValue) }
                    }
                }
                Picker("Style", selection: Binding(get: { session.reach }, set: session.style)) {
                    ForEach(Reach.allCases, id: \.self) { Text($0.rawValue) }
                }
            }.labelsHidden().fixedSize(horizontal: false, vertical: true)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        if session.loading && session.page.words.isEmpty {
                            LoadingText(session.page.anchor != nil ? "Finding related suggestions" :
                                        session.phrases ? "Finding phrases" : "Finding words")
                                .padding(.horizontal, 6).frame(minHeight: 32)
                        }
                        ForEach(Array(session.page.words.enumerated()), id: \.element) { index, word in
                            row(index, word).id(word)
                        }
                        if session.page.needsContext {
                            Text(session.phrases ? "Write a few words or select a description, then press ⌘I." : WordError.insufficientContext.localizedDescription)
                        } else if let error = session.page.error {
                            Text(error).font(.callout).padding(.vertical, 8)
                            Button("Retry") { session.load(anchor: session.page.anchor) }
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: session.page.current) { _, word in if let word { proxy.scrollTo(word) } }
                .onChange(of: session.definition) { _, value in
                    if value != nil, let word = session.page.current { proxy.scrollTo(word) }
                }
            }
            Text("↑ ↓  Choose     Tab  Meaning")
            Text("→  More like this     ←  Back")
            Text(session.passage.description.isEmpty ? "↩  Insert     esc  Dismiss" : "↩  Replace selection     esc  Dismiss")
        }
        .font(.callout).padding(16)
    }

    private func row(_ index: Int, _ word: String) -> some View {
        let selected = session.page.selected == index
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 2) {
                Button { session.insert(word) } label: {
                    Text(word).font(.body.weight(selected ? .semibold : .regular))
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(selected ? selectedColor : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading).contentShape(Rectangle())
                }.accessibilityAddTraits(selected ? .isSelected : [])
                Button { session.meaning(index) } label: {
                    Image(systemName: "info.circle").frame(width: 26, height: 28).contentShape(Rectangle())
                }.accessibilityLabel("Meaning of \(word)").help("Meaning (Tab)")
                Button { session.more(index) } label: {
                    Image(systemName: "chevron.right").frame(width: 26, height: 28).contentShape(Rectangle())
                }.accessibilityLabel("More like \(word)").help("More like this (→)")
            }.buttonStyle(.plain).foregroundStyle(Color.primary.opacity(0.75))
            if selected, let definition = session.definition {
                VStack(alignment: .leading, spacing: 6) {
                    switch definition {
                    case .loading: LoadingText("Looking up meaning")
                    case .failed(let message): Text(message)
                    case .ready(let entry):
                        Text("Meaning").font(.caption.weight(.semibold)).foregroundStyle(Color.primary.opacity(0.75))
                        Text(entry.meaning)
                        Text("Examples").font(.caption.weight(.semibold)).foregroundStyle(Color.primary.opacity(0.75)).padding(.top, 4)
                        ForEach(entry.examples.indices, id: \.self) { i in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(i + 1).").foregroundStyle(.secondary)
                                Text(entry.examples[i])
                            }
                        }
                    }
                }.fixedSize(horizontal: false, vertical: true).padding(.bottom, 10)
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background(selected ? Color.primary.opacity(0.07) : .clear, in: RoundedRectangle(cornerRadius: 8))
    }
}
