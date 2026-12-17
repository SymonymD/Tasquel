import XCTest

/// Every Month on its weekday and Hide Until on screen (2026-12-10, the design in
/// `docs/plans/2026-12-09-monthly-weekday-design.md`): Smart Add's "cut hair first saturday of
/// every month" asks nothing: Hide Until is a line in its type and mode menu (JB, 2026-12-16;
/// a pop-up from 2026-12-10); 1 Week Before there slides the row away into the week before its
/// date, with no moved pop-up (the user: "a quick 'moving' animation"), Don't Hide keeps it; the date's
/// Repeat menu offers the weekday ("Every Month (on the 2nd Saturday)") and
/// keeps it as the date changes; and the menu and Reminder stay on one line on an SE.
/// Today is Thursday, Dec 10, 2026; weeks start on Monday.
final class MonthlyWeekdayUITests: XCTestCase {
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
    private func openErrands() {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    @MainActor
    private func closeKeyboard() {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    @MainActor
    private func closePopover() {
        let dismiss = app.otherElements["PopoverDismissRegion"]
        if dismiss.exists { dismiss.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Picks `choice` on Hide Until's line in `name`'s type and mode menu.
    @MainActor
    private func pickHideUntil(_ choice: String, for name: String) {
        optionsButton(for: name).tap()
        let line = app.buttons["Hide Until"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 3), "Hide Until's line")
        line.tap()
        let item = app.buttons[choice].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 3), choice)
        item.tap()
        Thread.sleep(forTimeInterval: 0.6)
        closePopover()
    }

    /// Smart Add of "cut hair first saturday of every month" in Errands: "cut hair Saturday" (its
    /// weekday stays in the name, 2026-12-11), Sat, Jan 2, Every Month on its 1st Saturday,
    /// carrying over here; nothing asks.
    @MainActor
    private func smartAddCutHair() {
        openErrands()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("cut hair first saturday of every month")
        app.smartAdd()
        XCTAssertTrue(app.staticTexts["cut hair Saturday"].waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertFalse(app.alerts.firstMatch.exists, "no pop-up")
        closeKeyboard()
    }

    /// The type and mode button on `name`'s line: the one level with its name (every task's
    /// says only its type and mode).
    @MainActor
    private func optionsButton(for name: String) -> XCUIElement {
        let title = app.staticTexts[name].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        let buttons = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex
        return buttons.min { abs($0.frame.midY - title.frame.midY) < abs($1.frame.midY - title.frame.midY) } ?? buttons[0]
    }

    /// A task of its own, "Book club", with its date's calendar open from its options.
    @MainActor
    private func openBookClubCalendar() {
        openErrands()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Book club\n")
        closeKeyboard()
        optionsButton(for: "Book club").tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        XCTAssertTrue(app.staticTexts["Until"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testHideUntilInTheOptions() throws {
        smartAddCutHair()
        optionsButton(for: "cut hair Saturday").tap()
        let line = app.buttons["Hide Until"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 3), "Hide Until's line")
        XCTAssertEqual(line.value as? String, "1 Week Before", "none picked: Every Month's later dates come a week before")
        XCTAssertTrue(app.staticTexts["cut hair Saturday"].exists, "its first date stays")
        keepShot("Hide Until line")
        line.tap()
        XCTAssertTrue(app.buttons["1 Week Before"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Don't Hide"].exists)
        XCTAssertFalse(app.buttons["1 Month Before"].exists, "Every Month: no month before")
        keepShot("Hide Until menu")
    }

    /// A date that doesn't repeat, after this week, on a Carry Over task: Week Of and Don't Hide.
    @MainActor
    func testHideUntilForADateThatDoesntRepeat() throws {
        openErrands()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Vet visit until may 15")
        app.smartAdd()
        XCTAssertTrue(app.staticTexts["Vet visit"].waitForExistence(timeout: 8))
        closeKeyboard()
        pickHideUntil("Week of May 10", for: "Vet visit")
        XCTAssertTrue(app.staticTexts["Vet visit"].waitForNonExistence(timeout: 4), "hidden until May")
    }

    @MainActor
    func testWeekBeforeSlidesItAway() throws {
        smartAddCutHair()
        optionsButton(for: "cut hair Saturday").tap()
        let line = app.buttons["Hide Until"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        line.tap()
        let weekBefore = app.buttons["1 Week Before"].firstMatch
        XCTAssertTrue(weekBefore.waitForExistence(timeout: 3))
        weekBefore.tap()
        // The options close, the row slides away, and in its place "Moved to the week of Dec 21"
        // for 3 seconds (the user, 2026-12-11). Looked for at once: the menu's tap can take
        // seconds to land, and the note's 3 s pass meanwhile.
        let moved = app.descendants(matching: .any)["Moved cut hair Saturday"]
        XCTAssertTrue(moved.waitForExistence(timeout: 10), "a note in its place")
        let name = app.staticTexts["cut hair Saturday"]
        XCTAssertFalse(name.exists, "the row slid away")
        XCTAssertEqual(moved.label, "cut hair Saturday, moved to the week of Dec 21")
        XCTAssertTrue(moved.waitForNonExistence(timeout: 6), "gone after 3 seconds")
        closeKeyboard()
        XCTAssertFalse(app.buttons["Moved OK"].exists, "no pop-up")
        XCTAssertFalse(app.buttons["Moved Show"].exists)

        // A week before Jan 2 is Sat, Dec 26, in the week of Dec 21 (two weeks on).
        let next = app.buttons["Next week"].firstMatch
        next.tap()
        Thread.sleep(forTimeInterval: 0.6)
        next.tap()
        XCTAssertTrue(app.staticTexts["Week of Dec 21"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["cut hair Saturday"].waitForExistence(timeout: 3), "it's in the week of Dec 21")
        XCTAssertFalse(app.alerts.firstMatch.exists, "answered: nothing asks there")
    }

    @MainActor
    func testDontHideKeepsIt() throws {
        smartAddCutHair()
        pickHideUntil("Don't Hide", for: "cut hair Saturday")
        XCTAssertTrue(app.staticTexts["cut hair Saturday"].exists, "it stays")

        // Ahead, in the week of Jan 4, Feb 6's is shown with its type and mode button (the
        // user, 2026-12-11: it was missing).
        let next = app.buttons["Next week"].firstMatch
        for _ in 0..<4 {
            next.tap()
            Thread.sleep(forTimeInterval: 0.6)
        }
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Jan 4")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        let options = app.buttons["Task options: Checkbox, Carry Over, every month on the first Saturday"]
        XCTAssertTrue(options.waitForExistence(timeout: 3), "its type and mode button")
        options.tap()
        XCTAssertTrue(app.staticTexts["Not here yet"].waitForExistence(timeout: 3), "a tap says it isn't here yet")
    }

    /// The user, 2026-12-13: a Repeating task given a date, no other instructions, repeats every
    /// week on that day; dated in a later week it hides until then ("a 'Week of' option for Hide
    /// Until"). The Repeat menu starts on Every Week, Hide Until on Week of Dec 14.
    @MainActor
    func testRepeatingTaskDatedNextWeekHidesUntilThatWeek() throws {
        openErrands()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Haircut\n")
        closeKeyboard()
        optionsButton(for: "Haircut").tap()
        app.buttons["Repeating"].firstMatch.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        let sunday = app.buttons["Sunday, December 20"]
        XCTAssertTrue(sunday.waitForExistence(timeout: 3))
        sunday.tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        XCTAssertEqual(repeatMenu.value as? String, "every week", "a Repeating task's date starts on Every Week")
        repeatMenu.tap()
        let weekOf = app.buttons["Week of Dec 14"]
        XCTAssertTrue(weekOf.waitForExistence(timeout: 3), "Hide Until names the week")
        XCTAssertTrue(app.buttons["Don't Hide"].exists)
        XCTAssertTrue(app.buttons["Never"].exists, "Never still there")
        keepShot("Week of")
        // Not picked: it stays (the user, 2026-12-13: Week of is an option, not what a date does).
        app.buttons["Don't Hide"].tap()
        app.buttons["Set"].tap()
        closePopover()
        XCTAssertFalse(app.staticTexts["Haircut"].waitForNonExistence(timeout: 2), "still here without Week of")
        optionsButton(for: "Haircut").tap()
        let date = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Date: ")).firstMatch
        XCTAssertTrue(date.waitForExistence(timeout: 3))
        date.tap()
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        XCTAssertTrue(weekOf.waitForExistence(timeout: 3))
        weekOf.tap()
        app.buttons["Set"].tap()
        closePopover()
        XCTAssertTrue(app.staticTexts["Haircut"].waitForNonExistence(timeout: 4), "hidden this week once picked")
        app.buttons["Next week"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Haircut"].waitForExistence(timeout: 4), "in the week of its date")
    }

    /// The add row: Set asks nothing (JB, 2026-12-16: no Hide Until pop-ups); a Repeating task's
    /// Every Week date in a later week stays here until Week Of is picked.
    @MainActor
    func testSetAsksNothing() throws {
        openErrands()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Gutters")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["Repeating"].firstMatch.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        let sunday = app.buttons["Sunday, December 20"]
        XCTAssertTrue(sunday.waitForExistence(timeout: 3))
        sunday.tap()
        app.buttons["Set"].tap()
        XCTAssertFalse(app.buttons["Hide Until Week of Dec 14"].waitForExistence(timeout: 2), "Set asks nothing")
        let line = app.buttons["Hide Until"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 3), "the options' line instead")
        line.tap()
        let weekOf = app.buttons["Week of Dec 14"].firstMatch
        XCTAssertTrue(weekOf.waitForExistence(timeout: 3))
        weekOf.tap()
        let add = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        XCTAssertFalse(app.staticTexts["Gutters"].waitForExistence(timeout: 2), "hidden this week")
        closeKeyboard()
        app.buttons["Next week"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Gutters"].waitForExistence(timeout: 4), "in its date's week")
    }

    @MainActor
    func testRepeatMenuOffersTheWeekday() throws {
        openBookClubCalendar()
        app.buttons["Saturday, December 12"].tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let weekday = app.buttons["Every Month (on the 2nd Saturday)"]
        XCTAssertTrue(weekday.waitForExistence(timeout: 3), "the weekday's item")
        XCTAssertTrue(app.buttons["Every Month (on the 12th)"].exists, "the date's")
        XCTAssertTrue(app.buttons["Every 2 Weeks"].exists)
        XCTAssertTrue(app.buttons["Every Year"].exists)
        XCTAssertFalse(app.buttons["Every Month (on the last Saturday)"].exists, "Dec 12 isn't its month's last Saturday")
        keepShot("Repeat menu")
        weekday.tap()
        // Shown "Sat, Dec 12, then every 2nd Saturday"; VoiceOver hears it in full.
        let summary = app.staticTexts["Sat, Dec 12, then every month on the second Saturday"]
        XCTAssertTrue(summary.waitForExistence(timeout: 3), "the summary")
        assertOneLineAndWholeMonth(summary)
        keepShot("Summary")
        XCTAssertEqual(repeatMenu.value as? String, "every month on the second Saturday", "VoiceOver hears the repeat in words (the closed menu shows \"Every 2nd Sat\")")
        app.buttons["Set"].tap()
        // Back on the options: the hint says it too.
        XCTAssertTrue(app.staticTexts["Sat, Dec 12, then every month on the second Saturday"].waitForExistence(timeout: 3), "the options' hint")
        closePopover()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(app.alerts.firstMatch.exists, "nothing asks")

        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over, every month on the second Saturday"].waitForExistence(timeout: 3))
        let name = app.descendants(matching: .any)
            .matching(NSPredicate(format: "value CONTAINS %@", "date repeats every month on the second Saturday")).firstMatch
        XCTAssertTrue(name.exists, "VoiceOver hears the weekday")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Every 2nd Sat mark"
        shot.lifetime = .keepAlways
        add(shot)

        // Its date's calendar again (through its options since cad118d, the mark being text):
        // the weekday kept, and Hide Until in the menu, the kind's default checked.
        app.openDateCalendar(of: "Book club")
        XCTAssertTrue(app.staticTexts["Until"].waitForExistence(timeout: 3))
        XCTAssertEqual(repeatMenu.value as? String, "every month on the second Saturday")
        // Another date: its kind stays, its place follows the date (Dec 26 is the 4th and the last).
        app.buttons["Saturday, December 26"].tap()
        XCTAssertTrue(app.staticTexts["Sat, Dec 26, then every month on the fourth Saturday"].waitForExistence(timeout: 3))
        XCTAssertEqual(repeatMenu.value as? String, "every month on the fourth Saturday")
        repeatMenu.tap()
        XCTAssertTrue(app.buttons["Every Month (on the last Saturday)"].waitForExistence(timeout: 3), "the last too, where it's the last")
        XCTAssertTrue(app.buttons["1 Week Before"].exists, "Hide Until's choices")
        XCTAssertTrue(app.buttons["Don't Hide"].exists)
        XCTAssertFalse(app.buttons["1 Month Before"].exists, "a year's only")
        keepShot("Repeat menu with Hide Until")
        app.buttons["Every Month (on the last Saturday)"].tap()
        let lastSummary = app.staticTexts["Sat, Dec 26, then every month on the last Saturday"]
        XCTAssertTrue(lastSummary.waitForExistence(timeout: 3))
        assertOneLineAndWholeMonth(lastSummary)
        keepShot("Last Saturday summary")
        XCTAssertEqual(repeatMenu.value as? String, "every month on the last Saturday")
        app.buttons["Cancel"].firstMatch.tap()
    }

    /// Every Year answered 1 Month Before (Dec 1 has gone by: it stays), then its calendar's Set
    /// with Every Month and 1 Week Before picked: an answer, though 1 Week Before is Every Month's
    /// default, so it goes to the week of Dec 21, a week before Dec 31 (the final review,
    /// 2026-12-10: nothing was saved, and it stayed).
    @MainActor
    func testNewRepeatWithAPickMovesIt() throws {
        openBookClubCalendar()
        app.buttons["Thursday, December 31"].tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let yearly = app.buttons["Every Year"]
        XCTAssertTrue(yearly.waitForExistence(timeout: 3))
        yearly.tap()
        app.buttons["Set"].tap()
        closePopover()
        pickHideUntil("1 Month Before", for: "Book club")
        let name = app.staticTexts["Book club"]
        XCTAssertTrue(name.exists, "Dec 1 has gone by: it stays")

        // (Through its options since cad118d: the date mark is text.)
        app.openDateCalendar(of: "Book club")
        XCTAssertTrue(app.staticTexts["Until"].waitForExistence(timeout: 3))
        repeatMenu.tap()
        let monthly = app.buttons["Every Month (on the 31st)"]
        XCTAssertTrue(monthly.waitForExistence(timeout: 3))
        monthly.tap()
        repeatMenu.tap()
        let weekBefore = app.buttons["1 Week Before"]
        XCTAssertTrue(weekBefore.waitForExistence(timeout: 3), "Hide Until's choices for Every Month")
        weekBefore.tap()
        app.buttons["Set"].tap()
        closePopover()  // Set comes back to the options
        XCTAssertTrue(name.waitForNonExistence(timeout: 4), "an answer: it goes to the week of Dec 21")

        let next = app.buttons["Next week"].firstMatch
        next.tap()
        Thread.sleep(forTimeInterval: 0.6)
        next.tap()
        XCTAssertTrue(app.staticTexts["Week of Dec 21"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Book club"].waitForExistence(timeout: 3), "it's in the week of Dec 21")
    }

    /// Retro: the pop-up is iOS's own, the closed menu in capitals; the same buttons underneath.
    @MainActor
    func testRetroLineAndMenu() throws {
        app.terminate()
        app.launchArguments += ["-demoAppearance", "retro"]
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        smartAddCutHair()
        optionsButton(for: "cut hair Saturday").tap()
        XCTAssertTrue(app.buttons["Hide Until"].firstMatch.waitForExistence(timeout: 3))
        keepShot("Retro Hide Until line")
        closePopover()

        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Book club\n")
        closeKeyboard()
        optionsButton(for: "Book club").tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        app.buttons["Saturday, December 12"].tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let weekday = app.buttons["Every Month (on the 2nd Saturday)"]
        XCTAssertTrue(weekday.waitForExistence(timeout: 3))
        keepShot("Retro Repeat menu")
        weekday.tap()
        let summary = app.staticTexts["Sat, Dec 12, then every month on the second Saturday"]
        XCTAssertTrue(summary.waitForExistence(timeout: 3))
        assertOneLineAndWholeMonth(summary)
        keepShot("Retro summary")
        app.buttons["Saturday, December 26"].tap()
        repeatMenu.tap()
        let last = app.buttons["Every Month (on the last Saturday)"]
        XCTAssertTrue(last.waitForExistence(timeout: 3))
        last.tap()
        let lastSummary = app.staticTexts["Sat, Dec 26, then every month on the last Saturday"]
        XCTAssertTrue(lastSummary.waitForExistence(timeout: 3))
        assertOneLineAndWholeMonth(lastSummary)
        keepShot("Retro last Saturday summary")
        app.buttons["Cancel"].firstMatch.tap()
    }

    /// The calendar's summary on one line, and December's last week (Dec 28–31) whole above it:
    /// "the 2nd Saturday of every month" took two lines, and the month scrolled, its last week
    /// cut off (the Task 6 review).
    @MainActor
    private func assertOneLineAndWholeMonth(_ summary: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertLessThan(summary.frame.height, 30, "one line (two are ~40pt)", file: file, line: line)
        let dec31 = app.buttons["Thursday, December 31"]
        XCTAssertTrue(dec31.exists, file: file, line: line)
        XCTAssertTrue(dec31.isHittable, "the month's last week shows", file: file, line: line)
        XCTAssertLessThanOrEqual(dec31.frame.maxY, summary.frame.minY, "whole, above the summary", file: file, line: line)
    }

    @MainActor
    private func keepShot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Run alone on the iPhone SE (375pt): the closed menu at its longest fits the calendar's
    /// row, inside the popover. (Reminder shared the row until cad118d took it out of the
    /// calendar, JB: one place for it, the options.)
    @MainActor
    func testRepeatRowFitsOnSE() throws {
        openBookClubCalendar()
        app.buttons["Wednesday, December 30"].tap()  // only "the last Wednesday"
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let last = app.buttons["Every Month (on the last Wednesday)"]
        XCTAssertTrue(last.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Every Month (on the 4th Wednesday)"].exists, "the 30th is the fifth")
        last.tap()
        XCTAssertEqual(repeatMenu.value as? String, "every month on the last Wednesday")
        let until = app.staticTexts["Until"]
        let set = app.buttons["Set"]
        XCTAssertFalse(app.buttons["Date Reminder"].exists, "Reminder is the options' since cad118d")
        XCTAssertGreaterThanOrEqual(repeatMenu.frame.minX, until.frame.minX - 30, "inside the popover, at its left")
        XCTAssertLessThanOrEqual(repeatMenu.frame.maxX, set.frame.maxX + 1, "inside the popover, at its right")
        XCTAssertLessThanOrEqual(repeatMenu.frame.maxX, app.windows.firstMatch.frame.maxX)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Repeat row on an SE"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["Cancel"].firstMatch.tap()
    }

    /// Run alone on the iPhone SE: the add row's options with the keyboard up and a weekday
    /// repeat picked from its calendar; the hint stays on one line and Add Task in the popover.
    @MainActor
    func testAddRowOptionsKeepAddTaskOnSE() throws {
        openErrands()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Book club")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        XCTAssertTrue(app.staticTexts["Until"].waitForExistence(timeout: 3))
        app.buttons["Saturday, December 26"].tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let last = app.buttons["Every Month (on the last Saturday)"]
        XCTAssertTrue(last.waitForExistence(timeout: 3))
        last.tap()
        let summary = app.staticTexts["Sat, Dec 26, then every month on the last Saturday"]
        XCTAssertTrue(summary.waitForExistence(timeout: 3))
        keepShot("SE add row calendar")
        app.buttons["Set"].tap()

        // Back on the options, a panel from the screen's bottom with the keyboard down (JB's
        // phone feedback, 2026-12-14; until then in the keyboard's place, the field keeping it).
        let hint = app.staticTexts["Sat, Dec 26, then every month on the last Saturday"]
        XCTAssertTrue(hint.waitForExistence(timeout: 3), "the options' hint")
        XCTAssertFalse(app.keyboards.firstMatch.exists, "the keyboard down under the options")
        let addTask = app.buttons["Add Task"]
        XCTAssertTrue(addTask.exists)
        if !addTask.isHittable { app.buttons["Add Task"].swipeUp(velocity: .slow) }  // the options scroll where they don't fit
        XCTAssertTrue(addTask.isHittable, "Add Task can be tapped")
        XCTAssertLessThanOrEqual(addTask.frame.maxY, app.windows.firstMatch.frame.maxY, "on the screen")
        XCTAssertLessThan(hint.frame.height, 24, "the hint on one line")
        XCTAssertGreaterThanOrEqual(addTask.frame.minY, hint.frame.maxY, "under the hint")
        keepShot("SE add row options with the keyboard up")
        addTask.tap()
        XCTAssertTrue(app.staticTexts["Book club"].waitForExistence(timeout: 3), "added")
    }
}
