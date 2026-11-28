import XCTest

/// The 2026-11-26 App Review audit, Settings: Week start, Sort Checked Items, the version,
/// Support and Privacy, Feature Ideas (never sent), Reminders, What's New and Help in each look.
final class ReviewSettingsMoreUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        setPhone(dark: false)
    }

    override func tearDown() {
        setPhone(dark: false)
    }

    /// The phone's light or dark, switched from the Mac (a watcher runs `simctl ui appearance`
    /// on request): XCUIDevice's switch doesn't always take on a fresh simulator.
    private func setPhone(dark: Bool) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        let want = dark ? "dark" : "light"
        try? want.write(to: URL(fileURLWithPath: "\(dir)/appearance-request"), atomically: true, encoding: .utf8)
        for _ in 0..<40 {
            if (try? String(contentsOf: URL(fileURLWithPath: "\(dir)/appearance-ack"), encoding: .utf8)) == want { break }
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCUIDevice.shared.appearance = dark ? .dark : .light
        Thread.sleep(forTimeInterval: 1.5)
    }


    private var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.7)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
    }

    private func launch(_ app: XCUIApplication, _ arguments: [String]) {
        app.launchArguments = arguments
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 4) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
    }

    private func openCard(_ app: XCUIApplication, _ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        if card.waitForExistence(timeout: 5) { card.tap() }
        Thread.sleep(forTimeInterval: 1)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func openSettings(_ app: XCUIApplication) {
        closeKeyboard(app)
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["System"].waitForExistence(timeout: 5), "Settings is open")
    }

    private func closeSettings(_ app: XCUIApplication) {
        app.buttons["Done"].firstMatch.tap()
        _ = app.buttons["Week days"].waitForExistence(timeout: 5)
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// A Settings element scrolled into view (the List builds only rows on screen; Retro's
    /// is a scroll view).
    private func settingsElement(_ app: XCUIApplication, _ element: XCUIElement) -> XCUIElement {
        for _ in 0..<12 where !(element.exists && element.isHittable) { dragUp(app) }
        return element
    }

    /// A short drag up in the middle of the screen (Retro's Settings is a scroll view; the
    /// pager's scroll views behind a sheet are off screen, so `scrollViews.firstMatch` fails).
    private func dragUp(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        Thread.sleep(forTimeInterval: 0.4)
    }

    private func smartAddGoal(_ app: XCUIApplication, _ text: String) {
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText(text)
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 20), "the goal's editor opens")
        save.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func dot(_ app: XCUIApplication, _ day: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value != nil", day)).firstMatch
    }

    // MARK: - Week start

    /// Last Week opens by itself once a week. After Settings ▸ Week ▸ Sunday mid-week it opened
    /// again on the next open, as if a new week had begun: the week start moves the saved weeks
    /// but not `lastRollUpWeek` (settings.json).
    @MainActor
    func testWeekStartChangeDoesntReopenLastWeek() throws {
        let app = XCUIApplication()
        let id = "review-rollup-weekstart-\(UUID().uuidString)"
        launch(app, ["-isolatedDataID", id, "-demoToday", "2026-11-18"])
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Call the bank\n")
        closeKeyboard(app)
        app.terminate()

        let args = ["-isolatedDataID", id, "-demoToday", "2026-11-26", "-demoRollUp"]
        launch(app, args)
        let close = app.buttons["Close"]
        XCTAssertTrue(close.waitForExistence(timeout: 6), "Last Week opens by itself on the first open in a new week")
        close.tap()
        app.terminate()
        launch(app, args)
        XCTAssertFalse(close.waitForExistence(timeout: 4), "and not again that week")

        openSettings(app)
        app.segmentedControls.buttons["Sunday"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        closeSettings(app)
        // A trip to the home screen and back.
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        app.activate()
        let reopened = close.waitForExistence(timeout: 5)
        shot("rollup-weekstart-01-afterHomeAndBack")
        XCTAssertFalse(reopened, "a week-start change isn't a new week: Last Week stays closed")
        if reopened { close.tap() }
        // Back to Monday: the same.
        openSettings(app)
        app.segmentedControls.buttons["Monday"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        closeSettings(app)
        app.terminate()
        launch(app, args)
        let again = close.waitForExistence(timeout: 5)
        shot("rollup-weekstart-02-afterMondayRelaunch")
        XCTAssertFalse(again, "back to Monday: still not a new week")
    }

    /// A Day goal logged on Monday, then on Sunday (the week's last day with Monday start)
    /// weeks are switched to start on Sunday. Saved weeks move six days (by design) so this
    /// week stays current; Monday's glasses were drunk on Nov 23, last week now, so the
    /// current week's Monday (Nov 30, ahead) mustn't show them as done, and today's line and
    /// count must still say today's.
    @MainActor
    func testWeekStartSwitchOnSundayKeepsDayGoalDays() throws {
        let app = XCUIApplication()
        let id = "review-weekstart-sun-\(UUID().uuidString)"
        launch(app, ["-isolatedDataID", id, "-demoToday", "2026-11-23", "-smartAddRules"])
        openCard(app, "Errands")
        smartAddGoal(app, "Drink 8 glasses of water a day")
        closeKeyboard(app)
        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add 1")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        for _ in 0..<8 { add.tap(); Thread.sleep(forTimeInterval: 0.25) }
        XCTAssertEqual(dot(app, "Monday").value as? String, "today, done", "Monday Nov 23 done")
        shot("weekstart-sun-01-monday")
        app.terminate()

        launch(app, ["-isolatedDataID", id, "-demoToday", "2026-11-29", "-smartAddRules"])
        openCard(app, "Errands")
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap(); Thread.sleep(forTimeInterval: 0.3); add.tap()
        XCTAssertEqual(dot(app, "Monday").value as? String, "done")
        XCTAssertEqual(dot(app, "Sunday").value as? String, "today, 2 of 8")
        shot("weekstart-sun-02-sundayMondayStart")

        openSettings(app)
        app.segmentedControls.buttons["Sunday"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        closeSettings(app)
        openCard(app, "Errands")
        let week = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        print("REVIEW: title after Sunday start: \(week.label)")
        print("REVIEW: Sunday dot \(dot(app, "Sunday").value ?? "nil"), Monday dot \(dot(app, "Monday").value ?? "nil")")
        shot("weekstart-sun-03-afterSundayStart")
        XCTAssertEqual(dot(app, "Sunday").value as? String, "today, 2 of 8", "today's amount is still today's")
        XCTAssertEqual(dot(app, "Monday").value as? String, "not done",
                       "Monday Nov 30 is ahead: Nov 23's glasses aren't on it")
        XCTAssertTrue(app.staticTexts["Today: 2 of 8 glasses"].exists, "the Today line")

        // Back to Monday: everything as it was.
        openSettings(app)
        app.segmentedControls.buttons["Monday"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        closeSettings(app)
        openCard(app, "Errands")
        shot("weekstart-sun-04-backToMonday")
        XCTAssertEqual(dot(app, "Monday").value as? String, "done", "Monday Nov 23 done again")
        XCTAssertEqual(dot(app, "Sunday").value as? String, "today, 2 of 8")
    }

    /// On Thursday a one-time task for Sunday, a Day goal, a dated carry-over and an Every 2
    /// Weeks task; weeks then start on Sunday: the task for Sunday (Nov 29) goes to next week
    /// with the "moved" note, and this week's drop-down no longer lists it, next week's does.
    @MainActor
    func testWeekStartSundayMovedNoteAndDropDownAgree() throws {
        let app = XCUIApplication()
        let id = "review-weekstart-thu-\(UUID().uuidString)"
        launch(app, ["-isolatedDataID", id, "-demoToday", "2026-11-26", "-smartAddRules"])
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        for line in ["Call grandma Sunday", "Water the plants every other Saturday", "Return books by Saturday"] {
            field.typeText(line); Thread.sleep(forTimeInterval: 0.3); field.typeText("\n")
            Thread.sleep(forTimeInterval: 3.5)
        }
        closeKeyboard(app)
        shot("weekstart-thu-01-card")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("weekstart-thu-02-dropDownMondayStart")
        let grandma = app.buttons["Show Call grandma"]
        XCTAssertTrue(grandma.exists, "Sunday Nov 29 is this week's, Monday start")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)

        openSettings(app)
        app.segmentedControls.buttons["Sunday"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        closeSettings(app)
        shot("weekstart-thu-03-afterSunday")
        let moved = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "moved to")).firstMatch
        XCTAssertTrue(moved.waitForExistence(timeout: 3), "a note says Call grandma moved")
        print("REVIEW: moved note: \(moved.exists ? moved.label : "none")")
        let ok = app.buttons["OK"].firstMatch
        if ok.exists { ok.tap() }
        Thread.sleep(forTimeInterval: 0.8)

        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("weekstart-thu-04-dropDownSundayStart")
        XCTAssertFalse(app.buttons["Show Call grandma"].exists, "no longer this week's")
        app.buttons["Later"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        shot("weekstart-thu-05-later")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        // Next week has it, under Dates.
        app.buttons["Next week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("weekstart-thu-06-nextWeekDropDown")
        XCTAssertTrue(app.buttons["Show Call grandma"].exists, "next week lists it")
    }

    // MARK: - Leaving a dark look

    /// How light the screen is at a point (0–1).
    private func brightness(atX x: Double, y: Double) -> CGFloat {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage,
              let data = cg.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return -1 }
        let px = Int(Double(cg.width) * x), py = Int(Double(cg.height) * y)
        let offset = py * cg.bytesPerRow + px * (cg.bitsPerPixel / 8)
        return (CGFloat(bytes[offset]) + CGFloat(bytes[offset + 1]) + CGFloat(bytes[offset + 2])) / (3 * 255)
    }

    /// With the phone in Light: Dark, then System, shows the light main screen (and its
    /// sheets); Retro, then Seasonal, shows Seasonal's light palette. And again after a
    /// relaunch.
    @MainActor
    func testLeavingDarkLooksFollowsThePhone() throws {
        let app = XCUIApplication()
        let id = "review-leavedark-\(UUID().uuidString)"
        launch(app, ["-isolatedDataID", id, "-demoSeason", "fall"])
        // The header's frost, middle of the screen (between cards), at the top.
        func screenIsLight() -> Bool { brightness(atX: 0.5, y: 0.7) > 0.6 }
        XCTAssertTrue(screenIsLight(), "System on a light phone")
        for (dark, back) in [("Dark", "System"), ("Retro", "Seasonal"), ("Dark", "Light"), ("Retro", "System"), ("Dark", "Seasonal")] {
            openSettings(app)
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", dark)).firstMatch.tap()
            if app.alerts.buttons["OK"].waitForExistence(timeout: 2) { app.alerts.buttons["OK"].tap() }
            Thread.sleep(forTimeInterval: 0.6)
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", back)).firstMatch.tap()
            if app.alerts.buttons["OK"].waitForExistence(timeout: 2) { app.alerts.buttons["OK"].tap() }
            Thread.sleep(forTimeInterval: 0.8)
            shot("leavedark-\(dark)-to-\(back)-settings")
            XCTAssertGreaterThan(brightness(atX: 0.5, y: 0.9), 0.6, "Settings light after \(dark) → \(back)")
            closeSettings(app)
            shot("leavedark-\(dark)-to-\(back)-main")
            XCTAssertTrue(screenIsLight(), "main screen light after \(dark) → \(back)")
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 1)
            shot("leavedark-\(dark)-to-\(back)-dropdown")
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    /// The phone switched to dark and back while Settings, Help, Last Week and the drop-down
    /// are open, in System and in Seasonal.
    @MainActor
    func testPhoneDarkModeSwitchedWhileOpen() throws {
        let app = XCUIApplication()
        for look in ["System", "Seasonal"] {
            setPhone(dark: false)
            launch(app, ["-isolatedData", "-demoSeason", "winter"])
            openSettings(app)
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", look)).firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.6)
            setPhone(dark: true)
            Thread.sleep(forTimeInterval: 1.5)
            shot("phonedark-\(look)-settings")
            XCTAssertLessThan(brightness(atX: 0.5, y: 0.9), 0.35, "\(look): Settings went dark with the phone")
            let help = app.buttons["How to Use Tasquel"]
            let list = app.collectionViews.firstMatch
            for _ in 0..<8 where !(help.exists && help.isHittable) { list.swipeUp(velocity: .slow) }
            help.tap()
            Thread.sleep(forTimeInterval: 1)
            setPhone(dark: false)
            Thread.sleep(forTimeInterval: 1.5)
            shot("phonedark-\(look)-help-backToLight")
            XCTAssertGreaterThan(brightness(atX: 0.5, y: 0.6), 0.6, "\(look): Help went light with the phone")
            app.buttons["Done"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.8)
            shot("phonedark-\(look)-settings-backToLight")
            XCTAssertGreaterThan(brightness(atX: 0.5, y: 0.9), 0.6, "\(look): Settings back to light")
            closeSettings(app)
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 1)
            setPhone(dark: true)
            Thread.sleep(forTimeInterval: 1.5)
            shot("phonedark-\(look)-dropdown-dark")
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 0.8)
            shot("phonedark-\(look)-main-dark")
            XCTAssertLessThan(brightness(atX: 0.5, y: 0.7), 0.35, "\(look): main screen dark with the phone")
            app.terminate()
        }
    }

    // MARK: - Help says what the app does

    /// Help ▸ Tasks says "A swipe on a task never changes the week", but a swipe right on a
    /// task's line (no trash showing) goes to the week before (by design since 2026-11-25,
    /// SwipeToDeleteUITests). Help should say what the line's swipe does.
    @MainActor
    func testHelpSwipeWordsMatchTheApp() throws {
        let app = XCUIApplication()
        launch(app, ["-isolatedData"])
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Call the bank\n")
        closeKeyboard(app)
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let week = title.label
        app.staticTexts["Call the bank"].swipeRight()
        Thread.sleep(forTimeInterval: 1.5)
        let changed = title.label != week
        print("REVIEW: swipe right on a line: week \(week) -> \(title.label)")
        shot("help-swipe-01-afterSwipeRight")
        if changed, app.buttons["Bar Back to This Week"].exists { app.buttons["Bar Back to This Week"].tap() }
        Thread.sleep(forTimeInterval: 1)

        openSettings(app)
        let help = settingsElement(app, app.buttons["How to Use Tasquel"])
        help.tap()
        app.buttons["Tasks"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        let never = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "A swipe on a task never changes the week")).firstMatch
        // The List builds only rows on screen: Rename, Reorder and Delete is the third.
        for _ in 0..<6 where !never.exists { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.4) }
        let saysNever = never.exists
        print("REVIEW: Help Tasks says 'never changes the week': \(saysNever)")
        shot("help-swipe-02-tasksTab")
        XCTAssertFalse(changed && saysNever, "Help says a swipe on a task never changes the week, but a swipe right on one did")
        app.buttons["Weeks"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        let hides = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "and a swipe right hides it")).firstMatch
        shot("help-swipe-03-weeksTab")
        XCTAssertFalse(changed && hides.exists, "Weeks tab: 'a swipe right hides it' leaves out that, with no trash showing, it changes the week")
    }

    // MARK: - Reminders (real data: the permission prompt)

    /// Expiration Reminders on: iOS asks; Don't Allow: the footer says notifications are off,
    /// with Open Settings; off again, both go; the switch survives a relaunch.
    @MainActor
    func testRemindersToggleAsksAndSaysWhenOff() throws {
        let app = XCUIApplication()
        app.launchArguments = []
        app.launch()
        if app.buttons["Skip"].waitForExistence(timeout: 8) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 4)  // the turkey runs once on opening
        openSettings(app)
        let reminders = app.switches["Expiration Reminders"].firstMatch
        XCTAssertTrue(reminders.waitForExistence(timeout: 3))
        print("REVIEW: reminders default \(reminders.value ?? "nil")")
        if reminders.value as? String == "1" { reminders.switches.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        reminders.switches.firstMatch.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let dont = springboard.alerts.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Don")).firstMatch
        XCTAssertTrue(dont.waitForExistence(timeout: 8), "iOS asks for notifications")
        shot("reminders-01-prompt")
        if dont.exists { dont.tap() }
        Thread.sleep(forTimeInterval: 2)
        shot("reminders-02-denied")
        let off = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Notifications are off")).firstMatch
        XCTAssertTrue(off.waitForExistence(timeout: 4), "the footer says notifications are off")
        XCTAssertTrue(app.buttons["Open Settings"].exists, "with Open Settings")
        reminders.switches.firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(app.buttons["Open Settings"].exists, "off: no Open Settings")
        reminders.switches.firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Done"].firstMatch.tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 4)
        openSettings(app)
        XCTAssertEqual(app.switches["Expiration Reminders"].firstMatch.value as? String, "1", "still on after a relaunch")
        XCTAssertTrue(app.buttons["Open Settings"].waitForExistence(timeout: 3), "and still says they're off")
        shot("reminders-03-relaunch")
    }

    /// Real data (reminders are scheduled only there): Expiration Reminders on (Allow), and a
    /// bill dated tomorrow, Every Month, set from its offered date. Its reminder comes at 9 AM
    /// today; the Mac takes the banner (shots/reminder-banner-*.png). A bill doesn't run out
    /// in 1.2, so "expires tomorrow … is its last day" is wrong for it.
    @MainActor
    func testBillReminderIsScheduled() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-smartAddRules"]
        app.launch()
        if app.buttons["Skip"].waitForExistence(timeout: 8) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 4)  // the turkey
        openSettings(app)
        let reminders = app.switches["Expiration Reminders"].firstMatch
        XCTAssertTrue(reminders.waitForExistence(timeout: 3))
        if reminders.value as? String != "1" { reminders.switches.firstMatch.tap() }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 8) { allow.tap() }
        Thread.sleep(forTimeInterval: 1)
        closeSettings(app)
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Pay electric bill nov 27th")
        Thread.sleep(forTimeInterval: 0.3)
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 3.5)
        closeKeyboard(app)
        let set = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        XCTAssertTrue(set.waitForExistence(timeout: 5), "the bill's date is offered")
        shot("reminder-bill-01-offered")
        set.tap()
        Thread.sleep(forTimeInterval: 1)
        shot("reminder-bill-02-dateSet")
        XCUIDevice.shared.press(.home)
    }

    /// Real data: Expiration Reminders off and on again asks iOS (if it hasn't been answered);
    /// Allow. With testBillReminderIsScheduled's bill, a reminder then comes at 9 AM.
    @MainActor
    func testBillReminderAllowNotifications() throws {
        let app = XCUIApplication()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 15))
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 6) { allow.tap() }
        Thread.sleep(forTimeInterval: 3)
        openSettings(app)
        let reminders = app.switches["Expiration Reminders"].firstMatch
        XCTAssertTrue(reminders.waitForExistence(timeout: 3))
        reminders.switches.firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        if reminders.value as? String != "1" { reminders.switches.firstMatch.tap() }
        if allow.waitForExistence(timeout: 6) { allow.tap() }
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(reminders.value as? String, "1")
        XCTAssertFalse(app.buttons["Open Settings"].exists, "allowed: no Open Settings")
        shot("reminder-bill-03-allowed")
        closeSettings(app)
        XCUIDevice.shared.press(.home)
    }

    // MARK: - Sort Checked Items

    /// Off, a checked item stays in its place; on again, checked items go after the rest.
    /// The switch survives a relaunch.
    @MainActor
    func testSortCheckedItemsOffAndOn() throws {
        let app = XCUIApplication()
        let id = "review-sortchecked-\(UUID().uuidString)"
        launch(app, ["-isolatedDataID", id])
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Groceries")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].firstMatch.tap()
        app.buttons["Add Task"].tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        for name in ["Eggs", "Milk", "Bread"] { item.typeText("\(name)\n"); Thread.sleep(forTimeInterval: 0.4) }
        closeKeyboard(app)
        func order() -> [String] {
            ["Eggs", "Milk", "Bread"].map { ($0, app.staticTexts[$0].firstMatch.frame.minY) }.sorted { $0.1 < $1.1 }.map(\.0)
        }
        openSettings(app)
        let toggle = settingsElement(app, app.switches["Sort Checked Items"].firstMatch)
        XCTAssertEqual(toggle.value as? String, "1", "on by default")
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertEqual(toggle.value as? String, "0")
        closeSettings(app)
        app.buttons["Complete Eggs"].tap()
        sleep(2)
        XCTAssertEqual(order(), ["Eggs", "Milk", "Bread"], "off: a checked item stays in place")
        shot("sortchecked-01-off")

        app.terminate()
        launch(app, ["-isolatedDataID", id])
        openSettings(app)
        let again = settingsElement(app, app.switches["Sort Checked Items"].firstMatch)
        XCTAssertEqual(again.value as? String, "0", "still off after a relaunch")
        again.switches.firstMatch.exists ? again.switches.firstMatch.tap() : again.tap()
        Thread.sleep(forTimeInterval: 0.5)
        closeSettings(app)
        openCard(app, "Errands")
        sleep(1)
        XCTAssertEqual(order(), ["Milk", "Bread", "Eggs"], "on: the checked item after the rest")
        shot("sortchecked-02-onAgain")
    }

    // MARK: - About, Support, Privacy

    @MainActor
    func testAboutShowsVersionAndBuild() throws {
        let app = XCUIApplication()
        launch(app, ["-isolatedData"])
        openSettings(app)
        // LabeledContent: one element, "Version" with its value (or the value's own text).
        func row(_ name: String, _ value: String) -> Bool {
            let any = app.descendants(matching: .any)
            return any.matching(NSPredicate(format: "label == %@ AND value == %@", name, value)).count > 0
                || any.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", name, value)).count > 0
                || app.staticTexts[value].exists
        }
        let list = app.collectionViews.firstMatch
        let whatsNew = app.buttons["What's New in 1.2"]
        for _ in 0..<4 where !whatsNew.exists { list.swipeUp(velocity: .slow) }
        XCTAssertTrue(whatsNew.exists, "Help: What's New in 1.2")
        for _ in 0..<8 { list.swipeUp(velocity: .slow) }
        shot("about-standard")
        XCTAssertTrue(row("Version", "1.2"), "Version 1.2 (MARKETING_VERSION)")
        XCTAssertTrue(row("Build", "15"), "Build 15 (CURRENT_PROJECT_VERSION)")
    }

    /// Support and Privacy Policy open their pages in Safari (read only: nothing is sent).
    @MainActor
    func testSupportAndPrivacyOpenTheirPages() throws {
        let app = XCUIApplication()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        for retro in [false, true] {
            launch(app, ["-isolatedData"])
            if retro {
                openSettings(app)
                app.buttons["Retro"].tap()
                if app.alerts.buttons["OK"].waitForExistence(timeout: 2) { app.alerts.buttons["OK"].tap() }
                closeSettings(app)
            }
            for (label, path) in [("Support", "tasquel/support"), ("Privacy Policy", "tasquel/privacy")] {
                // Settings stays open while Safari has the page.
                // (The List builds only rows on screen: System is scrolled away, Settings' Done isn't.)
                if !(app.navigationBars.staticTexts["Settings"].exists || app.navigationBars.staticTexts["> SETTINGS_"].exists) { openSettings(app) }
                let any = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND (elementType == %d OR elementType == %d)",
                                                                             label, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.link.rawValue)).firstMatch
                let link = settingsElement(app, any)
                XCTAssertTrue(link.exists, "\(label) link")
                link.tap()
                XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 15), "\(label) opens Safari")
                Thread.sleep(forTimeInterval: 4)
                let address = safari.textFields.firstMatch.exists ? (safari.textFields.firstMatch.value as? String ?? "") : ""
                let urlButton = safari.buttons.matching(NSPredicate(format: "identifier == %@", "TabBarItemTitle")).firstMatch
                let shown = address + " " + (urlButton.exists ? urlButton.label : "")
                print("REVIEW: \(label) (retro \(retro)) opened: \(shown)")
                shot("link-\(retro ? "retro" : "standard")-\(label.replacingOccurrences(of: " ", with: ""))")
                XCTAssertTrue(shown.contains("jbfentner.com") || safari.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Tasquel")).count > 0,
                              "\(label) shows Tasquel's page")
                _ = path
                app.activate()
                XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
                Thread.sleep(forTimeInterval: 0.6)
            }
            app.terminate()
        }
    }

    /// After Support opens Safari and the user comes back, Settings is still open, or opens
    /// again from its button.
    @MainActor
    func testSettingsAfterComingBackFromSupport() throws {
        let app = XCUIApplication()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        launch(app, ["-isolatedData"])
        openSettings(app)
        let any = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND (elementType == %d OR elementType == %d)",
                                                                     "Support", XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.link.rawValue)).firstMatch
        settingsElement(app, any).tap()
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 15))
        Thread.sleep(forTimeInterval: 2)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 2)
        shot("support-back-01-returned")
        // Rows off screen aren't built: look for the sheet's title, not System.
        let stillOpen = app.navigationBars.staticTexts["Settings"].exists || app.staticTexts["Privacy Policy"].exists
            || app.buttons["Privacy Policy"].exists || app.links["Privacy Policy"].exists
        print("REVIEW: Settings still open after coming back: \(stillOpen)")
        if !stillOpen {
            app.buttons["Settings"].tap()
            let opened = app.buttons["System"].waitForExistence(timeout: 5)
            shot("support-back-02-tappedSettings")
            print("REVIEW: Settings opened from its button: \(opened)")
            XCTAssertTrue(opened, "Settings opens again from its button")
        }
    }

    // MARK: - Feature Ideas (never sent)

    /// Retro: ticks and a comment, and the Send button is there and not tapped.
    @MainActor
    func testFeatureIdeasInRetroTickAndType() throws {
        let app = XCUIApplication()
        launch(app, ["-isolatedData"])
        openSettings(app)
        app.buttons["Retro"].tap()
        if app.alerts.buttons["OK"].waitForExistence(timeout: 2) { app.alerts.buttons["OK"].tap() }
        let sync = settingsElement(app, app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Sync Across Devices")).firstMatch)
        XCTAssertTrue(sync.exists)
        sync.tap()
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertTrue(sync.isSelected, "ticked")
        let comment = settingsElement(app, app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch)
        comment.tap()
        comment.typeText("Widgets please")
        Thread.sleep(forTimeInterval: 0.6)
        shot("featureideas-retro")
        let send = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Send")).firstMatch
        XCTAssertTrue(send.exists, "a Send button (never tapped here)")
        print("REVIEW: send button label \(send.label) enabled \(send.isEnabled)")
        closeKeyboard(app)
    }

    // MARK: - What's New, raccoon, holiday marks, Help, in each look

    @MainActor
    func testWhatsNewRaccoonAndHelpInEachLook() throws {
        let app = XCUIApplication()
        let looks: [(String, [String], XCUIDevice.Appearance)] = [
            ("light", ["-demoAppearance", "light"], .light),
            ("dark", ["-demoAppearance", "dark"], .light),
            ("retro", ["-demoAppearance", "retro"], .light),
            ("seasonal-winter-dark", ["-demoAppearance", "seasonal", "-demoSeason", "winter"], .dark),
            ("seasonal-fall-light", ["-demoAppearance", "seasonal", "-demoSeason", "fall"], .light),
        ]
        for (name, arguments, appearance) in looks {
            setPhone(dark: appearance == .dark)
            app.launchArguments = ["-demoData", "-demoWhatsNew", "-demoRaccoon", "-demoRaccoonRun", "title", "-demoHoliday", "holidaySeason"] + arguments
            app.launch()
            XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
            Thread.sleep(forTimeInterval: 1.5)
            shot("whatsnew-\(name)-01-header")
            let pill = app.buttons["What's New?"]
            if pill.waitForExistence(timeout: 6) {
                Thread.sleep(forTimeInterval: 1)
                pill.tap()
                Thread.sleep(forTimeInterval: 1)
                shot("whatsnew-\(name)-02-sheet")
                app.swipeUp(velocity: .slow)
                shot("whatsnew-\(name)-03-sheetLower")
                let cont = app.buttons["Continue"]
                if cont.exists { cont.tap() } else { app.swipeDown(velocity: .fast) }
                Thread.sleep(forTimeInterval: 1)
            } else {
                print("REVIEW: \(name): no What's New pill")
            }
            // Help: each tab.
            app.buttons["Settings"].tap()
            let help = app.buttons["How to Use Tasquel"]
            _ = settingsElement(app, help)
            if help.exists {
                help.tap()
                Thread.sleep(forTimeInterval: 1)
                for tab in ["Q&A", "Weeks", "Cards", "Tasks", "Types", "Modes", "Dates"] {
                    let pillTab = app.buttons[tab].firstMatch
                    if pillTab.exists { pillTab.tap(); Thread.sleep(forTimeInterval: 0.6) }
                    shot("help-\(name)-\(tab.replacingOccurrences(of: "&", with: "and"))")
                }
            }
            app.terminate()
        }
    }
}
