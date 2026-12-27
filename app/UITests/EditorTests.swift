import XCTest

final class EditorTests: XCTestCase {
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
        let row = app.outlines.staticTexts["Folder draft"].firstMatch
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
        app.staticTexts["First draft"].firstMatch.click()
        XCTAssertEqual(draft.value as? String, "First draft")
        app.typeKey(.rightArrow, modifierFlags: .command)
        app.typeText(" saved")
        XCTAssertEqual(draft.value as? String, "First draft saved", "Typing after a sidebar click")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        XCTAssertEqual(draft.value as? String, "First draft saved")
        app.staticTexts["Second draft"].firstMatch.click()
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
        app.typeKey(.downArrow, modifierFlags: [])
        app.typeKey(.return, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "A sense of futility")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "A sense of ")
        let helper = app.toolbars.buttons["Helper"]
        helper.click()
        XCTAssertTrue(app.staticTexts["Fixed examples"].waitForExistence(timeout: 2))
        let shot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        helper.click()
        XCTAssertTrue(app.staticTexts["Fixed examples"].waitForNonExistence(timeout: 2))
        app.typeKey("a", modifierFlags: .command)
        app.typeKey("k", modifierFlags: .command)
        XCTAssertTrue(app.staticTexts["A then B then AB"].waitForExistence(timeout: 2))
        app.typeKey(.escape, modifierFlags: [])
        app.typeKey("l", modifierFlags: .command)
        app.typeKey(.return, modifierFlags: [])
        XCTAssertEqual(draft.value as? String, "It might help.")
        app.typeKey("z", modifierFlags: .command)
        XCTAssertEqual(draft.value as? String, "A sense of ")
        app.toolbars.descendants(matching: .any)["Font"].firstMatch.click()
        app.menuItems["Georgia"].click()
        XCTAssertTrue(app.menuItems["Georgia"].waitForNonExistence(timeout: 2))
        app.typeKey("a", modifierFlags: .command)
        app.typeKey(.delete, modifierFlags: [])
    }
}
