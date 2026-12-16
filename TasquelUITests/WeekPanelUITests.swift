import XCTest

/// 1.2 step 5, redone 2026-11-22: the day strip drops the week's drop-down down (Dates,
/// Goals, One-Time, Carry Over, one at a time); edit modes end on a tap elsewhere or a week
/// change; a date that repeats every month keeps its mode; last week's roll-up on a new week.
final class WeekPanelUITests: XCTestCase {
    private func openErrands(_ app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private func launch(_ app: XCUIApplication, id: String, today: String, extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", today] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
    }

    /// Closes a popover by tapping outside it.
    private func closePopover(_ app: XCUIApplication) {
        let dismiss = app.otherElements["PopoverDismissRegion"]
        if dismiss.exists { dismiss.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func panel(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["Week panel"] }

    /// Taps `choice` in the add row's options. With the keyboard up, the picker opens 0.4 s
    /// after its button, once the keyboard is down, and the runner sees the app idle meanwhile:
    /// a tap while it was still coming in missed (these tests' flakes, found 2026-12-05).
    private func pickNewTaskOption(_ app: XCUIApplication, _ choice: String) {
        let button = app.buttons[choice].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.waitUntilStill()
        button.tap()
    }

    /// Errands with "Call the bank" (carry-over, dated Friday) and "Fix the gate" (one-time).
    private func addTwoTasks(_ app: XCUIApplication) {
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Call the bank\n")
        // The options wait for words (the user, 2026-12-09): typed, then One-Time, added from them.
        field.typeText("Fix the gate")
        app.buttons["New task options: Checkbox, Carry Over"].firstMatch.tap()
        pickNewTaskOption(app, "One-Time")
        pickNewTaskOption(app, "Add Task")
        XCTAssertTrue(app.buttons["Task options: Checkbox, One-Time"].waitForExistence(timeout: 3), "added One-Time")
        closeKeyboard(app)
        app.buttons["Task options: Checkbox, Carry Over"].firstMatch.tap()
        app.buttons["Add a date"].firstMatch.tap()
        let friday = app.buttons["Friday, November 20"]
        XCTAssertTrue(friday.waitForExistence(timeout: 3))
        friday.tap()
        app.buttons["Set"].tap()
        closePopover(app)
    }

    /// The strip drops it down on Dates; a task checked off there stays, checked; One-Time
    /// lists the other; a tap on a task shows it in its card, and the drop-down goes up.
    @MainActor
    func testStripDropsDownTheWeek() throws {
        let app = XCUIApplication()
        launch(app, id: "weekpanel-\(UUID().uuidString)", today: "2026-11-18")  // a Wednesday
        addTwoTasks(app)

        let strip = app.buttons["Week days"]
        XCTAssertTrue(strip.waitForExistence(timeout: 3))
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3), "it drops down from the strip")
        XCTAssertEqual(strip.value as? String, "Open")
        XCTAssertTrue(app.staticTexts["1 due this week, soonest first"].exists, "Dates first")
        XCTAssertTrue(app.buttons["Show Call the bank"].exists)
        XCTAssertFalse(app.buttons["Show Fix the gate"].exists, "no date: not under Dates")

        let check = app.buttons["Check Call the bank"]
        check.tap()
        XCTAssertEqual(check.value as? String, "Done", "checked off in its card from here")
        XCTAssertTrue(app.buttons["Show Call the bank"].exists, "and still listed, checked")
        XCTAssertTrue(app.staticTexts["All checked off"].exists)

        let oneTime = app.buttons["One-Time"].firstMatch
        XCTAssertGreaterThanOrEqual(oneTime.frame.height, 44, "a slicer tall enough to hit")
        oneTime.tap()
        let gate = app.buttons["Show Fix the gate"]
        XCTAssertTrue(gate.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["1 One-Time task to do this week"].exists)
        gate.tap()
        XCTAssertFalse(panel(app).waitForExistence(timeout: 1.5), "it goes up")
        XCTAssertTrue(app.staticTexts["Fix the gate"].waitForExistence(timeout: 3), "the task in its card")
    }

    /// A swipe on it goes to the next or previous week, as in the calendar sheet: the cards
    /// page behind, it stays down, on the group picked (the user, 2026-11-23).
    @MainActor
    func testSwipeInTheDropDown() throws {
        let app = XCUIApplication()
        launch(app, id: "swipe-\(UUID().uuidString)", today: "2026-11-18")
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        let thisWeek = title.label
        app.buttons["Week days"].tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        app.buttons["One-Time"].firstMatch.tap()
        let caption = app.staticTexts["Week group caption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 3))

        caption.swipeLeft()
        var deadline = Date().addingTimeInterval(5)
        while title.label == thisWeek && Date() < deadline { usleep(200_000) }
        XCTAssertNotEqual(title.label, thisWeek, "a swipe on it changes the week")
        XCTAssertTrue(panel(app).exists, "it stays down")
        XCTAssertTrue(app.buttons["One-Time"].firstMatch.isSelected, "on the group picked")
        XCTAssertTrue(app.staticTexts["No One-Time tasks left to do"].exists, "that week's")

        // Once its page has slid into place (the week beside it gone).
        let captions = app.staticTexts.matching(identifier: "Week group caption")
        deadline = Date().addingTimeInterval(5)
        while captions.count != 1 && Date() < deadline { usleep(200_000) }
        XCTAssertEqual(captions.count, 1, "one week's page once it's done sliding")
        let nextWeek = title.label
        caption.swipeRight()
        deadline = Date().addingTimeInterval(5)
        while title.label == nextWeek && Date() < deadline { usleep(200_000) }
        XCTAssertEqual(title.label, thisWeek, "and back")
        XCTAssertTrue(panel(app).exists)
    }

    /// A tap outside it, or on the strip again, puts it away.
    @MainActor
    func testTapOutsideClosesIt() throws {
        let app = XCUIApplication()
        launch(app, id: "weekpanel-close-\(UUID().uuidString)", today: "2026-11-18")
        let strip = app.buttons["Week days"]
        XCTAssertTrue(strip.waitForExistence(timeout: 5))
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Nothing due this week"].exists)
        strip.tap()
        XCTAssertFalse(panel(app).waitForExistence(timeout: 1.5), "the strip again")
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
        XCTAssertFalse(panel(app).waitForExistence(timeout: 1.5), "a tap below it")
    }

    /// A card's own edit mode ends on a tap elsewhere (the strip, another card) or a week swipe;
    /// the bottom bar's Edit ends on the strip.
    @MainActor
    func testEditModesEndElsewhere() throws {
        let app = XCUIApplication()
        launch(app, id: "weekpanel-edit-\(UUID().uuidString)", today: "2026-11-18")
        addTwoTasks(app)
        let edit = app.buttons["Edit Errands"]
        let editing = app.buttons["Done editing Errands"]
        let strip = app.buttons["Week days"]

        edit.tap()
        XCTAssertTrue(editing.waitForExistence(timeout: 2))
        strip.tap()
        XCTAssertTrue(edit.waitForExistence(timeout: 2), "the strip ends it")
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        strip.tap()
        XCTAssertFalse(panel(app).waitForExistence(timeout: 1.5))

        edit.tap()
        XCTAssertTrue(editing.waitForExistence(timeout: 2))
        app.buttons["Open Work, no tasks yet"].tap()
        XCTAssertTrue(edit.waitForExistence(timeout: 2), "a tap on another card ends it")
        XCTAssertFalse(panel(app).exists)

        edit.tap()
        XCTAssertTrue(editing.waitForExistence(timeout: 2))
        app.windows.firstMatch.swipeLeft()
        XCTAssertTrue(app.staticTexts["Week of Nov 23"].waitForExistence(timeout: 3))
        XCTAssertFalse(editing.exists, "a week swipe ends it")
        app.windows.firstMatch.swipeRight()
        XCTAssertTrue(app.staticTexts["Week of Nov 16"].waitForExistence(timeout: 3))
        XCTAssertTrue(edit.waitForExistence(timeout: 2))
        XCTAssertFalse(editing.exists, "still ended back on this week")

        let barEdit = app.buttons["Edit"]
        barEdit.tap()
        let doneEditing = app.buttons["Done Editing"]
        XCTAssertTrue(doneEditing.waitForExistence(timeout: 2))
        sleep(1)  // the + and the selector settle
        strip.tap()
        XCTAssertTrue(barEdit.waitForExistence(timeout: 3), "the bar's Edit ends on the strip")
        XCTAssertFalse(doneEditing.exists)
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
    }

    /// A date can repeat Every Month: the task keeps its mode (Carry Over, here until its date),
    /// and says it repeats.
    @MainActor
    func testDateRepeatsEveryMonth() throws {
        let app = XCUIApplication()
        launch(app, id: "repeat-\(UUID().uuidString)", today: "2026-11-18")
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Rent\n")
        closeKeyboard(app)
        app.buttons["Task options: Checkbox, Carry Over"].firstMatch.tap()
        app.buttons["Add a date"].firstMatch.tap()
        let friday = app.buttons["Friday, November 20"]
        XCTAssertTrue(friday.waitForExistence(timeout: 3))
        friday.tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3), "a date can repeat")
        repeatMenu.tap()
        let monthly = app.buttons["Every Month (on the 20th)"].firstMatch
        XCTAssertTrue(monthly.waitForExistence(timeout: 3))
        monthly.tap()
        XCTAssertTrue(app.staticTexts["Fri, Nov 20, then every month"].waitForExistence(timeout: 3))
        app.buttons["Set"].tap()
        closePopover(app)

        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over, every month"].waitForExistence(timeout: 3), "its mode stays, and it says so")
        // (VoiceOver hears it as the name's value; the mark shows "Nov 20 · monthly".)
        let name = app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS %@", "date repeats every month")).firstMatch
        XCTAssertTrue(name.exists, "it says it repeats every month")
    }

