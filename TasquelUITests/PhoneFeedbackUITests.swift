import XCTest

/// The user's phone feedback of 2026-12-10 on screen: a date typed is set at once (no Set Date);
/// the card's edit button closes a goal's open settings; a days task ("soccer practice tues thurs
/// 4:30pm") is its dots, its days outlined and ticked by a tap, "Tue, Thu · 4:30 PM" after its
/// name, with no goal settings opening. Today is Thursday, Dec 10, 2026; weeks start on Monday.
final class PhoneFeedbackUITests: XCTestCase {
    var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-demoData", "-smartAddRules", "-demoToday", "2026-12-10", "-demoFirstCard", "Errands"]
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func smartAdd(_ words: String) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        if errands.waitForExistence(timeout: 3) {
            errands.tap()
            Thread.sleep(forTimeInterval: 1)
        }
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText(words)
        app.smartAdd()
    }

    @MainActor
    private func keepShot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// "study for CFP everyday at 4pm" (the user, 2026-12-12): a day-dot goal at 4:00 PM, alerting
    /// then; its settings (the sliders) have its time and alert, saved with Save Goal: another
    /// alert, then the time taken away and added again (9:00 AM, at the time).
    @MainActor
    func testDailyGoalTimeInItsSettings() throws {
        smartAdd("study for CFP everyday at 4pm")
        // Its days and time after its name, read with the name since cad118d (the mark is text;
        // after 4 PM the name's value also says "time passed").
        let plain = { (text: String?) in
            text?.replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: ", time passed", with: "")
        }
        let mark = app.taskName("Study for CFP")
        XCTAssertTrue(mark.waitForExistence(timeout: 8), "a day-dot goal, its days and time after its name")
        XCTAssertEqual(plain(mark.value as? String), "Every day, 4:00 PM")
        XCTAssertFalse(app.buttons["Save Goal"].exists, "Smart Add leaves its settings shut")

        app.goalSliders(for: "Study for CFP").tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        let time = app.buttons["Time"]
        XCTAssertTrue(time.waitForExistence(timeout: 3), "its time in its settings")
        XCTAssertEqual(plain(time.value as? String), "4:00 PM")
        let alert = app.buttons["Alert"]
        XCTAssertEqual(alert.value as? String, "At the time")
        keepShot("Time in the goal settings")
        alert.tap()
        let fifteen = app.buttons["15 min before"]
        XCTAssertTrue(fifteen.waitForExistence(timeout: 3))
        fifteen.tap()
        XCTAssertEqual(alert.value as? String, "15 min before")
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3))
        XCTAssertEqual(plain(mark.value as? String), "Every day, 4:00 PM", "the time kept")

        app.goalSliders(for: "Study for CFP").tap()
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        XCTAssertEqual(alert.value as? String, "15 min before", "the alert saved")
        app.buttons["Remove time"].tap()
        XCTAssertFalse(alert.exists, "no alert without a time")
        let addTime = app.buttons["Add time"]
        XCTAssertTrue(addTime.waitForExistence(timeout: 2))
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3))
        XCTAssertEqual(plain(mark.value as? String), "Every day", "the time taken away")

        app.goalSliders(for: "Study for CFP").tap()
        XCTAssertTrue(addTime.waitForExistence(timeout: 3))
        addTime.tap()
        XCTAssertTrue(app.datePickers["Time"].waitForExistence(timeout: 2), "Add Time opens its wheel")
        XCTAssertEqual(alert.value as? String, "At the time", "a new time alerts at it")
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3))
        XCTAssertEqual(plain(mark.value as? String), "Every day, 9:00 AM")
    }

    /// A goal's open settings close on a tap outside its row, as Cancel (the user, 2026-12-12:
    /// "tap into a different task, or really anywhere else on the screen"): an item from its
    /// menus and its time's wheel (in the settings: a pop-up's, put away by a tap, closed them)
    /// leave them open; a tap on the card's empty space, or on another task, closes them.
    @MainActor
    func testGoalSettingsCloseOnATapOutside() throws {
        smartAdd("study for CFP everyday at 4pm")
        let plain = { (text: String?) in
            text?.replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: ", time passed", with: "")
        }
        let save = app.buttons["Save Goal"]
        let sliders = app.goalSliders(for: "Study for CFP")
        sliders.tap()
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        let alert = app.buttons["Alert"]
        alert.tap()
        let fifteen = app.buttons["15 min before"]
        XCTAssertTrue(fifteen.waitForExistence(timeout: 3))
        fifteen.tap()
        XCTAssertTrue(save.waitForExistence(timeout: 2), "its menu's item keeps them open")
        XCTAssertEqual(alert.value as? String, "15 min before")
        // Its time's wheel, under the Time row.
        let time = app.buttons["Time"]
        time.tap()
        let hour = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(hour.waitForExistence(timeout: 3), "its time's wheel")
        hour.adjust(toPickerWheelValue: "5")
        XCTAssertEqual(plain(time.value as? String), "5:00 PM", "the wheel sets it")
        keepShot("Time wheel")
        time.tap()
        XCTAssertTrue(hour.waitForNonExistence(timeout: 3), "a tap on the time puts the wheel away")
        XCTAssertTrue(save.exists, "the wheel and the time keep them open")
        // The card's empty space, beside its Completed line.
        // ("Completed: 1/4" is "1 of 4 complete" to VoiceOver; the open card's is the nearest
        // above the goal.)
        let lines = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ of [0-9]+ complete"))
            .allElementsBoundByIndex.filter { $0.frame.maxY < save.frame.minY }
        let completed = try XCTUnwrap(lines.max { $0.frame.minY < $1.frame.minY }, "the card's Completed line")
        completed.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: 120, dy: 0)).tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3), "a tap outside the goal closed them")
        XCTAssertEqual(plain(app.taskName("Study for CFP").value as? String),
                       "Every day, 4:00 PM", "closed as Cancel: the time picked wasn't saved")
        // Another task.
        app.goalSliders(for: "Study for CFP").tap()
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        XCTAssertEqual(alert.value as? String, "At the time", "Cancel's: the alert picked wasn't saved")
        app.staticTexts["Groceries"].firstMatch.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3), "a tap on another task closed them")
    }

    /// "test 2 january 9": named "test 2" (as typed), dated Jan 9 at once; nothing offered.
    @MainActor
    func testTypedDateIsSetAtOnce() throws {
        smartAdd("test 2 january 9")
        // Its checkbox says the date (the mark after the name is text since cad118d).
        let date = app.datedCheckbox("test 2")
        XCTAssertTrue(date.waitForExistence(timeout: 8), "dated")
        XCTAssertTrue((date.value as? String ?? "").contains("January 9"), "Jan 9: \(date.value ?? "")")
        XCTAssertFalse(app.buttons["Set Date"].exists, "no Set Date")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Jan 9")).firstMatch.exists, "Jan 9")
        keepShot("Dated at once")
    }

    /// A saved category not being edited swipes as a task does: left shows the red trash,
    /// which asks first (the user, 2026-12-12: "swiping left should have the same interaction
    /// as for tasks, with the trash button that pops out"), in Settings and in Add Category.
    @MainActor
    func testSavedCategorySwipesToTheTrash() throws {
        app.buttons["Settings"].tap()
        app.settingsButton("Saved Categories").tap()
        // Errands' row (the first cell is the list's heading).
        let firstRow = app.collectionViews.cells.containing(NSPredicate(format: "value == %@", "Errands")).firstMatch
        XCTAssertTrue(firstRow.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Remove Errands"].exists, "no trash until the swipe")
        firstRow.swipeLeft()
        let trash = app.buttons["Remove Errands"]
        XCTAssertTrue(trash.waitForExistence(timeout: 3), "the swipe shows the trash")
        XCTAssertLessThan(trash.frame.width, firstRow.frame.width / 3, "a button at the end, not a full swipe")
        trash.tap()
        XCTAssertTrue(app.buttons["Remove Saved Category"].waitForExistence(timeout: 3), "it asks first")
        // iOS 26's dialog has no Cancel: a tap outside it puts it away.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
        XCTAssertTrue(app.buttons["Remove Saved Category"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(firstRow.exists, "still there")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Done"].firstMatch.tap()

        app.buttons["Edit"].tap()
        let addCategory = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Add Category")).firstMatch
        XCTAssertTrue(addCategory.waitForExistence(timeout: 3))
        addCategory.tap()
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Errands")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 3))
        errands.swipeLeft()
        XCTAssertTrue(app.buttons["Remove Errands"].waitForExistence(timeout: 3), "Add Category's too")
    }

    /// Opening Settings ends edit mode, the bar's and a card's own (the user, 2026-12-12:
    /// back from Settings, the screen was still in edit mode).
    @MainActor
    func testSettingsEndsEditMode() throws {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        XCTAssertTrue(app.buttons["Close Errands"].waitForExistence(timeout: 3))
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.buttons["Add Category"].waitForExistence(timeout: 3))
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        sleep(1)
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 3), "edit mode ended")
        XCTAssertFalse(app.buttons["Add Category"].exists)
        XCTAssertTrue(app.buttons["Close Errands"].waitForExistence(timeout: 3), "the card open again")

        app.editCard("Errands")
        XCTAssertTrue(app.buttons["Done editing Errands"].waitForExistence(timeout: 3))
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        sleep(1)
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Done editing Errands"].exists, "the card's too")
    }

    /// A goal's open settings close when the card's edit button is tapped. (Smart Add opened
    /// them until 2026-12-11; now its sliders do.)
    @MainActor
    func testCardEditClosesGoalSettings() throws {
        smartAdd("read 300 pages this week")
        // Its own sliders: Errands has a goal of the demo's further down.
        let editGoal = app.goalSliders(for: "Read")
        XCTAssertFalse(app.buttons["Save Goal"].exists, "Smart Add leaves them shut")
        editGoal.tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 3), "its sliders opened them")
        app.editCard("Errands")
        XCTAssertTrue(save.waitForNonExistence(timeout: 3), "the card's edit mode closed them")
        XCTAssertTrue(app.buttons["Done editing Errands"].exists)
    }

    /// "soccer practice tues thurs 4:30pm": no goal settings; its days after its name with the
    /// time; Thursday's dot (today) ticked by a tap, and unticked by another.
    @MainActor
    func testDaysTaskIsDotsToTick() throws {
        smartAdd("soccer practice tues thurs 4:30pm")
        // Smart Add's note doesn't word it as a goal.
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Added soccer practice")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 8))
        // (A time's "PM" follows a narrow no-break space.)
        let plain = { (text: String) in text.replacingOccurrences(of: "\u{202F}", with: " ") }
        XCTAssertTrue(plain(note.label).hasSuffix("· repeating · Tue, Thu · 4:30 PM"), note.label)
        // Its days and time after its name, said in full to VoiceOver.
        // (Read with its name since cad118d, the mark being text; after 4:30 "time passed" too.)
        let mark = app.taskName("soccer practice")
        XCTAssertTrue(mark.waitForExistence(timeout: 3), "its days after its name")
        XCTAssertEqual((mark.value as? String).map(plain)?.replacingOccurrences(of: ", time passed", with: ""), "Tuesday, Thursday, 4:30 PM")
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(app.buttons["Save Goal"].exists, "no goal settings")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        let thursday = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Thursday", "today")).firstMatch
        XCTAssertTrue(thursday.waitForExistence(timeout: 3))
        XCTAssertEqual(thursday.value as? String, "today, not done")
        keepShot("Days task")
        thursday.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value == %@", "Thursday", "today, done"))
            .firstMatch.waitForExistence(timeout: 3), "a tap ticks it")
        keepShot("Thursday ticked")
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value == %@", "Thursday", "today, done")).firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value == %@", "Thursday", "today, not done"))
            .firstMatch.waitForExistence(timeout: 3), "another unticks it")
    }
}
