import XCTest

/// The update review (2026-12-16), 1.3's side. These run with REAL data (no throwaway flags)
/// on top of what 1.2 saved: `shots/update_check.sh` seeds it (1.2's own store code, then 1.2's
/// UI: `ReviewUpdateSeed12` in the old copy), installs 1.3 over 1.2, and runs these in order.
/// Run alone they need that seeded container (and today's date, Wed Dec 16 2026: real data
/// can't pin the clock). No links are added (a real-data launch would look a page name up).
final class ReviewUpdateAfter13: XCTestCase {
    private var shots: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shots)/\(name).png"))
    }

    private func launch() -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = []  // real data
        app.launch()
        return app
    }

    private func card(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
    }

    private func openCard(_ app: XCUIApplication, _ name: String) -> Bool {
        let c = card(app, name)
        for _ in 0..<4 where !(c.exists && c.isHittable) { app.swipeUp(velocity: .slow) }
        guard c.waitForExistence(timeout: 5) else { return false }
        c.tap()
        return app.buttons["Close \(name)"].waitForExistence(timeout: 5)
    }

    private func closeCard(_ app: XCUIApplication, _ name: String) {
        let close = app.buttons["Close \(name)"]
        for _ in 0..<6 where close.exists && !close.isHittable { app.swipeDown(velocity: .slow) }
        if close.exists { close.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
    }

    private func closeSheetIfOpen(_ app: XCUIApplication) {
        let close = app.buttons["Close"].firstMatch
        if close.waitForExistence(timeout: 3) { close.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func has(_ app: XCUIApplication, _ text: String) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.exists
    }

    /// The first launch after the update: What's New's pill, and every card holds what it
    /// held in 1.2 (screenshots after-card-*, to set beside before-card-*).
    @MainActor
    func test1_FirstLaunchAfterUpdateKeepsEverything() throws {
        let app = launch()
        Thread.sleep(forTimeInterval: 3)
        shot("after-00-first")
        print("REVIEW: first screen tree\n\(app.debugDescription)")
        closeSheetIfOpen(app)  // Last Week, if it opened
        XCTAssertTrue(app.buttons["What's New"].waitForExistence(timeout: 10) || has(app, "What's New"),
                      "What's New pill for the updater")
        shot("after-01-grid")

        XCTAssertTrue(openCard(app, "Home"))
        XCTAssertTrue(app.buttons["Mark Typed in 1.2 incomplete"].firstMatch.waitForExistence(timeout: 3), "1.2's checked task kept")
        XCTAssertTrue(has(app, "Fix faucet") && has(app, "Packing list") && has(app, "Trash out") && has(app, "Clean gutters"))
        XCTAssertFalse(app.staticTexts["Charger"].exists, "the folded list stays folded")
        shot("after-card-Home")
        print("REVIEW: after Home tree\n\(app.debugDescription)")
        closeCard(app, "Home")

        let expect: [String: [String]] = [
            "Work": ["Quarterly report", "Expense report", "Team sync", "Renew passport", "Year-end close", "Standup notes"],
            "Bills": ["Pay rent", "Phone bill"],
            "Study": ["Read", "Essay draft"],
            "Errands": ["Groceries", "Christmas gifts", "Return library books", "Wrap gifts", "Buy pie", "Milk", "Eggs", "Bread"],
            "Appointments": ["Mom's birthday card"],
            "Fitness": ["Run", "Water glasses", "Pushups", "Coffee", "Practice piano"],
            "Trip": ["Book hotel", "Print tickets"],
        ]
        for name in ["Work", "Bills", "Study", "Errands", "Appointments", "Fitness", "Trip"] {
            XCTAssertTrue(openCard(app, name), "opens \(name)")
            for t in expect[name] ?? [] { XCTAssertTrue(has(app, t), "\(name) still has \(t)") }
            shot("after-card-\(name)")
            print("REVIEW: after \(name) tree\n\(app.debugDescription)")
            closeCard(app, name)
        }
    }

    /// No 1.2 task gains a time or an alert bell (the row's labels carry a task's time).
    @MainActor
    func test2_RelaunchTwiceAndNoTaskGainsATime() throws {
        for i in 1...2 {
            let app = launch()
            closeSheetIfOpen(app)
            XCTAssertTrue(card(app, "Home").waitForExistence(timeout: 15), "relaunch \(i)")
            shot("after-relaunch\(i)-grid")
            app.terminate()
        }
        let app = launch()
        closeSheetIfOpen(app)
        for name in ["Work", "Errands"] {
            XCTAssertTrue(openCard(app, name))
            let timed = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", ".*\\b[0-9]{1,2}:[0-9]{2}.*")).allElementsBoundByIndex.map(\.label)
            XCTAssertTrue(timed.isEmpty, "no task in \(name) shows a time: \(timed)")
            closeCard(app, name)
        }
    }

    /// Settings ▸ Reminders: Date Reminders on, the day before at 9 AM; Time Alerts on.
    @MainActor
    func test3_RemindersDefaultsForTheUpdater() throws {
        let app = launch()
        closeSheetIfOpen(app)
        app.buttons["Settings"].tap()
        let alerts = app.switches["Time Alerts"]
        for _ in 0..<5 where !alerts.waitForExistence(timeout: 2) || !alerts.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        let remind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Remind,")).firstMatch
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "At,")).firstMatch
        for _ in 0..<3 where !at.waitForExistence(timeout: 1) || !at.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        shot("after-settings-reminders")
        XCTAssertEqual(alerts.value as? String, "1")
        XCTAssertEqual(app.switches["Date Reminders"].value as? String, "1", "1.2's reminders stay on")
        XCTAssertTrue(remind.label.contains("1 Day Before"), remind.label)
        XCTAssertTrue(at.label.hasPrefix("At, 9:00"), at.label)
    }

    /// An edit in 1.3 (Return library books checked) survives a relaunch: 1.3's first save
    /// rewrote 1.2's file.
    @MainActor
    func test4_EditThenRelaunch() throws {
        var app = launch()
        closeSheetIfOpen(app)
        XCTAssertTrue(openCard(app, "Errands"))
        let check = app.buttons["Complete Return library books"].firstMatch
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        check.tap()
        XCTAssertTrue(app.buttons["Mark Return library books incomplete"].firstMatch.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        app.terminate()
        app = launch()
        closeSheetIfOpen(app)
        XCTAssertTrue(openCard(app, "Errands"))
        XCTAssertTrue(app.buttons["Mark Return library books incomplete"].firstMatch.waitForExistence(timeout: 5), "the check survives a relaunch")
        shot("after-edit-relaunch-Errands")
    }

    /// 1.3's Uncheck All on 1.2's repeating list (Eggs and Bread checked in 1.2).
    @MainActor
    func test5_UncheckAllOnOldList() throws {
        let app = launch()
        closeSheetIfOpen(app)
        XCTAssertTrue(openCard(app, "Errands"))
        let list = app.staticTexts["Groceries"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        list.swipeRight()
        let uncheck = app.buttons["Uncheck All"]
        XCTAssertTrue(uncheck.waitForExistence(timeout: 3))
        XCTAssertTrue(uncheck.isEnabled, "1.2's checks count")
        uncheck.tap()
        XCTAssertTrue(app.buttons["Complete Eggs"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Complete Bread"].exists)
        shot("after-uncheckall-Errands")
    }
}
