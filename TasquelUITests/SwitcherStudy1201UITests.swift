import XCTest

/// The switcher study of 2026-12-01 (`reviews/switcher-study-2026-12-01/`): its fixes that only
/// the screen shows, at Linda's text size, Accessibility L. The day is fixed.
final class SwitcherStudy1201UITests: XCTestCase {
    private let largeText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    /// Screenshots for a person to look at, when `TEST_RUNNER_SHOT_DIR` names a folder.
    private let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"]

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + largeText
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        return app
    }

    private func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let shotDir { try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png")) }
    }

    /// Last Week opens tall (at half height only its heading and tabs showed), and a carried
    /// task's Go and Drop sit under its name (beside them it broke "pre- / scrip- / tion").
    @MainActor
    func testLastWeekAtLargeText() throws {
        let app = launch(["-demoData", "-demoLastWeek", "-demoRollUp", "-demoToday", "2026-12-02"])
        let heading = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Week of")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 10), "Last Week opened")
        Thread.sleep(forTimeInterval: 1)
        let screen = app.windows.firstMatch.frame
        XCTAssertLessThan(heading.frame.minY, screen.height * 0.3, "opened tall: \(heading.frame)")
        snap("ax-last-week")
        let carried = app.buttons["Carried Over"].firstMatch
        if carried.exists { carried.tap() }
        let drop = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Drop ")).firstMatch
        XCTAssertTrue(drop.waitForExistence(timeout: 3), "a carried task")
        let name = app.staticTexts[String(drop.label.dropFirst("Drop ".count))].firstMatch
        XCTAssertTrue(name.exists)
        XCTAssertGreaterThanOrEqual(drop.frame.minY, name.frame.maxY - 4, "Drop under the name: \(drop.frame), \(name.frame)")
        snap("ax-last-week-carried")
    }

    /// A task's options open as a sheet, the screen's width, so its calendar's day numbers fit
    /// (above a task, a popover broke them over two lines); the add field's prompt on next week
    /// and the delete message wrap instead of being cut.
    @MainActor
    func testOptionsAddRowAndDeleteAtLargeText() throws {
        let app = launch(["-isolatedData", "-smartAddRules", "-demoToday", "2026-12-02"])
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Refill Frank's prescription\n")
        XCTAssertTrue(app.staticTexts["Refill Frank's prescription"].waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)

        let options = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        let day = app.buttons["Monday, December 28"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        snap("ax-date-picker")
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThan(day.frame.width * 7, screen.width * 0.8, "a week across most of the screen: \(day.frame)")
        app.buttons["Cancel"].firstMatch.tap()
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 2) { done.tap() }
        Thread.sleep(forTimeInterval: 0.6)

        // The delete message, then the add row on next week.
        // A short pull from the line's end: `swipeLeft` goes by the element's width, and on this
        // wide, two-line name it went past half the line, where the week takes over (the
        // user's long swipe to the next week, 2026-12-08).
        let row = app.staticTexts["Refill Frank's prescription"].firstMatch
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 40, dy: row.frame.midY))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: -110, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.1)
        let trash = app.buttons["Delete Refill Frank's prescription"].firstMatch
        XCTAssertTrue(trash.waitForExistence(timeout: 3))
        trash.tap()
        XCTAssertTrue(app.buttons["Undo delete"].waitForExistence(timeout: 3))
        snap("ax-delete-message")
        app.buttons["Undo delete"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Next week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        let nextField = app.addTaskField
        if nextField.waitForExistence(timeout: 3) { nextField.tap() }
        snap("ax-add-row-next-week")
    }
}
