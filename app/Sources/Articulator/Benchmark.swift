import AppKit
import GRDB

@MainActor
func benchmark(_ editor: Editor) async throws {
    let text = editor.text
    let window = editor.window
    let fixture = String(repeating: "A short line of plain text.\n", count: 4000)
    let seed = CommandLine.arguments.contains("--seed")
    guard seed || text.string == fixture else { throw CocoaError(.fileReadCorruptFile) }
    guard window.firstResponder === text && text.isEditable else { throw CocoaError(.validationMissingMandatoryProperty) }
    func draw() {
        window.displayIfNeeded()
        CATransaction.flush()
    }
    draw()
    FileHandle.standardOutput.write(Data("ready\n".utf8))
    if !seed {
        var edits: [Double] = [], scrolls: [Double] = []
        for i in 1...40 {
            let start = CACurrentMediaTime()
            text.insertText("x", replacementRange: text.selectedRange())
            draw()
            edits.append((CACurrentMediaTime() - start) * 1000)
            guard text.selectedRange().location == i else { throw CocoaError(.fileWriteUnknown) }
            try await Task.sleep(for: .milliseconds(20))
        }
        guard text.string == String(repeating: "x", count: edits.count) + fixture else {
            throw CocoaError(.fileWriteUnknown)
        }
        for _ in 1...40 {
            let before = text.visibleRect.minY
            let start = CACurrentMediaTime()
            text.scroll(NSPoint(x: 0, y: before + 120))
            draw()
            scrolls.append((CACurrentMediaTime() - start) * 1000)
            guard text.visibleRect.minY > before else { throw CocoaError(.fileReadUnknown) }
            try await Task.sleep(for: .milliseconds(20))
        }
        var usage = rusage()
        guard getrusage(RUSAGE_SELF, &usage) == 0 else { throw CocoaError(.fileReadUnknown) }
        let memory = Double(usage.ru_maxrss) / 1_048_576
        print(String(decoding: try JSONEncoder().encode(["edit": edits, "scroll": scrolls, "peakRSS": [memory]]), as: UTF8.self))
    }
    text.selectAll(nil)
    text.insertText(fixture, replacementRange: text.selectedRange())
    guard editor.flush() else { throw CocoaError(.fileWriteUnknown) }
    let saved = try await editor.library.database.read { db in
        try String.fetchOne(db, sql: "SELECT body FROM note JOIN session ON note.id = session.selected")
    }
    guard saved == fixture else { throw CocoaError(.fileWriteUnknown) }
}
