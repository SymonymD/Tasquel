import XCTest

/// 1.3 step 5: a time picked in the add row's options goes on the new task, and Settings ▸
/// Reminders has Time Alerts and the expiration reminder's day and time. (Throwaway data never
/// schedules notifications, so they're the unit tests', `TimeAlertTests`.)
final class TimeAlertUITests: XCTestCase {
    var app: XCUIApplication!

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

    // `testDayMarkPopupOpensUnderTheMark` was deleted 2026-12-14 (JB's answer): the day and date
    // marks are plain text since cad118d, so there's no mark popup to place.

    /// A dated task's Reminder (the user, 2026-12-09: from the date, "that's where I was
    /// expecting to see a 'Reminder' option"; since cad118d, 2026-12-13, it's in the options
    /// popup, left of Time, and no longer in the date's calendar): it opens the Reminder page in
    /// the options' place; Cancel there keeps nothing and comes back to the options; Set saves
    /// the time and alert alone, the date as it was.
    @MainActor
    func testReminderFromTheDate() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Gifts")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let addDate = app.buttons["Add a date"]
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        XCTAssertTrue(app.staticTexts["Until"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Date Reminder"].exists, "Reminder isn't in the calendar")
        let day = Calendar.current.date(byAdding: .day, value: 2, to: Date())!
        if !Calendar.current.isDate(day, equalTo: Date(), toGranularity: .month) { app.buttons["Next month"].tap() }
        app.buttons[day.formatted(.dateTime.weekday(.wide).month(.wide).day())].tap()
        app.buttons["Set"].tap()
        app.buttons["Add Task"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Gifts"].firstMatch.waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }  // the keyboard
        XCTAssertTrue(app.datedCheckbox("Gifts").waitForExistence(timeout: 3), "the task has its date")

        let options = app.taskOptions(for: "Gifts")
        options.tap()
        let reminder = app.buttons["Reminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 3), "Reminder in the options")
        XCTAssertTrue(reminder.isEnabled, "a date is enough for it")
        XCTAssertFalse((reminder.value as? String ?? "").hasPrefix("At the time"), "no alert of its own yet")
        let time = app.buttons["Add a time"]
        XCTAssertTrue(time.exists)
        // Reminder at Time's left on one row, or above it where they don't fit (an SE, with the
        // reminders switch beside Reminder: the options stack them, `ViewThatFits`).
        if abs(reminder.frame.midY - time.frame.midY) <= 2 {
            XCTAssertLessThan(reminder.frame.maxX, time.frame.minX, "Reminder at Time's left")
        } else {
            XCTAssertLessThan(reminder.frame.midY, time.frame.midY, "stacked: Reminder above Time (their 44pt tap areas overlap)")
        }
        let dateLabel = app.optionsDateButton.label
        XCTAssertTrue(dateLabel.hasPrefix("Date: "), "the options say its date: \(dateLabel)")

        // Reminder's page in the options' place; Cancel keeps nothing.
        reminder.tap()
        XCTAssertTrue(app.staticTexts["Reminder"].waitForExistence(timeout: 3), "the Reminder page")
        XCTAssertFalse(app.optionsDateButton.exists, "in the options' place")
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.optionsDateButton.waitForExistence(timeout: 3), "back to the options")
        XCTAssertTrue(app.buttons["Add a time"].exists, "Cancel left no time")
        XCTAssertEqual(app.optionsDateButton.label, dateLabel, "nor changed the date")

        // A reminder alone: its Set saves it, the date as it was.
        reminder.tap()
        XCTAssertTrue(app.staticTexts["Reminder"].waitForExistence(timeout: 3))
        app.buttons["Set"].tap()  // 9:00 AM, at the time
        let timeSet = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch
        XCTAssertTrue(timeSet.waitForExistence(timeout: 3), "back to the options with the time")
        XCTAssertEqual(app.optionsDateButton.label, dateLabel, "the date as it was")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.optionsDateButton.waitForNonExistence(timeout: 3))
        options.tap()
        XCTAssertTrue(timeSet.waitForExistence(timeout: 3), "the task has the time")
        XCTAssertTrue(app.datedCheckbox("Gifts").exists, "and still its date")
    }

    /// A goal has no time or reminder (JB, 2026-12-15: "Can we just omit time/alert for weekly
    /// goals?"): the options' row has neither, Weekly alone once a day is picked, and both come
    /// back with Checkbox.
    @MainActor
    func testGoalHasNoTimeOrReminder() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Water plants")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Add a time"].waitForExistence(timeout: 3), "a checkbox has Time")
        app.buttons["Goal"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Add a time"].waitForNonExistence(timeout: 3), "a goal has no Time")
        XCTAssertFalse(app.buttons["Reminder"].exists, "nor Reminder")
        app.buttons["Checkbox"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Add a time"].waitForExistence(timeout: 3), "back with Checkbox")
        XCTAssertTrue(app.buttons["Reminder"].exists)
    }

    @MainActor
    func testAddRowTimeGoesOnTheTask() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Water plants")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let time = app.buttons["Add a time"]
        XCTAssertTrue(time.waitForExistence(timeout: 3))
        let reminder = app.buttons["Reminder"]
        // Dimmed with no day, date or time; a tap says what it needs, its page staying shut
        // (JB, 2026-12-15: "why is Reminder greyed out").
        XCTAssertEqual(reminder.value as? String, "Needs a day, a date or a time", "nothing to remind of")
        reminder.tap()
        XCTAssertTrue(app.staticTexts["Pick a day, a date or a time for a reminder"].waitForExistence(timeout: 2), "says why")
        XCTAssertFalse(app.buttons["Set"].exists, "its page stays shut")  // the chip's own words are a "Reminder" text
        time.tap()
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "At the time", "At the time")).firstMatch.exists,
                       "Time's page has no Alert")
        app.buttons["Set"].tap()  // 9:00 AM, no alert: Reminder's (the user, 2026-12-13)
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3), "the add row's options show it")
        XCTAssertTrue(picked.label.hasSuffix("No alert"), picked.label)
        XCTAssertNotEqual(reminder.value as? String, "Needs a day, a date or a time", "a time: Reminder")
        reminder.tap()
        app.buttons["Set"].tap()  // at the time
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        XCTAssertTrue(picked.label.hasSuffix("At the time"), picked.label)
        app.buttons["Add Task"].tap()
        XCTAssertTrue(app.staticTexts["Water plants"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Done"].firstMatch.tap()  // the keyboard

        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch.waitForExistence(timeout: 3),
                      "the task has it")
    }

    /// A task's time is read with its name (CLAUDE.md: the marks are text since cad118d, and
    /// VoiceOver reads the date and time with the name): "Gift today 9am" says "9:00 AM",
    /// with its alert, beside "Gift"; its date is the checkbox's.
    @MainActor
    func testTimeIsReadWithTheName() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Gift today 9am\n")
        let name = app.taskName("Gift")
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        let said = (name.value as? String ?? "").replacingOccurrences(of: "\u{202F}", with: " ")
        XCTAssertTrue(said.contains("9:00 AM"), "the time with the name: \(said)")
        XCTAssertTrue(app.datedCheckbox("Gift").exists, "the date on its checkbox")
    }

    /// A time gone by on an unfinished task turns orange with its bell (the user, 2026-12-08),
    /// which VoiceOver hears as "time passed"; one still to come doesn't, nor once it's done.
    @MainActor
    func testTimeGoneByIsMarked() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        let movie = app.staticTexts["Movie"].firstMatch, show = app.staticTexts["Show"].firstMatch
        // Return with a time runs Smart Add's rules: the field is free again once it's added.
        addTask.typeText("Movie 12:01am\n")
        XCTAssertTrue(movie.waitForExistence(timeout: 5))
        addTask.typeText("Show 11:59pm\n")
        XCTAssertTrue(show.waitForExistence(timeout: 5))
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        XCTAssertTrue((movie.value as? String ?? "").contains("time passed"), "12:01 AM has gone by")
        XCTAssertFalse((show.value as? String ?? "").contains("time passed"), "11:59 PM is still to come")
        app.buttons["Complete Movie"].firstMatch.tap()
        XCTAssertFalse((movie.value as? String ?? "").contains("time passed"), "done")
    }

    /// The Alert menu (the user, 2026-12-08): 1 Day Before for a task with a day, 1 Week Before
    /// only with a date, and Custom…, a date and time of its own under the menu; the page still
    /// fits the options.
    @MainActor
    func testAlertADayBeforeOrAtADateOfItsOwn() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Dentist")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let friday = app.buttons["Friday"].firstMatch
        XCTAssertTrue(friday.waitForExistence(timeout: 3))
        friday.tap()
        app.buttons["Reminder"].tap()   // a day: Reminder, its time with it
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "At the time", "At the time")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 3))
        menu.tap()
        XCTAssertTrue(app.buttons["1 day before"].waitForExistence(timeout: 3), "with a day")
        XCTAssertFalse(app.buttons["1 week before"].exists, "a week before needs a date")
        app.buttons["Custom…"].tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 3), "its date and time under the menu")
        let set = app.buttons["Set"]
        XCTAssertTrue(set.isHittable, "the page still fits")
        set.tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        XCTAssertFalse(picked.label.hasSuffix("At the time"), picked.label)
        XCTAssertFalse(picked.label.hasSuffix("No alert"), picked.label)
    }

    /// At accessibility sizes the add row's options are a sheet: a menu in it (the Alert menu)
    /// brought the add field's keyboard back over it as it closed, hiding Add Task (Linda, the
    /// switcher study of 2026-12-07). The keyboard comes back once the options close.
    @MainActor
    func testAlertMenuLeavesTheKeyboardDownAtLargeSizes() throws {
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Pills")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let time = app.buttons["Add a time"]
        XCTAssertTrue(time.waitForExistence(timeout: 3))
        time.tap()
        app.buttons["Set"].tap()
        let reminder = app.buttons["Reminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 3))
        reminder.tap()
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "At the time", "At the time")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 3))
        menu.tap()
        app.buttons["15 min before"].tap()
        XCTAssertFalse(app.keyboards.firstMatch.waitForExistence(timeout: 2), "no keyboard over the options")
        app.buttons["Set"].tap()
        let add = app.buttons["Add Task"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        XCTAssertTrue(add.isHittable, "Add Task isn't under a keyboard")
        add.tap()
        XCTAssertTrue(app.staticTexts["Pills"].firstMatch.waitForExistence(timeout: 3))
    }

    @MainActor
    func testRemindersRows() throws {
        app.buttons["Settings"].tap()
        let alerts = app.switches["Time Alerts"]
        for _ in 0..<4 where !alerts.waitForExistence(timeout: 2) || !alerts.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertEqual(alerts.value as? String, "1", "on by default")
        let remind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Remind,")).firstMatch
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "At,")).firstMatch
        // A List only builds rows on screen: At is just under the edge.
        for _ in 0..<3 where !at.waitForExistence(timeout: 1) || !at.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(remind.exists)
        XCTAssertTrue(at.exists)
        XCTAssertTrue(at.label.hasPrefix("At, 9:00"), at.label)

        // The row says when (a footer said it too until 2026-12-12: the user, "Remove text
        // under Reminders"; Help's Reminders entry, from the ? by its name, explains it).
        remind.tap()
        app.buttons["On the Day"].firstMatch.tap()
        XCTAssertTrue(remind.waitForLabel(containing: "On the Day"), remind.label)
        // A week before (the user, 2026-12-08).
        remind.tap()
        app.buttons["1 Week Before"].firstMatch.tap()
        XCTAssertTrue(remind.waitForLabel(containing: "1 Week Before"), remind.label)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "a task's date")).firstMatch.exists,
                       "no paragraph under Reminders")

        let expiry = app.switches["Date Reminders"]  // "Expiration Reminders" until A3, 2026-12-12
        expiry.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(remind.waitForNonExistence(timeout: 3), "off, Remind and At go")
        XCTAssertFalse(at.exists)
    }

    /// The ? beside Reminders opens Help on its Reminders entry, in the Dates tab (the user,
    /// 2026-12-12: "add '?' button next to 'Reminders' - link to related help section").
    @MainActor
    func testRemindersQuestionMarkOpensHelp() throws {
        app.buttons["Settings"].tap()
        let help = app.buttons["Reminders Help"]
        for _ in 0..<4 where !help.waitForExistence(timeout: 2) || !help.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        help.tap()
        XCTAssertTrue(app.staticTexts["Reminders"].waitForExistence(timeout: 3), "the entry")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "In Settings ▸ Reminders")).firstMatch.exists)
        XCTAssertTrue(app.buttons["Dates"].isSelected, "its tab")
    }

    /// The options' Reminder and Time (the user, 2026-12-13): no "DAY" over the days; Time on
    /// the row under the days and the calendar, at the right, Reminder at its left, greyed with
    /// no day, date or time; with Any day a time is every day by then, so its Alert offers times
    /// within a day only: no day before, no Custom….
    @MainActor
    func testReminderBesideTimeUnderTheDays() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Water plants")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let time = app.buttons["Add a time"], reminder = app.buttons["Reminder"], calendar = app.buttons["Add a date"]
        XCTAssertTrue(time.waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["DAY"].exists, "no Day title")
        XCTAssertGreaterThan(time.frame.midY, calendar.frame.maxY, "Time under the calendar")
        XCTAssertGreaterThan(time.frame.maxX, calendar.frame.minX, "at the right, under it")
        XCTAssertEqual(reminder.frame.midY, time.frame.midY, accuracy: 2, "Reminder in line with it")
        XCTAssertLessThan(reminder.frame.maxX, time.frame.minX, "Reminder at its left")
        let needs = "Needs a day, a date or a time"
        XCTAssertEqual(reminder.value as? String, needs, "greyed: no day, date or time")
        app.buttons["Monday"].firstMatch.tap()
        XCTAssertNotEqual(reminder.value as? String, needs, "a day")
        app.buttons["Any day"].firstMatch.tap()
        XCTAssertEqual(reminder.value as? String, needs, "Any again")
        time.tap()
        app.buttons["Set"].tap()
        XCTAssertTrue(reminder.waitForExistence(timeout: 3))
        XCTAssertNotEqual(reminder.value as? String, needs, "a time")
        reminder.tap()
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "At the time", "At the time")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Alert every day at")).firstMatch.exists,
                      "every day by its time")
        menu.tap()
        XCTAssertTrue(app.buttons["1 hour before"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["1 day before"].exists, "within a day")
        XCTAssertFalse(app.buttons["Custom…"].exists, "no moment of its own")
        app.buttons["1 hour before"].tap()
        app.buttons["Set"].tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        XCTAssertEqual(reminder.value as? String, "1 hour before")
    }

    /// The user, 2026-12-13: a 12 PM task, 10:30 on the Reminder wheel, then 1 Hour Before:
    /// "have the picker change to 11am". Reminder's wheel is the alert's time, each moving the
    /// other; the task's time stays.
    func testReminderWheelIsTheAlertsTime() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Water plants")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let time = app.buttons["Add a time"], reminder = app.buttons["Reminder"]
        XCTAssertTrue(time.waitForExistence(timeout: 3))
        time.tap()
        app.buttons["Set"].tap()
        let timeSet = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch
        XCTAssertTrue(timeSet.waitForExistence(timeout: 3))
        reminder.tap()
        XCTAssertTrue(app.staticTexts["Alert at"].waitForExistence(timeout: 3), "the wheel is the alert's")
        let hour = app.pickerWheels.element(boundBy: 0), minute = app.pickerWheels.element(boundBy: 1)
        XCTAssertTrue((hour.value as? String)?.hasPrefix("9") == true, "at the time: the task's 9:00")
        hour.adjust(toPickerWheelValue: "7")
        minute.adjust(toPickerWheelValue: "30")
        let turned = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@",
                                                     "1 hr 30 min before", "1 hr 30 min before")).firstMatch
        XCTAssertTrue(turned.waitForExistence(timeout: 3), "7:30 is an hour and a half before 9")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Alert every day at 7:30")).firstMatch.exists)
        turned.tap()
        let hourBefore = app.buttons["1 hour before"]
        XCTAssertTrue(hourBefore.waitForExistence(timeout: 3))
        hourBefore.tap()
        XCTAssertTrue(hour.waitForValue(prefix: "8"), "1 hour before moves the wheel to 8:00, was \(hour.value ?? "")")
        XCTAssertTrue((minute.value as? String)?.hasPrefix("00") == true, "8:00, was \(minute.value ?? "")")
        app.buttons["Set"].tap()
        // (The time's words have a narrow no-break space before "AM".)
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@", "Time: 9:00", "AM, 1 hour before")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 3), "the task's time stays 9:00, one alert an hour before")
        // Turned and set: the task keeps 9:00, the alert the wheel's time.
        reminder.tap()
        XCTAssertTrue(hour.waitForExistence(timeout: 3))
        XCTAssertTrue((hour.value as? String)?.hasPrefix("8") == true, "opens on the alert's 8:00")
        minute.adjust(toPickerWheelValue: "15")
        app.buttons["Set"].tap()
        let quarter = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@", "Time: 9:00", "AM, 45 min before")).firstMatch
        XCTAssertTrue(quarter.waitForExistence(timeout: 3), "8:15 is 45 min before 9:00")
    }
}

private extension XCUIElement {
    /// Waits for a picker wheel's value to start with `prefix`.
    func waitForValue(prefix: String, timeout: TimeInterval = 3) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if (value as? String)?.hasPrefix(prefix) == true { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return (value as? String)?.hasPrefix(prefix) == true
    }

    /// Waits for the label to hold `words` (a menu's pick shows a moment after it closes).
    func waitForLabel(containing words: String, timeout: TimeInterval = 3) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if label.contains(words) { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return label.contains(words)
    }
}
