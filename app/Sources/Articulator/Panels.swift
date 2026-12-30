import SwiftUI

let pink = NSColor(srgbRed: 1, green: 107/255, blue: 128/255, alpha: 1)

private struct PanelBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if scheme == .light { Color.white.ignoresSafeArea() }
    }
}

struct Notes: View {
    @State private var showingTrash = false
    @State private var frames: [String: CGRect] = [:]
    @State private var viewport: CGSize = .zero
    @GestureState private var drag: (id: Int64, location: CGPoint)?
    @ObservedObject var library: Library
    let open: (Int64) -> Void
    let create: (String?) -> Void
    let move: (Int64, String?) -> Void
    let discard: (Int64) -> Void
    let restore: (Int64) -> Void
    let erase: (NoteSummary) -> Void
    let emptyTrash: () -> Void
    let deleteFolder: (String) -> Void
    let newFolder: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    section(nil)
                    ForEach(library.folders, id: \.self) { folder in section(folder) }
                    if !library.trash.isEmpty {
                        Button { showingTrash.toggle() } label: {
                            HStack {
                                Label("Trash (\(library.trash.count))", systemImage: "trash")
                                Spacer()
                                Image(systemName: showingTrash ? "chevron.down" : "chevron.right")
                                    .font(.caption).accessibilityHidden(true)
                            }.frame(minHeight: 30).contentShape(Rectangle())
                        }.buttonStyle(.plain).padding(.top, 12).padding(.horizontal, 6)
                            .accessibilityIdentifier("toggle-trash")
                            .accessibilityValue(showingTrash ? "Expanded" : "Collapsed")
                            .onDisappear { showingTrash = false }
                        if showingTrash {
                            Button("Delete All…", role: .destructive, action: emptyTrash)
                                .buttonStyle(.borderless)
                                .frame(maxWidth: .infinity, minHeight: 28, alignment: .trailing)
                                .padding(.horizontal, 6)
                                .help("Permanently delete all notes in Trash")
                            ForEach(library.trash) { note in
                                HStack {
                                    Text(note.title).lineLimit(1).help(note.title)
                                    Spacer()
                                    Button { restore(note.id) } label: {
                                        Image(systemName: "arrow.uturn.backward").frame(width: 24, height: 24)
                                    }.accessibilityLabel("Restore \(note.title)").help("Restore note")
                                    Button(role: .destructive) { erase(note) } label: {
                                        Image(systemName: "trash").frame(width: 24, height: 24)
                                    }.accessibilityLabel("Delete \(note.title) permanently").help("Delete permanently")
                                }.buttonStyle(.borderless).padding(.horizontal, 6)
                                .contextMenu {
                                    Button("Restore") { restore(note.id) }
                                    Button("Delete Permanently…", role: .destructive) { erase(note) }
                                }
                            }
                        }
                    }
                }.padding(.horizontal, 10).padding(.top, 4)
            }.tint(Color(pink)).coordinateSpace(name: "sidebar")
                .onGeometryChange(for: CGSize.self) { $0.size } action: { viewport = $0 }
                .overlay(alignment: .topLeading) {
                    if let drag, let note = library.notes.first(where: { $0.id == drag.id }) {
                        Label(note.title, systemImage: "note.text").lineLimit(1)
                            .padding(6).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6))
                            .offset(x: drag.location.x + 8, y: drag.location.y + 8)
                            .allowsHitTesting(false)
                    }
                }
            HStack {
                Button("New Folder", systemImage: "folder.badge.plus", action: newFolder)
                    .buttonStyle(.borderless)
                Spacer()
            }.padding(16)
        }
        .background { PanelBackground() }
    }

    private func sidebarRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        return content()
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            .contentShape(Rectangle())
    }

    private func moveGesture(_ note: NoteSummary) -> some Gesture {
        DragGesture(minimumDistance: 5, coordinateSpace: .named("sidebar"))
            .updating($drag) { value, state, _ in state = (note.id, value.location) }
            .onEnded { value in
                guard CGRect(origin: .zero, size: viewport).contains(value.location),
                      let name = frames.first(where: { $0.value.contains(value.location) })?.key else { return }
                let folder = name == "Notes" ? nil : name
                if folder != note.folder { move(note.id, folder) }
            }
    }

    private func section(_ folder: String?) -> some View {
        let name = folder ?? "Notes"
        let hovering = drag.map { frames[name]?.contains($0.location) == true } ?? false
        return VStack(spacing: 2) {
            sidebarRow {
                HStack {
                    Text(folder ?? "Notes").lineLimit(1).font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("folder-\(folder ?? "Notes")")
                        .foregroundStyle(.secondary).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { create(folder) } label: {
                        Image(systemName: "plus").frame(width: 24, height: 24).contentShape(Rectangle())
                    }.accessibilityLabel("New note in \(name)").buttonStyle(.borderless)
                }
            }.contextMenu {
                if let folder { Button("Delete Folder…", role: .destructive) { deleteFolder(folder) } }
            }.padding(.top, folder == nil ? 0 : 8)
            ForEach(library.notes.filter { $0.folder == folder }) { note in
                sidebarRow {
                    Button { open(note.id) } label: {
                        Label { Text(note.title).lineLimit(1) } icon: {
                            Image(systemName: "note.text").foregroundStyle(Color(pink))
                        }.frame(maxWidth: .infinity, minHeight: 30, alignment: .leading).contentShape(Rectangle())
                    }.buttonStyle(.plain).help(note.title)
                        .accessibilityIdentifier("note-\(note.title)")
                        .accessibilityAddTraits(note.id == library.selected ? .isSelected : [])
                }
                .background(note.id == library.selected ? Color.primary.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 6))
                .simultaneousGesture(moveGesture(note))
                .contextMenu {
                    if note.folder != nil { Button("Move to Notes") { move(note.id, nil) } }
                    ForEach(library.folders.filter { $0 != note.folder }, id: \.self) { name in
                        Button("Move to \(name)") { move(note.id, name) }
                    }
                    Divider()
                    Button("Move to Trash", role: .destructive) { discard(note.id) }
                }
            }
        }
        .background(hovering ? Color(pink).opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("sidebar")) } action: { frames[name] = $0 }
        .onDisappear { frames.removeValue(forKey: name) }
    }
}

