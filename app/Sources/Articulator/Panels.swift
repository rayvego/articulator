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

struct Notes: View {
    var body: some View {
        List(selection: .constant("scratch")) {
            Section("Notes") {
                Label("Scratch note", systemImage: "note.text").tag("scratch")
            }
        }.listStyle(.sidebar).tint(Color(pink))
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
            Text("Fixed examples").font(.subheadline.weight(.semibold))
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
                        .buttonStyle(.plain).font(.title3.weight(i == index ? .semibold : .regular))
                        .foregroundStyle(i == index ? Color(pink) : Color.primary)
                        .accessibilityAddTraits(i == index ? .isSelected : [])
                }
                Text(command == .words ? "↑ ↓  Choose     ↩  Insert" : "↩  Replace selection")
                    .foregroundStyle(.primary.opacity(0.75))
            }
            Spacer()
            Text("esc  Dismiss").font(.callout).foregroundStyle(.primary.opacity(0.75))
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
    }
}
