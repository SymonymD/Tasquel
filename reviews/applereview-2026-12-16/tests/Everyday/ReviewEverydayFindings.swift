import XCTest

/// Everyday-flows review, 2026-12-16: one test per finding.
final class ReviewEverydayFindings: XCTestCase {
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

    /// One-Time picked with a day gone by: the row counts down "Moving to next week" and
    /// then leaves for next week. Left alone (no tap on the pop-up), it should go.
    func testOneTimeGoneByDayLeavesAfterCountdown() throws {
        launch(["-isolatedData", "-demoToday", "2026-12-16"])
        openFitnessField()
        field.typeText("Piano recital")
        newOptions.tap()
        XCTAssertTrue(app.buttons["One-Time"].waitForExistence(timeout: 3))
        app.buttons["One-Time"].firstMatch.tap()
        app.buttons["Monday"].tap()
        app.buttons["Add Task"].firstMatch.tap()
        for t in [2, 5, 8, 12, 16, 20] {
            sleep(t == 2 ? 2 : (t == 5 ? 3 : 4))
            let moving = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Moving to next week")).firstMatch
            print("REVIEW t=\(t)s recital=\(app.staticTexts["Piano recital"].exists) moving=\(moving.exists ? moving.label : "-") popup=\(app.staticTexts["Added to next week"].exists) texts=\(app.staticTexts.allElementsBoundByIndex.map{$0.label}.filter{$0.contains("Moving") || $0.contains("Piano") || $0.contains("next week")})")
            shot("onetime_t\(t)")
        }
        XCTAssertFalse(app.staticTexts["Piano recital"].exists, "gone to next week after its countdown")
        // Next week has it.
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        app.buttons["Next week"].tap()
        sleep(2)
        XCTAssertTrue(app.staticTexts["Piano recital"].waitForExistence(timeout: 4), "in next week")
        shot("onetime_nextweek")
    }

    /// Last Week, opened on Wednesday Dec 23: tasks dated Mon Dec 21 and Tue Dec 22 have gone by,
    /// yet they're under "Still to come".
    func testLastWeekStillToComeExcludesDatesGoneBy() throws {
        let id = "everyday-tocome-\(Int(Date().timeIntervalSince1970))"
        launch(["-isolatedDataID", id, "-demoToday", "2026-12-16"])
        openFitnessField()
        for line in ["call mom monday", "dentist dec 22 3pm", "Haircut dec 25"] {
            field.typeText(line + "\n"); sleep(3)
            if !field.exists || !app.keyboards.firstMatch.exists { app.openAddTaskField().tap() }
        }
        app.terminate()
        app.launchArguments = ["-smartAddRules", "-isolatedDataID", id, "-demoToday", "2026-12-23", "-demoRollUp"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Last Week"].waitForExistence(timeout: 8))
        sleep(2)
        shot("tocome_dec23")
        let toCome = app.staticTexts["Still to come: carried along until their dates"]
        let texts = app.staticTexts.allElementsBoundByIndex.map { ($0.label, $0.frame.minY) }
        print("REVIEW lastweek texts=\(texts.map { "\($0.0)@\(Int($0.1))" })")
        XCTAssertTrue(toCome.exists)
        let y = toCome.frame.minY
        let callMom = app.staticTexts["Call mom"].firstMatch
        let haircut = app.staticTexts["Haircut"].firstMatch
        XCTAssertTrue(haircut.exists && haircut.frame.minY > y, "Dec 25 is still to come")
        XCTAssertFalse(callMom.frame.minY > y, "Call mom (Mon Dec 21) has gone by on Wed Dec 23: not 'still to come'")
    }

    /// Pasted lines go in as typed, but the last pasted line stays in the field, where Return
    /// reads it with Smart Add: the block's lines end up treated two ways.
    func testPastedLastLineGoesInAsTyped() throws {
        launch(["-isolatedData", "-demoToday", "2026-12-16"])
        openFitnessField()
        UIPasteboard.general.string = "Packing list\ndentist dec 22 3pm"
        field.doubleTap()
        let paste = app.menuItems["Paste"]
        if paste.waitForExistence(timeout: 3) { paste.tap() }
        if app.buttons["Allow Paste"].waitForExistence(timeout: 2) { app.buttons["Allow Paste"].tap() }
        sleep(2)
        let left = field.value as? String ?? ""
        print("REVIEW after paste field=\(left) packing=\(app.staticTexts["Packing list"].exists)")
        shot("paste2_01")
        field.typeText("\n")
        sleep(3)
        shot("paste2_02")
        print("REVIEW after return: asTyped=\(app.staticTexts["dentist dec 22 3pm"].exists) read=\(app.staticTexts["dentist"].exists)")
        XCTAssertTrue(app.staticTexts["Packing list"].exists)
        XCTAssertTrue(app.staticTexts["dentist dec 22 3pm"].exists, "every pasted line in as typed")
    }
}