struct LoadingText: View {
    let message: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var direction
    @State private var sweeping = false

    init(_ message: String) { self.message = message }

    var body: some View {
        let label = Text(message)
        label.foregroundStyle(Color.primary.opacity(0.65))
            .overlay {
                if !reduceMotion {
                    GeometryReader { proxy in
                        let width = proxy.size.width
                        let sign: CGFloat = direction == .rightToLeft ? -1 : 1
                        LinearGradient(colors: [.clear, .primary, .clear],
                                       startPoint: UnitPoint(x: 0.2, y: 0),
                                       endPoint: UnitPoint(x: 0.8, y: 1))
                            .offset(x: sign * width * (sweeping ? 1 : -1))
                            .animation(.linear(duration: 2).repeatForever(autoreverses: false),
                                       value: sweeping)
                            .onAppear { sweeping = true }
                            .onDisappear { sweeping = false }
                    }
                    .mask(label)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                }
            }
    }
}

struct Helper: View {
    enum Preview {
        case loading, result(Rewrite), failed(String)
    }
    var command: Assistance?
    var session: WordSession?
    var rewrite: Preview?
    var choose: () -> Void = {}

    var body: some View {
        content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background { PanelBackground() }
    }

    @ViewBuilder private var content: some View {
        if let session {
            WordPanel(session: session)
        } else if let rewrite {
            VStack(alignment: .leading, spacing: 16) {
                Text("Rewrite for clarity").font(.headline)
                switch rewrite {
                case .loading:
                    LoadingText("Revising selection")
                case .result(.edited(let text)):
                    ScrollView {
                        Text(verbatim: text.trimmingCharacters(in: .whitespacesAndNewlines))
                            .font(.system(size: 15)).lineSpacing(3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button(action: choose) {
                        Text("Replace selection").foregroundStyle(.black).fontWeight(.medium)
                    }
                        .buttonStyle(.borderedProminent).tint(Color(pink))
                        .help("Replace selection (Return)")
                case .result(.unchanged):
                    Text("This already reads clearly.")
                case .result(.unclear):
                    Text("Select a longer passage or clarify what you mean, then press ⌘L.")
                case .failed(let message):
                    Text(message)
                    Button("Retry", action: choose)
                }
                if case .result(.edited) = rewrite {
                    Text("↩  Replace     esc  Dismiss").font(.callout)
                } else {
                    Spacer()
                    Text("esc  Dismiss").font(.callout)
                }
            }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
        } else {
            examples
        }
    }

    private var examples: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch command {
            case .phrases:
                Text("Idioms and phrases").font(.headline)
                Text("Write a few words or select a description, then press ⌘I.")
            case .words:
                Text("Find a word").font(.headline)
                Text(WordError.insufficientContext.localizedDescription)
            case nil:
                Text("⌘J   Find a word")
                Text("⌘I   Find an idiom or phrase")
                Text("Place the cursor where a word belongs, or select a description to replace.").foregroundStyle(.secondary)
                Text("⌘L   Rewrite for clarity")
                Text("Select the passage you want to revise.").foregroundStyle(.secondary)
            case .clarity:
                Text("Select a passage to rewrite.")
            }
            Spacer()
            Text("esc  Dismiss").font(.callout).foregroundStyle(.primary.opacity(0.75))
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
    }
}
