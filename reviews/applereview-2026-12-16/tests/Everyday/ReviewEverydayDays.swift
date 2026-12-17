import XCTest

/// Everyday-flows review, 2026-12-16: days gone by, goals' time, and coming back days later.
final class ReviewEverydayDays: XCTestCase {
    var app: XCUIApplication!

    func shot(_ name: String) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    func launch(_ args: [String]) {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-smartAddRules"] + args
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 4) { app.buttons["Skip"].tap() }
    }

    var fitness: XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Fitness,")).firstMatch }
    var field: XCUIElement { app.textFields["Add task"] }
    var newOptions: XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch }

    func openFitnessField() {
        XCTAssertTrue(fitness.waitForExistence(timeout: 8))
        fitness.tap()
        let f = app.addTaskField
        XCTAssertTrue(f.waitForExistence(timeout: 4))
        f.tap()
        if app.buttons["Continue"].waitForExistence(timeout: 1.5) { app.buttons["Continue"].tap() }
    }

    func state(_ tag: String) {
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex.map { $0.label }
        let checks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@", "Complete ", "Mark ")).allElementsBoundByIndex.map { "\($0.label) [\($0.value ?? "")]" }
        let texts = app.staticTexts.allElementsBoundByIndex.prefix(80).map { $0.label }
        print("REVIEW[\(tag)] tasks=\(opts) checks=\(checks) kb=\(app.keyboards.firstMatch.exists) alerts=\(app.alerts.count) texts=\(texts)")
    }

    /// One-Time picked with Monday (gone by): it leaves for next week with a countdown pop-up.
    /// Carry Over with Monday picked: stays here, dated next Monday (Dec 21).
    func testPickedDayGoneBy() throws {
        launch(["-isolatedData", "-demoToday", "2026-12-16"])
        openFitnessField()
        field.typeText("Swim lesson")
        newOptions.tap()
        XCTAssertTrue(app.buttons["Monday"].waitForExistence(timeout: 3))
        app.buttons["Monday"].tap()
        sleep(1)
        shot("gone_01_monday_carry")
        app.buttons["Add Task"].firstMatch.tap()
        sleep(3)
        state("carry monday")
        shot("gone_02_added_carry")
        XCTAssertTrue(app.staticTexts["Swim lesson"].exists, "a Carry Over task for a day gone by stays here")
        let swim = app.buttons.matching(NSPredicate(format: "label == %@", "Complete Swim lesson")).firstMatch
        XCTAssertTrue((swim.value as? String ?? "").contains("December 21"), "dated next Monday: \(swim.value ?? "")")

        if !field.exists || !app.keyboards.firstMatch.exists { app.openAddTaskField().tap() }
        field.typeText("Piano recital")
        newOptions.tap()
        XCTAssertTrue(app.buttons["One-Time"].waitForExistence(timeout: 3))
        app.buttons["One-Time"].firstMatch.tap()
        app.buttons["Monday"].tap()
        sleep(1)
        shot("gone_03_monday_onetime")
        state("one-time monday picked")
        app.buttons["Add Task"].firstMatch.tap()
        sleep(1)
        state("one-time monday added")
        shot("gone_04_added_onetime")
        sleep(6)
        state("one-time monday after countdown")
        shot("gone_05_after")
        XCTAssertFalse(app.staticTexts["Piano recital"].exists, "left for next week")
    }

    /// A goal shows no Time in the panel; a days task keeps it.
    func testGoalShowsNoTime() throws {
        launch(["-isolatedData", "-demoToday", "2026-12-16"])
        openFitnessField()
        field.typeText("Read 90 pages")
        sleep(1)
        newOptions.tap()
        sleep(1)
        shot("goal_01_panel")
        let time = app.buttons["Add a time"]
        print("REVIEW goal panel time exists=\(time.exists) enabled=\(time.exists ? time.isEnabled : false) reminder=\(app.buttons["Reminder"].exists)")
        XCTAssertFalse(time.exists && time.isEnabled, "a goal takes no time")
        app.buttons["Add Task"].firstMatch.tap()
        sleep(2)
        state("goal added")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        app.taskOptions(for: "Read").tap()
        sleep(1)
        shot("goal_02_task_options")
        print("REVIEW goal task options: time=\(app.buttons["Add a time"].exists) reminder=\(app.buttons["Reminder"].exists)")
        XCTAssertFalse(app.buttons["Add a time"].exists && app.buttons["Add a time"].isEnabled, "the goal's own options have no Time")
    }

    /// Set up a week, come back a week later (Last Week rolls up), then three weeks later.
    func testDaysLaterJourney() throws {
        let id = "everyday-later-\(Int(Date().timeIntervalSince1970))"
        launch(["-isolatedDataID", id, "-demoToday", "2026-12-16"])
        openFitnessField()
        for line in ["Buy milk", "run 5 miles a week", "dentist dec 22 3pm", "call mom monday", "pay electric bill dec 29", "Water plants every week"] {
            field.typeText(line + "\n"); sleep(3)
            if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons["Don't Hide"].tap(); sleep(1) }
            if !field.exists || !app.keyboards.firstMatch.exists { app.openAddTaskField().tap() }
        }
        app.buttons["Done"].firstMatch.tap()
        sleep(1)
        state("dec16 set up")
        shot("later_01_dec16")

        // A week on: Wednesday Dec 23.
        app.terminate()
        app.launchArguments = ["-smartAddRules", "-isolatedDataID", id, "-demoToday", "2026-12-23", "-demoRollUp"]
        app.launch()
        sleep(4)
        state("dec23 open")
        shot("later_02_dec23_rollup")
        print(app.debugDescription)
        for b in ["Done", "Close"] where app.buttons[b].exists { app.buttons[b].firstMatch.tap(); break }
        sleep(2)
        if fitness.waitForExistence(timeout: 5) { print("REVIEW dec23 fitness: \(fitness.label)"); fitness.tap() }
        sleep(2)
        state("dec23 fitness")
        shot("later_03_dec23_fitness")

        // Three weeks on: Jan 6.
        app.terminate()
        app.launchArguments = ["-smartAddRules", "-isolatedDataID", id, "-demoToday", "2027-01-06", "-demoRollUp"]
        app.launch()
        sleep(4)
        state("jan6 open")
        shot("later_04_jan6_rollup")
        print(app.debugDescription)
        for b in ["Done", "Close"] where app.buttons[b].exists { app.buttons[b].firstMatch.tap(); break }
        sleep(2)
        if fitness.waitForExistence(timeout: 5) { print("REVIEW jan6 fitness: \(fitness.label)"); fitness.tap() }
        sleep(2)
        state("jan6 fitness")
        shot("later_05_jan6_fitness")
    }
}
