import XCTest

/// /applereview 2026-12-16, regression reviewer: around tonight's fixes to the new task field
/// (paste and Tab 8/13, the "Added" note 4, AX lines 3, AX sheet Cancel 11, bar colors 2).
/// Every test launches clean, pins 2026-12-16 and asserts what the spec says.
final class ReviewRegressionFieldUITests: XCTestCase {
    var app: XCUIApplication!
    static let shots = "/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots"

    func shot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.shots)/reg-\(name).png"))
    }

    @discardableResult
    func launch(_ extra: [String] = [], card: String = "Errands") -> XCUIApplication {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-12-16", "-smartAddRules", "-demoFirstCard", card] + extra
        app.launch()
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 120), "app up")
        return app
    }

    var field: XCUIElement { app.textFields["Add task"] }

    func openField(_ card: String = "Errands") {
        if !field.exists {
            let closed = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card),")).firstMatch
            if closed.waitForExistence(timeout: 5) { closed.tap() }
        }
        let f = app.openAddTaskField(timeout: 5)
        XCTAssertTrue(f.waitForExistence(timeout: 5))
        f.tap()
        if app.buttons["Continue"].waitForExistence(timeout: 1) { app.buttons["Continue"].tap() }
    }

    func paste(_ text: String) {
        UIPasteboard.general.string = text
        field.press(forDuration: 1.0)
        let pasteItem = app.menuItems["Paste"]
        if !pasteItem.waitForExistence(timeout: 3) { field.doubleTap() }
        XCTAssertTrue(pasteItem.waitForExistence(timeout: 3), "Paste menu")
        pasteItem.tap()
        if app.buttons["Allow Paste"].waitForExistence(timeout: 2) { app.buttons["Allow Paste"].tap() }
        sleep(2)
    }

    var fieldText: String {
        let v = field.value as? String ?? ""
        return v == field.placeholderValue ? "" : v
    }

    func exists(_ title: String) -> Bool { app.staticTexts[title].firstMatch.exists }

    func note() -> String {
        let n = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Added ")).firstMatch
        return n.waitForExistence(timeout: 3) ? n.label : "(no note)"
    }

    // MARK: fixes 8/13: paste and Tab

    /// A single line copied with its line break (a whole line from Notes): a paste, so it goes
    /// in as typed, like every pasted line ("Pasted lines always go in as typed").
    func testSinglePastedLineEndingInNewlineGoesInAsTyped() {
        launch()
        openField()
        paste("dentist dec 22 3pm\n")
        shot("paste-one-line-nl")
        print("REVIEW one-line+nl: asTyped=\(exists("dentist dec 22 3pm")) read=\(exists("dentist")) field='\(fieldText)' note=\(note())")
        XCTAssertTrue(exists("dentist dec 22 3pm"), "a pasted line goes in as typed, not read by Smart Add")
    }

    /// Several lines pasted with no line break at the end: every line in as typed (fix 8).
    func testPastedLinesAllGoInAsTyped() {
        launch()
        openField()
        paste("run 5 miles a week\nPacking list\ndentist dec 22 3pm")
        shot("paste-three")
        print("REVIEW three: \(["run 5 miles a week", "Packing list", "dentist dec 22 3pm"].map { exists($0) }) field='\(fieldText)'")
        XCTAssertTrue(exists("run 5 miles a week"))
        XCTAssertTrue(exists("Packing list"))
        XCTAssertTrue(exists("dentist dec 22 3pm"), "the last line too, as typed")
        XCTAssertEqual(fieldText, "", "the field is empty after the paste")
    }

    /// A paste into a field already holding words: the words join the first line.
    func testPasteIntoFieldWithWords() {
        launch()
        openField()
        field.typeText("Buy ")
        paste("milk\neggs")
        shot("paste-into-words")
        print("REVIEW into words: buyMilk=\(exists("Buy milk")) eggs=\(exists("eggs")) field='\(fieldText)'")
        XCTAssertTrue(exists("Buy milk"))
        XCTAssertTrue(exists("eggs"))
        XCTAssertEqual(fieldText, "")
    }

    /// One line, no line break: it stays in the field, nothing added.
    func testPasteOneLineStaysInField() {
        launch()
        openField()
        paste("dentist dec 22 3pm")
        shot("paste-one-line")
        XCTAssertEqual(fieldText, "dentist dec 22 3pm")
        XCTAssertFalse(exists("dentist dec 22 3pm"))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Added ")).firstMatch.exists)
    }

    /// Typed key by key then Return: Smart Add's reading still runs (not taken for a paste).
    func testTypedThenReturnStillRunsSmartAdd() {
        launch()
        openField()
        for ch in "dentist dec 22 3pm" { field.typeText(String(ch)) }
        sleep(1)
        field.typeText("\n")
        sleep(3)
        shot("typed-return")
        print("REVIEW typed+return: read=\(exists("dentist")) raw=\(exists("dentist dec 22 3pm")) note=\(note())")
        XCTAssertTrue(exists("dentist"), "read: dentist, Dec 22, 3 PM")
        XCTAssertFalse(exists("dentist dec 22 3pm"))
    }

    /// A QuickType-like jump: a word typed, then more words typed in one go and Return.
    func testWholeLineTypedThenReturnRunsSmartAdd() {
        launch()
        openField()
        field.typeText("call mom friday 21:00\n")
        sleep(3)
        shot("typed-24h")
        print("REVIEW 24h: read=\(exists("Call mom")) raw=\(exists("call mom friday 21:00")) note=\(note())")
        XCTAssertTrue(exists("Call mom"), "read, with 9 PM")
    }

    // MARK: fix 4: the "Added" note says the mode the task got

    func checkNote(_ typed: String, mustContain: String, mustNotContain: [String] = []) {
        launch()
        openField()
        field.typeText(typed + "\n")
        sleep(3)
        let n = note()
        shot("note-\(typed.replacingOccurrences(of: " ", with: "_"))")
        print("REVIEW note '\(typed)': \(n)")
        XCTAssertTrue(n.lowercased().contains(mustContain), "'\(typed)': \(n)")
        for bad in mustNotContain { XCTAssertFalse(n.lowercased().contains(bad), "'\(typed)': \(n)") }
    }

    func testNoteOneTimeDayAhead() { checkNote("dentist friday", mustContain: "one-time", mustNotContain: ["carry over"]) }
    func testNoteRepeating() { checkNote("yoga every friday", mustContain: "repeating") }
    func testNoteGoal() { checkNote("Read 90 pages", mustContain: "goal") }
    func testNoteList() { checkNote("Packing list", mustContain: "list") }
    func testNoteGoneByDay() { checkNote("call bob monday", mustContain: "carry over", mustNotContain: ["one-time"]) }

    // MARK: fix 3: two lines at most at accessibility sizes

    func fieldLines(_ size: String?) -> CGFloat {
        launch(size.map { ["-UIPreferredContentSizeCategoryName", $0] } ?? [])
        openField()
        let empty = field.frame.height
        field.typeText("Call the insurance company about the claim for the dented bumper and ask for the adjuster's number and their fax")
        sleep(1)
        let full = field.frame.height
        shot("lines-\(size ?? "default")")
        print("REVIEW lines size=\(size ?? "default") empty=\(empty) full=\(full) ratio=\(full / max(empty, 1)) caretVisible=\(field.isHittable)")
        return full / max(empty, 1)
    }

    func testFieldGrowsToFourLinesAtDefaultSize() {
        let r = fieldLines(nil)
        XCTAssertGreaterThan(r, 2.5, "a long task grows the field to several lines")
    }

    func testFieldTwoLinesAtAXXXL() {
        let r = fieldLines("UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertLessThanOrEqual(r, 2.2, "two lines at most at accessibility sizes")
        // Return still adds it.
        field.typeText("\n")
        sleep(3)
        XCTAssertEqual(fieldText, "")
    }

    // MARK: fix 11: the AX options sheet's Cancel

    func testAXSheetCancelKeepsWordsAndPicks() {
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openField()
        field.typeText("Dentist")
        sleep(1)
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        options.tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Cancel at the sheet's top")
        let repeating = app.buttons["Repeating"].firstMatch
        if repeating.waitForExistence(timeout: 3) { repeating.tap() }
        sleep(1)
        shot("ax-sheet-picked")
        cancel.tap()
        sleep(2)
        shot("ax-sheet-cancelled")
        let label = options.exists ? options.label : "(none)"
        print("REVIEW ax cancel: field='\(fieldText)' keyboard=\(app.keyboards.firstMatch.exists) options=\(label) focus=\((field.value(forKey: "hasKeyboardFocus") as? Bool) ?? false)")
        XCTAssertEqual(fieldText, "Dentist", "the words kept")
        XCTAssertTrue(label.contains("Repeating"), "the pick kept: \(label)")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "back to typing: the keyboard is up")
        // And Return adds it Repeating.
        field.typeText("\n")
        sleep(3)
        print("REVIEW ax after return: note=\(note())")
        XCTAssertTrue(app.taskOptions(for: "Dentist").label.contains("Repeating"))
    }

    // MARK: fix 2: bar colors per appearance (screenshots, looked at by eye)

    func testBarColorsEachAppearance() {
        for look in ["light", "dark", "seasonal", "retro"] {
            launch(["-uiState", "barLight:Dentist on Thursday", "-demoAppearance", look])
            let smart = app.buttons["Smart Add"]
            XCTAssertTrue(smart.waitForExistence(timeout: 10), "\(look): Smart Add")
            sleep(2)
            shot("bar-\(look)")
            app.terminate()
        }
    }

    /// Fix 8 says Add Item too: a paste of several lines into a list's Add Item adds every line,
    /// the last too, leaving the field empty, as Add Task now does.
    func testPasteIntoAddItemAddsLastLineToo() {
        launch()
        let closed = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        if closed.waitForExistence(timeout: 5) { closed.tap() }
        let addItem = app.buttons["Add item to Groceries"]
        XCTAssertTrue(addItem.waitForExistence(timeout: 5))
        addItem.tap()
        let item = app.textFields["Add item"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        UIPasteboard.general.string = "Bread\nButter\nJam"
        item.press(forDuration: 1.0)
        let pasteItem = app.menuItems["Paste"]
        if !pasteItem.waitForExistence(timeout: 3) { item.doubleTap() }
        XCTAssertTrue(pasteItem.waitForExistence(timeout: 3))
        pasteItem.tap()
        if app.buttons["Allow Paste"].waitForExistence(timeout: 2) { app.buttons["Allow Paste"].tap() }
        sleep(2)
        shot("paste-add-item")
        let left = (item.value as? String) ?? ""
        print("REVIEW add item paste: bread=\(exists("Bread")) butter=\(exists("Butter")) jam=\(exists("Jam")) field='\(left)'")
        XCTAssertTrue(exists("Bread") && exists("Butter"))
        XCTAssertTrue(exists("Jam"), "the last pasted line is added too")
        XCTAssertNotEqual(left, "Jam", "not left in the field")
    }
}
