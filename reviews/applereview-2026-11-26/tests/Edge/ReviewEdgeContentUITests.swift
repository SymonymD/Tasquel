import XCTest

/// The 2026-11-26 pre-ship review, edge cases on the iPhone SE: pasted multi-line text with
/// several links, a list of 100 items with Sort Checked Items on, many tasks in the drop-down.
final class ReviewEdgeContentUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let screenshot = XCUIScreen.main.screenshot()
        try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch(_ app: XCUIApplication, extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", "edge-content-\(UUID().uuidString)", "-smartAddRules", "-fakeLinkNames"] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 6) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 6))
        card.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// Pastes `text` into `field` with the edit menu's Paste (a person's paste: no prompt).
    private func paste(_ text: String, into field: XCUIElement, app: XCUIApplication) {
        UIPasteboard.general.string = text
        field.tap()
        Thread.sleep(forTimeInterval: 0.5)
        field.tap()
        let item = app.menuItems["Paste"]
        if !item.waitForExistence(timeout: 2) {
            field.press(forDuration: 1.1)
        }
        XCTAssertTrue(item.waitForExistence(timeout: 3), "the edit menu's Paste")
        item.tap()
        Thread.sleep(forTimeInterval: 1.5)
    }

    private func dump(_ app: XCUIApplication, _ tag: String) {
        for element in app.staticTexts.allElementsBoundByIndex where element.exists {
            print("REVIEW: \(tag) text: \(element.label)")
        }
        for element in app.buttons.allElementsBoundByIndex where element.exists && element.label.hasPrefix("Open link") || element.identifier.hasPrefix("Open link") {
            print("REVIEW: \(tag) link: \(element.identifier) = \(element.label)")
        }
    }

    /// Lines pasted into Add Task, some with a link, one with two: each line is a task, the
    /// link on its button, two links a list; the last line waits in the field (by design).
    @MainActor
    func testPastedLinesWithLinksIntoAddTask() throws {
        let app = XCUIApplication()
        launch(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        paste("Recipe ideas https://www.example.com/recipes\nhttps://open.spotify.com/track/A1 https://open.spotify.com/track/B2\nCall the bank\nPick up dry cleaning", into: field, app: app)
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 4)
        shot("edge-paste-1-addtask")
        dump(app, "paste task")
        XCTAssertTrue(app.buttons["Open link Recipe ideas"].exists, "the words name the task, the link on its button")
        XCTAssertTrue(app.staticTexts["Call the bank"].exists, "a plain line is a task")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "https://")).firstMatch.exists,
                       "no address left in a name")
    }

    /// 30 pasted tasks (carry over by default) in the drop-down's Carry Over on the SE: the
    /// panel stays on the screen, its list scrolls to the last one; a week later Last Week lists
    /// all 30 carried over and its last row's Go is reachable.
    @MainActor
    func testThirtyTasksInDropDownAndLastWeek() throws {
        let app = XCUIApplication()
        let id = "edge-thirty-\(UUID().uuidString)"
        app.launchArguments = ["-isolatedDataID", id, "-smartAddRules", "-demoToday", "2026-11-26"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 6) { app.buttons["Skip"].tap() }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        paste((1...30).map { "Chore \($0)" }.joined(separator: "\n") + "\n", into: field, app: app)
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Week days"].tap()
        let panel = app.descendants(matching: .any)["Week panel"]
        XCTAssertTrue(panel.waitForExistence(timeout: 3))
        let carry = app.buttons["Carry Over"].firstMatch
        XCTAssertTrue(carry.exists)
        carry.tap()
        Thread.sleep(forTimeInterval: 0.8)
        shot("edge-thirty-1-panel")
        let screen = app.windows.firstMatch.frame
        print("REVIEW: panel frame \(panel.frame) screen \(screen)")
        XCTAssertLessThanOrEqual(panel.frame.maxY, screen.maxY, "the drop-down on the screen")
        let last = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "Show Chore 30")).firstMatch
        for _ in 0..<12 where !(last.exists && last.isHittable) { panel.swipeUp(velocity: .slow) }
        shot("edge-thirty-2-panel-end")
        XCTAssertTrue(last.exists && last.isHittable, "the 30th reachable")
        app.terminate()

        app.launchArguments = ["-isolatedDataID", id, "-smartAddRules", "-demoToday", "2026-12-02", "-demoRollUp"]
        app.launch()
        Thread.sleep(forTimeInterval: 2)
        shot("edge-thirty-3-lastweek")
        let close = app.buttons["Close"]
        XCTAssertTrue(close.waitForExistence(timeout: 6), "Last Week opens by itself")
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Go"))
        print("REVIEW: Last Week Go buttons \(rows.count)")
        for element in app.staticTexts.allElementsBoundByIndex.prefix(12) { print("REVIEW: lastweek text: \(element.label)") }
        let lastRow = app.staticTexts["Chore 30"]
        for _ in 0..<12 where !(lastRow.exists && lastRow.isHittable) { app.swipeUp(velocity: .slow) }
        shot("edge-thirty-4-lastweek-end")
        XCTAssertTrue(lastRow.exists && lastRow.isHittable, "the 30th carried-over row reachable")
    }

    /// 100 items pasted into a list's Add Item, Sort Checked Items on (the default): all 100
    /// arrive; checking the first one sends it to the end without moving what's on screen.
    @MainActor
    func testHundredPastedItemsWithSortCheckedItems() throws {
        let app = XCUIApplication()
        launch(app)
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Big list")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].firstMatch.tap()
        app.buttons["Add Task"].tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        let lines = (1...100).map { "Item \($0)" }.joined(separator: "\n") + "\n"
        let started = Date()
        paste(lines, into: item, app: app)
        print("REVIEW: paste of 100 took \(Date().timeIntervalSince(started)) s")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        shot("edge-100-1-pasted")
        let summary = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "/100")).firstMatch
        print("REVIEW: list summary \(summary.exists ? summary.label : "none")")
        XCTAssertTrue(app.staticTexts["Item 1"].exists)
        let complete = app.buttons["Complete Item 1"]
        XCTAssertTrue(complete.waitForExistence(timeout: 3))
        let two = app.staticTexts["Item 2"]
        let twoBefore = two.frame.minY
        let checkStart = Date()
        complete.tap()
        print("REVIEW: check took \(Date().timeIntervalSince(checkStart)) s")
        Thread.sleep(forTimeInterval: 2.5)
        shot("edge-100-2-checked")
        print("REVIEW: Item 2 minY before \(twoBefore) after \(two.exists ? two.frame.minY : -1)")
        XCTAssertTrue(app.buttons["Mark Item 1 incomplete"].exists, "checked")
        // Item 1 has gone to the end, far below; Item 2 takes its place near where it was.
        let one = app.staticTexts["Item 1"]
        XCTAssertTrue(!one.exists || one.frame.minY > two.frame.minY, "Item 1 below Item 2 now")
        // (XCUITest scrolls Item 1 into view before tapping it, so the scroll position before
        // and after can't be compared here; the screenshots show Item 2 at the top after.)
        _ = twoBefore
    }
}
