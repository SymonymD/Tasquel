import XCTest

/// Smart Add while other things happen. The parser takes a moment (on a phone, the model;
/// here, `-smartAddRules` with the same pause), and meanwhile the user may close the card,
/// change week, close the keyboard, tap again or open another card.
final class SmartAddUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
    }

    /// Closing the card while Smart Add works still adds the task to it.
    @MainActor
    func testClosingCardWhileWorking() throws {
        relaunchWithSlowSmartAdd()
        typeInFitness("run 3x per week")
        app.smartAdd()
        closeFitnessWhileTyping()
        let added = NSPredicate(format: "label BEGINSWITH %@", "Open Fitness, 0 of 1")
        XCTAssertTrue(app.buttons.matching(added).firstMatch.waitForExistence(timeout: 10), "the task was added")
        fitnessCard.tap()
        XCTAssertTrue(app.buttons["Task options: Goal, Repeating"].waitForExistence(timeout: 3))
    }

    /// Changing week while Smart Add works adds nothing to either week, and the words stay.
    /// Swiped, as while typing: the week selector is in the bottom bar, which makes way for
    /// the keyboard.
    @MainActor
    func testChangingWeekWhileWorking() throws {
        // Smart Add takes 6 seconds here, so the swipe surely lands while it works.
        app.terminate()
        app.launchArguments += ["-smartAddDelay", "6"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        typeInFitness("run 3x per week")
        app.smartAdd()
        swipeWeek(forward: true)
        let nextWeek = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label
        sleep(7)  // longer than Smart Add takes
        XCTAssertEqual(taskCount, 0, "nothing added to next week (\(nextWeek))")
        swipeWeek(forward: false)
        let field = app.textFields["Add task"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertNotEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label, nextWeek)
        XCTAssertEqual(taskCount, 0, "nothing added to this week")
        XCTAssertEqual(field.value as? String, "run 3x per week", "the words are still there to try again")
    }

    /// Swiping to another week while typing lets go of the keyboard (it stayed up with no
    /// field before, and the bar with it), and what was typed is added to the week it was
    /// typed in.
    @MainActor
    func testSwipingWeekWhileTypingClosesKeyboard() throws {
        typeInFitness("Stretch")
        swipeWeek(forward: true)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3), "the keyboard went")
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 3), "the bar is back")
        swipeWeek(forward: false)
        XCTAssertTrue(app.staticTexts["Stretch"].waitForExistence(timeout: 3), "added to this week")
    }

    /// The keyboard's Done button while Smart Add works: the task is added once, as Smart
    /// Add worked it out, not also as the plain typed text.
    @MainActor
    func testKeyboardDoneWhileWorking() throws {
        typeInFitness("run 3x per week")
        app.smartAdd()
        app.buttons["Done"].firstMatch.tap()
        assertOneRunGoal()
        XCTAssertFalse(app.staticTexts["run 3x per week"].exists)
    }

    /// The bar's Smart Add (JB, 2026-12-15): lit once the rules read anything ("Dentist thu"),
    /// as the type and mode button is; a tap adds the task as Smart Add reads it, the keyboard
    /// staying for the next one.
    @MainActor
    func testBarSmartAddLightsAndAdds() throws {
        typeInFitness("Dentist thu")
        let smartAdd = app.buttons["Smart Add"]
        XCTAssertTrue(smartAdd.waitForExistence(timeout: 3))
        let lit = NSPredicate(format: "value == %@", "Words read")
        expectation(for: lit, evaluatedWith: smartAdd)
        waitForExpectations(timeout: 3)
        XCTAssertTrue(app.buttons["New task options"].exists, "the type and mode button beside it")
        smartAdd.tap()
        XCTAssertTrue(app.staticTexts["Dentist"].waitForExistence(timeout: 30), "added as read")
        XCTAssertTrue(app.addTaskField.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "typing goes on")
        XCTAssertEqual(smartAdd.value as? String ?? "", "", "unlit again, nothing typed")
    }

    /// Two quick taps on Smart Add add one task.
    @MainActor
    func testDoubleTapAddsOnce() throws {
        typeInFitness("run 3x per week")
        app.buttons["Smart Add"].waitUntilStill()  // the preview settled, the button where it'll stay
        app.buttons["Smart Add"].doubleTap()
        assertOneRunGoal()
    }

    /// Opening another card while Smart Add works: the task lands in the card it was typed
    /// in and both cards stay open. Work, above Fitness, is in sight with the keyboard up:
    /// Study, under it, had its middle under the keyboard's bar, and the test's tap
    /// landed on the bar (2026-12-15 evening, once Smart Add moved right of the type and mode
    /// button; it had passed while Smart Add sat at the bar's left).
    @MainActor
    func testOpeningAnotherCardWhileWorking() throws {
        typeInFitness("run 3x per week")
        app.smartAdd()
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Work,")).firstMatch
        XCTAssertTrue(work.isHittable, "Work is in sight")
        work.tap()
        assertOneRunGoal()
        XCTAssertTrue(app.buttons["Close Fitness"].exists)
        XCTAssertTrue(app.buttons["Close Work"].exists)
    }

    /// A list with no items yet takes the keyboard for its first item; the words aren't
    /// added a second time as the Add task field lets go of the keyboard. (List is picked
    /// first: Smart Add keeps a picked type, and without a model the rules wouldn't make
    /// a list from one word.)
    @MainActor
    func testEmptyListTakesKeyboardForFirstItem() throws {
        typeInFitness("Groceries")
        app.buttons["New task options: Checkbox, Carry Over"].tap()
        app.buttons["List"].tap()
        // The options are in the keyboard's place: their button brings the keys back.
        app.buttons["New task options"].tap()
        app.smartAdd()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 10), "the new list's item field appears")
        sleep(1)
        XCTAssertEqual(taskCount, 1, "added once")
        XCTAssertTrue(item.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "the keyboard moved to the first item")
        // The Add task field is back at rest, its + and rest width, while Add Item types (JB,
        // 2026-12-15: it kept its typing look under the new list).
        XCTAssertTrue(app.buttons["Add task"].waitForExistence(timeout: 3), "the Add task field at rest")
        XCTAssertFalse(app.textViews["Add task"].exists, "not the open field")
        item.typeText("Milk\n")
        XCTAssertTrue(app.staticTexts["Milk"].waitForExistence(timeout: 3))
        XCTAssertEqual(taskCount, 1, "still one task")
    }

    /// The options show the days Smart Add read before the task is added (JB's design, 2026-12-14:
    /// "preset with Smart Add's picks"; 2026-12-16, "every week night" showed Any): Mon–Fri picked
    /// in the Day row, a day taken off there, and the panel's Add Task adds it with those days.
    @MainActor
    func testPanelShowsTheDaysSmartAddReadAndAddsThem() throws {
        typeInFitness("study for cfp every week night at 9pm")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.tap()
        let any = app.buttons["Any day"].firstMatch
        XCTAssertTrue(any.waitForExistence(timeout: 3))
        sleep(1)
        // The panel's day buttons: in the Any day button's row (a days task's own dots in the
        // card are named for their days too).
        func day(_ name: String) -> XCUIElement {
            let y = any.frame.midY
            return app.buttons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex
                .first { abs($0.frame.midY - y) < 6 } ?? app.buttons[name].firstMatch
        }
        for name in ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"] {
            XCTAssertTrue(day(name).isSelected, "\(name) picked by Smart Add")
        }
        XCTAssertFalse(day("Saturday").isSelected)
        XCTAssertFalse(day("Sunday").isSelected)
        XCTAssertFalse(any.isSelected, "not Any")
        // A day taken off, as with any other pick.
        day("Friday").tap()
        XCTAssertFalse(day("Friday").isSelected, "Friday off")
        XCTAssertTrue(day("Thursday").isSelected)
        let add = app.buttons["Add Task"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        let name = app.staticTexts["Study for cfp"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5), "added, named without the schedule")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        // Its options: Goal, Repeating, Mon–Thu.
        let rowOptions = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options: Goal, Repeating"))
            .allElementsBoundByIndex.min { abs($0.frame.midY - name.frame.midY) < abs($1.frame.midY - name.frame.midY) }
        let taskOptions = try XCTUnwrap(rowOptions, "its type and mode button")
        XCTAssertLessThan(abs(taskOptions.frame.midY - name.frame.midY), 30, "on its row")
        taskOptions.tap()
        let popup = app.popovers.firstMatch
        XCTAssertTrue(popup.buttons["Monday"].firstMatch.waitForExistence(timeout: 3))
        sleep(1)
        for name in ["Monday", "Tuesday", "Wednesday", "Thursday"] {
            XCTAssertTrue(popup.buttons[name].firstMatch.isSelected, "\(name) one of its days")
        }
        XCTAssertFalse(popup.buttons["Friday"].firstMatch.isSelected, "Friday taken off in the panel")
        XCTAssertTrue(popup.buttons.matching(NSPredicate(format: "label CONTAINS %@", "9:00")).firstMatch.exists, "at 9 PM")
    }

    /// A list added from the options panel's Add Task takes the keyboard for its first item,
    /// and the Add task field goes back to rest, its + and rest width (JB, 2026-12-15 9:36 PM:
    /// after "Sci-fi" the field kept its typing look under the new list).
    @MainActor
    func testNewListFromTheOptionsLeavesTheFieldAtRest() throws {
        typeInFitness("Sci-fi")
        app.buttons["New task options: Checkbox, Carry Over"].tap()
        app.buttons["List"].tap()
        let add = app.buttons["Add Task"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 10), "the new list's item field appears")
        XCTAssertTrue(app.buttons["Add task"].waitForExistence(timeout: 3), "the Add task field at rest")
        XCTAssertFalse(app.textViews["Add task"].exists, "not the open field")
        XCTAssertTrue(item.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "the keyboard on the first item")
        XCTAssertEqual(taskCount, 1, "added once")
    }

    /// With List picked, words in parts are its name and items, whatever the model makes: the
    /// sure way to "Go to the zoo" with "harass penguins" (2026-11-15).
    @MainActor
    func testPickedListSplitsWordsIntoItems() throws {
        typeInFitness("Go to the zoo and harass penguins")
        app.buttons["New task options: Checkbox, Carry Over"].tap()
        app.buttons["List"].tap()
        app.buttons["New task options"].tap()
        app.smartAdd()
        XCTAssertTrue(app.staticTexts["Go to the zoo"].waitForExistence(timeout: 10), "named by the first part")
        XCTAssertTrue(app.staticTexts["harass penguins"].exists, "the rest is its item")
        XCTAssertEqual(taskCount, 1)
    }

    /// Closing the card while Smart Add works on a list with no items: the list is added,
    /// and the keyboard doesn't come up for its (now hidden) first-item field.
    @MainActor
    func testClosingCardWhileWorkingOnEmptyList() throws {
        relaunchWithSlowSmartAdd()
        // Words Smart Add reads, so it works (6 s here): plain words with List picked are added
        // at once, as typed, since the new task field (2026-12-14), and the new list's Add Item
        // took the keyboard back from Done as it came.
        typeInFitness("Groceries every week")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].tap()
        app.buttons["New task options"].tap()
        app.smartAdd()
        closeFitnessWhileTyping()
        let added = NSPredicate(format: "label BEGINSWITH %@", "Open Fitness, 0 of 1")
        XCTAssertTrue(app.buttons.matching(added).firstMatch.waitForExistence(timeout: 10), "the list was added")
        sleep(1)
        XCTAssertEqual(app.keyboards.count, 0, "no keyboard for a field in a closed card")
    }

    /// "Added … · Undo" sits under the task it describes, which is under the Add task field
    /// (Add Task is at the card's top since 1.3; the note was under the field, away from the
    /// task, until the user's "Go to doctor today", 2026-12-05). When its time is up it goes,
    /// the field and the task above it staying where they are, the keyboard staying up.
    @MainActor
    func testMessageSitsUnderTheAddedTask() throws {
        // Not a goal: a goal opened its settings and put the keyboard down (until 2026-12-11).
        typeInFitness("water plants every week")
        app.smartAdd()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        let task = app.buttons["Task options: Checkbox, Repeating"]
        let field = app.textFields["Add task"]
        sleep(1)  // the scroll to the field has settled
        XCTAssertLessThan(field.frame.midY, task.frame.midY, "the task under the Add task field")
        XCTAssertLessThan(task.frame.midY, undo.frame.midY, "the note under the task")
        let fieldY = field.frame.minY, taskY = task.frame.minY
        XCTAssertTrue(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "still typing")

        XCTAssertTrue(undo.waitForNonExistence(timeout: 12), "gone when its time is up")  // 8 seconds
        XCTAssertEqual(field.frame.minY, fieldY, accuracy: 0.5, "the field didn't move")
        XCTAssertEqual(task.frame.minY, taskY, accuracy: 0.5, "nor the task")
        XCTAssertTrue(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "still typing")
    }

    /// Its time running out with the keyboard down, the note goes and its place with it: the
    /// task under it moves up (the user, 2026-12-12: the place "remains until the screen is
    /// scrolled"; from 2026-12-05 it was kept, so a row couldn't move under a finger).
    @MainActor
    func testTaskUnderTheMessageMovesUpWhenItGoes() throws {
        typeInFitness("Stretch")  // a task for the note to sit above
        app.textFields["Add task"].typeText("\nwater plants every week")
        app.smartAdd()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        sleep(1)  // the field is back to its +
        let task = app.staticTexts["Stretch"]
        XCTAssertTrue(task.exists)
        XCTAssertGreaterThan(task.frame.minY, undo.frame.maxY, "under the note")
        // Measured from the task the note is under, in the card: on an SE the grid is scrolled to
        // its end, so as the card grows shorter the whole card comes down the screen.
        let added = app.staticTexts["Water plants"]
        XCTAssertTrue(added.exists)
        let gap = task.frame.minY - added.frame.minY, noteHeight = undo.frame.height
        XCTAssertTrue(undo.waitForNonExistence(timeout: 12), "gone when its time is up")  // 8 seconds
        sleep(1)  // the rows have slid up
        XCTAssertLessThan(task.frame.minY - added.frame.minY, gap - noteHeight / 2, "and the task moved up into its place")
    }

    /// Leaving the app ends the note, so there's no empty place where it was on coming back
    /// (the user, 2026-12-06: they added "cancel hulu by friday", tapped its link, and back from
    /// Safari found a gap, as the note had faded with the keyboard already down). No finger is
    /// on the screen as the app comes back, so nothing moves up under one.
    @MainActor
    func testMessageGoesOnATripAway() throws {
        typeInFitness("Stretch")  // a task for the note to sit above
        app.textFields["Add task"].typeText("\nwater plants every week")
        app.smartAdd()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        sleep(1)  // the field is back to its +
        let task = app.staticTexts["Stretch"]
        XCTAssertGreaterThan(task.frame.minY, undo.frame.maxY, "under the note")
        // Measured from the task the note is under, in the card: on an SE the grid is scrolled to
        // its end, so as the card grows shorter the whole card comes down the screen.
        let added = app.staticTexts["Water plants"]
        XCTAssertTrue(added.exists)
        let gap = task.frame.minY - added.frame.minY

        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()
        XCTAssertTrue(task.waitForExistence(timeout: 5))
        XCTAssertTrue(undo.waitForNonExistence(timeout: 3), "the note went with the trip away")
        XCTAssertLessThan(task.frame.minY - added.frame.minY, gap - 5, "and its place with it")
    }

    /// Once the note has gone, the card's order isn't held for it: a task dragged in edit mode
    /// stays where it's dropped. (The hold keeps new tasks under a note that shows; held for a
    /// faded one, it lasted as long as the note's place, and the tasks there before went back
    /// to their old order, 2026-12-05.)
    @MainActor
    func testFadedMessageDoesNotHoldTheOrder() throws {
        XCTAssertTrue(fitnessCard.waitForExistence(timeout: 5))
        fitnessCard.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Bravo\n")
        field.typeText("Alpha\n")
        app.buttons["Done"].firstMatch.tap()
        sleep(1)
        // Typed again: the order is held from here, Alpha and Bravo in it.
        let again = app.addTaskField
        again.tap()
        again.typeText("water plants every week")
        app.smartAdd()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        app.buttons["Done"].firstMatch.tap()
        sleep(10)  // past the note's 8 seconds: it has gone
        app.editCard("Fitness")
        let alpha = app.staticTexts["Alpha"], bravo = app.staticTexts["Bravo"]
        let delete = app.buttons["Delete Alpha"]
        XCTAssertTrue(delete.waitForExistence(timeout: 2))
        XCTAssertLessThan(alpha.frame.minY, bravo.frame.minY)
        let handle = delete.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: 12, dy: 0))
        handle.press(forDuration: 1.0, thenDragTo: bravo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .withOffset(CGVector(dx: 0, dy: 10)))
        sleep(1)
        XCTAssertGreaterThan(alpha.frame.minY, bravo.frame.minY, "it stays where it was dropped")
    }

    /// The next task takes the message away: it would sit under that task instead.
    @MainActor
    func testNextTaskTakesTheMessageAway() throws {
        typeInFitness("water plants every week")
        app.smartAdd()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        app.textFields["Add task"].typeText("Stretch\n")
        XCTAssertTrue(app.staticTexts["Stretch"].waitForExistence(timeout: 3))
        XCTAssertFalse(undo.exists)
        XCTAssertEqual(taskCount, 2)
    }

    /// Words with no real word in them are read as nothing: no preview, the bar's Smart Add
    /// unlit, and Return adds them as typed (the new task field, 2026-12-14; the button's "set
    /// up from your words" note is for words it reads).
    @MainActor
    func testNoRealWordsAddedAsTyped() throws {
        typeInFitness("asldkjlkd")
        XCTAssertFalse(app.descendants(matching: .any)["Smart Add preview"].exists)
        XCTAssertEqual(app.buttons["Smart Add"].value as? String ?? "", "", "the bar's Smart Add, unlit")
        app.addTaskField.typeText("\n")
        XCTAssertTrue(app.staticTexts["asldkjlkd"].waitForExistence(timeout: 3))
        // Words that say no mode: the default, Carry Over (1.2).
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists)
        XCTAssertFalse(app.buttons["Undo Smart Add"].exists)
        XCTAssertEqual(taskCount, 1)
    }

    /// A tall task (a list, with its message) added while typing leaves the whole field in
    /// view, not just its caret. (Since 1.3 the field is at the card's top and new tasks come
    /// in under it, so the field no longer moves down to the keyboard: kept as a guard.)
    @MainActor
    func testFieldStaysInViewAfterTallAdd() throws {
        XCTAssertTrue(fitnessCard.waitForExistence(timeout: 5))
        fitnessCard.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 3))
        // Plain tasks until the field is down at the keyboard.
        for name in ["Stretch", "Walk", "Plank", "Squats", "Lunges", "Rows", "Curls", "Dips", "Hike"]
        where field.frame.maxY < keyboard.frame.minY - 140 {
            field.typeText("\(name)\n")
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 3))
        }
        field.typeText("Gear: shoes, socks")
        app.smartAdd()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        sleep(1)  // the scroll has settled
        XCTAssertTrue(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "still typing")
        XCTAssertLessThanOrEqual(field.frame.maxY, keyboard.frame.minY, "the whole field is above the keyboard")
        let done = app.buttons["Done"].firstMatch
        if done.exists { XCTAssertLessThanOrEqual(field.frame.maxY, done.frame.minY + 1, "and clear of Done") }
    }

    // MARK: Helpers

    /// Drags the grid sideways to the next or previous week.
    @MainActor
    private func swipeWeek(forward: Bool) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: forward ? 0.85 : 0.15, dy: 0.3))
        from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: forward ? 0.1 : 0.9, dy: 0.3)))
        sleep(1)  // the slide has settled
    }

    /// Tasks in the open cards, counted by their type and mode buttons (one per task; a
    /// title shows as two texts).
    private var taskCount: Int {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).count
    }

    /// A written-out date ("Exam 12/15") isn't a goal's numbers: it's the task's date at once and
    /// leaves the name (the user, 2026-12-10: "drop the 'set date' button and just.. set the date
    /// for the user"; it was offered with Set Date from 2026-11-14). It stays here, carrying over
    /// until then (the user's pick (a), 2026-12-09); made One-Time, it moves there, the screen
    /// staying, and a date this week brings it back.
    @MainActor
    func testTypedDateIsSetAtOnce() throws {
        let date = Calendar.current.date(byAdding: .day, value: 20, to: Date())!
        let parts = Calendar.current.dateComponents([.month, .day], from: date)
        let typed = "Exam \(parts.month!)/\(parts.day!)"
        typeInFitness(typed)
        app.smartAdd()
        XCTAssertTrue(app.datedCheckbox("Exam").waitForExistence(timeout: 10), "dated at once")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch.exists, "nothing offered")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        let thisWeek = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label
        let dated = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Complete Exam", "due in 20 days")).firstMatch
        XCTAssertTrue(dated.waitForExistence(timeout: 5), "the date is its last day")
        XCTAssertTrue(app.staticTexts["Exam"].exists, "the date leaves the name")
        XCTAssertFalse(app.buttons["Moved OK"].exists, "it stays here")
        let carrying = app.buttons["Task options: Checkbox, Carry Over"]
        XCTAssertTrue(carrying.exists, "carrying over until its date")

        // Made One-Time, it goes to its date's week.
        carrying.tap()
        app.buttons["One-Time"].firstMatch.tap()
        let popUp = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Moved to the week of")).firstMatch
        XCTAssertTrue(popUp.waitForExistence(timeout: 5), "a pop-up says where it went")
        // The screen stays (the user, 2026-12-08); the card keeps it a moment, saying where.
        let leaving = app.staticTexts["Leaving Exam"]
        XCTAssertTrue(leaving.exists, "leaving its card")
        XCTAssertTrue(leaving.label.hasPrefix("Exam, moving to the week of"), leaving.label)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label, thisWeek)
        app.buttons["Moved Show"].tap()
        let moved = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "“Exam” moved here, to the week of its date")).firstMatch
        XCTAssertTrue(moved.waitForExistence(timeout: 5), "its date's week, with a note")
        XCTAssertTrue(app.staticTexts["Exam"].exists, "the date leaves the name")
        let checkbox = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Complete Exam", "due in 20 days")).firstMatch
        XCTAssertTrue(checkbox.exists, "and is its last day")
        XCTAssertTrue(app.buttons["Task options: Checkbox, One-Time"].exists, "one-time there")

        // There, its calendar goes back to today, and a date this week brings it back (the
        // user, 2026-11-23: it couldn't go back a month).
        let laterWeek = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch.label
        // (Through its options since cad118d: the date beside the name is text.)
        app.openDateCalendar(of: "Exam")
        let today = app.buttons[Date().formatted(.dateTime.weekday(.wide).month(.wide).day())]
        XCTAssertTrue(app.buttons["Previous month"].waitForExistence(timeout: 3))
        if !today.exists { app.buttons["Previous month"].tap() }
        XCTAssertTrue(today.waitForExistence(timeout: 2))
        XCTAssertTrue(today.isEnabled, "today can be picked")
        today.tap()
        app.buttons["Set"].tap()
        // Set comes back to the options; Done closes them.
        if app.optionsDateButton.waitForExistence(timeout: 2) { app.buttons["Done"].firstMatch.tap() }
        XCTAssertTrue(app.buttons["Moved OK"].waitForExistence(timeout: 5), "moved back, with the pop-up")
        let week = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        XCTAssertEqual(week.label, laterWeek, "the screen stays")
        // OK: the countdown runs, and the row leaving goes.
        app.buttons["Moved OK"].tap()
        let leavingBack = app.staticTexts["Leaving Exam"]
        XCTAssertTrue(leavingBack.exists, "leaving, counting down")
        XCTAssertTrue(leavingBack.waitForNonExistence(timeout: 6), "gone after its countdown")
        // Three weeks on: the bar's house goes back to this week.
        app.buttons.matching(NSPredicate(format: "identifier == %@", "Bar Back to This Week")).firstMatch.tap()
        let arrive = Date().addingTimeInterval(5)
        while week.label == laterWeek && Date() < arrive { usleep(200_000) }
        XCTAssertTrue(app.staticTexts["Exam"].waitForExistence(timeout: 3), "here in this week")
    }

    /// "Next Thursday" is the task's date at once: it carries over until then, staying in this
    /// week with the date beside its name (the user, 2026-11-23: it went into next week and was
    /// gone from this one).
    @MainActor
    func testNextThursdayStaysThisWeek() throws {
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        let thisWeek = title.label
        typeInFitness("test 2 next thursday")
        app.smartAdd()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Moved OK"].exists, "no move to another week")
        XCTAssertEqual(title.label, thisWeek, "still this week")
        XCTAssertTrue(app.staticTexts["test 2"].exists, "the date out of the name")
        XCTAssertTrue(app.datedCheckbox("test 2").exists, "its date beside it")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "carrying over until then")
        let note = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "until Thu,")).firstMatch
        XCTAssertTrue(note.exists, "the note says until when")
    }

    /// Return reads a day or a date, as the sparkles do (the dates study, 2026-11-23: three of
    /// four testers pressed Return expecting it); "due Friday" is a date it carries over until.
    @MainActor
    func testReturnReadsADeadline() throws {
        typeInFitness("Call board chair due Friday")
        app.addTaskField.typeText("\n")
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10), "Smart Add read it")
        XCTAssertTrue(app.staticTexts["Call board chair"].exists, "the date out of the name")
        XCTAssertTrue(app.datedCheckbox("Call board chair").exists, "its date beside it")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "carrying over until then")
    }

    /// An amount with a day is a task, not a goal: "Diaz 40 cupcakes Saturday 9am" was a goal
    /// of 40 cupcakes named "Diaz 9am", and its editor took the next line typed (Priya, Linda
    /// and Tom, the 2026-12-01 study; the user's rule, `TaskTextHints.goalByWhen`). The time
    /// is the task's since 1.3 (a556156), so it leaves the name too: "Diaz 40 cupcakes" at
    /// 9 AM (the user, 2026-12-03: "The 40 cupcakes part might be important"). On a
    /// Wednesday, so Saturday is still ahead.
    @MainActor
    func testReturnKeepsAmountsInTheName() throws {
        app.terminate()
        app.launchArguments += ["-demoToday", "2026-12-02"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        typeInFitness("Diaz 40 cupcakes Saturday 9am")
        app.addTaskField.typeText("\n")
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10), "Smart Add read the day")
        XCTAssertTrue(app.staticTexts["Diaz 40 cupcakes"].exists, "the amount stays in the name, the day and time go")
        let checkbox = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options: Checkbox")).firstMatch
        XCTAssertTrue(checkbox.exists, "a checkbox, not a goal")
        XCTAssertFalse(app.buttons["Save Goal"].exists, "no goal editor")
        // The keyboard stayed with the add row: the next line is a task of its own.
        app.addTaskField.typeText("Chen 2 pies\n")
        XCTAssertTrue(app.staticTexts["Chen 2 pies"].waitForExistence(timeout: 3))
        // The time is the task's own.
        // (Its options, since cad118d the one way to its settings: the day mark is text.)
        app.taskOptions(for: "Diaz 40 cupcakes").tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch.waitForExistence(timeout: 3),
                      "at 9 AM")
    }

    /// Plain words are added as typed by Return, at once; words the rules read are added as
    /// the preview says, and with Checkbox picked as typed (the new task field, 2026-12-14:
    /// until then Return read only days and dates, and "Stretch 3x per week" was a checkbox).
    @MainActor
    func testReturnAddsPlainWordsAsTyped() throws {
        typeInFitness("Stretch hamstrings")
        app.addTaskField.typeText("\n")
        XCTAssertTrue(app.staticTexts["Stretch hamstrings"].waitForExistence(timeout: 3), "as typed")
        XCTAssertFalse(app.buttons["Undo Smart Add"].exists)

        app.addTaskField.typeText("Stretch 3x per week")
        XCTAssertTrue(app.descendants(matching: .any)["Smart Add preview"].waitForExistence(timeout: 2), "the preview says what Return adds")
        app.addTaskField.typeText("\n")
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10), "Return ran Smart Add")
        XCTAssertTrue(app.staticTexts["Stretch"].exists)

        // Checkbox picked: the words exactly as typed.
        app.addTaskField.typeText("Yoga 2x per week")
        app.buttons["New task options"].tap()
        app.buttons["Checkbox"].firstMatch.tap()
        app.buttons["New task options"].tap()  // the keys back
        app.addTaskField.typeText("\n")
        XCTAssertTrue(app.staticTexts["Yoga 2x per week"].waitForExistence(timeout: 3), "Checkbox picked: as typed")
    }

    /// On another week the add row says so ("Add Task · Next Week"): three of four testers typed
    /// into next week without noticing the screen had gone there (2026-11-23).
    @MainActor
    func testAddRowSaysNextWeek() throws {
        XCTAssertTrue(fitnessCard.waitForExistence(timeout: 5))
        fitnessCard.tap()
        XCTAssertEqual(app.addTaskField.placeholderValue, "Add Task", "this week: plain")
        app.buttons["Done"].firstMatch.tap()  // the keyboard down, so the week arrows show
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        app.buttons["Next week"].tap()
        let deadline = Date().addingTimeInterval(5)
        while title.label == thisWeek && Date() < deadline { usleep(200_000) }
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertEqual(field.placeholderValue, "Add Task · Next Week")
    }

    /// "Due 12/15" is a deadline: the task stays in front of you, carrying over until then
    /// (2026-11-15; dated at once since 2026-12-10).
    @MainActor
    func testTypedDeadlineCarriesOver() throws {
        let date = Calendar.current.date(byAdding: .day, value: 20, to: Date())!
        let parts = Calendar.current.dateComponents([.month, .day], from: date)
        typeInFitness("Essay due \(parts.month!)/\(parts.day!)")
        app.smartAdd()
        XCTAssertTrue(app.datedCheckbox("Essay").waitForExistence(timeout: 10), "dated at once")
        XCTAssertTrue(app.staticTexts["Essay"].waitForExistence(timeout: 3), "here, the date out of the name")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "carrying over until its date")
    }

    /// A holiday's name is a date and a deadline: "Thanksgiving groceries" is dated at once, keeps
    /// its name and carries over until then (the user, 2026-11-16: it was a one-time list with no
    /// date). Thanksgiving only where it's kept, as for the turkey.
    @MainActor
    func testHolidayIsADeadline() throws {
        try XCTSkipUnless(["US", "CA"].contains(Locale.current.region?.identifier ?? ""), "Thanksgiving is the US's and Canada's")
        typeInFitness("Thanksgiving groceries")
        app.smartAdd()
        XCTAssertTrue(app.datedCheckbox("Thanksgiving groceries").waitForExistence(timeout: 10), "dated at once")
        XCTAssertTrue(app.staticTexts["Thanksgiving groceries"].exists, "the name keeps the holiday")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@", "Task options:", "Carry Over"))
        XCTAssertTrue(options.firstMatch.waitForExistence(timeout: 3), "carrying over until Thanksgiving")
    }

    /// A new list is Carry Over unless a mode is picked (the user, 2026-11-16: a list is
    /// something to finish, and one set One-Time by mistake stayed in last week): from Smart
    /// Add, and from List picked for the next task.
    @MainActor
    func testNewListsCarryOver() throws {
        typeInFitness("Gym bag: shoes, towel")
        app.smartAdd()
        XCTAssertTrue(app.buttons["Task options: List, Carry Over"].waitForExistence(timeout: 10), "Smart Add's list carries over")

        // The card scrolls the field back into view after the add: tapped at once, the tap
        // landed beside the button and the keyboard went.
        sleep(1)
        // The options wait for words (the user, 2026-12-09).
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        if !app.keyboards.firstMatch.exists { field.tap() }
        field.typeText("Stretches")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Checkbox"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["List"].firstMatch.tap()
        XCTAssertTrue(app.buttons["New task options: List, Carry Over"].waitForExistence(timeout: 3), "List picked: Carry Over with it")
        app.buttons["Add Task"].firstMatch.tap()
        // The add comes once the panel is down (`onAdd`, 0.35 s): the panel's slide now ends
        // sooner than that, and the tap's wait for the app to be still with it.
        let lists = app.buttons.matching(NSPredicate(format: "label == %@", "Task options: List, Carry Over"))
        let deadline = Date().addingTimeInterval(3)
        while lists.count < 2, Date() < deadline { usleep(100_000) }
        XCTAssertEqual(lists.count, 2, "added as typed, a Carry Over list too")
    }

    private var fitnessCard: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Fitness,")).firstMatch
    }

    /// Waits for Smart Add to finish, then checks exactly one "Run" goal was added and no
    /// second one follows.
    @MainActor
    private func assertOneRunGoal(file: StaticString = #filePath, line: UInt = #line) {
        let goal = app.buttons["Task options: Goal, Repeating"]
        XCTAssertTrue(goal.waitForExistence(timeout: 20), "Smart Add added the goal", file: file, line: line)
        sleep(1)
        XCTAssertEqual(taskCount, 1, "added once", file: file, line: line)
    }

    /// Smart Add takes 6 seconds, so two taps surely land while it works.
    @MainActor
    private func relaunchWithSlowSmartAdd() {
        app.terminate()
        app.launchArguments += ["-smartAddDelay", "6"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
    }

    /// Closes the open Fitness card while typing in it. The keyboard's round button sits where
    /// the card's close is, which steps aside while the keyboard is up (the design review,
    /// 2026-12-04), so it's two taps: the keyboard's button, then the close.
    @MainActor
    private func closeFitnessWhileTyping() {
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists {
            app.buttons["Done"].firstMatch.tap()
            XCTAssertTrue(keyboard.waitForNonExistence(timeout: 3))
        }
        let close = app.buttons["Close Fitness"]
        let end = Date().addingTimeInterval(3)
        while !close.isHittable && Date() < end { usleep(200_000) }
        close.tap()
    }

    @MainActor
    private func typeInFitness(_ text: String) {
        XCTAssertTrue(fitnessCard.waitForExistence(timeout: 5))
        fitnessCard.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText(text)
        sleep(1)  // the row and keyboard have settled (an iPad may still be rotating back)
    }

    /// The card's edit button while Smart Add works: the add row goes for edit mode, but the
    /// task is still added when Smart Add is done.
    @MainActor
    func testEditingCardWhileWorking() throws {
        typeInFitness("run 3x per week")
        app.smartAdd()
        app.editCard("Fitness")
        XCTAssertTrue(app.buttons["Done editing Fitness"].waitForExistence(timeout: 2))
        sleep(4)  // Smart Add (2s here) finishes while the card is in edit mode
        app.buttons["Done editing Fitness"].tap()
        XCTAssertTrue(app.buttons["Task options: Goal, Repeating"].waitForExistence(timeout: 5), "the task was added")
        XCTAssertEqual(taskCount, 1)
        XCTAssertTrue(app.addTaskRow.waitForExistence(timeout: 3), "the add row is back")
    }

    /// Deleting the task Smart Add just added (in the card's edit mode, where its note waits
    /// to show again) takes the note away too: its Undo has nothing left to take back.
    @MainActor
    func testDeletingAddedTaskTakesTheMessageAway() throws {
        typeInFitness("run 3x per week")
        app.smartAdd()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        // The card settles first: on an SE the tap came while the added task still moved it, and
        // landed where Edit had been (the full SE suite, 2026-12-16).
        app.buttons["Edit Fitness"].waitUntilStill()
        app.editCard("Fitness")
        XCTAssertTrue(undo.waitForNonExistence(timeout: 2), "hidden in edit mode")
        app.buttons["Delete Run"].tap()
        XCTAssertTrue(app.buttons["Undo delete"].firstMatch.waitForExistence(timeout: 2), "the delete's own Undo")
        // Its last task gone, the card leaves edit mode itself.
        if app.buttons["Done editing Fitness"].exists { app.buttons["Done editing Fitness"].tap() }
        XCTAssertTrue(app.addTaskRow.waitForExistence(timeout: 3))
        XCTAssertFalse(undo.waitForExistence(timeout: 2), "the note didn't come back for a deleted task")
    }

    /// Words typed but not added when the card's edit button is tapped are added as they
    /// are, as a sub-task's are.
    @MainActor
    func testEditingCardAddsTypedTask() throws {
        typeInFitness("Buy new shoes")
        app.editCard("Fitness")
        XCTAssertTrue(app.buttons["Done editing Fitness"].waitForExistence(timeout: 2))
        app.buttons["Done editing Fitness"].tap()
        XCTAssertTrue(app.staticTexts["Buy new shoes"].waitForExistence(timeout: 3), "the typed task was added")
        XCTAssertEqual(taskCount, 1)
        XCTAssertTrue(app.addTaskRow.waitForExistence(timeout: 3))
        XCTAssertFalse(app.textFields["Add task"].exists, "and isn't still in the field: it's back to the +")
    }
}
