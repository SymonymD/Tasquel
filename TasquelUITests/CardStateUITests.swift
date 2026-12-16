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

    /// A type and mode picked are for the task being typed: once it's added the next starts
    /// as a Carry Over checkbox and the field says Add Task (a card of lists said "Add List" for
    /// every new task, the user, 2026-11-29; a mode kept for the card made the field "Add
    /// Repeating Task" and the next task Repeating, JB, 2026-12-14: "it should just say 'Add
    /// Task'").
    @MainActor
    func testAddFieldStartsAsDefaultAfterEachAdd() throws {
        card("Fitness").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertEqual(field.placeholderValue, "Add Task")
        field.tap()
        field.typeText("Stretch")
        app.buttons["New task options: Checkbox, Carry Over"].tap()
        app.buttons["Repeating"].firstMatch.tap()
        // The bar's button, at the screen's bottom, brings the keyboard back (on an SE the
        // panel covers the field).
        app.buttons["New task options"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        field.typeText("\n")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Repeating"].waitForExistence(timeout: 3),
                      "the task added is Repeating")
        let next = app.addTaskField
        XCTAssertEqual(next.placeholderValue, "Add Task", "never the mode")
        next.typeText("Foam roll")
        XCTAssertTrue(app.buttons["New task options: Checkbox, Carry Over"].waitForExistence(timeout: 3),
                      "the next task starts as the default")
        XCTAssertEqual(app.staticTexts["Plain preview"].label, "Checkbox · carries over until done. Return adds it this way.")
    }

    /// The new task field is the inline edit field's size (JB, 2026-12-15): at rest as tall as a
    /// task's name being renamed (its words and the 4pt of fill above and below them,
    /// `cardFieldBox`), its left edge on the task rows' checkboxes; tapped, the same height and
    /// the same left edge (tapping in halved its height, 2026-12-14), the row's width for typing.
    @MainActor
    func testAddFieldMatchesTheEditFieldAndKeepsItsHeight() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Buy milk\n")
        let checkbox = app.buttons["Complete Buy milk"]
        XCTAssertTrue(checkbox.waitForExistence(timeout: 3))
        // A task's name being renamed, with the keyboard.
        app.staticTexts["Buy milk"].tap()
        let rename = app.textFields["Task name"]
        XCTAssertTrue(rename.waitForExistence(timeout: 3))
        rename.waitUntilStill()
        // The field's box reaches 4pt past its words above and below and 8pt beside them.
        let renameBox = rename.frame.height + 8
        let renameWidth = rename.frame.width + 16
        app.buttons["keyboard.chevron.compact.down"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))

        let rest = app.buttons["Add task"]
        XCTAssertTrue(rest.waitForExistence(timeout: 3))
        rest.waitUntilStill()
        checkbox.waitUntilStill()
        let window = app.windows.firstMatch.frame
        // The checkbox's circle, centered in its 44pt tap area (the button's frame to a UI test):
        // `expandedCardControl(18)` at the default text size, 18 × 1.15.
        let circleMinX = checkbox.frame.midX - 18 * 1.15 / 2
        XCTAssertEqual(rest.frame.height, renameBox, accuracy: 1, "as tall as the edit field")
        XCTAssertEqual(rest.frame.minX, circleMinX, accuracy: 1, "its left edge on the checkboxes' circles")
        XCTAssertEqual(rest.frame.width, renameWidth, accuracy: 1.5, "as wide as the edit field (JB, 2026-12-15)")
        XCTAssertLessThan(rest.frame.maxX, window.width - circleMinX - 30, "short of the type and mode buttons at rest")
        let restFrame = rest.frame

        rest.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.waitUntilStill()
        XCTAssertTrue(app.keyboards.firstMatch.exists, "typing")
        XCTAssertEqual(field.frame.height + 8, restFrame.height, accuracy: 1, "the same height typing")
        XCTAssertEqual(field.frame.minX - 8, restFrame.minX, accuracy: 1, "the same left edge typing")
        XCTAssertGreaterThan(field.frame.width + 16, restFrame.width + 20, "the row's width while typing")
    }

    /// The bar is the app's own, flush on the keyboard (JB, 2026-12-15: the system's floating
    /// toolbar put the type and mode button and a round keyboard button above the keys): the
    /// type and mode button in its middle, Done in words at its right, nothing of the system's.
    /// The options panel takes the keyboard's place, its Add Task the panel's width and 50pt
    /// tall, the bar under it.
    @MainActor
    func testBarSitsOnTheKeyboardAndThePanelTakesItsPlace() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Stretch")
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 3))
        let options = app.buttons["New task options"].firstMatch
        let done = app.buttons["keyboard.chevron.compact.down"].firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.waitUntilStill()
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(done.label, "Done")
        XCTAssertEqual(options.frame.midX, window.midX, accuracy: 2, "the type and mode button in the middle")
        XCTAssertGreaterThan(done.frame.minX, options.frame.maxX, "Done at its right")
        XCTAssertGreaterThan(done.frame.maxX, window.maxX - 40, "at the bar's end")
        // Flush on the keys: the bar's 8pt under the button, no gap of its own. The keyboard's
        // top is its suggestion row's while it has one: to a UI test that row is "Typing
        // Predictions", apart from the keys (`keyboard`'s frame starts under it, 44pt lower).
        let predictions = app.otherElements["Typing Predictions"]
        let keyboardTop = predictions.exists ? min(predictions.frame.minY, keyboard.frame.minY) : keyboard.frame.minY
        XCTAssertEqual(keyboardTop - options.frame.maxY, 8, accuracy: 2, "on the keyboard")
        XCTAssertFalse(app.toolbars.firstMatch.exists, "no system toolbar over the keys")
        XCTAssertGreaterThanOrEqual(options.frame.height, 36)

        options.tap()
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 3), "the panel in the keyboard's place")
        let add = app.buttons["Add Task"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.waitUntilStill()
        options.waitUntilStill()
        XCTAssertGreaterThanOrEqual(add.frame.height, 49.5, "50pt tall")
        XCTAssertGreaterThan(add.frame.width, window.width - 2 * (8 + 16) - 2, "the panel's width")
        XCTAssertGreaterThan(options.frame.minY, add.frame.maxY, "the bar under the panel")
        XCTAssertLessThan(options.frame.minY - add.frame.maxY, 30, "no room under Add Task but the panel's own")
        XCTAssertGreaterThan(options.frame.maxY, window.maxY - 120, "at the screen's bottom")
        XCTAssertEqual(options.frame.midX, window.midX, accuracy: 2, "still in the middle")

        // With the panel up the bar's right button is Cancel (JB, 2026-12-15: Done there added the
        // words beside Add Task): back to typing, the words kept, nothing added.
        let cancel = app.buttons["New task options cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 3))
        XCTAssertEqual(cancel.label, "Cancel")
        cancel.tap()
        XCTAssertTrue(keyboard.waitForExistence(timeout: 3), "the keyboard back")
        XCTAssertTrue(add.waitForNonExistence(timeout: 3), "the panel goes")
        XCTAssertEqual(field.value as? String, "Stretch", "the words kept")
        XCTAssertFalse(app.buttons["Complete Stretch"].exists, "nothing added")
        XCTAssertEqual(done.label, "Done", "Done again while typing")

        // Done while typing adds what's typed and puts everything away.
        done.tap()
        XCTAssertTrue(app.buttons["Complete Stretch"].waitForExistence(timeout: 3), "added")
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 3), "the bottom bar is back")
    }

    /// The options' Add Task adds what the Smart Add card says, with the options' picks, at once
    /// (JB, on the phone, 2026-12-15: "Take garbage out on Thursday" with Friday picked was added
    /// under that name, on Friday, after a second or two).
    @MainActor
    func testOptionsAddTaskUsesSmartAddsNameAtOnce() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Take garbage out on Thursday")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.tap()
        let friday = app.buttons["Friday"].firstMatch
        XCTAssertTrue(friday.waitForExistence(timeout: 3))
        friday.tap()
        let add = app.buttons["Add Task"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        let added = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete Take garbage out")).firstMatch
        XCTAssertTrue(added.waitForExistence(timeout: 1), "added at once")
        XCTAssertEqual(added.label, "Complete Take garbage out", "Smart Add's name, without \"on Thursday\"")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Fri")).firstMatch.exists,
                      "on Friday, the day picked")
        // The keyboard back for the next task, as after Return.
        XCTAssertTrue(app.buttons["keyboard.chevron.compact.down"].waitForExistence(timeout: 3), "the bar's Done: typing again")
        XCTAssertTrue(app.addTaskField.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "the field has the keyboard")
    }

    /// Smart Add answers every key: a day's short name ("thu") is read at its third letter, the
    /// card under the field coming with it, and a day alone gets the card too (JB, 2026-12-15:
    /// nothing showed until "thur", and "Bring garbage out Thursday" had only a line).
    @MainActor
    func testSmartAddCardComesAsTheDayIsTyped() throws {
        card("Errands").tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        for character in "Take garbage out every th" { field.typeText(String(character)) }
        let preview = app.descendants(matching: .any)["Smart Add preview"]
        XCTAssertFalse(preview.waitForExistence(timeout: 1), "two letters are no day yet")
        field.typeText("u")
        XCTAssertTrue(preview.waitForExistence(timeout: 2), "read at \"thu\"")
        XCTAssertTrue(preview.label.contains("every Thu"), preview.label)
        XCTAssertTrue(app.buttons["New task options: Checkbox, Repeating"].exists, "the button says what it read")
        // Clear it, then a day alone.
        let typed = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count))
        XCTAssertTrue(preview.waitForNonExistence(timeout: 2))
        for character in "Bring garbage out Thursday" { field.typeText(String(character)) }
        XCTAssertTrue(preview.waitForExistence(timeout: 2), "a day alone gets the card")
        XCTAssertTrue(preview.label.contains("on Thu") || preview.label.contains("on Next Thu"), preview.label)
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
