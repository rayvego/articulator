import AppKit
import GRDB

struct FixtureWords: WordProvider {
    func stream(_ request: WordRequest, receive: @escaping @MainActor @Sendable (String) -> Void) async throws {
        switch request {
        case .clarity(let passage):
            if passage.description == "Offline fixture" { throw URLError(.notConnectedToInternet) }
            if passage.description == "Already clear." {
                await receive(#"{"status":"unchanged","replacement":""}"#)
            } else {
                await receive(#"{"status":"edited","replacement":"She smiled sheepishly."}"#)
            }
        case .meaning(_, "skirt the issue"):
            await receive(#"{"meaning":"Avoid discussing the main point.","examples":["Please don’t skirt the issue.","He tried to skirt the issue again."]}"#)
        case .meaning:
            await receive(#"{"meaning":"A feeling that your effort will change nothing.","examples":["She sensed the futility of arguing.","The empty nets drove home the futility of our search."]}"#)
        case .suggestions(let query):
            if query.passage.before == "The first thing I noticed was " {
                try await Task.sleep(for: .seconds(3))
            }
            if query.phrases {
                let phrases = query.anchor == nil
                    ? ["skirt the issue", "beat around the bush", "dance around the question", "avoid getting to the heart of the matter"]
                    : ["duck the question", "sidestep the point"]
                for phrase in phrases { await receive(phrase) }
                return
            }
            if query.passage.before == "Offline fixture" { throw URLError(.notConnectedToInternet) }
            if query.kind == .adverb { await receive("glibly"); return }
            if query.kind == .adjective { await receive("wistful"); return }
            let words = query.anchor == nil
                ? ["resignation", "futility", "unease", "disquiet", "relief", "being left behind", "wonder", "longing"]
                : ["helplessness", "powerlessness"]
            for word in words { await receive(word) }
        }
    }
}

private func check(_ passed: Bool, _ message: String = "", line: Int = #line) {
    if !passed {
        print("Verification failed at line \(line): \(message)")
        exit(1)
    }
}

private func verifyVocabulary() throws {
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: dir) }
    let words = dir.appending(path: "words.md")
    let phrases = dir.appending(path: "idioms-and-phrases.md")
    let passage = try Passage("He tried to ", range: NSRange(location: 12, length: 0))
    let word = Gemini(key: "", bank: .words(words))
    let phrase = Gemini(key: "", bank: .phrases(phrases))
    func prompt(_ provider: Gemini, _ request: WordRequest) throws -> String {
        struct Payload: Decodable {
            struct Content: Decodable {
                struct Part: Decodable { let text: String }
                let parts: [Part]
            }
            let contents: [Content]
        }
        let payload = try JSONDecoder().decode(Payload.self, from: provider.payload(request))
        return payload.contents.flatMap(\.parts).map(\.text).joined()
    }
    let query = WordRequest.suggestions(WordQuery(passage: passage, kind: .any, reach: .precise,
                                                  anchor: nil, exclude: [], phrases: true))
    let initial = try prompt(word, .clarity(passage))
    let idioms = try prompt(phrase, query)
    check(!initial.contains("Optional word bank:") && !idioms.contains("Optional phrase bank:"), "Expected general vocabulary")
    try "**Lavender** - private gloss\n- private example\n**two words** - skip".write(to: words, atomically: true, encoding: .utf8)
    let first = try prompt(word, .clarity(passage))
    check(first.contains("bank: lavender") && !first.contains("private gloss") && !first.contains("private example")
          && !first.contains("two words"))
    try "**juniper** - private".write(to: words, atomically: true, encoding: .utf8)
    let second = try prompt(word, .suggestions(WordQuery(passage: passage, kind: .any, reach: .precise,
                                                         anchor: "try", exclude: [])))
    check(second.contains("bank: juniper") && !second.contains("lavender"))
    for heading in ["hold the line", "change the subject"] {
        try "**\(heading)** - hidden gloss".write(to: phrases, atomically: true, encoding: .utf8)
        let result = try prompt(phrase, query)
        check(result.contains(heading) && !result.contains("hidden gloss"))
    }
    let meaning = try prompt(phrase, .meaning(passage, "try"))
    check(!meaning.contains("change the subject"))
    try FileManager.default.removeItem(at: phrases)
    let removed = try prompt(phrase, query)
    check(removed == idioms, "Removed list still included")
    print("Passed general vocabulary, live updates, removal, and exclusion of definitions and examples")
}

@MainActor
private final class HideOthersProbe: NSObject {
    private var received = false
    @objc func hideOtherApplications(_ sender: Any?) { received = true }

    func verifyShortcut(in window: NSWindow) {
        guard let menu = NSApp.mainMenu,
              let item = menu.items.first?.submenu?.item(withTitle: "Hide Others"),
              item.action == #selector(NSApplication.hideOtherApplications(_:)),
              item.target === NSApp else {
            check(false, "Missing native Hide Others command")
            return
        }
        // Exercise AppKit key matching without rearranging the user's desktop.
        item.target = self
        defer { item.target = NSApp }
        let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.command, .option],
            timestamp: 0, windowNumber: window.windowNumber, context: nil,
            characters: "˙", charactersIgnoringModifiers: "h", isARepeat: false, keyCode: 4)!
        check(menu.performKeyEquivalent(with: event) && received, "⌥⌘H did not reach Hide Others")
        print("Passed Hide Others shortcut routing")
    }
}

