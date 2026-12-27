import SwiftUI

let pink = NSColor(srgbRed: 1, green: 107/255, blue: 128/255, alpha: 1)

enum WordKind: String, CaseIterable {
    case any = "All", adjective = "Adjectives", adverb = "Adverbs"
    var examples: [String] {
        switch self {
        case .any: ["resignation", "futility", "unease", "disquiet"]
        case .adjective: ["guarded", "evasive", "disingenuous"]
        case .adverb: ["glibly", "blithely", "warily"]
        }
    }
}

struct Bar: View {
    let toggleNotes: () -> Void
    let font: (String) -> Void
    let toggleHelper: () -> Void
    var body: some View {
        HStack(spacing: 18) {
            Button("Notes", systemImage: "sidebar.left", action: toggleNotes)
                .labelStyle(.iconOnly).help("Toggle notes  ⌘1")
            Spacer()
            Menu("Font") {
                ForEach(["Kalam", "Helvetica", "JetBrains Mono", "Manrope", "Inter", "Georgia"], id: \.self) { name in
                    Button(name) { font(name) }
                        .disabled(NSFont(name: name, size: 21) == nil)
                }
            }.menuStyle(.borderlessButton).fixedSize()
            Button("Helper", systemImage: "sidebar.right", action: toggleHelper)
                .labelStyle(.iconOnly).help("Toggle helper  ⌘2")
        }
        .buttonStyle(.plain).foregroundStyle(.secondary)
        .padding(.horizontal, 20).frame(maxWidth: .infinity).frame(height: 40)
    }
}

struct Notes: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Notes").foregroundStyle(.secondary)
            Label("Scratch note", systemImage: "doc.text").foregroundStyle(Color(pink))
            Spacer()
            Text("Temporary · Unsaved").font(.caption).foregroundStyle(.secondary)
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .trailing) { Color.white.opacity(0.07).frame(width: 1) }
    }
}

struct Helper: View {
    var command: Assistance?
    var choices: [String] = []
    var index = 0
    var filter = WordKind.any
    var change: (WordKind) -> Void = { _ in }
    var choose: (Int) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Fixed examples").font(.caption).foregroundStyle(.secondary)
            switch command {
            case nil:
                Text("⌘J   Find a word")
                Text("Select a sentence first").foregroundStyle(.secondary)
                Text("⌘L   Rewrite for clarity")
                Text("⌘K   Find patterns")
            case .craft:
                Text("A then B then AB").bold()
                Text("Two qualities can combine into a comic third beat. Use it when the tone allows a joke.")
                Text("Library example").foregroundStyle(.secondary)
                Text("spontaneous and denuded and spontaneously denuded").italic()
            case .words, .clarity:
                if command == .words {
                    Menu(filter.rawValue) {
                        ForEach(WordKind.allCases, id: \.self) { kind in
                            Button(kind.rawValue) { change(kind) }
                        }
                    }
                } else {
                    Text("Clarity").bold()
                }
                ForEach(choices.indices, id: \.self) { i in
                    Button(choices[i]) { choose(i) }
                        .buttonStyle(.plain).font(.title3)
                        .foregroundStyle(i == index ? Color(pink) : Color.primary)
                }
                Text(command == .words ? "↑ ↓  Choose     ↩  Insert" : "↩  Replace selection")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("esc  Dismiss").font(.caption).foregroundStyle(.secondary)
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .leading) { Color.white.opacity(0.07).frame(width: 1) }
    }
}