    /// A day is a date in the week: a task for a day is under Dates. Tapping a day shows
    /// Weekly, a menu: Every Week is Repeating by the day's name, Off puts the mode back, and
    /// Every 2 Weeks (2026-11-23) gives the task the day's next date, repeating every 2 weeks.
    @MainActor
    func testDayRepeatsWeekly() throws {
        let app = XCUIApplication()
        launch(app, id: "weekly-\(UUID().uuidString)", today: "2026-11-18")  // a Wednesday
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Take out the trash\n")
        closeKeyboard(app)
        app.buttons["Task options: Checkbox, Carry Over"].firstMatch.tap()
        let weekly = app.buttons["Repeat"].firstMatch  // a menu
        XCTAssertFalse(weekly.exists, "only once a day is picked")
        app.buttons["Thursday"].firstMatch.tap()
        XCTAssertTrue(weekly.waitForExistence(timeout: 3), "a day shows Weekly")
        XCTAssertEqual(weekly.value as? String, "Off")
        func choose(_ choice: String) {
            weekly.tap()
            let item = app.buttons[choice].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 3), "the menu offers \(choice)")
            item.tap()
        }
        choose("Every Week")
        XCTAssertEqual(weekly.value as? String, "Every week")
        XCTAssertTrue(app.staticTexts["Comes back every Thursday, unchecked"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Repeating"].firstMatch.isSelected, "it's the Repeating mode")
        choose("Off")
        XCTAssertEqual(weekly.value as? String, "Off")
        XCTAssertTrue(app.buttons["Carry Over"].firstMatch.isSelected, "off: the mode it had")
        choose("Every 2 Weeks")
        XCTAssertEqual(weekly.value as? String, "Every 2 weeks")
        XCTAssertTrue(app.staticTexts["Thu, Nov 19, then every 2 weeks"].waitForExistence(timeout: 2), "the next Thursday's date")
        XCTAssertTrue(app.buttons["Carry Over"].firstMatch.isSelected, "its mode stays")
        choose("Every Week")
        XCTAssertEqual(weekly.value as? String, "Every week")
        closePopover(app)
        XCTAssertTrue(app.buttons["Task options: Checkbox, Repeating"].waitForExistence(timeout: 3))

        let strip = app.buttons["Week days"]
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Show Take out the trash"].waitForExistence(timeout: 3), "a day's task is under Dates")
        XCTAssertTrue(app.staticTexts["1 due this week, soonest first"].exists)
    }

    /// The new task's options in the keyboard's space (JB, on the phone, 2026-12-14): a day
    /// picked shows Weekly, off, the mode staying Carry Over; and as the Weekly row comes the
    /// options grow with it, Add Task staying on screen (it was cut off at the screen's bottom).
    func testNewTaskDayShowsWeeklyOffAndAddTaskStays() throws {
        let app = XCUIApplication()
        launch(app, id: "weekly-new-\(UUID().uuidString)", today: "2026-11-18")  // a Wednesday
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Bring garbage out")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let thursday = app.buttons["Thursday"].firstMatch
        XCTAssertTrue(thursday.waitForExistence(timeout: 3))
        thursday.tap()
        let weekly = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(weekly.waitForExistence(timeout: 3), "a day shows Weekly")
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertEqual(weekly.value as? String, "Off", "Weekly is off until turned on")
        XCTAssertTrue(app.buttons["Carry Over"].firstMatch.isSelected, "the mode stays")
        XCTAssertTrue(app.buttons["New task options: Checkbox, Carry Over"].exists)
        let add = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(add.exists)
        let screen = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(add.frame.maxY, screen.maxY, "Add Task on screen: \(add.frame) in \(screen)")
        XCTAssertTrue(add.isHittable, "Add Task can be tapped")
        XCTAssertFalse(app.keyboards.firstMatch.exists, "the keyboard went down as the panel came up")
        // A tap in the field: the panel goes down, the keyboard comes back, the words kept.
        app.textFields["Add task"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "the keyboard is back")
        XCTAssertTrue(add.waitForNonExistence(timeout: 3), "the panel went down")
        app.textFields["Add task"].typeText(" now")
        XCTAssertEqual(app.textFields["Add task"].value as? String, "Bring garbage out now")
        // The options' bar button again, then Add Task.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        XCTAssertTrue(app.staticTexts["Bring garbage out now"].waitForExistence(timeout: 3))
    }

    /// Plain words get a quiet line saying what Return adds (JB, 2026-12-14: nothing showed under
    /// "Bring garbage out"); no Smart Add box, and the bar's button isn't lit.
    func testPlainWordsSayWhatReturnAdds() throws {
        let app = XCUIApplication()
        // The rules' Smart Add, so the bar has its button where the simulator has no Apple
        // Intelligence.
        launch(app, id: "plain-\(UUID().uuidString)", today: "2026-11-18", extra: ["-smartAddRules"])
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Bring garbage out")
        let line = app.staticTexts["Plain preview"]
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        XCTAssertEqual(line.label, "Checkbox · carries over until done. Return adds it this way.")
        XCTAssertFalse(app.otherElements["Smart Add preview"].exists)
        // The bar's Smart Add is there for any words (JB, 2026-12-15: "Smart Add will still work
        // before it's activated right?"), unlit: nothing read.
        let smartAdd = app.buttons["Smart Add"]
        XCTAssertTrue(smartAdd.exists, "the bar's Smart Add")
        XCTAssertEqual(smartAdd.value as? String ?? "", "", "unlit")
        XCTAssertTrue(app.textFields["Add task"].exists)
    }

    /// A task that takes the screen to next week: there, the add row starts again as Carry
    /// Over (a mode picked is for its task only, JB, 2026-12-14; it was kept from the days
    /// study, 2026-11-22) and its Day row says which week it is. With no last week, the
    /// drop-down has no Last Week.
    @MainActor
    func testNextWeekFromTheAddRow() throws {
        let app = XCUIApplication()
        launch(app, id: "ahead-\(UUID().uuidString)", today: "2026-11-18")  // a Wednesday
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Trash night")
        app.buttons["New task options: Checkbox, Carry Over"].firstMatch.tap()
        pickNewTaskOption(app, "Repeating")
        pickNewTaskOption(app, "Monday")
        // No "DAY" over the days in this week since 2026-12-13 (JB), a later week's name only.
        XCTAssertFalse(app.staticTexts["DAY"].exists, "this week's: no title")
        XCTAssertFalse(app.staticTexts["NEXT WEEK"].exists)
        try XCTUnwrap(app.buttons.matching(NSPredicate(format: "label == %@", "Add Task")).allElementsBoundByIndex.last).tap()
        XCTAssertTrue(app.staticTexts["Added to next week"].waitForExistence(timeout: 5))
        // The screen stays (2026-12-08); Show goes there.
        app.buttons["Moved Show"].tap()

        XCTAssertTrue(app.buttons["Task options: Checkbox, Repeating"].waitForExistence(timeout: 3), "added Repeating")
        let options = app.buttons["New task options: Checkbox, Carry Over"]
        if !options.waitForExistence(timeout: 3) { _ = app.addTaskField }
        XCTAssertTrue(options.waitForExistence(timeout: 3), "next week's add row back on Carry Over")
        // The options wait for words (the user, 2026-12-09): one typed, then taken back.
        let nextField = app.addTaskField
        if !app.keyboards.firstMatch.exists { nextField.tap() }
        nextField.typeText("Bins")
        options.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["NEXT WEEK"].waitForExistence(timeout: 3), "the Day row says which week")
        closePopover(app)
        if !app.keyboards.firstMatch.exists { nextField.tap() }
        nextField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        closeKeyboard(app)

        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let nextWeek = title.label
        // The bar comes back once the keyboard has gone (on an SE a moment after the 0.6 s).
        let house = app.buttons.matching(NSPredicate(format: "identifier == %@", "Bar Back to This Week")).firstMatch
        XCTAssertTrue(house.waitForExistence(timeout: 3))
        house.tap()
        let deadline = Date().addingTimeInterval(5)
        while title.label == nextWeek && Date() < deadline { usleep(200_000) }
        XCTAssertNotEqual(title.label, nextWeek, "back on this week")

        // Once this week's page has slid into place: a tap on the strip while it was still
        // coming opened nothing (2026-12-05).
        let strip = app.buttons["Week days"]
        strip.waitUntilStill()
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Review Last Week"].exists, "no last week yet")
    }

    /// On the first open in a new week, Last Week opens by itself: what was left behind can be
    /// brought, what carried over dropped. Once a week.
    @MainActor
    func testRollUpOnNewWeek() throws {
        let id = "rollup-\(UUID().uuidString)"
        let app = XCUIApplication()
        launch(app, id: id, today: "2026-11-10")
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Paint the fence\n")
        // One-Time, picked: typed first, as the options wait for words (the user, 2026-12-09).
        field.typeText("Call the plumber")
        app.buttons["New task options: Checkbox, Carry Over"].firstMatch.tap()
        pickNewTaskOption(app, "One-Time")
        pickNewTaskOption(app, "Add Task")
        XCTAssertTrue(app.buttons["Task options: Checkbox, One-Time"].waitForExistence(timeout: 3), "added One-Time")
        closeKeyboard(app)
        app.terminate()

        launch(app, id: id, today: "2026-11-17", extra: ["-demoRollUp"])
        XCTAssertTrue(app.staticTexts["Week of Nov 9"].waitForExistence(timeout: 8), "the roll-up opens by itself")
        XCTAssertTrue(app.navigationBars["Last Week"].exists)
        // One group at a time, opening on Left Behind (something there may need bringing).
        let bring = app.buttons["Bring Call the plumber to this week"]
        XCTAssertTrue(bring.exists, "it opens on Left Behind")
        let drop = app.buttons["Drop Paint the fence"]
        XCTAssertFalse(drop.exists, "Carried Over isn't shown with it")
        XCTAssertGreaterThanOrEqual(app.buttons["Carried Over"].frame.height, 44, "a slicer tall enough to hit")
        bring.tap()
        XCTAssertTrue(app.staticTexts["Nothing left behind"].waitForExistence(timeout: 3), "it stays on Left Behind")
        app.buttons["Carried Over"].tap()
        XCTAssertTrue(app.buttons["Drop Call the plumber"].waitForExistence(timeout: 3), "brought: it carries over now")
        XCTAssertTrue(drop.exists)
        // Drop asks first; a tap outside (iOS 26's popover has no Cancel) keeps it.
        drop.tap()
        XCTAssertTrue(app.staticTexts["Drop “Paint the fence” from this week?"].waitForExistence(timeout: 3), "it asks")
        if app.buttons["Cancel"].exists {
            app.buttons["Cancel"].tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).tap()  // the sheet's top, outside it
        }
        XCTAssertTrue(app.staticTexts["Drop “Paint the fence” from this week?"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(drop.waitForExistence(timeout: 2), "kept")
        drop.tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@", "Drop")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertFalse(app.buttons["Drop Paint the fence"].waitForExistence(timeout: 1), "dropped")
        // Go shows a carried-over task in its card.
        app.buttons["Go to Call the plumber"].tap()
        XCTAssertFalse(app.staticTexts["Week of Nov 9"].waitForExistence(timeout: 2), "the sheet went down")
        XCTAssertTrue(app.staticTexts["Call the plumber"].waitForExistence(timeout: 3), "it's in this week, its card open")
        XCTAssertTrue(app.buttons["Close Errands"].exists)
        XCTAssertFalse(app.staticTexts["Paint the fence"].exists, "dropped")

        // Once a week by itself; the drop-down's Last Week opens it again.
        app.terminate()
        launch(app, id: id, today: "2026-11-17", extra: ["-demoRollUp"])
        XCTAssertFalse(app.staticTexts["Week of Nov 9"].waitForExistence(timeout: 3))
        app.buttons["Week days"].tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        let lastWeek = app.buttons["Review Last Week"]
        XCTAssertTrue(lastWeek.waitForExistence(timeout: 3), "the drop-down has Review Last Week")
        lastWeek.tap()
        XCTAssertTrue(app.staticTexts["Week of Nov 9"].waitForExistence(timeout: 5), "open again")
        XCTAssertFalse(panel(app).exists, "the drop-down went up")
    }
}
