import XCTest

/// App Review audit 2026-11-26, Everyday flows: one test per finding or checked area.
final class ReviewEverydayFindingsTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    func shot(_ name: String, _ app: XCUIApplication? = nil) {
        Thread.sleep(forTimeInterval: 0.6)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        if let app { try? app.debugDescription.write(toFile: "\(shotDir)/\(name).txt", atomically: true, encoding: .utf8) }
    }

    func launch(_ app: XCUIApplication, id: String = "everyday-\(UUID().uuidString)", today: String = "2026-11-26", extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", id, "-smartAddRules", "-fakeLinkNames", "-demoToday", today] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        Thread.sleep(forTimeInterval: 1)
    }

    func open(_ card: String, _ app: XCUIApplication) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card),")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "card \(card)")
        button.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func title(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
    }

    func waitForTitle(_ app: XCUIApplication, not old: String, timeout: TimeInterval = 6) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while title(app).label == old && Date() < deadline { usleep(200_000) }
        return title(app).label != old
    }

    func backToThisWeek(_ app: XCUIApplication) {
        let house = app.buttons["Bar Back to This Week"]
        if house.waitForExistence(timeout: 2) { house.tap() }
        Thread.sleep(forTimeInterval: 1.2)
    }

    // MARK: Help vs. the swipe

    /// Help ▸ Tasks ▸ "Rename, Reorder and Delete" says "A swipe on a task never changes the
    /// week", and Navigate Weeks that "a swipe right hides" the trash; but a swipe right on a
    /// task's line (no trash showing) goes to the week before, and a swipe left with the trash
    /// showing to the week after (spec, What's New item 7). Help should say what happens.
    @MainActor
    func testHelpMatchesSwipeOnALine() throws {
        let app = XCUIApplication()
        launch(app)
        open("Errands", app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Alpha\n")
        closeKeyboard(app)
        let week = title(app).label
        app.staticTexts["Alpha"].swipeRight()
        let changed = waitForTitle(app, not: week)
        print("REVIEW: swipe right on a task line changed the week: \(changed) (\(title(app).label))")
        shot("H01-swipe-right-on-line", app)
        XCTAssertTrue(changed, "the app's rule: a swipe right on a line is the week's")
        backToThisWeek(app)

        app.buttons["Settings"].tap()
        _ = app.settingsButton("How to Use Tasquel")
        app.buttons["How to Use Tasquel"].tap()
        XCTAssertTrue(app.staticTexts["Is there a Someday list?"].waitForExistence(timeout: 5))
        app.buttons["Tasks"].tap()
        let entry = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "swipe a task, or a list item, to the left")).firstMatch
        for _ in 0..<6 where !(entry.exists && entry.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(entry.exists, "Help's Rename, Reorder and Delete")
        shot("H02-help-rename-reorder-delete", app)
        XCTAssertFalse(entry.label.contains("A swipe on a task never changes the week"),
                       "Help says a swipe on a task never changes the week, but a swipe right on one does")
    }

    // MARK: Half-typed, then away

    /// A task typed but not added, then the week swiped from the card's header: it's added
    /// (Help: "Anything you've typed is kept") to the week it was typed in.
    @MainActor
    func testHalfTypedTaskStaysInItsWeekOnWeekSwipe() throws {
        let app = XCUIApplication()
        launch(app)
        open("Errands", app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Buy stamps")
        let week = title(app).label
        app.staticTexts["Errands"].firstMatch.swipeLeft()
        XCTAssertTrue(waitForTitle(app, not: week), "the week changed")
        Thread.sleep(forTimeInterval: 1)
        shot("T01-half-typed-next-week", app)
        let inNext = app.staticTexts["Buy stamps"].exists
        print("REVIEW: half-typed task in next week: \(inNext)")
        backToThisWeek(app)
        shot("T02-half-typed-this-week", app)
        XCTAssertTrue(app.staticTexts["Buy stamps"].waitForExistence(timeout: 3), "added where it was typed")
        XCTAssertEqual(app.textFields["Add task"].exists ? (app.textFields["Add task"].value as? String ?? "") : "Add task", "Add task",
                       "nothing left in the field")
    }

    /// A rename left open, then the app backgrounded and brought back, then relaunched: the
    /// new name is kept, and nothing else changed.
    @MainActor
    func testRenameSurvivesBackgroundAndRelaunch() throws {
        let id = "everyday-rename-\(UUID().uuidString)"
        let app = XCUIApplication()
        launch(app, id: id)
        open("Errands", app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Call the vet\n")
        field.typeText("Pick up dry cleaning\n")
        closeKeyboard(app)
        app.staticTexts["Call the vet"].tap()
        let rename = app.descendants(matching: .any).matching(NSPredicate(format: "(elementType == %d OR elementType == %d) AND value == %@", XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue, "Call the vet")).firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 3), "renaming")
        rename.typeText(" about Rex")
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        app.activate()
        Thread.sleep(forTimeInterval: 1.5)
        shot("R01-after-background", app)
        app.terminate()
        launch(app, id: id)
        open("Errands", app)
        shot("R02-after-relaunch", app)
        XCTAssertTrue(app.staticTexts["Call the vet about Rex"].exists, "the rename was kept")
        XCTAssertTrue(app.staticTexts["Pick up dry cleaning"].exists)
    }

    // MARK: Swipes and renames

    /// A trash showing on one line while another line's name is being edited, then tapped:
    /// only that line goes, the rename is kept, and Undo brings the line back.
    @MainActor
    func testTrashWhileAnotherRowIsRenamed() throws {
        let app = XCUIApplication()
        launch(app)
        open("Errands", app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        for name in ["One", "Two", "Three"] { field.typeText(name + "\n"); Thread.sleep(forTimeInterval: 0.4) }
        closeKeyboard(app)
        let screen = app.windows.firstMatch.frame
        let three = app.staticTexts["Three"]
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 60, dy: three.frame.midY))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: -150, dy: 0)))
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        app.staticTexts["One"].tap()
        let rename = app.descendants(matching: .any).matching(NSPredicate(format: "(elementType == %d OR elementType == %d) AND value == %@", XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue, "One")).firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 3), "renaming One")
        rename.typeText("st")
        shot("S01-trash-and-rename", app)
        print("REVIEW: trash still showing while One is renamed: \(delete.exists)")
        if delete.exists && delete.isHittable {
            delete.tap()
            Thread.sleep(forTimeInterval: 1)
            shot("S02-after-trash", app)
            XCTAssertFalse(app.staticTexts["Three"].exists, "Three deleted")
            XCTAssertTrue(app.staticTexts["Two"].exists)
            closeKeyboard(app)
            XCTAssertTrue(app.staticTexts["Onest"].waitForExistence(timeout: 3), "the rename kept")
            let undo = app.buttons["Undo delete"]
            print("REVIEW: Undo after a rename was open at the delete: \(undo.exists)")
            shot("S03-undo-message", app)
            if undo.exists {
                undo.tap()
                XCTAssertTrue(app.staticTexts["Three"].waitForExistence(timeout: 3), "Undo brings Three back")
                XCTAssertTrue(app.staticTexts["Onest"].exists, "and keeps the rename")
            } else {
                XCTFail("no Undo for the delete")
            }
        }
    }

    // MARK: Last Week's summary

    /// A Day limit gone over (2h 30m of 2h max on Thursday) is "over" in Last Week's Goals, but
    /// the summary at its top counts it as a goal "partway", and adds its days to the goals'
    /// "days hit".
    @MainActor
    func testLastWeekSummaryDoesNotCallAnOverLimitPartway() throws {
        let id = "everyday-limit-\(UUID().uuidString)"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-26")
        open("Fitness", app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Screen time no more than 2 hours a day")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Stay Under"].isSelected, "a limit")
        save.tap()
        app.buttons["Type an amount"].firstMatch.tap()
        let minutes = app.textFields["Amount minutes"]
        XCTAssertTrue(minutes.waitForExistence(timeout: 3))
        minutes.typeText("150")
        app.buttons["Add amount"].tap()
        XCTAssertTrue(app.staticTexts["Today: 2h 30m · 30m over"].waitForExistence(timeout: 3), "over today")
        app.terminate()

        launch(app, id: id, today: "2026-12-01", extra: ["-demoRollUp"])
        XCTAssertTrue(app.navigationBars["Last Week"].waitForExistence(timeout: 8))
        app.buttons["Goals"].firstMatch.tap()
        let over = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "over · 0 of 4 days")).firstMatch
        XCTAssertTrue(over.waitForExistence(timeout: 3), "Goals says it went over")
        // (The summary's words for a limit are its own since the fix: "1 limit over".)
        let summary = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "limit")).firstMatch
        XCTAssertTrue(summary.exists)
        print("REVIEW: summary: \(summary.label)")
        shot("G01-limit-summary", app)
        XCTAssertFalse(summary.label.contains("partway"), "a limit gone over isn't a goal partway: \(summary.label)")
    }

    /// An unpaid monthly bill (Dec 1, never checked) weeks later: "Dec 1 · late" in its card,
    /// and its next one (Jan 1) still listed under the drop-down's Later.
    @MainActor
    func testUnpaidBillStillComesNextMonth() throws {
        let id = "everyday-bill-\(UUID().uuidString)"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-26")
        open("Errands", app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Pay electric bill dec 1st\n")
        Thread.sleep(forTimeInterval: 3)
        closeKeyboard(app)
        let set = app.buttons["Set date to Tuesday, December 1, every month"]
        XCTAssertTrue(set.waitForExistence(timeout: 5))
        set.tap()
        app.terminate()

        launch(app, id: id, today: "2026-12-16")
        if app.navigationBars["Last Week"].waitForExistence(timeout: 3) { app.buttons["Close"].firstMatch.tap() }
        open("Errands", app)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Complete Pay electric bill", "late")).firstMatch.exists,
                      "Dec 1 · late (VoiceOver: late, due …)")
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        app.buttons["Later"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        shot("B01-late-bill-later", app)
        let next = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "Show Pay electric bill")).firstMatch
        XCTAssertTrue(next.exists, "January's bill is coming up")
    }
}
