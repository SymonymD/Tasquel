import XCTest

/// The update review (2026-11-26), 1.2's side. These run with REAL data (no throwaway flags)
/// on top of what 1.1.1 saved: `shots/update_check.sh` seeds it (1.1.1's own store code, then
/// 1.1.1's UI: `ReviewUpdateSeed111` in the old copy), installs 1.2 over 1.1.1, and runs these
/// in order. Run alone, they need that seeded container. No links are added here (a real-data
/// launch would look a page name up online).
final class ReviewUpdateAfter: XCTestCase {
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

    private var lastWeekTitle: NSPredicate { NSPredicate(format: "label == 'Last Week' OR label == '> LAST_WEEK'") }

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
    }

    private func closeLastWeekIfOpen(_ app: XCUIApplication) {
        let close = app.buttons["Close"].firstMatch
        if app.navigationBars.staticTexts.matching(lastWeekTitle).firstMatch.exists, close.exists { close.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    // MARK: First launch after the update

    /// Last Week opens by itself (a week before with something to say, `lastRollUpWeek` new),
    /// What's New's pill shows, and every card holds what it held in 1.1.1.
    @MainActor
    func test1_FirstLaunchAfterUpdateKeepsEverything() throws {
        let app = launch()
        let title = app.navigationBars.staticTexts.matching(lastWeekTitle).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 15), "Last Week opens by itself on the first 1.2 launch")
        shot("after-01-lastweek")
        print("REVIEW: Last Week tree\n\(app.debugDescription)")
        let groups = app.segmentedControls["Last week group"].buttons
        for i in 0..<groups.count {
            groups.element(boundBy: i).tap()
            shot("after-01-lastweek-group\(i)")
            print("REVIEW: Last Week group \(i) tree\n\(app.debugDescription)")
        }
        closeLastWeekIfOpen(app)
        XCTAssertTrue(app.buttons["What's New?"].waitForExistence(timeout: 10), "What's New pill for the updater")
        shot("after-02-grid")

        XCTAssertTrue(openCard(app, "Home"))
        XCTAssertTrue(app.buttons["Mark Typed in 1.1.1 incomplete"].firstMatch.waitForExistence(timeout: 3)
                      || app.staticTexts["Typed in 1.1.1"].exists, "the task typed in 1.1.1 is still there")
        XCTAssertTrue(app.staticTexts["Fix faucet"].exists)
        XCTAssertTrue(app.staticTexts["Packing list"].exists)
        XCTAssertFalse(app.staticTexts["Charger"].exists, "the folded list stays folded")
        shot("after-card-Home")
        print("REVIEW: after Home tree\n\(app.debugDescription)")
        closeCard(app, "Home")

        XCTAssertTrue(openCard(app, "Work"))
        XCTAssertTrue(app.staticTexts["Quarterly report v2"].exists, "the copy renamed in its own week keeps its name")
        XCTAssertTrue(app.staticTexts["Renew passport"].exists)
        shot("after-card-Work")
        print("REVIEW: after Work tree\n\(app.debugDescription)")
        closeCard(app, "Work")

        XCTAssertTrue(openCard(app, "Errands"))
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == 'Milk'")).count, 2, "both Milk items")
        shot("after-card-Errands")
        print("REVIEW: after Errands tree\n\(app.debugDescription)")
        closeCard(app, "Errands")

        for name in ["Study", "Appointments", "Fitness", "Trip"] {
            guard openCard(app, name) else { print("REVIEW: after could not open \(name)"); continue }
            shot("after-card-\(name)")
            print("REVIEW: after \(name) tree\n\(app.debugDescription)")
            closeCard(app, name)
        }
        app.terminate()
    }

    /// Relaunched: Last Week doesn't open again this week; the pill is still there.
    @MainActor
    func test2_RelaunchTwice() throws {
        for i in 1...2 {
            let app = launch()
            XCTAssertTrue(card(app, "Home").waitForExistence(timeout: 10))
            Thread.sleep(forTimeInterval: 5)
            XCTAssertFalse(app.navigationBars.staticTexts.matching(lastWeekTitle).firstMatch.exists, "Last Week once a week (relaunch \(i))")
            XCTAssertTrue(app.buttons["What's New?"].exists, "pill still there (relaunch \(i))")
            shot("after-03-relaunch\(i)")
            app.terminate()
        }
    }

    /// A 1.1.1 goal with Days 5 and Step on Auto: 1.1.1's editor said "Target ÷ 5 days = 60 a
    /// step" and + added 60 pages. After the update it's a Week goal, and + should still add 60.
    @MainActor
    func test3_OldDaysFiveGoalKeepsItsStep() throws {
        let app = launch()
        XCTAssertTrue(card(app, "Home").waitForExistence(timeout: 10))
        closeLastWeekIfOpen(app)
        XCTAssertTrue(openCard(app, "Study"))
        shot("after-04-study-goal")
        let plus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add ' AND NOT (label BEGINSWITH 'Add task') AND NOT (label BEGINSWITH 'Add sub')"))
        print("REVIEW: Study + buttons: \(plus.allElementsBoundByIndex.map(\.label))")
        XCTAssertTrue(app.buttons["Add 60"].exists, "Read's + adds 60, as 1.1.1's Days 5 set it (found \(plus.allElementsBoundByIndex.map(\.label)))")
        app.terminate()
    }

    /// The first save in 1.2 rewrites the old file: an edit (+ on Read), relaunched, is kept,
    /// and the rest is as before (update_check.sh diffs the files).
    @MainActor
    func test4_EditThenRelaunch() throws {
        var app = launch()
        XCTAssertTrue(card(app, "Home").waitForExistence(timeout: 10))
        closeLastWeekIfOpen(app)
        XCTAssertTrue(openCard(app, "Study"))
        let plus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add ' AND NOT (label BEGINSWITH 'Add task') AND NOT (label BEGINSWITH 'Add sub')")).firstMatch
        XCTAssertTrue(plus.waitForExistence(timeout: 3))
        let added = plus.label
        plus.tap()
        Thread.sleep(forTimeInterval: 1)
        shot("after-05-edited")
        let before = app.debugDescription
        app.terminate()
        app = launch()
        XCTAssertTrue(card(app, "Home").waitForExistence(timeout: 10))
        closeLastWeekIfOpen(app)
        XCTAssertTrue(openCard(app, "Study"))
        shot("after-06-edited-relaunched")
        print("REVIEW: tapped \(added); Study after relaunch\n\(app.debugDescription)")
        XCTAssertTrue(app.debugDescription.contains("230") || app.debugDescription.contains("240"), "the logged amount was kept")
        _ = before
        app.terminate()
    }
}