@MainActor
private func verifyTimestamps(_ fresh: Library) throws {
    func dates(_ library: Library, _ id: Int64) throws -> (String?, String?) {
        try library.database.read { db in
            guard let row = try Row.fetchOne(db, sql: "SELECT created_at, updated_at FROM note WHERE id = ?", arguments: [id])
                else { throw CocoaError(.fileNoSuchFile) }
            return (row["created_at"], row["updated_at"])
        }
    }
    let first = try dates(fresh, fresh.selected)
    check(first.0 != nil && first.0 == first.1, "Initial note dates")
    let db = try DatabaseQueue()
    try Library.migrations(newLibrary: false).migrate(db, upTo: "trash")
    try db.write { db in
        try db.execute(sql: """
            UPDATE note SET title = 'Existing note', body = 'Existing note' WHERE id = 1;
            INSERT INTO note(title, body, trashed) VALUES ('Removed', 'Removed', 1);
            """)
    }
    let library = try Library(database: db, preferences: fresh.preferences)
    let old = try dates(library, 1)
    let removed = try dates(library, 2)
    check(old == (nil, nil) && removed == (nil, nil), "Invented legacy dates")
    let body = try library.open(1)
    check(body == "Existing note" && library.trash.first?.id == 2)
    try db.write { try Draft(id: 1, body: "Edited").write($0) }
    let edited = try dates(library, 1)
    check(edited.0 == nil && edited.1?.hasSuffix("Z") == true, "Legacy edit dates")
    _ = try library.discard(1)
    let replacement = try dates(library, library.selected)
    check(replacement.0 != nil && replacement.0 == replacement.1, "Replacement dates")
    try library.create(in: nil)
    let id = library.selected
    let created = try dates(library, id)
    check(created.0 != nil && created.0 == created.1, "New note dates")
    let past = "2000-01-01T00:00:00.000Z"
    try db.write { db in
        try db.execute(sql: "UPDATE note SET updated_at = ? WHERE id = ?", arguments: [past, id])
        try Draft(id: id, body: "").write(db)
    }
    let unchanged = try dates(library, id)
    check(unchanged == (created.0, past), "Unchanged save changed dates")
    try db.write { try Draft(id: id, body: "A draft").write($0) }
    let changed = try dates(library, id)
    check(changed.0 == created.0 && (changed.1 ?? "") > past, "Creation date changed or edit missed")
    try library.addFolder("Drafts")
    try library.move(id, to: "Drafts")
    _ = try library.discard(id)
    _ = try library.restore(id)
    let reopened = try Library(database: db, preferences: fresh.preferences)
    let retained = try dates(reopened, id)
    check(retained == changed, "Move, Trash or relaunch changed dates")
    print("Passed legacy and fresh note timestamps, edits, unchanged saves, Trash and reopen")
}

