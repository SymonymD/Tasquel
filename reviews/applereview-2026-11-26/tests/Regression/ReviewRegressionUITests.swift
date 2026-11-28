import XCTest

/// The regression review of the 1.2 fixes (2026-11-27): around each fix, as a user meets it.
/// Every test pins its days with -demoToday and keeps its data with its own -isolatedDataID.
final class ReviewRegressionUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        let image = XCUIScreen.main.screenshot()
        try? image.pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        let attachment = XCTAttachment(screenshot: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @discardableResult
    private func launch(_ app: XCUIApplication, id: String, today: String, extra: [String] = []) -> XCUIApplication {
        app.launchArguments = ["-isolatedDataID", id, "-smartAddRules", "-demoToday", today] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        return app
    }

    private func card(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
    }

    private func open(_ app: XCUIApplication, _ name: String) {
        let button = card(app, name)
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func closeCard(_ app: XCUIApplication, _ name: String) {
        let close = app.buttons["Close \(name)"].firstMatch
        for _ in 0..<4 where close.exists && !close.isHittable { app.swipeDown(velocity: .slow) }
        if close.exists { close.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func setWeekStart(_ app: XCUIApplication, _ day: String) {
        app.buttons["Settings"].tap()
        let option = app.segmentedControls.buttons[day].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        for _ in 0..<6 where !option.isHittable { app.collectionViews.firstMatch.swipeUp(velocity: .slow) }
        option.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertTrue(option.isSelected, "weeks start on \(day)")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// Adds a goal by Smart Add in the open card and saves its editor as read.
    private func addGoal(_ app: XCUIApplication, _ words: String) {
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText(words)
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Smart Add opened the goal's editor")
        reach(app, save)
        save.tap()
        Thread.sleep(forTimeInterval: 0.6)
        closeKeyboard(app)
    }

    /// Scrolls a little at a time toward an element until it can be tapped.
    private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        let screen = app.windows.firstMatch.frame
        let mid = screen.midY
        // Clear of the header and the bottom bar too: XCUITest calls a button under the header
        // hittable, but a tap there lands on the header (corrected 2026-11-28).
        func clear() -> Bool {
            element.isHittable && element.frame.midY > screen.height * 0.2 && element.frame.midY < screen.height * 0.85
        }
        for _ in 0..<8 where !clear() {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let end = start.withOffset(CGVector(dx: 0, dy: element.frame.midY > mid ? -160 : 160))
            start.press(forDuration: 0.05, thenDragTo: end)
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    private func tapAdd(_ app: XCUIApplication, _ label: String = "Add 1") {
        let add = app.buttons[label].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3), "\(label) is there")
        for _ in 0..<4 where !add.isHittable { app.swipeUp(velocity: .slow) }
        add.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// "Open Errands, 1 of 3 tasks complete; …" → 1.
    private func completeCount(_ label: String) -> Int? {
        guard let range = label.range(of: #"(\d+) of \d+ tasks complete"#, options: .regularExpression) else { return nil }
        return Int(label[range].split(separator: " ").first ?? "")
    }

    // MARK: - Finding: a Day goal's done state after a week-start change

    /// Weeks start Sunday. "Stretch 2 days a week" (a Day goal of 1 needing 2 days) set up on
    /// Sunday Nov 22 and logged then, and on Thursday Nov 26: done, 2 of 2. Weeks then start
    /// Monday: Sunday Nov 22 leaves this week, so it's 1 of 2 days. Its check (the closed card's
    /// "N of M tasks complete" and dot, Last Week's Done, carrying over) should follow.
    @MainActor
    func testDayGoalDoneStateFollowsItsDaysAfterWeekStartSwitch() throws {
        let id = "regDone-\(UUID().uuidString.prefix(8))"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-22")          // Sunday
        setWeekStart(app, "Sunday")
        open(app, "Errands")
        addGoal(app, "Stretch 2 days a week")
        XCTAssertTrue(app.staticTexts["0/2 days"].waitForExistence(timeout: 3), "a Day goal needing 2 days")
        tapAdd(app)
        XCTAssertTrue(app.staticTexts["1/2 days"].waitForExistence(timeout: 3))
        app.terminate()

        launch(app, id: id, today: "2026-11-26")          // Thursday
        open(app, "Errands")
        tapAdd(app)
        XCTAssertTrue(app.staticTexts["2/2 days"].waitForExistence(timeout: 3), "met: Sunday and Thursday")
        closeCard(app, "Errands")
        let doneLabel = card(app, "Errands").label
        print("REVIEW: met, Sunday start: \(doneLabel)")
        shot("regDone-1-met-sunday-start")
        let doneCount = try XCTUnwrap(completeCount(doneLabel))

        setWeekStart(app, "Monday")
        let afterLabel = card(app, "Errands").label
        print("REVIEW: after switch to Monday: \(afterLabel)")
        shot("regDone-2-after-switch-monday")
        XCTAssertTrue(afterLabel.contains("Stretch, 1 of 2 days"), "Sunday Nov 22 has left this week: \(afterLabel)")
        XCTAssertEqual(completeCount(afterLabel), doneCount - 1,
                       "Stretch is no longer met, so it's no longer counted complete: \(afterLabel)")
        open(app, "Errands")
        shot("regDone-3-open-after-switch")

        app.terminate()
        launch(app, id: id, today: "2026-11-26")
        let relaunched = card(app, "Errands").label
        print("REVIEW: after relaunch: \(relaunched)")
        XCTAssertEqual(completeCount(relaunched), doneCount - 1, "and after a relaunch: \(relaunched)")
        shot("regDone-4-relaunched")
    }

    // MARK: - Finding: a Day limit kept on some days drops out of Last Week's summary

    /// "Screen time no more than 2 hours a day" (a Day limit, every day) set up on Monday
    /// Nov 23 and kept under that day (30 minutes), nothing else in the card logged or done.
    /// Next Monday, Last Week's summary should say something about it, not "0 done".
    @MainActor
    func testPartlyKeptDayLimitIsInLastWeekSummary() throws {
        let id = "regLimit-\(UUID().uuidString.prefix(8))"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-23")          // Monday
        open(app, "Errands")
        addGoal(app, "Screen time no more than 2 hours a day")
        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add ")).matching(NSPredicate(format: "label ENDSWITH %@", "minutes")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        Thread.sleep(forTimeInterval: 0.6)
        shot("regLimit-1-logged-monday")
        app.terminate()

        launch(app, id: id, today: "2026-11-30", extra: ["-demoRollUp"])   // next Monday
        let group = app.segmentedControls["Last week group"].firstMatch
        XCTAssertTrue(group.waitForExistence(timeout: 8), "Last Week opened by itself")
        shot("regLimit-2-last-week")
        let texts = app.staticTexts.allElementsBoundByIndex.map(\.label)
        print("REVIEW: Last Week texts: \(texts)")
        XCTAssertFalse(texts.contains("0 done"), "a limit kept under on Monday isn't \"0 done\": \(texts)")
        app.buttons["Goals"].firstMatch.tap()
        shot("regLimit-3-last-week-goals")
        print("REVIEW: Goals texts: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
        app.buttons["Done"].firstMatch.tap()
        shot("regLimit-4-last-week-done-group")
        print("REVIEW: Done texts: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    // MARK: - Checked: a Day limit's dots to VoiceOver (fix 2)

    @MainActor
    func testDayLimitDotValues() throws {
        let id = "regDots-\(UUID().uuidString.prefix(8))"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-23")          // Monday: the whole week counts
        open(app, "Errands")
        addGoal(app, "Calories no more than 2300 a day")
        app.terminate()
        launch(app, id: id, today: "2026-11-26")          // Thursday
        open(app, "Errands")
        // Tuesday: over (3,750), Wednesday: kept (1,800), today: 750, Monday nothing.
        for (day, amount) in [("Tuesday", "3750"), ("Wednesday", "1800"), (nil, "750")] as [(String?, String)] {
            if let day { app.descendants(matching: .any)[day].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.5) }
            let typeAmount = app.buttons["Type an amount"].firstMatch
            for _ in 0..<4 where !typeAmount.isHittable { app.swipeUp(velocity: .slow) }
            typeAmount.tap()
            let field = app.textFields["Amount"].firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 3))
            field.typeText(amount)
            app.buttons["Add amount"].tap()
            Thread.sleep(forTimeInterval: 0.6)
            if let day { app.descendants(matching: .any)[day].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.4) }
        }
        shot("regDots-1-limit")
        var values: [String: String] = [:]
        for day in ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Sunday"] {
            values[day] = app.descendants(matching: .any)[day].firstMatch.value as? String
        }
        print("REVIEW: limit dot values \(values)")
        XCTAssertEqual(values["Monday"], "nothing logged")
        XCTAssertEqual(values["Tuesday"], "3,750, over by 1,450")
        XCTAssertEqual(values["Wednesday"], "kept under, 1,800 of 2,300 max")
        XCTAssertEqual(values["Thursday"], "today, 750 of 2,300 max, 1,550 left")
        XCTAssertEqual(values["Friday"], "not yet")
        XCTAssertEqual(values["Sunday"], "not yet")
    }

    // MARK: - Checked: the group pickers (fix 13)

    private func pickerShots(_ app: XCUIApplication, _ tag: String) {
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 4))
        shot("regPickers-\(tag)-week")
        for name in ["Dates", "Goals", "One-Time", "Carry Over", "Later"] {
            XCTAssertTrue(app.buttons[name].firstMatch.exists, "\(tag): \(name) by its full name")
        }
        let segments = app.segmentedControls["Week group"].firstMatch
        if segments.exists {
            print("REVIEW: \(tag) week group frame \(segments.frame) screen \(app.windows.firstMatch.frame)")
            XCTAssertLessThanOrEqual(segments.frame.maxX, app.windows.firstMatch.frame.maxX)
        }
        app.buttons["Carry Over"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Carry Over"].firstMatch.isSelected, "\(tag): picked by its full name")
        // Paging weeks in the drop-down keeps the group.
        app.descendants(matching: .any)["Week panel"].firstMatch.swipeLeft()
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertTrue(app.buttons["Carry Over"].firstMatch.isSelected, "\(tag): kept while paging")
        shot("regPickers-\(tag)-week-next")
    }

    private func pickerRun(_ tag: String, extra: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoDaysAndPins", "-demoToday", "2026-11-26"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["Week days"].waitForExistence(timeout: 10))
        pickerShots(app, tag)
        app.terminate()
    }

    @MainActor func testGroupPickersDefault() { pickerRun("default", extra: []) }
    @MainActor func testGroupPickersXXXL() {
        pickerRun("ax5", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }
    @MainActor func testGroupPickersLargeXXXL() {
        pickerRun("xxxl", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
    }
    @MainActor func testGroupPickersRetro() { pickerRun("retro", extra: ["-demoAppearance", "retro"]) }

    /// Last Week's picker (opened by itself with -demoRollUp a week after the demo's week).
    @MainActor
    func testLastWeekPickerNames() throws {
        for (tag, extra) in [("default", [String]()),
                             ("ax5", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])] {
            let id = "regLW-\(tag)-\(UUID().uuidString.prefix(6))"
            let app = XCUIApplication()
            launch(app, id: id, today: "2026-11-26", extra: extra)
            open(app, "Errands")
            let field = app.addTaskField
            XCTAssertTrue(field.waitForExistence(timeout: 3))
            field.tap()
            field.typeText("Return library books\n")
            closeKeyboard(app)
            app.terminate()
            launch(app, id: id, today: "2026-12-03", extra: ["-demoRollUp"] + extra)
            XCTAssertTrue(app.segmentedControls["Last week group"].firstMatch.waitForExistence(timeout: 8)
                          || app.buttons["Done"].firstMatch.waitForExistence(timeout: 2))
            shot("regLW-\(tag)")
            for name in ["Done", "Goals", "Carried Over", "Left Behind"] {
                XCTAssertTrue(app.buttons[name].firstMatch.exists, "\(tag): Last Week's \(name) by its full name")
            }
            app.terminate()
        }
    }

    // MARK: - Checked: typing an amount at the largest text size (fix 3)

    @MainActor
    func testTypedAmountCountGoalAtLargestText() throws {
        let id = "regAX-\(UUID().uuidString.prefix(8))"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-26", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        open(app, "Errands")
        addGoal(app, "Read 300 pages this week")
        let typeAmount = app.buttons["Type an amount"].firstMatch
        XCTAssertTrue(typeAmount.waitForExistence(timeout: 3))
        reach(app, typeAmount)
        typeAmount.tap()
        let field = app.textFields["Amount"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("125")
        shot("regAX-1-typing-count")
        let screen = app.windows.firstMatch.frame
        let add = app.buttons["Add amount"], cancel = app.buttons["Cancel amount"]
        print("REVIEW: ax5 count field \(field.frame) add \(add.frame) cancel \(cancel.frame) screen \(screen)")
        XCTAssertLessThanOrEqual(add.frame.maxX, screen.maxX)
        XCTAssertGreaterThanOrEqual(field.frame.minX, screen.minX)
        XCTAssertLessThanOrEqual(field.frame.maxX, screen.maxX)
        XCTAssertEqual(field.value as? String, "125")
        cancel.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertFalse(app.buttons["Add amount"].exists, "✕ closes it")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "125")).firstMatch.exists, "nothing added")
        typeAmount.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("40")
        // The keyboard's Done adds what's typed.
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        shot("regAX-2-added")
        let amount = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "40")).firstMatch
        XCTAssertTrue(amount.exists, "40 added by Done")
        // The goal editor at this size: its fields on the card.
        let edit = app.buttons["Edit goal"].firstMatch
        reach(app, edit)
        edit.tap()
        Thread.sleep(forTimeInterval: 1)
        shot("regAX-3-editor")
        for tf in app.textFields.allElementsBoundByIndex where tf.frame.height > 0 {
            print("REVIEW: editor field \(tf.label) \(tf.frame)")
            XCTAssertLessThanOrEqual(tf.frame.maxX, screen.maxX + 1, "\(tf.label) on the screen")
        }
        let save = app.buttons["Save Goal"].firstMatch
        reach(app, save)
        shot("regAX-4-editor-save")
        print("REVIEW: Save Goal \(save.frame)")
    }
}
