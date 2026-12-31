import XCTest

final class EditorTests: XCTestCase {
    @MainActor
    private func attachWindow(_ app: XCUIApplication) {
        // The UI test runner has separate screen recording permissions from the app.
        guard CGPreflightScreenCaptureAccess() else { return }
        let shot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func testWhiteModePreservesUndoAndDraft() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        draft.typeText("First line")
        app.menuBars.menuBarItems["View"].click()
        app.menuItems["White Mode"].click()
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "")
        app.typeKey("z", modifierFlags: [.command, .shift])
        app.terminate()
        app.launch()
        XCTAssertEqual(draft.value as? String, "First line")
        app.menuBars.menuBarItems["View"].click()
        app.menuItems["White Mode"].click()
        app.typeText("!")
        XCTAssertEqual(draft.value as? String, "!First line")
    }

    @MainActor
    func testDivider() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        draft.typeText("Above\n")
        app.typeText("--")
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(draft.value as? String, "Above\n--")
        app.typeKey("-", modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "Above\n---\n")
        for key in [XCUIKeyboardKey.leftArrow, .upArrow, .delete] {
            app.typeKey(key, modifierFlags: [])
            XCTAssertEqual(draft.value as? String, "Above\n---\n")
            app.typeKey(.delete, modifierFlags: [])
            XCTAssertEqual(draft.value as? String, "Above\n")
            app.typeText("---")
            XCTAssertEqual(draft.value as? String, "Above\n---\n")
        }
        app.typeText("Below")
        XCTAssertEqual(draft.value as? String, "Above\n---\nBelow")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertEqual(draft.value as? String, "Above\n---\nBelow")
        app.typeKey(.downArrow, modifierFlags: [])
        app.typeKey(.delete, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "Above\nBelow")
        app.typeKey("z", modifierFlags: .command)
        let middle = draft.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
        middle.withOffset(CGVector(dx: 0, dy: 54)).click()
        app.typeKey(.delete, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "Above\nBelow")
    }

    @MainActor
    func testItalic() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        draft.typeText("rich")
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("i", modifierFlags: [.command, .shift])
        XCTAssertEqual(draft.value as? String, "_rich_")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "rich")
        app.typeKey("z", modifierFlags: [.command, .shift])
        XCTAssertEqual(draft.value as? String, "_rich_")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertEqual(draft.value as? String, "_rich_")
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("i", modifierFlags: [.command, .shift])
        XCTAssertEqual(draft.value as? String, "rich")
    }

    @MainActor
    func testTypingUndoAndLineDelete() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.typeText("one two")
        // A pause separates two bursts of typing, even on the same line.
        Thread.sleep(forTimeInterval: 1.3)
        draft.typeText(" three four")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "one two")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "")
        app.typeKey("z", modifierFlags: [.command, .shift])
        XCTAssertEqual(draft.value as? String, "one two")
        app.typeKey("z", modifierFlags: [.command, .shift])
        XCTAssertEqual(draft.value as? String, "one two three four")
        app.typeKey(.return, modifierFlags: [])
        draft.typeText("last line")
        app.typeKey(.delete, modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "one two three four\n")
        XCTAssertFalse(app.buttons["toggle-trash"].exists)
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "one two three four\nlast line")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "one two three four")
    }

    @MainActor
    func testEmptyTrash() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        for title in ["First", "Second"] {
            draft.typeText(title)
            app.menuBars.menuBarItems["File"].click()
            app.menuItems["Move Note to Trash"].click()
        }
        draft.typeText("Keep me")
        let trash = app.buttons["toggle-trash"]
        let empty = app.buttons["Delete All…"]
        XCTAssertFalse(empty.exists)
        trash.click()
        attachWindow(app)
        empty.click()
        XCTAssertTrue(app.staticTexts["Permanently delete all 2 notes in Trash?"].exists)
        app.buttons["Cancel"].click()
        XCTAssertTrue(app.buttons["Restore First"].exists)
        XCTAssertTrue(app.buttons["Restore Second"].exists)
        empty.click()
        app.buttons["Delete All"].click()
        XCTAssertTrue(trash.waitForNonExistence(timeout: 2))
        XCTAssertEqual(draft.value as? String, "Keep me")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        XCTAssertFalse(trash.exists)
        XCTAssertEqual(draft.value as? String, "Keep me")
    }

    @MainActor
    func testTrash() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.typeText("Keep this")
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Move Note to Trash"].click()
        XCTAssertEqual(draft.value as? String, "")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        app.buttons["toggle-trash"].click()
        app.buttons["Restore Keep this"].click()
        XCTAssertEqual(draft.value as? String, "Keep this")
        app.buttons["note-Keep this"].rightClick()
        app.menuItems["Move to Trash"].click()
        app.buttons["toggle-trash"].click()
        let erase = app.buttons["Delete Keep this permanently"]
        erase.click()
        app.buttons["Cancel"].click()
        XCTAssertTrue(erase.exists)
        erase.click()
        app.buttons["Delete Permanently"].click()
        XCTAssertTrue(erase.waitForNonExistence(timeout: 2))
    }

    @MainActor
    func testDragAndFocus() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.typeText("Drag draft")
        app.typeKey("s", modifierFlags: .command)
        app.buttons["New Folder"].firstMatch.click()
        app.typeText("Research")
        app.typeKey(.return, modifierFlags: [])
        let row = app.buttons["note-Drag draft"].firstMatch
        let folder = app.buttons["New note in Research"].firstMatch
        XCTAssertTrue(folder.waitForExistence(timeout: 3))
        let origin = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
        let window = app.windows.firstMatch.frame
        let destination = origin.withOffset(CGVector(dx: row.frame.midX - window.minX, dy: folder.frame.midY - window.minY))
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).click(forDuration: 0.15, thenDragTo: destination, withVelocity: .slow, thenHoldForDuration: 0.6)
        let moved = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            MainActor.assumeIsolated { row.frame.midY > folder.frame.midY }
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [moved], timeout: 2), .completed)
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(row.waitForExistence(timeout: 4))
        XCTAssertGreaterThan(row.frame.midY, folder.frame.midY)
        row.rightClick()
        XCTAssertTrue(app.menuItems["Move to Notes"].waitForExistence(timeout: 2))
        app.typeKey(.escape, modifierFlags: [])
        let notes = app.buttons["New note in Notes"].firstMatch
        let home = origin.withOffset(CGVector(dx: row.frame.midX - window.minX, dy: notes.frame.midY - window.minY))
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).click(forDuration: 0.15, thenDragTo: home, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertLessThan(row.frame.midY, folder.frame.midY)
        draft.click()
        app.typeKey("2", modifierFlags: .command)
        let both = draft.frame.width
        app.typeKey(".", modifierFlags: .command)
        XCTAssertGreaterThan(draft.frame.width, both + 350)
        app.typeKey(".", modifierFlags: .command)
        XCTAssertEqual(draft.frame.width, both, accuracy: 2)
        XCTAssertEqual(draft.value as? String, "Drag draft")
    }

    @MainActor
    func testFindPhrase() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.typeText("He tried to ")
        app.typeKey("i", modifierFlags: .command)
        XCTAssertTrue(app.buttons["skirt the issue"].waitForExistence(timeout: 3))
        app.typeKey(.tab, modifierFlags: [])
        XCTAssertTrue(app.staticTexts["Avoid discussing the main point."].waitForExistence(timeout: 2))
        app.typeKey(.rightArrow, modifierFlags: [])
        XCTAssertTrue(app.buttons["duck the question"].waitForExistence(timeout: 2))
        app.typeKey(.leftArrow, modifierFlags: [])
        app.typeKey(.return, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "He tried to skirt the issue")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "He tried to ")
    }

    @MainActor
    func testCancelWordSetup() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launchEnvironment["ARTICULATOR_TEST_SETUP"] = "1"
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.typeText("asdfasdf\n")
        app.typeKey("j", modifierFlags: .command)
        XCTAssertTrue(app.staticTexts["Write a few words or select a description, then press ⌘J."].waitForExistence(timeout: 2))
        XCTAssertFalse(app.secureTextFields.firstMatch.exists)
        app.typeKey("a", modifierFlags: .command)
        draft.typeText("a little sad")
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("j", modifierFlags: .command)
        XCTAssertTrue(app.secureTextFields.firstMatch.waitForExistence(timeout: 3))
        XCTAssertTrue(app.checkBoxes["Remember in Keychain"].exists)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(app.secureTextFields.firstMatch.waitForNonExistence(timeout: 2))
        XCTAssertEqual(draft.value as? String, "a little sad")
    }

    @MainActor
    func testCreateFolderAndMoveNote() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.click()
        draft.typeText("Folder draft")
        app.typeKey("s", modifierFlags: .command)
        app.buttons["New Folder"].firstMatch.click()
        app.typeText("Research")
        app.typeKey(.return, modifierFlags: [])
        let row = app.buttons["note-Folder draft"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.rightClick()
        app.menuItems["Move to Research"].click()
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.rightClick()
        XCTAssertTrue(app.menuItems["Move to Notes"].waitForExistence(timeout: 2))
        app.typeKey(.escape, modifierFlags: [])
        let header = app.buttons["New note in Research"].firstMatch
        header.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .withOffset(CGVector(dx: -60, dy: 0)).rightClick()
        app.menuItems["Delete Folder…"].click()
        app.buttons["Delete Folder"].click()
        XCTAssertTrue(header.waitForNonExistence(timeout: 2))
        XCTAssertTrue(row.exists)
        XCTAssertEqual(draft.value as? String, "Folder draft")
    }

    @MainActor
    func testWordCount() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        draft.typeText("A _quiet_ day.\n---\nHello")
        let count = app.staticTexts["word-count"]
        let corner = draft.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.96))
        draft.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).hover()
        XCTAssertFalse(count.exists)
        corner.hover()
        XCTAssertTrue(count.waitForExistence(timeout: 2))
        XCTAssertEqual(count.value as? String, "4 words")
        app.typeKey(.leftArrow, modifierFlags: [.option, .shift])
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "1 of 4 words"), object: count)
        wait(for: [selected], timeout: 2)
        app.typeKey(".", modifierFlags: .command)
        XCTAssertTrue(count.waitForNonExistence(timeout: 2))
    }

    @MainActor
    func testReuseBlankNote() {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        let blanks = app.buttons.matching(identifier: "note-New Note")
        app.typeKey("n", modifierFlags: .command)
        XCTAssertEqual(blanks.count, 1)
        draft.typeText("Saved draft")
        app.typeKey("n", modifierFlags: .command)
        draft.typeText("  ")
        app.typeKey("n", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "  ")
        app.buttons["note-Saved draft"].firstMatch.click()
        app.typeKey("n", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "  ")
        XCTAssertEqual(blanks.count, 1)
        app.typeText("New Note\nReal content")
        app.typeKey("n", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "")
        XCTAssertEqual(blanks.count, 2)
    }

    @MainActor
    func testSwitchAndRelaunch() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.click()
        draft.typeText("First draft")
        app.typeKey("n", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "")
        draft.typeText("Second draft")
        app.buttons["note-First draft"].firstMatch.click()
        XCTAssertEqual(draft.value as? String, "First draft")
        app.typeKey(.rightArrow, modifierFlags: .command)
        app.typeText(" saved")
        XCTAssertEqual(draft.value as? String, "First draft saved", "Typing after a sidebar click")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        XCTAssertEqual(draft.value as? String, "First draft saved")
        app.buttons["note-Second draft"].firstMatch.click()
        XCTAssertEqual(draft.value as? String, "Second draft")
    }

    @MainActor
    func testWritingAndPanels() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ARTICULATOR_TEST_LIBRARY"] = UUID().uuidString
        app.launch()
        let draft = app.textViews["draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.click()
        draft.typeText("A sense of ")
        app.typeKey("j", modifierFlags: .command)
        XCTAssertTrue(app.buttons["futility"].waitForExistence(timeout: 3))
        app.typeKey(.downArrow, modifierFlags: [])
        app.typeKey(.tab, modifierFlags: [])
        XCTAssertTrue(app.staticTexts["A feeling that your effort will change nothing."].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["She sensed the futility of arguing."].exists)
        XCTAssertTrue(app.staticTexts["The empty nets drove home the futility of our search."].exists)
        app.typeKey(.rightArrow, modifierFlags: [])
        XCTAssertTrue(app.buttons["helplessness"].waitForExistence(timeout: 2))
        app.typeKey(.leftArrow, modifierFlags: [])
        app.typeKey(.return, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "A sense of futility")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "A sense of ")
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("j", modifierFlags: .command)
        app.buttons["being left behind"].click()
        XCTAssertEqual(draft.value as? String, "being left behind ")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "A sense of ")
        let helper = app.toolbars.buttons["Helper"]
        helper.click()
        let instructions = app.staticTexts["Select the passage you want to revise."]
        XCTAssertTrue(instructions.waitForExistence(timeout: 2))
        XCTAssertFalse(app.staticTexts["Fixed examples"].exists)
        XCTAssertFalse(app.menuItems["Find patterns"].exists)
        attachWindow(app)
        helper.click()
        XCTAssertTrue(instructions.waitForNonExistence(timeout: 2))
        app.typeKey("a", modifierFlags: .command)
        let source = "She smiled in a way that showed she was a little embarrassed."
        app.typeText(source)
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("l", modifierFlags: .command)
        XCTAssertTrue(app.buttons["Replace selection"].waitForExistence(timeout: 3))
        XCTAssertEqual(draft.value as? String, source)
        app.typeKey(.return, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "She smiled sheepishly.")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, source)
        app.typeKey("a", modifierFlags: .command)
        app.typeText("Already clear.")
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("l", modifierFlags: .command)
        XCTAssertTrue(app.staticTexts["This already reads clearly."].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Replace selection"].exists)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "Already clear.")
        app.typeKey("a", modifierFlags: .command)
        app.typeText("Offline fixture")
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("l", modifierFlags: .command)
        XCTAssertTrue(app.buttons["Retry"].waitForExistence(timeout: 3))
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "Offline fixture")
        app.toolbars.descendants(matching: .any)["Font"].firstMatch.click()
        app.menuItems["Georgia"].click()
        XCTAssertTrue(app.menuItems["Georgia"].waitForNonExistence(timeout: 2))
        app.typeKey("a", modifierFlags: .command)
        app.typeKey(.delete, modifierFlags: [])
    }
}
