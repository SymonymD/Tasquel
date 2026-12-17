import XCTest

/// Everyday-flows review, 2026-12-16: exploratory walk through the new task field.
final class ReviewEverydayProbe: XCTestCase {
    var app: XCUIApplication!

    func shot(_ name: String) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    func launch(_ extra: [String] = []) {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-demoToday", "2026-12-16"] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 4) { app.buttons["Skip"].tap() }
    }

    func dumpState(_ tag: String) {
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex.map { $0.label }
        let checks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete ")).allElementsBoundByIndex.map { "\($0.label) [\($0.value ?? "")]" }
        let newOpt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).allElementsBoundByIndex.map { $0.label }
        let preview = app.descendants(matching: .any).matching(identifier: "Smart Add preview").allElementsBoundByIndex.map { $0.label }
        let field = app.textFields["Add task"]
        print("REVIEW[\(tag)] tasks=\(opts) checks=\(checks) newOpt=\(newOpt) preview=\(preview) fieldExists=\(field.exists) fieldValue=\(field.exists ? (field.value as? String ?? "") : "-") kb=\(app.keyboards.firstMatch.exists) smart=\(app.buttons["Smart Add"].exists)")
    }

    func testProbeTypes() throws {
        launch()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Fitness,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        card.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        let phrases = ["Buy milk", "run 5 miles a week", "Read 90 pages", "study every weeknight at 9pm",
                       "Packing list", "dentist dec 22 3pm", "call mom monday", "pay electric bill dec 29"]
        for (i, p) in phrases.enumerated() {
            app.textFields["Add task"].typeText(p)
            sleep(2)
            dumpState("typed \(i) \(p)")
            shot("probe_\(i)_typed")
            app.textFields["Add task"].typeText("\n")
            sleep(4)
            dumpState("added \(i) \(p)")
            shot("probe_\(i)_added")
        }
        print(app.debugDescription)
    }

    func testProbeDates() throws {
        launch()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Fitness,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        card.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        if app.buttons["Continue"].waitForExistence(timeout: 2) { app.buttons["Continue"].tap() }
        let phrases = ["dentist dec 22 3pm", "call mom monday", "pay electric bill dec 29", "Cancel Netflix by Friday", "Save 200 for rent", "pay $40 to Sam"]
        for (i, p) in phrases.enumerated() {
            app.textFields["Add task"].typeText(p)
            sleep(2)
            dumpState("typed \(i) \(p)")
            shot("probeD_\(i)_typed")
            app.textFields["Add task"].typeText("\n")
            sleep(4)
            for b in ["OK", "Not Now", "Keep It Here", "Keep"] where app.buttons[b].exists { print("REVIEW popup button \(b)") }
            dumpState("added \(i) \(p)")
            shot("probeD_\(i)_added")
            if !app.textFields["Add task"].exists { print(app.debugDescription); app.openAddTaskField().tap() }
        }
        print(app.debugDescription)
    }
}
