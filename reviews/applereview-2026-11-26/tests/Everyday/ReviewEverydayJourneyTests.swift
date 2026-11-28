import XCTest

/// App Review audit 2026-11-26, Everyday flows: a week (and more) of use, with throwaway data
/// kept across launches (`-isolatedDataID`) and the app's clock moved (`-demoToday`).
final class ReviewEverydayJourneyTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: helpers

    var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    func shot(_ name: String, _ app: XCUIApplication? = nil) {
        Thread.sleep(forTimeInterval: 0.6)
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        if let app { try? app.debugDescription.write(toFile: "\(shotDir)/\(name).txt", atomically: true, encoding: .utf8) }
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func launch(_ app: XCUIApplication, id: String, today: String, extra: [String] = []) {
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

    func closePopover(_ app: XCUIApplication) {
        let dismiss = app.otherElements["PopoverDismissRegion"]
        if dismiss.exists { dismiss.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    func title(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
    }

    func text(_ app: XCUIApplication, contains s: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch
    }

    func anyElement(_ app: XCUIApplication, labelContains s: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch
    }

    func panel(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["Week panel"] }

    /// Types a line and presses Smart Add, waiting for the rules.
    func smartAdd(_ line: String, _ app: XCUIApplication) {
        let field = app.openAddTaskField()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        if !(app.keyboards.firstMatch.exists) { field.tap() }
        field.typeText(line)
        app.buttons["Smart Add"].tap()
        Thread.sleep(forTimeInterval: 3)
    }

    func returnAdd(_ line: String, _ app: XCUIApplication, wait: Double = 0.6) {
        let field = app.openAddTaskField()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        if !(app.keyboards.firstMatch.exists) { field.tap() }
        field.typeText(line + "\n")
        Thread.sleep(forTimeInterval: wait)
    }

    // MARK: exploratory journey

    /// Day one (Thanksgiving, Thu Nov 26): set up a card of every kind; then come back Friday,
    /// next Tuesday (with the roll-up) and the week after.
    @MainActor
    func testExploreWeekJourney() throws {
        let id = "everyday-journey-\(UUID().uuidString)"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-26")
        shot("J01-launch", app)
        open("Errands", app)

        smartAdd("Groceries: milk, eggs, bread", app)
        returnAdd("Pay electric bill dec 1st", app, wait: 3)
        returnAdd("Call mom next Thursday", app, wait: 3)
        returnAdd("Taxes by Friday", app, wait: 3)
        returnAdd("Clean garage", app)
        closeKeyboard(app)
        shot("J02-errands-added", app)

        // The bill's offered date: set it.
        let setBill = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        if setBill.exists {
            print("REVIEW: offered \(setBill.label)")
            setBill.tap()
            Thread.sleep(forTimeInterval: 1)
        }
        shot("J03-after-set-date", app)
        print("REVIEW: title after set date \(title(app).label)")
        if app.buttons["Moved OK"].exists { app.buttons["Moved OK"].tap() }
        if app.buttons["Bar Back to This Week"].exists && app.buttons["Bar Back to This Week"].isHittable {
            app.buttons["Bar Back to This Week"].tap(); Thread.sleep(forTimeInterval: 1)
        }

        // Goals in Fitness.
        let close = app.buttons["Close Errands"]
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
        open("Fitness", app)
        smartAdd("Water 8 glasses a day", app)
        shot("J04-water-editor", app)
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        smartAdd("Screen time no more than 2 hours a day", app)
        shot("J05-limit-editor", app)
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        closeKeyboard(app)
        shot("J06-health", app)
    }

    /// Day one's set-up: Errands (a list, a monthly bill dated Tue Dec 1, a task for next
    /// Thursday, one by Friday, a plain one) and Fitness (a Day goal, a Day limit).
    func setUpDayOne(_ app: XCUIApplication) {
        open("Errands", app)
        smartAdd("Groceries: milk, eggs, bread", app)
        returnAdd("Pay electric bill dec 1st", app, wait: 3)
        returnAdd("Call mom next Thursday", app, wait: 3)
        returnAdd("Taxes by Friday", app, wait: 3)
        returnAdd("Clean garage", app)
        closeKeyboard(app)
        let setBill = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        if setBill.exists { setBill.tap(); Thread.sleep(forTimeInterval: 1) }
        app.buttons["Close Errands"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        open("Fitness", app)
        smartAdd("Water 8 glasses a day", app)
        app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8)
        smartAdd("Screen time no more than 2 hours a day", app)
        app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8)
        closeKeyboard(app)
    }

    var journeyIDFile: String { "\(shotDir)/journey-id.txt" }

    /// Stage 1, Thanksgiving: set up, log, check, swipe-delete and Undo; the drop-down.
    @MainActor
    func testJourney1DayOne() throws {
        let id = "everyday-later-\(UUID().uuidString)"
        try id.write(toFile: journeyIDFile, atomically: true, encoding: .utf8)
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-26")
        setUpDayOne(app)
        // Log: three glasses, 2h 30m of screen time.
        let addWater = app.buttons["Add 1"].firstMatch
        for _ in 0..<3 { addWater.tap(); Thread.sleep(forTimeInterval: 0.3) }
        let types = app.buttons.matching(identifier: "plus").allElementsBoundByIndex.filter { $0.label == "Type an amount" }
        if types.count >= 2 {
            types[1].tap()
            let minutes = app.textFields["Amount minutes"]
            if minutes.waitForExistence(timeout: 3) {
                minutes.typeText("150")
                app.buttons["Add amount"].tap()
            }
        }
        Thread.sleep(forTimeInterval: 0.8)
        shot("L01-fitness-logged", app)
        app.buttons["Close Fitness"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        shot("L02-closed-cards", app)

        // Errands: check milk, make Groceries repeating, swipe-delete and undo.
        open("Errands", app)
        app.buttons["Complete milk"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Task options: List, Carry Over"].firstMatch.tap()
        app.buttons["Repeating"].firstMatch.tap()
        closePopover(app)
        shot("L03-errands-day1", app)
        let garage = app.staticTexts["Clean garage"]
        let screen = app.windows.firstMatch.frame
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 60, dy: garage.frame.midY))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: -150, dy: 0)))
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        delete.tap()
        XCTAssertTrue(app.buttons["Undo delete"].waitForExistence(timeout: 3))
        shot("L04-deleted", app)
        app.buttons["Undo delete"].tap()
        XCTAssertTrue(garage.waitForExistence(timeout: 3), "undo brings it back")
        shot("L05-undone", app)

        // The drop-down, every group.
        app.buttons["Week days"].tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        shot("L06-panel-dates", app)
        for group in ["Goals", "One-Time", "Carry Over", "Later"] {
            let b = app.buttons[group].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.6); shot("L06-panel-\(group)", app) }
        }
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Stage 2: Friday, then next Tuesday with the roll-up.
    @MainActor
    func testJourney2NextWeek() throws {
        let id = try String(contentsOfFile: journeyIDFile, encoding: .utf8)
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-27")
        shot("L07-friday-closed", app)
        open("Fitness", app)
        shot("L08-friday-fitness", app)
        app.buttons["Close Fitness"].tap(); Thread.sleep(forTimeInterval: 0.6)
        open("Errands", app)
        shot("L09-friday-errands", app)

        app.terminate()
        launch(app, id: id, today: "2026-12-01", extra: ["-demoRollUp"])
        let sheet = app.navigationBars["Last Week"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 8), "Last Week opens by itself")
        shot("L10-rollup", app)
        for group in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[group].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.6); shot("L10-rollup-\(group)", app) }
        }
        app.buttons["Close"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        shot("L11-tuesday-closed", app)
        open("Errands", app)
        shot("L12-tuesday-errands", app)
        app.buttons["Close Errands"].tap(); Thread.sleep(forTimeInterval: 0.6)
        open("Fitness", app)
        shot("L13-tuesday-fitness", app)
    }

    /// Stage 3: Thursday Dec 3 (the bill unpaid), then after a break, Wed Dec 16.
    @MainActor
    func testJourney3Later() throws {
        let id = try String(contentsOfFile: journeyIDFile, encoding: .utf8)
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-12-03")
        shot("L14-thursday-closed", app)
        open("Errands", app)
        shot("L15-thursday-errands", app)
        app.buttons["Week days"].tap()
        if panel(app).waitForExistence(timeout: 3) { shot("L16-thursday-panel", app) }
        app.buttons["Week days"].tap()

        app.terminate()
        launch(app, id: id, today: "2026-12-16", extra: ["-demoRollUp"])
        let sheet = app.navigationBars["Last Week"]
        if sheet.waitForExistence(timeout: 8) {
            shot("L17-break-rollup", app)
            for group in ["Done", "Goals", "Carried Over", "Left Behind"] {
                let b = app.buttons[group].firstMatch
                if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.6); shot("L17-break-\(group)", app) }
            }
            app.buttons["Close"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 1)
        } else { print("REVIEW: no roll-up after a break") }
        open("Errands", app)
        shot("L18-break-errands", app)
    }
}
