import XCTest

/// End-to-end check of the calendar sheet (the week selector's calendar button): the week
/// picker, and with calendar events on the viewed week's events, using the built-in test
/// calendar (`-fakeCalendar`) and throwaway app data (`-isolatedData`).
final class CalendarUITests: XCTestCase {
    /// With events on, the sheet still opens on Weeks (the user, 2026-12-08), which shows months
    /// where the viewed week is picked. A tap on another week picks all of it and the cards behind
    /// go there at once (the user, 2026-12-09: "all I have to do is tap out of the calendar sheet
    /// to get to it"): Go, at the top right, only closes, as a tap above the sheet does. Beside it
    /// ✕ closes on this week, and on another week a house goes back to this week and closes, so
    /// Weeks has no This Week. With events off the same button is just Go to Week.
    @MainActor
    func testWeekPicker() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        // Mid-month: in a month's last week the next week's row starts under the half-height
        // sheet's Cancel / Go bar, and the tap landed on the bar (2026-11-23).
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoToday", "2026-11-11"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        calendar.tap()
        let weeks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of"))
        XCTAssertTrue(weeks.firstMatch.waitForExistence(timeout: 3), "opens on Weeks")
        XCTAssertTrue(app.navigationBars.buttons["Close"].exists, "on this week, ✕ only closes")
        XCTAssertFalse(app.staticTexts["This Week's Events"].exists, "not on the events")
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of"))
        XCTAssertEqual(picked.count, 1, "the viewed week is picked, as one row")
        let rows = weeks.allElementsBoundByIndex
        let index = try XCTUnwrap(rows.firstIndex { $0.isSelected })
        let next = rows[index + 1]
        next.tap()
        XCTAssertTrue(next.isSelected, "a tap picks the whole week")
        XCTAssertEqual(picked.count, 1)
        XCTAssertFalse(app.navigationBars.buttons["This Week"].exists, "✕ is Weeks' way back")
        // Events says which week the cards are on.
        app.buttons["Events"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Events, Week of")).firstMatch
            .waitForExistence(timeout: 3), "the cards behind went there at once")
        app.buttons["Weeks"].tap()
        let go = app.navigationBars.buttons["Go"]
        let home = app.navigationBars.buttons["Back to This Week"]
        XCTAssertTrue(go.waitForExistence(timeout: 3) && home.exists, "on another week, a house and Go at the top")
        XCTAssertFalse(app.navigationBars.buttons["Close"].exists, "the house in ✕'s place")
        XCTAssertLessThan(home.frame.midX, go.frame.midX, "the house left of Go")
        go.tap()
        XCTAssertTrue(weeks.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertNotEqual(title.label, thisWeek, "went to the picked week")
        let picked1 = title.label

        // The house: back to this week, from any week picked, the sheet staying open (the user,
        // 2026-12-12), and ✕ back in its place.
        calendar.tap()
        let rows2 = weeks.allElementsBoundByIndex
        let index2 = try XCTUnwrap(rows2.firstIndex { $0.isSelected })
        // It opens on the week picked above, the one after this week.
        let thisWeekRow = rows2[index2 - 1].label
        rows2[index2 + 1].tap()
        sleep(1)
        app.navigationBars.buttons["Back to This Week"].tap()
        XCTAssertTrue(waitForLabel(of: title, toEqual: thisWeek), "the house went back to this week")
        XCTAssertTrue(app.navigationBars.buttons["Close"].waitForExistence(timeout: 3), "✕ again, on this week")
        XCTAssertTrue(weeks.firstMatch.exists, "the sheet stayed open")
        // By its label: the months are built lazily, so a row's place in the query moves.
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == %@ AND selected == true", thisWeekRow)).firstMatch
            .waitForExistence(timeout: 3), "this week picked again")
        app.navigationBars.buttons["Close"].tap()
        XCTAssertTrue(weeks.firstMatch.waitForNonExistence(timeout: 3))

