import XCTest

/// Everyday-flows review, 2026-12-16: the new task field in whole journeys.
final class ReviewEverydayField: XCTestCase {
    var app: XCUIApplication!

    func shot(_ name: String) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    func launch(_ extra: [String] = [], data: [String] = ["-isolatedData"]) {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = data + ["-smartAddRules", "-demoToday", "2026-12-16"] + extra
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
        let checks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete ")).allElementsBoundByIndex.map { "\($0.label) [\($0.value ?? "")]" }
        print("REVIEW[\(tag)] tasks=\(opts) checks=\(checks) newOpt=\(newOptions.exists ? newOptions.label : "-") fieldExists=\(field.exists) value=\(field.exists ? (field.value as? String ?? "") : "-") kb=\(app.keyboards.firstMatch.exists) smart=\(app.buttons["Smart Add"].exists) done=\(app.buttons["Done"].exists) alerts=\(app.alerts.count)")
    }

    /// A typed bill asks Hide Until in an alert. After answering, the field should be
    /// usable again: either back with the keyboard, or at rest with no bar left on screen.
    func testHideUntilAlertAfterTypedBillLeavesFieldClean() throws {
        launch()
        openFitnessField()
        field.typeText("pay electric bill dec 29\n")
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 6), "Hide Until is asked")
        sleep(1)
        state("alert up")
        shot("hide_01_alert")
        let kbWhileAlert = app.keyboards.firstMatch.exists
        alert.buttons["Don't Hide"].tap()
        sleep(2)
        state("answered")
        shot("hide_02_answered")
        let kb = app.keyboards.firstMatch.exists
        // The bar (type and mode, Smart Add, Done) only belongs on the keyboard.
        let barLeft = newOptions.exists && newOptions.isHittable && !kb
        print("REVIEW kbWhileAlert=\(kbWhileAlert) kbAfter=\(kb) barLeftWithoutKeyboard=\(barLeft)")
        XCTAssertFalse(barLeft, "the bar isn't left on screen without the keyboard")
        // The next task can be typed at once, as after any other add.
        if !kb { field.tap() }
        field.typeText("Stretch\n")
        XCTAssertTrue(app.staticTexts["Stretch"].waitForExistence(timeout: 4))
        shot("hide_03_next")
    }

    /// The options panel: pick One-Time and a day gone by (Monday): it leaves for next week
    /// with a countdown. Then the next add is back to defaults.
    func testOptionsPanelPickAndNextAddDefaults() throws {
        launch()
        openFitnessField()
        field.typeText("Yoga class")
        newOptions.tap()
        sleep(1)
        shot("panel_01_open")
        print(app.debugDescription)
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 3), "the panel's Add Task")
        app.buttons["One-Time"].firstMatch.tap()
        sleep(1)
        state("one-time picked")
        shot("panel_02_onetime")
        app.buttons["Add Task"].firstMatch.tap()
        sleep(2)
        state("added from panel")
        shot("panel_03_added")
        XCTAssertTrue(app.staticTexts["Yoga class"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Task options: Checkbox, One-Time"].exists, "added One-Time")
        // Next add: defaults again.
        if !field.exists || !app.keyboards.firstMatch.exists { app.openAddTaskField().tap() }
        field.typeText("Foam roll")
        sleep(1)
        state("next typed")
        XCTAssertEqual(newOptions.label, "New task options: Checkbox, Carry Over", "the pick lasted one task")
        field.typeText("\n")
        XCTAssertTrue(app.staticTexts["Foam roll"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists)
        shot("panel_04_next")
    }

    /// Half-typed words, then Done: what happens to them? Then tap outside.
    func testHalfTypedThenDoneAndTapOutside() throws {
        launch()
        openFitnessField()
        field.typeText("Half typed thing")
        app.buttons["Done"].firstMatch.tap()
        sleep(2)
        state("after Done")
        shot("half_01_done")
        let added = app.staticTexts["Half typed thing"].exists
        print("REVIEW half-typed added on Done=\(added) fieldValue=\(field.exists ? (field.value as? String ?? "") : "-")")
        // Tap the field again: are the words still there?
        app.openAddTaskField().tap()
        sleep(1)
        state("reopened")
        shot("half_02_reopen")
        field.typeText(" more")
        // tap outside: on the week's title
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.tap()
        sleep(2)
        state("tapped outside")
        shot("half_03_outside")
        XCTAssertFalse(app.keyboards.firstMatch.exists, "tap outside ends typing")
        XCTAssertFalse(newOptions.exists && newOptions.isHittable, "no bar left")
    }

    /// Pasted lines go in as typed, each its own task.
    func testPasteSeveralLines() throws {
        launch()
        openFitnessField()
        UIPasteboard.general.string = "run 5 miles a week\nPacking list\ndentist dec 22 3pm"
        field.doubleTap()
        let paste = app.menuItems["Paste"]
        if paste.waitForExistence(timeout: 3) { paste.tap() } else { field.press(forDuration: 1.2); if app.menuItems["Paste"].waitForExistence(timeout: 3) { app.menuItems["Paste"].tap() } }
        if app.buttons["Allow Paste"].waitForExistence(timeout: 2) { app.buttons["Allow Paste"].tap() }
        sleep(3)
        state("pasted")
        shot("paste_01")
        XCTAssertTrue(app.staticTexts["run 5 miles a week"].exists, "as typed")
        XCTAssertTrue(app.staticTexts["Packing list"].exists)
        XCTAssertTrue(app.staticTexts["dentist dec 22 3pm"].exists)
    }

    /// Return pressed twice quickly adds one task, not two (or an empty one).
    func testDoubleReturnAddsOnce() throws {
        launch()
        openFitnessField()
        field.typeText("run 5 miles a week\n\n")
        sleep(4)
        state("double return")
        shot("double_01")
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options: Goal")).count
        XCTAssertEqual(goals, 1)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).count, 1, "one task")
    }

    /// Relaunch keeps everything typed in (isolatedDataID).
    func testRelaunchKeepsTypedTasks() throws {
        let id = "everyday-relaunch-\(Int(Date().timeIntervalSince1970))"
        launch(data: ["-isolatedDataID", id])
        openFitnessField()
        for line in ["Buy milk", "run 5 miles a week", "study every weeknight at 9pm", "dentist dec 22 3pm"] {
            field.typeText(line + "\n"); sleep(3)
            if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons.firstMatch.tap() }
            if !field.exists { app.openAddTaskField().tap() }
        }
        state("before relaunch")
        let before = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex.map { $0.label }.sorted()
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()
        sleep(2)
        state("after background")
        shot("relaunch_01_background")
        app.terminate()
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(fitness.waitForExistence(timeout: 8))
        print("REVIEW closed card label after relaunch: \(fitness.label)")
        fitness.tap()
        sleep(2)
        state("after relaunch")
        shot("relaunch_02")
        let after = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex.map { $0.label }.sorted()
        XCTAssertEqual(before, after)
    }
}