@MainActor
func verify(_ editor: Editor) async {
    if CommandLine.arguments.contains("--timestamps-only") {
        do { try verifyTimestamps(editor.library) }
        catch { print(error); exit(1) }
        return
    }
    if CommandLine.arguments.contains("--click-only") {
        await verifyClick(editor)
        return
    }
    let text = editor.text
    let window = editor.window
    func capture(_ name: String) {
        guard CommandLine.arguments.contains("--capture") else { return }
        window.displayIfNeeded()
        CATransaction.flush()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-xo", "-l", "\(window.windowNumber)", ".build/\(name).png"]
        do { try process.run() } catch { print(error); exit(1) }
        process.waitUntilExit()
        check(process.terminationStatus == 0, "Window capture failed")
    }
    guard let undo = text.undoManager else { exit(1) }
    // Synthetic keystrokes share one run loop turn. Give each edit its own event.
    undo.groupsByEvent = false
    func key(_ characters: String, command: Bool = false) {
        let codes: [String: UInt16] = ["i":34, "j":38, "l":37, "1":18, "2":19, ".":47, "-":27, "\u{7f}":51,
                                      "\u{F701}":125, "\r":36, "\u{1b}":53]
        guard let code = codes[characters], let event = NSEvent.keyEvent(with: .keyDown, location: .zero,
            modifierFlags: command ? .command : [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code) else { exit(1) }
        if command {
            NSApp.mainMenu?.update()
            check(NSApp.mainMenu?.performKeyEquivalent(with: event) == true, characters)
        } else {
            window.sendEvent(event)
        }
    }
    func width() -> CGFloat {
        window.contentView!.layoutSubtreeIfNeeded()
        check(window.firstResponder === text, "Lost keyboard focus")
        return text.enclosingScrollView?.frame.width ?? 0
    }
    let initial = width()
    if CommandLine.arguments.contains("--lookup-only") {
        let paragraph = "The path curved through the trees before it opened onto a field. The light had almost gone, and the air smelled of rain. "
        text.string = String(repeating: paragraph + paragraph + "\n\n", count: 80) + "A sense of "
        let range = NSRange(location: text.string.utf16.count, length: 0)
        text.setSelectedRange(range)
        text.scrollRangeToVisible(range)
        try? await Task.sleep(for: .milliseconds(250))
        let original = text.visibleRect
        let caret = text.firstRect(forCharacterRange: range, actualRange: nil)
        func stable() {
            check(width() == initial && text.visibleRect == original, "Lookup moved the viewport")
            check(text.firstRect(forCharacterRange: range, actualRange: nil) == caret, "Lookup moved the caret")
        }
        capture("lookup-start")
        for command in ["j", "i", "j"] {
            key(command, command: true)
            stable()
            try? await Task.sleep(for: .milliseconds(120))
            stable()
            check(editor.lookup?.page.words.isEmpty == false)
            capture("lookup-\(command)")
            key("\u{1b}")
            stable()
            check(editor.lookup == nil)
        }
        capture("lookup-end")
        text.setSelectedRange(NSRange(location: range.location - 55, length: 12))
        key("j", command: true)
        try? await Task.sleep(for: .milliseconds(150))
        capture("lookup-selection")
        key("\u{1b}")
        key(".", command: true)
        key("j", command: true)
        try? await Task.sleep(for: .milliseconds(150))
        capture("lookup-focus")
        print("Passed repeated lookups and dismissal at the end of a wrapped note")
        return
    }
    if CommandLine.arguments.contains("--count-only") {
        guard let corner = text.enclosingScrollView?.superview?.subviews.compactMap({ $0 as? WordCountCorner }).first,
              let view = NSApp.mainMenu?.item(withTitle: "View")?.submenu else { exit(1) }
        let event = NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, subtype: 0, data1: 0, data2: 0)!
        text.string = "An evening walk\n\nThe streets were quiet. A few lights were still on."
        text.setSelectedRange(NSRange(location: 0, length: 0))
        corner.mouseEntered(with: event)
        try? await Task.sleep(for: .milliseconds(150))
        capture("count-total")
        key("2", command: true)
        view.performActionForItem(at: view.indexOfItem(withTitle: "White Mode"))
        text.setSelectedRange(NSRange(location: 0, length: 15))
        corner.mouseEntered(with: event)
        try? await Task.sleep(for: .milliseconds(250))
        capture("count-selected")
        let toggle = view.indexOfItem(withTitle: "Show Word Count")
        view.performActionForItem(at: toggle)
        check(corner.subviews.first?.isHidden == true && view.item(at: toggle)?.state == .off)
        view.performActionForItem(at: toggle)
        corner.mouseExited(with: event)
        check(corner.subviews.first?.isHidden == true)
        key(".", command: true)
        corner.mouseEntered(with: event)
        try? await Task.sleep(for: .milliseconds(120))
        check(width() > initial && corner.subviews.first?.isHidden == true)
        capture("count-focus")
        print("Passed word count preference, hover exit, keyboard focus and Focus Mode")
        return
    }
    if CommandLine.arguments.contains("--privacy-only") {
        let body = "A private draft\n" + String(repeating: "The first line of the story is still a secret.\n", count: 45)
        undo.beginUndoGrouping()
        text.insertText(body, replacementRange: text.selectedRange())
        undo.endUndoGrouping()
        key("2", command: true)
        let selection = NSRange(location: 1250, length: 8)
        text.setSelectedRange(selection)
        text.scrollRangeToVisible(selection)
        try? await Task.sleep(for: .milliseconds(150))
        let offset = text.visibleRect.minY
        capture("privacy-open")
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            print("Finder unavailable for app switch")
            exit(1)
        }
        NSApp.yieldActivation(to: finder)
        finder.activate()
        try? await Task.sleep(for: .milliseconds(400))
        check(!NSApp.isActive, "App did not deactivate")
        check(window.title == "Articulator", "Autosave exposed a title")
        capture("privacy-covered")
        NSApp.activate(ignoringOtherApps: true)
        try? await Task.sleep(for: .milliseconds(300))
        check(NSApp.isActive && window.title == "A private draft", "App did not restore on activation")
        editor.setPrivacy(true)
        try? await Task.sleep(for: .milliseconds(150))
        editor.setPrivacy(false)
        try? await Task.sleep(for: .milliseconds(45))
        editor.setPrivacy(true)
        try? await Task.sleep(for: .milliseconds(200))
        capture("privacy-reversed")
        editor.setPrivacy(false)
        try? await Task.sleep(for: .milliseconds(250))
        check(text.selectedRange() == selection && text.visibleRect.minY == offset && width() < initial)
        check(window.title == "A private draft" && text.string == body)
        key(".", command: true)
        let menu = NSApp.mainMenu!.item(withTitle: "View")!.submenu!
        menu.performActionForItem(at: menu.indexOfItem(withTitle: "White Mode"))
        try? await Task.sleep(for: .milliseconds(250))
        editor.setPrivacy(true, reduceMotion: true)
        capture("privacy-white")
        editor.setPrivacy(false, reduceMotion: true)
        capture("privacy-restored")
        check(width() > initial && text.selectedRange() == selection)
        print("Passed privacy title, autosave, reversal, focus and selection checks")
        return
    }
    withExtendedLifetime(HideOthersProbe()) { $0.verifyShortcut(in: editor.window) }
    do { try verifyVocabulary() }
    catch { print("Vocabulary verification failed: \(error)"); exit(1) }
    if CommandLine.arguments.contains("--divider-only") {
        text.string = "First thought.\n---\nAnother thought.\n---"
        let end = text.string.utf16.count
        text.setSelectedRange(NSRange(location: end, length: 0))
        check(text.selectedRange() == NSRange(location: end - 3, length: 3))
        key(".", command: true)
        try? await Task.sleep(for: .milliseconds(250))
        capture("rule-final")
        key(".", command: true)
        key("2", command: true)
        let menu = NSApp.mainMenu!.item(withTitle: "View")!.submenu!
        menu.performActionForItem(at: menu.indexOfItem(withTitle: "White Mode"))
        try? await Task.sleep(for: .milliseconds(250))
        capture("rule-final-white")
        text.setSelectedRange(NSRange(location: 16, length: 0))
        check(text.selectedRange() == NSRange(location: 15, length: 4))
        try? await Task.sleep(for: .milliseconds(100))
        capture("rule-middle")
        text.setSelectedRange(NSRange(location: 0, length: 5))
        try? await Task.sleep(for: .milliseconds(100))
        capture("rule-cleared")
        return
    }
    check(window.toolbar?.visibleItems?.contains { $0.label == "Font" && $0.image != nil } == true)
    capture("notes")
    if CommandLine.arguments.contains("--capture") {
        text.string = "The first thing I noticed was "
        text.setSelectedRange(NSRange(location: text.string.utf16.count, length: 0))
        key("j", command: true)
        try? await Task.sleep(for: .milliseconds(630))
        capture("shimmer-start")
        try? await Task.sleep(for: .milliseconds(430))
        capture("shimmer-end")
        check(editor.lookup?.loading == true)
        key("\u{1b}")
        check(editor.lookup == nil && width() == initial)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        try? await Task.sleep(for: .milliseconds(100))
        let end = text.selectedRange().location
        func arrow(_ left: Bool) {
            let symbol = left ? "\u{F702}" : "\u{F703}"
            text.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero,
                modifierFlags: [.function, .numericPad], timestamp: 0, windowNumber: window.windowNumber,
                context: nil, characters: symbol, charactersIgnoringModifiers: symbol,
                isARepeat: false, keyCode: left ? 123 : 124)!)
        }
        func caretLayer() -> CALayer? { text.subviews.first { $0 is NSTextInsertionIndicator }?.layer }
        arrow(true)
        check(text.selectedRange().location == end - 1, "Caret movement delayed")
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        check((caretLayer()?.animation(forKey: "caretGlide") != nil) == !reduce, "Caret motion preference")
        try? await Task.sleep(for: .milliseconds(25))
        arrow(false)
        check(text.selectedRange().location == end, "Caret reversal")
        try? await Task.sleep(for: .milliseconds(240))
        check(caretLayer()?.presentation()?.position == caretLayer()?.position, "Caret did not settle")
        undo.beginUndoGrouping()
        text.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
            timestamp: 0, windowNumber: window.windowNumber, context: nil,
            characters: "a", charactersIgnoringModifiers: "a", isARepeat: false, keyCode: 0)!)
        undo.endUndoGrouping()
        check(text.selectedRange().location == end + 1 && text.string.hasSuffix(" a"))
        check((caretLayer()?.animation(forKey: "caretGlide") != nil) == !reduce, "Typing caret motion")
        undo.undo()
        text.string = "One\nTwo\nA much longer line"
        text.setSelectedRange(NSRange(location: 1, length: 0))
        try? await Task.sleep(for: .milliseconds(140))
        func checkGlide(_ symbol: String, code: UInt16, diagonal: Bool) {
            let before = caretLayer()!.position
            text.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero,
                modifierFlags: [.function, .numericPad], timestamp: 0, windowNumber: window.windowNumber,
                context: nil, characters: symbol, charactersIgnoringModifiers: symbol,
                isARepeat: false, keyCode: code)!)
            let after = caretLayer()!.position
            check(before.y != after.y && (!diagonal || before.x != after.x))
            check((caretLayer()?.animation(forKey: "caretGlide") != nil) == !reduce, "Vertical glide")
        }
        checkGlide("\u{F701}", code: 125, diagonal: false)
        text.setSelectedRange(NSRange(location: text.string.utf16.count, length: 0))
        try? await Task.sleep(for: .milliseconds(140))
        checkGlide("\u{F700}", code: 126, diagonal: true)
        print("Passed caret movement, typing and rapid reversal")
    }
    for sample in ["asdfasdf\n", "qwerty", "!!!!!!", "klsjdfgh", "zzzzzz", "asdf jkl"] {
        text.string = sample
        text.setSelectedRange(NSRange(location: sample.utf16.count, length: 0))
        key("j", command: true)
        check(editor.lookup == nil && text.string == sample, "Unexpected request for \(sample)")
        if sample == "asdfasdf\n" { capture("no-context") }
        editor.dismiss()
    }
    for sample in ["I", "I feel", "wistful", "glibly", "你好"] {
        check((try? Passage(sample, range: NSRange(location: sample.utf16.count, length: 0))) != nil, sample)
    }
    check((try? Passage("I felt asdfasdf", range: NSRange(location: 7, length: 8))) == nil)
    text.string = ""
    text.string = "He tried to avoid the real question."
    text.setSelectedRange((text.string as NSString).range(of: "avoid the real question"))
    key("i", command: true)
    for _ in 0..<100 where editor.lookup?.loading == true { try? await Task.sleep(for: .milliseconds(5)) }
    check(editor.lookup?.page.current == "skirt the issue")
    editor.lookup?.meaning(0)
    try? await Task.sleep(for: .milliseconds(80))
    capture("phrases")
    let bothWidth = width()
    let selectedPhrase = text.selectedRange()
    guard let menu = NSApp.mainMenu?.item(withTitle: "View")?.submenu,
          let white = menu.item(withTitle: "White Mode") else { exit(1) }
    func toggleWhite() {
        menu.performActionForItem(at: menu.index(of: white))
        check((white.state == .on) == editor.library.preferences.bool(forKey: "whiteMode"))
    }
    toggleWhite()
    try? await Task.sleep(for: .milliseconds(300))
    check(white.state == .on && window.backgroundColor == .white)
    check(width() == bothWidth && text.selectedRange() == selectedPhrase)
    capture("white")
    key(".", command: true)
    check(width() > initial && text.selectedRange() == selectedPhrase)
    capture("white-focus")
    toggleWhite()
    toggleWhite()
    toggleWhite()
    try? await Task.sleep(for: .milliseconds(300))
    check(white.state == .off && window.effectiveAppearance.name == .darkAqua)
    capture("focus")
    key(".", command: true)
    check(width() == bothWidth && text.selectedRange() == selectedPhrase)
    undo.beginUndoGrouping()
    key("\r")
    undo.endUndoGrouping()
    check(text.string == "He tried to skirt the issue.")
    undo.undo()
    check(text.string == "He tried to avoid the real question.")
    text.string = ""
    let prefix = "It's more like a sense of "
    undo.beginUndoGrouping()
    text.insertText(prefix, replacementRange: text.selectedRange())
    undo.endUndoGrouping()
    check(width() == initial)
    key("j", command: true)
    for _ in 0..<100 where editor.lookup?.loading == true { try? await Task.sleep(for: .milliseconds(5)) }
    check(editor.lookup?.page.words.count == 8)
    let firstLookup = editor.lookup
    check(width() == initial, "Word lookup resized the editor")
    capture("both")
    guard let view = window.contentView, let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(1) }
    view.cacheDisplay(in: view.bounds, to: image)
    guard let png = image.representation(using: .png, properties: [:]) else { exit(1) }
    do { try png.write(to: URL(fileURLWithPath: ".build/editor.png")) }
    catch { print(error); exit(1) }
    key("\u{F701}")
    editor.lookup?.meaning(1)
    try? await Task.sleep(for: .milliseconds(80))
    check(editor.lookup?.page.meanings["futility"]?.examples.count == 2)
    capture("meaning")
    undo.beginUndoGrouping()
    key("\r")
    undo.endUndoGrouping()
    check(text.string == prefix + "futility", "Word insertion: \(text.string)")
    undo.undo()
    check(text.string == prefix, "Undo insertion: \(text.string)")
    firstLookup?.insert("stale")
    check(text.string == prefix, "Dismissed suggestion inserted")
    key("j", command: true)
    editor.lookup?.filter(.adjective)
    editor.lookup?.filter(.adverb)
    for _ in 0..<100 where editor.lookup?.loading == true { try? await Task.sleep(for: .milliseconds(5)) }
    check(editor.lookup?.page.words == ["glibly"], "Stale filter results")
    key(".", command: true)
    text.setSelectedRange(NSRange(location: 0, length: 0))
    key(".", command: true)
    check(editor.lookup == nil && width() == initial && text.string == prefix, "Focus restored stale results")
    key("\u{1b}")
    text.selectAll(nil)
    let selection = text.selectedRange()
    key("2", command: true)
    capture("helper")
    key("\u{1b}")
    check(width() == initial && text.selectedRange() == selection && text.string == prefix)
    let draft = "She, like, smiled in a way that showed she was a little embarrassed."
    check((try? Rewrite.parse(#"{"status":"edited","replacement":"There’s a chance it will help."}"#, original: "It might help.")) == .edited("There’s a chance it will help."))
    let polite = #"{"status":"edited","replacement":"Please share your feedback."}"#
    for request in ["If you could let us know your thoughts.", "Could you please share your feedback?"] {
        check((try? Rewrite.parse(polite, original: request)) == .edited("Please share your feedback."), "Polite request")
    }
    check((try? Rewrite.parse(#"{"status":"edited","replacement":"Save two copies."}"#, original: "Save 2 copies.")) == .edited("Save two copies."))
    check((try? Passage("ASD", range: NSRange(location: 0, length: 3), forClarity: true)) != nil)
    check((try? Rewrite.parse(#"{"status":"edited","replacement":""}"#, original: draft)) == nil)
    text.string = "Before.  \(draft)\nAfter."
    let original = text.string
    text.setSelectedRange((original as NSString).range(of: " \(draft)\n"))
    key("l", command: true)
    for _ in 0..<100 where editor.replacement == nil { try? await Task.sleep(for: .milliseconds(5)) }
    check(editor.replacement == " She smiled sheepishly.\n" && text.string == original)
    capture("clarity")
    undo.beginUndoGrouping()
    key("\r")
    undo.endUndoGrouping()
    check(text.string == "Before.  She smiled sheepishly.\nAfter.")
    undo.undo()
    check(text.string == original)
    text.selectAll(nil)
    key("l", command: true)
    text.setSelectedRange(NSRange(location: 1, length: 0))
    await Task.yield()
    check(editor.replacement == nil && width() == initial && text.string == original)
    text.string = prefix
    text.selectAll(nil)
    key("1", command: true)
    check(width() > initial && text.selectedRange() == selection)
    capture("writing")
    key("2", command: true)
    window.setContentSize(NSSize(width: 900, height: 560))
    check(width() > 0 && text.selectedRange() == selection)
    key("2", command: true)
    let expanded = width()
    text.setSelectedRange(NSRange(location: 0, length: 0))
    key("j", command: true)
    check(width() == expanded)
    text.setSelectedRange(NSRange(location: 1, length: 0))
    check(width() == expanded && text.string == prefix, "Stale word choices")
    guard let picker = window.toolbar?.items.compactMap({ $0 as? NSMenuToolbarItem }).first else { exit(1) }
    for family in ["Manrope", "Inter", "Georgia"] {
        guard let entry = picker.menu.item(withTitle: family), entry.isEnabled else {
            print("Unavailable font: \(family)")
            exit(1)
        }
        picker.menu.performActionForItem(at: picker.menu.index(of: entry))
        picker.menu.update()
        check(entry.state == .on, "\(family) checkmark")
        check(text.font?.familyName == family && text.string == prefix, "\(family) font change")
        check(editor.library.preferences.string(forKey: "font") == family, "\(family) preference")
        capture(family)
    }
    print("Passed Manrope, Inter and Georgia menu selection")
    text.string = "The one I’d call _rich_. A _quiet life_. snake_case_here"
    text.setSelectedRange(NSRange(location: text.string.utf16.count, length: 0))
    editor.setFont("Manrope")
    try? await Task.sleep(for: .milliseconds(150))
    capture("italic")
    let rich = (text.string as NSString).range(of: "rich")
    let slant = text.textStorage?.attribute(.font, at: rich.location, effectiveRange: nil) as? NSFont
    check(slant != nil && slant != text.font, "Italic font")
    text.setSelectedRange(rich)
    let edit = NSApp.mainMenu!.item(withTitle: "Edit")!.submenu!
    undo.beginUndoGrouping()
    edit.performActionForItem(at: edit.indexOfItem(withTitle: "Italic"))
    undo.endUndoGrouping()
    check(text.string.contains("call rich."))
    undo.undo()
    check(text.string.contains("call _rich_."))
    toggleWhite()
    key("1", command: true)
    key("2", command: true)
    text.setSelectedRange(NSRange(location: NSMaxRange(rich) + 1, length: 0))
    check(editor.flush())
    try? await Task.sleep(for: .milliseconds(300))
    capture("italic-white")
    check(editor.window.title == "The one I’d call rich. A quiet life. snake_case_here")
    undo.beginUndoGrouping()
    text.insertText("\nA _second line_", replacementRange: NSRange(location: text.string.utf16.count, length: 0))
    undo.endUndoGrouping()
    let second = (text.string as NSString).range(of: "second")
    check(text.textStorage?.attribute(.font, at: second.location, effectiveRange: nil) as? NSFont == slant)
    print("Passed italic rendering, titles, toggle and undo")
    text.string = "A _word_ remains.\nNext"
    text.setSelectedRange(NSRange(location: 4, length: 0))
    undo.beginUndoGrouping()
    key("-")
    undo.endUndoGrouping()
    check(text.string == "A _w-ord_ remains.\nNext" && text.selectedRange().location == 5,
          "Formatting moved the insertion point")
    text.string = "Above\n\n\n\nBelow"
    text.setSelectedRange(NSRange(location: 6, length: 0))
    for count in 1...3 {
        undo.beginUndoGrouping()
        key("-")
        undo.endUndoGrouping()
        check(text.selectedRange().location == (count == 3 ? 10 : 6 + count), "Hyphen moved to wrong line")
    }
    check(text.string == "Above\n---\n\n\nBelow")
    key("\u{7f}")
    check(text.selectedRange() == NSRange(location: 6, length: 4), "Select previous divider")
    try? await Task.sleep(for: .milliseconds(100))
    capture("divider-selected")
    undo.beginUndoGrouping()
    key("\u{7f}")
    undo.endUndoGrouping()
    check(text.string == "Above\n\n\nBelow")
    undo.undo()
    check(text.string == "Above\n---\n\n\nBelow")
    print("Passed blank-line typing, divider selection, deletion and undo")
    for arrow in ["\u{F702}", "\u{F700}", "\u{7f}"] {
        text.string = "Above\n---\n"
        text.setSelectedRange(NSRange(location: 10, length: 0))
        text.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero,
            modifierFlags: arrow == "\u{7f}" ? [] : [.function, .numericPad], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: arrow,
            charactersIgnoringModifiers: arrow, isARepeat: false,
            keyCode: arrow == "\u{F702}" ? 123 : arrow == "\u{F700}" ? 126 : 51)!)
        try? await Task.sleep(for: .milliseconds(100))
        check(text.selectedRange() == NSRange(location: 6, length: 4), "Expected full divider selection")
        undo.beginUndoGrouping()
        key("\u{7f}")
        undo.endUndoGrouping()
        check(text.string == "Above\n", "Divider deletion left a blank line")
    }
    text.string = "First thought.\n---\nA _second_ thought.\nInline---hyphens.\n---"
    let lastDivider = NSRange(location: text.string.utf16.count - 3, length: 3)
    for position in lastDivider.location...NSMaxRange(lastDivider) {
        text.setSelectedRange(NSRange(location: position, length: 0))
        check(text.selectedRange() == lastDivider, "Caret inside final divider at \(position)")
    }
    try? await Task.sleep(for: .milliseconds(350))
    func checkDividers() {
        window.displayIfNeeded()
        guard let layout = text.textLayoutManager, let container = text.textContainer else { exit(1) }
        var wideFragments = 0
        layout.enumerateTextLayoutFragments(from: nil, options: [.ensuresLayout]) { fragment in
            if fragment.renderingSurfaceBounds.width >= container.size.width { wideFragments += 1 }
            return true
        }
        check(wideFragments == 2, "Expected two full-width dividers, got \(wideFragments)")
    }
    checkDividers()
    capture("divider-white")
    key("2", command: true)
    key("1", command: true)
    toggleWhite()
    try? await Task.sleep(for: .milliseconds(300))
    checkDividers()
    capture("divider-dark")
    guard let button = window.toolbar?.items.first(where: { $0.label == "Helper" }) else { exit(1) }
    let fullWidth = width()
    editor.activatePanel(button, event: .leftMouseUp, reduceMotion: true)
    check(width() < fullWidth, "Reduced motion inspector")
    editor.activatePanel(button, event: .leftMouseUp, reduceMotion: true)
    check(width() == fullWidth, "Reduced motion dismissal")
    if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
        editor.activatePanel(button, event: .leftMouseUp, reduceMotion: false)
        try? await Task.sleep(for: .milliseconds(90))
        capture("reversing")
        editor.activatePanel(button, event: .leftMouseUp, reduceMotion: false)
        try? await Task.sleep(for: .milliseconds(350))
        check(width() == fullWidth, "Panel reversal")
        print("Passed mid-transition reversal")
    }
    print("Passed editing, undo, resize, panel commands and reduced motion")
    let longNote = String(repeating: "A short line of text.\n", count: 4000)
    text.string = longNote
    let middle = NSRange(location: (longNote as NSString).length / 2, length: 5)
    text.setSelectedRange(middle)
    text.scrollRangeToVisible(middle)
    window.displayIfNeeded()
    let position = text.visibleRect.minY
    check(position > 0, "Long note did not scroll")
    key("1", command: true)
    key("2", command: true)
    _ = width()
    check(text.selectedRange() == middle && abs(text.visibleRect.minY - position) < 1, "Scrolled selection moved")
    print("Passed long note scroll and selection retention")
    do {
        try await verifyLibrary(editor)
        let id = editor.library.selected
        editor.discard(id)
        check(editor.library.trash.first?.id == id && editor.text.string == "Recoverable text")
        capture("trash")
        editor.restore(id)
        check(editor.text.string == "\n  \nA note 🐦\nLast line")
    }
    catch { print("Library verification failed: \(error)"); exit(1) }
}

@MainActor
private func verifyClick(_ editor: Editor) async {
    NSApp.activate(ignoringOtherApps: true)
    let text = editor.text
    text.string = "First line\nSecond line\nLast line"
    text.setSelectedRange(NSRange(location: text.string.utf16.count, length: 0))
    try? await Task.sleep(for: .milliseconds(180))
    let window = editor.window
    guard let start = text.subviews.first(where: { $0 is NSTextInsertionIndicator })?.layer?.position else {
        print("No insertion indicator for click test")
        exit(1)
    }
    let point = text.convert(NSPoint(x: 39, y: 26), to: nil)
    let mouse: @MainActor @Sendable (NSEvent.EventType) -> NSEvent = { type in
        NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                           timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                           context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
    }
    let sample = Timer(timeInterval: 0.035, repeats: false) { _ in
        MainActor.assumeIsolated {
            let layer = editor.text.subviews.first { $0 is NSTextInsertionIndicator }?.layer
            let glide = layer?.animation(forKey: "caretGlide") as? CABasicAnimation
            if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                check(glide == nil, "Click animated under Reduce Motion")
            } else {
                check((glide?.fromValue as? CGPoint) == start && (glide?.toValue as? CGPoint) == layer?.position,
                      "Click glide endpoints")
                let y = layer?.presentation()?.position.y ?? start.y
                check(y < start.y && y > (layer?.position.y ?? start.y), "Caret did not travel between lines")
            }
        }
    }
    sample.fireDate = Date().addingTimeInterval(0.035)
    RunLoop.main.add(sample, forMode: .eventTracking)
    let timer = Timer(timeInterval: 0.23, repeats: false) { _ in
        MainActor.assumeIsolated { NSApp.postEvent(mouse(.leftMouseUp), atStart: true) }
    }
    timer.fireDate = Date().addingTimeInterval(0.23)
    RunLoop.main.add(timer, forMode: .eventTracking)
    text.mouseDown(with: mouse(.leftMouseDown))
    check(!sample.isValid, "Mouse tracking sample missed")
    let layer = text.subviews.first { $0 is NSTextInsertionIndicator }?.layer
    check(text.selectedRange().location < 10, "Click missed first line")
    check(layer?.animation(forKey: "caretGlide") == nil, "Glide replayed on release")
    print("Passed held click without replay")
}

@MainActor
private func verifyLibrary(_ editor: Editor) async throws {
    let library = editor.library
    let text = editor.text
    let first = library.selected
    let body = "\n  \nA note 🐦\nLast line"
    func replace(_ value: String) {
        text.undoManager?.beginUndoGrouping()
        text.selectAll(nil)
        text.insertText(value, replacementRange: text.selectedRange())
        text.undoManager?.endUndoGrouping()
    }
    replace(body)
    editor.words()
    let stale = editor.lookup
    editor.newNote()
    stale?.insert("wrong note")
    check(editor.lookup == nil && text.string.isEmpty, "Lookup survived note switch")
    let other = library.selected
    check(other != first && text.string.isEmpty && text.undoManager?.canUndo == false)
    try library.addFolder("Research")
    try library.move(first, to: "Research")
    replace("Offline fixture")
    editor.words()
    for _ in 0..<100 where editor.lookup?.loading == true { try? await Task.sleep(for: .milliseconds(5)) }
    check(editor.lookup?.page.error != nil && text.string == "Offline fixture", "Offline error")
    replace("Background save")
    check(editor.lookup == nil, "Editing while offline")
    try await Task.sleep(for: .milliseconds(600))
    let saved = try await library.database.read { db in
        try String.fetchOne(db, sql: "SELECT body FROM note WHERE id = ?", arguments: [other])
    }
    check(saved == "Background save", "Autosave")
    try await library.database.write { db in
        try db.execute(sql: """
            CREATE TEMP TRIGGER rejectWrite BEFORE UPDATE ON note
            BEGIN SELECT RAISE(ABORT, 'simulated save failure'); END
            """)
    }
    replace("Recoverable text")
    try await Task.sleep(for: .milliseconds(600))
    check(editor.window.subtitle.contains("Not saved") && text.string == "Recoverable text", "Save failure recovery")
    try await library.database.write { try $0.execute(sql: "DROP TRIGGER rejectWrite") }
    check(editor.flush() && editor.window.subtitle.isEmpty)
    editor.open(first)
    check(text.string == body && editor.window.title == "A note 🐦")
    let reopened = try Library(database: DatabaseQueue(path: library.database.path), preferences: library.preferences)
    check(reopened.current.id == first && reopened.current.folder == "Research" && reopened.folders == ["Research"])
    let recovered = try reopened.open(other)
    check(recovered == "Recoverable text")
    print("Passed autosave, undo isolation, folder move, failed write, retry and reopen")
    let scratch = try DatabaseQueue()
    let isolated = try Library(database: scratch, preferences: library.preferences)
    let original = isolated.selected
    try isolated.addFolder("Research")
    try isolated.move(original, to: "Research")
    try await scratch.write { try Draft(id: original, body: body).write($0) }
    try isolated.create(in: nil)
    let second = isolated.selected
    _ = try isolated.discard(original)
    let last = try isolated.discard(second)
    check(last == "" && isolated.notes.count == 1 && isolated.trash.count == 2)
    let fresh = try Library(database: scratch, preferences: library.preferences)
    check(fresh.trash.count == 2 && fresh.current.title == "New Note")
    let restored = try fresh.restore(original)
    check(restored == body && fresh.current.folder == "Research")
    _ = try fresh.discard(original)
    try fresh.deleteFolder("Research")
    let recoveredFromDeletedFolder = try fresh.restore(original)
    check(recoveredFromDeletedFolder == body && fresh.current.folder == nil && fresh.folders.isEmpty)
    try fresh.erase(second)
    let afterErase = try Library(database: scratch, preferences: library.preferences)
    check(afterErase.trash.isEmpty && !afterErase.notes.contains { $0.id == second })
    let remaining = try afterErase.open(original)
    check(remaining == body)
    print("Passed last-note deletion, restore, folder deletion and permanent removal")
}
