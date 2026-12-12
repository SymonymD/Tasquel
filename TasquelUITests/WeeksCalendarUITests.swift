import XCTest

/// The Weeks calendar (1.3, the user's design, 2026-12-10;
/// docs/plans/2026-12-10-weeks-calendar-chips-design.md): today green, only a task's date
/// circled (purple), and the picked week's cards with dated tasks as chips under its row, in
/// colors of their own with their counts, "Errands (2)" (2026-12-12), each going to its card on
/// that week; the picked week tapped again puts them away. `-demoCalendarDates` dates a task in Work, Appointments and
/// Study 1, 2 and 3 days on, beside the demo's Errands birthday 4 days on.
final class WeeksCalendarUITests: XCTestCase {
    private func launch(today: String) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoCalendarDates", "-fakeCalendar", "-demoToday", today]
        app.launch()
        return app
    }

    private func chips(_ app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Calendar chip "))
    }

    /// Monday Dec 7: the week's row says today and its dates, its four cards are chips in date
    /// order, and Errands' chip closes the sheet and opens Errands with its birthday in view.
    /// A week with no dates has no chips.
    @MainActor
    func testChipsOpenTheirCardOnThatWeek() throws {
        let app = launch(today: "2026-12-07")
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        calendar.tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        let value = picked.value as? String ?? ""
        XCTAssertTrue(value.contains("Today, December 7"), "today said: \(value)")
        XCTAssertTrue(value.contains("Tasks' dates: December 8, Work; December 9, Appointments; December 10, Study; December 11, Errands"),
                      "the dates said with their cards: \(value)")

        let work = app.buttons["Calendar chip Work"]
        XCTAssertTrue(work.waitForExistence(timeout: 3), "the picked week's chips")
        XCTAssertEqual(work.label, "Work, 1 dated task")
        XCTAssertTrue(app.staticTexts["(1)"].exists, "the count in brackets")
        XCTAssertGreaterThan(work.frame.minY, picked.frame.maxY - 1, "under the week's row")
        let order = chips(app).allElementsBoundByIndex.sorted {
            abs($0.frame.minY - $1.frame.minY) > 4 ? $0.frame.minY < $1.frame.minY : $0.frame.minX < $1.frame.minX
        }.map(\.identifier)
        XCTAssertEqual(order, ["Calendar chip Work", "Calendar chip Appointments", "Calendar chip Study", "Calendar chip Errands"],
                       "by soonest date, so they read like the week")
        XCTAssertFalse(app.buttons["Calendar chip Fitness"].exists, "a card with no dated task has none")

        // The picked week tapped again puts its chips away, and once more brings them back
        // (the user, 2026-12-12).
        let weekName = picked.label
        picked.tap()
        XCTAssertTrue(work.waitForNonExistence(timeout: 3), "a second tap hides the chips")
        XCTAssertEqual(chips(app).count, 0)
        XCTAssertEqual(title.label, thisWeek, "the week stays")
        let samePicked = app.buttons.matching(NSPredicate(format: "label == %@ AND selected == true", weekName)).firstMatch
        XCTAssertTrue(samePicked.exists, "still picked")
        samePicked.tap()
        XCTAssertTrue(work.waitForExistence(timeout: 3), "a third tap shows them again")
        samePicked.tap()
        XCTAssertTrue(work.waitForNonExistence(timeout: 3))

        // Next week: no dates, no chips.
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).allElementsBoundByIndex
        let index = try XCTUnwrap(rows.firstIndex { $0.isSelected })
        rows[index + 1].tap()
        XCTAssertEqual(chips(app).count, 0)
        // Back to this week: its chips again, though they were put away before.
        rows[index].tap()
        let errands = app.buttons["Calendar chip Errands"]
        XCTAssertTrue(errands.waitForExistence(timeout: 3))
        sleep(1)  // this week's change back
        errands.tap()
        XCTAssertTrue(picked.waitForNonExistence(timeout: 3), "the sheet went down")
        XCTAssertTrue(app.buttons["Close Errands"].waitForExistence(timeout: 3), "Errands opened")
        XCTAssertEqual(title.label, thisWeek, "on the chip's week")
        let birthday = app.staticTexts["Plan Mom's birthday"]
        XCTAssertTrue(birthday.waitForExistence(timeout: 3) && birthday.isHittable, "its dated task in view")
    }

    /// Wednesday Dec 30: the week runs into January, a row in each month; December's lists Work
    /// (Dec 31), January's the cards dated Jan 1–3.
    @MainActor
    func testSplitWeekRowsHaveTheirOwnChips() throws {
        let app = launch(today: "2026-12-30")
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of"))
        XCTAssertTrue(picked.firstMatch.waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertEqual(picked.count, 2, "a row in each month")
        let january = app.staticTexts["January 2027"]
        let work = app.buttons["Calendar chip Work"], errands = app.buttons["Calendar chip Errands"]
        XCTAssertTrue(work.waitForExistence(timeout: 3) && errands.exists)
        XCTAssertEqual(chips(app).count, 4, "each card once, in its own month's row")
        XCTAssertGreaterThan(work.frame.minY, picked.element(boundBy: 0).frame.maxY - 1, "Work under December's row")
        XCTAssertLessThan(work.frame.maxY, january.frame.minY, "and in December")
        for name in ["Appointments", "Study", "Errands"] {
            XCTAssertGreaterThan(app.buttons["Calendar chip \(name)"].frame.minY, picked.element(boundBy: 1).frame.maxY - 1,
                                 "\(name) under January's row")
        }
    }

    /// The chips wrap inside the sheet, none past its edge (run it on the iPhone SE).
    @MainActor
    func testChipsFitTheWidth() throws {
        let app = launch(today: "2026-12-07")
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        XCTAssertTrue(app.buttons["Calendar chip Work"].waitForExistence(timeout: 3))
        XCTAssertEqual(chips(app).count, 4)
        for chip in chips(app).allElementsBoundByIndex {
            XCTAssertGreaterThanOrEqual(chip.frame.minX, app.frame.minX, chip.identifier)
            XCTAssertLessThanOrEqual(chip.frame.maxX, app.frame.maxX, chip.identifier)
            XCTAssertTrue(chip.isHittable, "\(chip.identifier) can be tapped")
        }
    }
}