        // A tap above the sheet closes it on the week picked.
        calendar.tap()
        let rows3 = weeks.allElementsBoundByIndex
        let index3 = try XCTUnwrap(rows3.firstIndex { $0.isSelected })
        rows3[index3 + 1].tap()
        sleep(1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(weeks.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertEqual(title.label, picked1, "stayed on the week picked")

        // Earlier adds the month before the first one shown, at the top.
        app.buttons["Calendar and events"].tap()
        app.buttons["Weeks"].tap()
        let firstMonth = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[A-Z][a-z]+ [0-9]{4}$")).firstMatch
        XCTAssertTrue(firstMonth.waitForExistence(timeout: 3))
        let opening = firstMonth.label
        app.buttons["Show earlier month"].tap()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "LLLL yyyy"
        let monthBefore = try XCTUnwrap(formatter.date(from: opening).flatMap { Calendar.current.date(byAdding: .month, value: -1, to: $0) })
        XCTAssertTrue(app.staticTexts[formatter.string(from: monthBefore)].waitForExistence(timeout: 3), "the month before \(opening)")
        app.navigationBars.buttons["Back to This Week"].tap()

        let plain = XCUIApplication()
        plain.launchArguments = ["-isolatedData"]
        plain.launch()
        if plain.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { plain.buttons["Skip"].tap() }
        let goToWeek = plain.buttons["Go to week"]
        XCTAssertTrue(goToWeek.waitForExistence(timeout: 5), "without events, just the week picker")
        goToWeek.tap()
        XCTAssertTrue(plain.navigationBars["Go to Week"].waitForExistence(timeout: 3))
        XCTAssertFalse(plain.buttons["Events"].exists)
    }

    /// On another week, past or future, a house comes out of the week selector in the bottom
    /// bar: left of it on a later week, at Edit's place on an earlier one (no Edit there, and
    /// no "Past week" line). It goes back to this week (like the Tasquel mark) and goes away
    /// there.
    @MainActor
    func testHouseGoesBackToThisWeek() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData"]
        app.launch()
        let next = app.buttons["Next week"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        let bar = app.buttons.matching(NSPredicate(format: "identifier == %@", "Bar Back to This Week")).firstMatch
        XCTAssertFalse(bar.exists, "not on this week")
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label

        next.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 3), "out on next week")
        sleep(1)
        XCTAssertLessThan(bar.frame.maxX, app.buttons["Previous week"].frame.minX, "left of the selector")
        XCTAssertTrue(app.buttons["Edit"].exists, "Edit stays on a later week")
        bar.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 3), "gone again on this week")
        XCTAssertEqual(title.label, thisWeek, "back to this week")

        app.buttons["Previous week"].tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 3), "out on last week too")
        sleep(1)
        XCTAssertGreaterThan(bar.frame.minX, app.buttons["Next week"].frame.maxX, "right of the selector")
        XCTAssertFalse(app.buttons["Edit"].exists, "at Edit's place: no Edit on a past week")
        XCTAssertFalse(app.staticTexts["Past week · view only"].exists, "no past-week line")
        XCTAssertEqual(title.value as? String, "Past week, view only", "VoiceOver still hears it")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label == %@", "Back to This Week")).element(boundBy: 1).exists,
                       "one house: none beside the mark")
        app.buttons["This Week"].firstMatch.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 3), "the mark still goes back")
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 3), "and Edit is back")
        XCTAssertEqual(title.label, thisWeek)
    }

    /// On another week the calendar sheet has This Week (at its top left): on Events it
    /// brings the cards and events back to this week and stays open; on Weeks the house does
    /// the same (the user, 2026-12-12). On this week it isn't there.
    @MainActor
    func testThisWeekButton() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-fakeCalendar"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        // In the sheet's bar (the Tasquel mark behind it is "This Week" to VoiceOver too).
        let backToThisWeek = app.navigationBars.buttons["This Week"]

        calendar.tap()
        app.buttons["Events"].tap()
        XCTAssertTrue(app.staticTexts["This Week's Events"].waitForExistence(timeout: 3))
        XCTAssertFalse(backToThisWeek.exists, "not while on this week")
        app.buttons["Done"].firstMatch.tap()

        // Events: back to this week, the sheet stays.
        app.buttons["Next week"].tap()
        XCTAssertTrue(waitForLabel(of: title, toDifferFrom: thisWeek))
        calendar.tap()
        app.buttons["Events"].tap()
        XCTAssertTrue(backToThisWeek.waitForExistence(timeout: 3), "on another week")
        backToThisWeek.tap()
        XCTAssertTrue(app.staticTexts["This Week's Events"].waitForExistence(timeout: 3), "this week's events, still in the sheet")
        XCTAssertTrue(backToThisWeek.waitForNonExistence(timeout: 3))
        app.buttons["Done"].firstMatch.tap()
        XCTAssertEqual(title.label, thisWeek, "the cards came back too")

        // Weeks: no This Week; the house goes back to this week, the sheet staying open.
        app.buttons["Previous week"].tap()
        XCTAssertTrue(waitForLabel(of: title, toDifferFrom: thisWeek))
        calendar.tap()
        XCTAssertTrue(app.navigationBars.buttons["Go"].waitForExistence(timeout: 3), "the house and Go are at the top right")
        XCTAssertFalse(backToThisWeek.exists, "the house is the way back on Weeks")
        app.navigationBars.buttons["Back to This Week"].tap()
        XCTAssertTrue(waitForLabel(of: title, toEqual: thisWeek))
        XCTAssertTrue(app.navigationBars.buttons["Close"].waitForExistence(timeout: 3), "✕ in the house's place")
        XCTAssertTrue(app.buttons["Weeks"].exists, "the sheet stayed open")
    }

    @MainActor
    private func waitForLabel(of element: XCUIElement, toEqual label: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 3) == .completed
    }

    @MainActor
    private func waitForLabel(of element: XCUIElement, toDifferFrom label: String) -> Bool {
        let changed = expectation(for: NSPredicate(format: "label != %@", label), evaluatedWith: element)
        return XCTWaiter.wait(for: [changed], timeout: 3) == .completed
    }

    /// Turning calendar events on in Settings turns the calendar button green with a person
    /// and gives its sheet the viewed week's events; turning them off again goes back.
    @MainActor
    func testEventsInCalendarSheet() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-fakeCalendar", "-isolatedData"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) {
            app.buttons["Next"].tap()
            app.buttons["Next"].tap()
            app.buttons["Next"].tap()
            app.buttons["Next"].tap()
            app.buttons["Let's Go!"].tap()
        }
        let settings = app.buttons["Settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Go to week"].exists)
        XCTAssertFalse(app.buttons["Calendar and events"].exists, "no events until turned on in Settings")

        // Turn it on in Settings.
        settings.tap()
        let toggle = calendarToggle(in: app)
        XCTAssertTrue(toggle.exists)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        let calendarsRow = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "selected")).firstMatch
        XCTAssertTrue(calendarsRow.waitForExistence(timeout: 3))
        XCTAssertTrue(calendarsRow.label.contains("2 selected"), "own calendars selected, Birthdays left out")
        app.buttons["Done"].firstMatch.tap()

        // Events live in the calendar sheet, not the grid.
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Events")).firstMatch.exists)
        let dentist = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Dentist")).firstMatch
        XCTAssertFalse(dentist.exists)
        calendar.tap()
        app.buttons["Events"].tap()
        XCTAssertTrue(dentist.waitForExistence(timeout: 3), "the sheet has the week's events")
        XCTAssertTrue(app.staticTexts["3 events"].exists)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Sam's Birthday")).firstMatch.exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(dentist.waitForNonExistence(timeout: 3))

        // The events follow the viewed week.
        app.buttons["Next week"].tap()
        calendar.tap()
        app.buttons["Events"].tap()
        XCTAssertTrue(dentist.waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        app.buttons["Previous week"].tap()

        // Turning the setting off: just the week picker again.
        settings.tap()
        XCTAssertTrue(calendarToggle(in: app).exists)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Go to week"].waitForExistence(timeout: 3))
        XCTAssertFalse(calendar.exists)
    }

    /// Regression: after relaunching, events didn't appear until the setting was
    /// toggled off and on in Settings (the calendar list wasn't loaded at launch).
    @MainActor
    func testEventsShowAfterRelaunch() throws {
        XCUIDevice.shared.orientation = .portrait
        let dataID = UUID().uuidString
        let app = XCUIApplication()
        app.launchArguments = ["-fakeCalendar", "-isolatedDataID", dataID]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) {
            app.buttons["Next"].tap()
            app.buttons["Next"].tap()
            app.buttons["Next"].tap()
            app.buttons["Next"].tap()
            app.buttons["Let's Go!"].tap()
        }
        app.buttons["Settings"].tap()
        let toggle = calendarToggle(in: app)
        XCTAssertTrue(toggle.exists)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "selected")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Done"].firstMatch.tap()

        // Relaunch with the same data; don't open Settings.
        app.terminate()
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 5))
        calendar.tap()
        app.buttons["Events"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Dentist")).firstMatch.waitForExistence(timeout: 3),
                      "events show after relaunch without visiting Settings")
    }

    /// Each month shows only its own days, so a week across two months is a row in each, its
    /// days in that month, highlighted in both, and either one picks it (the user, 2026-12-09:
    /// "in december highlight the 28th-31st, then in january highlight 1-3"). The calendar
    /// opens on the month of its first day, the row in view.
    @MainActor
    func testWeekAcrossMonthsIsPickedInBoth() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoToday", "2026-12-30"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        calendar.tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of"))
        XCTAssertTrue(picked.firstMatch.waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertEqual(picked.count, 2, "a row in each month, both highlighted")
        let inDecember = picked.element(boundBy: 0), inJanuary = picked.element(boundBy: 1)
        XCTAssertEqual(inDecember.label, inJanuary.label, "one week")
        XCTAssertTrue(inDecember.isHittable, "December's row in view")
        let december = app.staticTexts["December 2026"], january = app.staticTexts["January 2027"]
        XCTAssertTrue(december.exists && january.exists)
        XCTAssertGreaterThan(inDecember.frame.minY, december.frame.maxY, "under December")
        XCTAssertLessThan(inDecember.frame.maxY, january.frame.minY, "December's last row")
        XCTAssertGreaterThan(inJanuary.frame.minY, january.frame.maxY, "and January's first")

        // January's row picks the same week: nothing changes.
        for _ in 0..<3 where !inJanuary.isHittable {
            december.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: december.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -4)))
            sleep(1)
        }
        XCTAssertTrue(inJanuary.isHittable, "January's row in view")
        inJanuary.tap()
        sleep(1)
        XCTAssertEqual(picked.count, 2)
        XCTAssertTrue(app.navigationBars.buttons["Close"].exists, "still this week")
        app.navigationBars.buttons["Go"].tap()
        XCTAssertTrue(picked.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertEqual(title.label, thisWeek)
    }

    /// The sheet goes no higher than three quarters of the screen, so Go stays in reach, and the
    /// picked week comes back to the middle as it goes up or down (the user, 2026-12-09: pulled
    /// down from the top with November and December showing, only November was left).
    @MainActor
    func testSheetKeepsThePickedWeekInView() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoToday", "2026-12-23"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        sleep(1)
        let bar = app.navigationBars.firstMatch
        let halfTop = bar.frame.minY
        // Up: a pull on the sheet's top bar.
        bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)))
        sleep(1)
        XCTAssertLessThan(bar.frame.minY, halfTop - 100, "it went up")
        XCTAssertGreaterThan(bar.frame.minY, app.frame.height * 0.2, "three quarters at most")
        XCTAssertTrue(picked.isHittable, "the picked week in view")
        // The months scrolled on, past the picked week.
        let january = app.staticTexts["January 2027"]
        XCTAssertTrue(january.exists)
        for _ in 0..<4 where picked.isHittable {
            january.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: january.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -8)))
            sleep(1)
        }
        XCTAssertFalse(picked.isHittable, "scrolled away from it")
        // Down to half height: the picked week is back, near the middle.
        bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
        sleep(2)
        XCTAssertEqual(bar.frame.minY, halfTop, accuracy: 30, "back at half height")
        XCTAssertTrue(picked.isHittable, "the picked week in view")
        let middle = (bar.frame.maxY + app.frame.height) / 2
        XCTAssertEqual(picked.frame.midY, middle, accuracy: 90, "near the middle")
    }

    /// A sideways swipe on Weeks pages the week as on Events (the user, 2026-12-09): the cards
    /// behind go there and the highlighted week moves with them.
    @MainActor
    func testSwipeOnWeeksMovesTheWeek() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoToday", "2026-11-11"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        let weeks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of"))
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        let thisWeek = picked.label
        picked.swipeLeft()
        XCTAssertTrue(waitForLabel(of: picked, toDifferFrom: thisWeek), "the highlight moved on")
        let rows = weeks.allElementsBoundByIndex
        let index = try XCTUnwrap(rows.firstIndex { $0.label == thisWeek })
        XCTAssertTrue(rows[index + 1].isSelected, "to next week")
        app.buttons["Events"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Events, Week of")).firstMatch
            .waitForExistence(timeout: 3), "the cards went there too")
        app.buttons["Weeks"].tap()
        sleep(1)
        picked.swipeRight()
        XCTAssertTrue(waitForLabel(of: picked, toEqual: thisWeek), "and back")
    }

    /// A sideways swipe on the events goes to the next or previous week, even one that starts
    /// on an event, which doesn't open Calendar.
    @MainActor
    func testSwipeChangesEventsWeek() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoAppearance", "light"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        app.buttons["Events"].tap()
        XCTAssertTrue(app.staticTexts["This Week's Events"].waitForExistence(timeout: 3))
        let standup = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Team Standup")).firstMatch
        XCTAssertTrue(standup.waitForExistence(timeout: 5))
        sleep(1)
        let onEvent = standup.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        onEvent.press(forDuration: 0.05, thenDragTo: onEvent.withOffset(CGVector(dx: -250, dy: 0)))
        let nextWeek = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Events, Week of")).firstMatch
        XCTAssertTrue(nextWeek.waitForExistence(timeout: 3), "on to next week's events")
        XCTAssertEqual(app.state, .runningForeground, "the swipe didn't open Calendar")

        let list = app.staticTexts["Events, Week of"].exists ? app.staticTexts["Events, Week of"] : nextWeek
        let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).withOffset(CGVector(dx: 0, dy: 60))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 250, dy: 0)))
        XCTAssertTrue(app.staticTexts["This Week's Events"].waitForExistence(timeout: 3), "and back")
        XCTAssertEqual(app.state, .runningForeground)
    }

    /// A swipe up that starts on an event scrolls (or grows the sheet) rather than opening
    /// Calendar, and the week's last event can be reached.
    @MainActor
    func testEventsListScrolls() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoAppearance", "light"]
        app.launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        app.buttons["Events"].tap()
        let standup = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Team Standup")).firstMatch
        let market = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Farmers Market")).firstMatch
        XCTAssertTrue(standup.waitForExistence(timeout: 5))
        sleep(1)
        let start = standup.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -150)), withVelocity: .default, thenHoldForDuration: 0.1)
        sleep(1)
        XCTAssertEqual(app.state, .runningForeground, "the swipe didn't open Calendar")
        XCTAssertTrue(market.isHittable, "the last event is in view")
    }

    /// Settings ▸ Calendar is a few rows down; a List only builds rows on screen.
    @MainActor
    private func calendarToggle(in app: XCUIApplication) -> XCUIElement {
        let toggle = app.switches["Show Calendar Events"]
        for _ in 0..<4 where !toggle.waitForExistence(timeout: 2) || !toggle.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        return toggle
    }
}
