import XCTest

/// A card's open state and place after its category is renamed or deleted somewhere other
/// than the card itself.
final class CardStateUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
    }

    /// Renaming an open card's category in Settings ▸ Saved Categories keeps the card open,
    /// in its place.
    @MainActor
    func testRenameInSavedCategoriesKeepsCardOpen() throws {
        card("Work").tap()
        XCTAssertTrue(app.buttons["Close Work"].waitForExistence(timeout: 3))
        let workTop = app.buttons["Close Work"].frame.minY

        app.buttons["Settings"].tap()
        app.settingsButton("Saved Categories").tap()
        let name = app.textFields.matching(NSPredicate(format: "value == %@", "Work")).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.doubleTap()  // select the word
        name.typeText("Job\n")
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "value == %@", "Job")).firstMatch.waitForExistence(timeout: 3))
        app.navigationBars.buttons.element(boundBy: 0).tap()  // back to Settings
        app.buttons["Done"].firstMatch.tap()

        XCTAssertTrue(app.buttons["Close Job"].waitForExistence(timeout: 3), "the renamed card is still open")
        XCTAssertEqual(app.buttons["Close Job"].frame.minY, workTop, accuracy: 2, "in the same place")
    }

    /// A card that was open when Edit began, then deleted, doesn't come back open: not when
    /// Edit ends, and not when a category with its name is added again.
    @MainActor
    func testDeletedOpenCardDoesNotReopen() throws {
        card("Work").tap()
        XCTAssertTrue(app.buttons["Close Work"].waitForExistence(timeout: 3))

        app.buttons["Edit"].tap()
        app.buttons["Delete Work"].tap()
        app.buttons["Delete Category"].tap()
        XCTAssertTrue(card("Work").waitForNonExistence(timeout: 3))
        app.buttons["Done Editing"].tap()
        sleep(1)

        // Nothing is open, so pulling down shows no "close all" hint and opening all works.
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Close ")).firstMatch.exists)

        app.buttons["Edit"].tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Add Category")).firstMatch.tap()
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Work")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 3))
        saved.tap()  // adds it; Done closes the sheet and ends Edit
        app.navigationBars["Add Category"].buttons["Done"].tap()
        sleep(2)
        XCTAssertFalse(app.buttons["Close Work"].exists, "Work doesn't come back open by itself")
        XCTAssertTrue(card("Work").exists, "Work is back, closed")
    }

    /// Words typed in Add task are added when the card's edit button is tapped, as they
    /// are however else the keyboard goes away.
    @MainActor
    func testEditButtonKeepsTypedTask() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Buy stamps")  // no Return
        let edit = app.buttons["Edit Errands"]
        XCTAssertTrue(edit.waitForExistence(timeout: 3))
        edit.tap()
        XCTAssertTrue(app.staticTexts["Buy stamps"].waitForExistence(timeout: 3), "the typed task was added")
    }

    /// A sub-task typed but not yet added is added when the card's edit button is tapped,
    /// like a typed task.
    @MainActor
    func testEditButtonKeepsTypedSubtask() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Milk\n")
        app.buttons["Add sub-task to Milk"].tap()
        let subtask = app.textFields["Add sub-task"]
        XCTAssertTrue(subtask.waitForExistence(timeout: 3))
        subtask.typeText("Oat")  // no Return
        app.editCard("Errands")
        XCTAssertTrue(app.staticTexts["Oat"].waitForExistence(timeout: 3), "the typed sub-task was added")
        app.buttons["Done editing Errands"].tap()
        XCTAssertFalse(app.textFields.matching(NSPredicate(format: "value == %@", "Oat")).firstMatch.exists,
                       "and isn't left waiting in the field")
    }

    /// A card's own edit mode stays with its week: next week's card isn't left editing
    /// (with no Add task row).
    @MainActor
    func testCardEditModeStaysInItsWeek() throws {
        card("Work").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Report\n")
        app.buttons["Done"].firstMatch.tap()
        app.editCard("Work")
        XCTAssertTrue(app.buttons["Done editing Work"].waitForExistence(timeout: 3))
        app.buttons["Next week"].tap()
        sleep(2)
        XCTAssertFalse(app.buttons["Done editing Work"].exists, "next week's Work isn't in edit mode")
        XCTAssertTrue(app.addTaskRow.exists, "and can be added to")
    }

    /// The "Deleted … · Undo" message is only as wide as its words (screen-wide, it covered
    /// the rows under it), and hides while a task is typed, coming back after.
    @MainActor
    func testUndoMessageIsCompactAndHidesWhileTyping() throws {
        card("Work").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Report\n")
        field.typeText("Email\n")  // (the card's last task gone would end its edit mode)
        app.buttons["Done"].firstMatch.tap()
        app.editCard("Work")
        app.buttons["Delete Report"].tap()
        app.buttons["Done editing Work"].tap()

        let undo = app.buttons["Undo delete"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 2))
        let message = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Deleted")).firstMatch
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThan(message.frame.minX, screen.minX + 50, "not stretched to the screen's edge")
        XCTAssertLessThan(undo.frame.maxX, screen.maxX - 50, "not stretched to the screen's edge")
        XCTAssertEqual((message.frame.minX + undo.frame.maxX) / 2, screen.midX, accuracy: 20, "centered")

        let addField = app.addTaskField
        XCTAssertTrue(addField.waitForExistence(timeout: 3))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 2))
        XCTAssertTrue(undo.waitForNonExistence(timeout: 2), "hidden while typing")
        app.buttons["Done"].firstMatch.tap()  // nothing typed: nothing changed
        XCTAssertTrue(undo.waitForExistence(timeout: 2), "back with the keyboard gone")
        undo.tap()
        XCTAssertTrue(app.staticTexts["Report"].waitForExistence(timeout: 2), "and still undoes")
    }

    /// Undo from another week goes back to the week of the delete, where the task returns.
    @MainActor
    func testUndoFromAnotherWeekGoesBack() throws {
        card("Work").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Report\n")
        field.typeText("Email\n")
        app.buttons["Done"].firstMatch.tap()
        let week = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label
        app.editCard("Work")
        app.buttons["Delete Report"].tap()
        app.buttons["Done editing Work"].tap()
        app.buttons["Next week"].tap()
        sleep(1)
        let undo = app.buttons["Undo delete"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 2))
        undo.tap()
        sleep(2)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label, week,
                       "back on the week of the delete")
        XCTAssertTrue(app.staticTexts["Report"].exists, "with the task back")
    }

    /// Renaming a card to a name another card has, with Return, says why it didn't take.
    @MainActor
    func testRenameToTakenNameSaysWhy() throws {
        card("Errands").tap()
        XCTAssertTrue(app.addTaskRow.waitForExistence(timeout: 3))
        let edit = app.buttons["Edit Errands"]
        XCTAssertTrue(edit.waitForExistence(timeout: 3))
        sleep(1)  // the edit button fades in as the card opens
        edit.tap()
        let name = app.textFields["Category name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.doubleTap()  // select the word
        name.typeText("Work\n")
        XCTAssertTrue(app.staticTexts["Another category is already named Work."].waitForExistence(timeout: 2))
        sleep(1)
        XCTAssertTrue(app.staticTexts["Another category is already named Work."].exists, "and the message stays")
    }

    /// A type picked is for the task being typed: once it's added the field says Add Task again
    /// (a card of lists said "Add List" for every new task, the user, 2026-11-29). A mode picked
    /// stays for the card's next tasks, and the field says so, so Return holds no surprise.
    @MainActor
    func testAddFieldTypeResetsModeStays() throws {
        card("Fitness").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertEqual(field.placeholderValue, "Add Task")
        field.tap()
        field.typeText("Run")
        app.buttons["New task options: Checkbox, Carry Over"].tap()
        app.buttons["Goal"].tap()
        app.buttons["Repeating"].firstMatch.tap()
        let dismiss = app.otherElements["PopoverDismissRegion"]
        if dismiss.exists { dismiss.tap() }
        field.tap()
        field.typeText("\n")
        XCTAssertTrue(app.buttons["Task options: Goal, Repeating"].waitForExistence(timeout: 3))
        // The new goal took the keyboard for its target, so the empty field folded to its +.
        XCTAssertEqual(app.addTaskField.placeholderValue, "Add Repeating Task", "a checkbox next, still Repeating, and the field says so")
    }

    /// Return adds each task and keeps the keyboard for the next; typing straight on after
    /// Return loses nothing and adds nothing twice.
    @MainActor
    func testFastTypingAfterReturn() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        // One key at a time (about a quick typist's pace; a single typeText of all four
        // is faster than any person and drops words with or without this field's handling).
        for character in "Alpha\nBravo\nCharlie\nDelta\n" { field.typeText(String(character)) }
        sleep(1)
        let titles = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete ")).allElementsBoundByIndex.map(\.label)
        // Newest first, under the field (1.3).
        XCTAssertEqual(titles, ["Complete Delta", "Complete Charlie", "Complete Bravo", "Complete Alpha"])
        XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard stayed up")
        XCTAssertEqual(field.value as? String ?? "", "Add Task", "the field is empty again (its placeholder shows)")
    }

    private func card(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
    }
}
