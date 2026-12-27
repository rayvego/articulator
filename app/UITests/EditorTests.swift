import XCTest

final class EditorTests: XCTestCase {
    @MainActor
    func testWritingAndPanels() throws {
        let app = XCUIApplication()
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
        app.typeKey(.delete, modifierFlags: [])
    }
}
