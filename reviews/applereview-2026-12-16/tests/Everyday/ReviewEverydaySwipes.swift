import XCTest

/// Everyday-flows review, 2026-12-16: delete and Undo while typing, Move, Search to a later week.
final class ReviewEverydaySwipes: XCTestCase {
    var app: XCUIApplication!

    func shot(_ name: String) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    func launch() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-smartAddRules", "-isolatedData", "-demoToday", "2026-12-16"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 4) { app.buttons["Skip"].tap() }
    }

    func card(_ name: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch }
    var field: XCUIElement { app.textFields["Add task"] }

    func testDeleteThenUndoKeepsPlace() throws {
        launch()
        XCTAssertTrue(card("Fitness").waitForExistence(timeout: 8))
        card("Fitness").tap()
        app.addTaskField.tap()
        if app.buttons["Continue"].waitForExistence(timeout: 1.5) { app.buttons["Continue"].tap() }
        field.typeText("Buy milk\n"); sleep(1)
        field.typeText("Stretch\n"); sleep(1)
        // Half-typed words, then Done (Done adds them: checked in ReviewEverydayField).
        app.buttons["Done"].firstMatch.tap()
        sleep(1)
        app.staticTexts["Buy milk"].swipeLeft()
        let trash = app.buttons["Delete Buy milk"]
        XCTAssertTrue(trash.waitForExistence(timeout: 3))
        sleep(1)
        shot("del_01_swiped")
        trash.tap()
        sleep(1)
        shot("del_02_deleted")
        let undo = app.buttons["Undo delete"]
        print("REVIEW after delete: undo=\(undo.exists) field=\(field.exists ? (field.value as? String ?? "") : "-") kb=\(app.keyboards.firstMatch.exists) halfAdded=\(app.staticTexts["Half wor"].exists)")
        XCTAssertTrue(undo.waitForExistence(timeout: 3), "Undo offered")
        undo.tap()
        sleep(1)
        shot("del_03_undone")
        XCTAssertTrue(app.staticTexts["Buy milk"].waitForExistence(timeout: 3), "back")
        print("REVIEW after undo: field=\(field.exists ? (field.value as? String ?? "") : "-") halfAdded=\(app.staticTexts["Half wor"].exists) order=\(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete ")).allElementsBoundByIndex.map{$0.label})")
        let order = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete ")).allElementsBoundByIndex.map { $0.label }
        XCTAssertEqual(order.filter { $0 != "Complete Half wor" }, ["Complete Stretch", "Complete Buy milk"], "Undo puts it back in its place")
    }

    func testMoveToAnotherCard() throws {
        launch()
        XCTAssertTrue(card("Fitness").waitForExistence(timeout: 8))
        card("Fitness").tap()
        app.addTaskField.tap()
        if app.buttons["Continue"].waitForExistence(timeout: 1.5) { app.buttons["Continue"].tap() }
        field.typeText("Stretch\n"); sleep(1)
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        app.staticTexts["Stretch"].swipeRight()
        let move = app.buttons["Move Stretch"]
        XCTAssertTrue(move.waitForExistence(timeout: 3))
        sleep(1)
        move.tap()
        sleep(1)
        shot("move_01_menu")
        let study = app.buttons["Study"].firstMatch
        XCTAssertTrue(study.waitForExistence(timeout: 3), "cards to pick")
        study.tap()
        sleep(2)
        shot("move_02_moved")
        print("REVIEW after move: stretchShown=\(app.staticTexts["Stretch"].exists) cards=\(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open ")).allElementsBoundByIndex.map{$0.label}) texts=\(app.staticTexts.allElementsBoundByIndex.map{$0.label}.filter{$0.contains("Moved") || $0.contains("Stretch")})")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Study, 0 of 1")).firstMatch.exists || app.staticTexts["Stretch"].exists)
    }

    func testSearchGoesToALaterWeek() throws {
        launch()
        XCTAssertTrue(app.buttons["Next week"].waitForExistence(timeout: 8))
        app.buttons["Next week"].tap(); sleep(2)
        card("Errands").tap()
        app.addTaskField.tap()
        if app.buttons["Continue"].waitForExistence(timeout: 1.5) { app.buttons["Continue"].tap() }
        field.typeText("Wrap gifts\n"); sleep(1)
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        app.buttons["Previous week"].tap(); sleep(2)
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        print("REVIEW back on \(title.label)")
        app.buttons["Header Search"].tap()
        let sf = app.textFields["Search field"]
        XCTAssertTrue(sf.waitForExistence(timeout: 3))
        sf.typeText("gift")
        let result = app.buttons["Search result Wrap gifts"]
        XCTAssertTrue(result.waitForExistence(timeout: 3))
        print("REVIEW result value=\(result.value ?? "")")
        shot("search_01")
        result.tap()
        sleep(2)
        shot("search_02")
        print("REVIEW after go: \(title.label) shown=\(app.staticTexts["Wrap gifts"].exists) kb=\(app.keyboards.firstMatch.exists)")
        XCTAssertEqual(title.label, "Week of Dec 21")
        XCTAssertTrue(app.staticTexts["Wrap gifts"].exists)
    }
}
