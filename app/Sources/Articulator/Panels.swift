import SwiftUI

let pink = NSColor(srgbRed: 1, green: 107/255, blue: 128/255, alpha: 1)

struct Notes: View {
    @ObservedObject var library: Library
    let open: (Int64) -> Void
    let create: (String?) -> Void
    let move: (Int64, String?) -> Void
    let newFolder: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            List(selection: Binding<Int64?>(get: { library.selected }, set: { if let id = $0 { open(id) } })) {
                section(nil)
                ForEach(library.folders, id: \.self) { folder in section(folder) }
            }.listStyle(.sidebar).tint(Color(pink))
            HStack {
                Button("New Folder", systemImage: "folder.badge.plus", action: newFolder)
                    .buttonStyle(.borderless)
                Spacer()
            }.padding(16)
        }
    }

    private func section(_ folder: String?) -> some View {
        Section {
            ForEach(library.notes.filter { $0.folder == folder }) { note in
                Label(note.title, systemImage: "note.text")
                    .lineLimit(1).help(note.title).tag(note.id)
                    .contextMenu {
                        if note.folder != nil { Button("Move to Notes") { move(note.id, nil) } }
                        ForEach(library.folders.filter { $0 != note.folder }, id: \.self) { name in
                            Button("Move to \(name)") { move(note.id, name) }
                        }
                    }
            }
        } header: {
            HStack {
                Text(folder ?? "Notes").lineLimit(1)
                Spacer()
                Button("New note in \(folder ?? "Notes")", systemImage: "plus") { create(folder) }
                    .labelStyle(.iconOnly).buttonStyle(.borderless).padding(.trailing, 8)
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
        if let session {
            WordPanel(session: session)
        } else if let rewrite {
            VStack(alignment: .leading, spacing: 16) {
                Text("Rewrite for clarity").font(.headline)
                switch rewrite {
                case .loading:
                    HStack { ProgressView().controlSize(.small); Text("Revising selection…") }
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
            if command == .craft { Text("Fixed examples").font(.subheadline.weight(.semibold)) }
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
                Text("Fixed examples").font(.subheadline.weight(.semibold))
                Text("⌘K   Find patterns")
            case .craft:
                Text("A then B then AB").bold()
                Text("Two qualities can combine into a comic third beat. Use it when the tone allows a joke.")
                Text("Library example").foregroundStyle(.secondary)
                Text("spontaneous and denuded and spontaneously denuded").italic()
            case .clarity:
                Text("Select a passage to rewrite.")
            }
            Spacer()
            Text("esc  Dismiss").font(.callout).foregroundStyle(.primary.opacity(0.75))
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
    }
}
