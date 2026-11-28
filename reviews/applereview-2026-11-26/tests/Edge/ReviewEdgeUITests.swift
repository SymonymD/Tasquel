import XCTest

/// The 2026-11-26 pre-ship review, edge cases and small screens (iPhone SE): time zones and
/// travel, week-start switches with Day goals, Smart Add's relative dates at a week's and a
/// year's end, an unpaid bill on the 31st after months away, and long content on a narrow line.
final class ReviewEdgeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let screenshot = XCUIScreen.main.screenshot()
        try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch(_ app: XCUIApplication, id: String, today: String? = nil, tz: String? = nil, extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", id, "-smartAddRules"] + (today.map { ["-demoToday", $0] } ?? []) + extra
        app.launchEnvironment = tz.map { ["TZ": $0] } ?? [:]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 6) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
    }

    private func openCard(_ app: XCUIApplication, _ name: String) {
        if app.buttons["Edit \(name)"].exists { return }  // already open
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 6), "the \(name) card")
        card.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func setWeekStart(_ app: XCUIApplication, sunday: Bool) {
        app.buttons["Settings"].tap()
        // The Week Starts On control (not a Day goal's "Sunday" dot behind the sheet).
        // Settings' own control (a Day goal's dots behind the sheet are buttons named for days too).
        _ = app.buttons["System"].waitForExistence(timeout: 3)
        let day = app.segmentedControls.buttons[sunday ? "Sunday" : "Monday"].firstMatch
        for _ in 0..<6 where !(day.exists && day.isHittable) { app.collectionViews.firstMatch.swipeUp(velocity: .slow) }
        XCTAssertTrue(day.waitForExistence(timeout: 5), "Week Starts On")
        day.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
    }

    /// A Day goal's dot for a weekday (label "Monday", value "not done", "1 of 8", "today, …").
    private func dot(_ app: XCUIApplication, _ weekday: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@ AND (value CONTAINS 'done' OR value CONTAINS ' of ')", weekday)).firstMatch
    }

    private func dump(_ app: XCUIApplication, _ tag: String, prefix: [String]) {
        for element in app.descendants(matching: .any).allElementsBoundByIndex where element.exists {
            let label = element.label
            guard prefix.contains(where: { label.localizedCaseInsensitiveContains($0) }) else { continue }
            print("REVIEW: \(tag) [\(element.elementType.rawValue)] \(label) = \(element.value as? String ?? "")")
        }
    }

    private func gregorian(_ tz: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: tz)!
        return calendar
    }

    // MARK: Findings

    /// A Day goal logged Monday to Saturday, then on Sunday weeks are set to start on Sunday:
    /// the week moves six days ahead (by design, so its tasks stay with it), but the days logged
    /// stay on their weekdays, so Monday's glass is now on tomorrow, a day that hasn't come.
    /// Expected: days not yet come show nothing logged (the logs stay on the dates they were
    /// made, in last week, or are dropped from the moved week's future days).
    @MainActor
    func testWeekStartSwitchOnSundayLeavesNoLogsOnDaysToCome() throws {
        let app = XCUIApplication()
        let id = "edge-weekstart-\(UUID().uuidString)"
        launch(app, id: id, today: "2026-11-23")  // Monday, weeks from Monday
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Drink 8 glasses of water a day")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Smart Add opens the goal's editor")
        save.tap()
        closeKeyboard(app)
        let add = app.buttons["Add 1"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(dot(app, "Monday").value as? String, "today, 1 of 8", "Monday's glass")
        app.terminate()

        // Sunday of the same week: Monday's glass is in the past.
        launch(app, id: id, today: "2026-11-29")
        openCard(app, "Errands")
        XCTAssertEqual(dot(app, "Monday").value as? String, "1 of 8", "Monday's glass, Nov 23")
        shot("edge-weekstart-1-before")
        setWeekStart(app, sunday: true)
        openCard(app, "Errands")
        shot("edge-weekstart-2-after")
        dump(app, "after switch", prefix: ["Today", "day", "Week of", "glasses"])
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        print("REVIEW: week title after switch: \(title.label)")
        let monday = dot(app, "Monday")
        XCTAssertTrue(monday.waitForExistence(timeout: 3))
        print("REVIEW: Monday dot after switch: \(monday.value as? String ?? "nil")")
        // Monday is now Nov 30, tomorrow: nothing can have been logged on it.
        XCTAssertEqual(monday.value as? String, "not done", "tomorrow (Mon, Nov 30) has nothing logged yet")
    }

    /// The same on a weekday: weeks from Sunday, a glass logged on Sunday; on Thursday weeks
    /// are set to start on Monday. The week moves a day ahead, and Sunday's glass (Nov 22)
    /// lands on the coming Sunday (Nov 29).
    @MainActor
    func testWeekStartSwitchToMondayLeavesSundayToCome() throws {
        let app = XCUIApplication()
        let id = "edge-weekstart2-\(UUID().uuidString)"
        launch(app, id: id, today: "2026-11-22")  // Sunday
        setWeekStart(app, sunday: true)  // Sunday is now the week's first day
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Drink 8 glasses of water a day")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        closeKeyboard(app)
        app.buttons["Add 1"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(dot(app, "Sunday").value as? String, "today, 1 of 8")
        app.terminate()

        launch(app, id: id, today: "2026-11-26")  // Thursday
        setWeekStart(app, sunday: false)
        openCard(app, "Errands")
        shot("edge-weekstart-3-monday")
        let sunday = dot(app, "Sunday")
        XCTAssertTrue(sunday.waitForExistence(timeout: 3))
        print("REVIEW: Sunday dot after switch to Monday: \(sunday.value as? String ?? "nil")")
        XCTAssertEqual(sunday.value as? String, "not done", "Sunday is Nov 29 now, still to come")
    }

    // MARK: Time zones and travel

    /// In Kiritimati (UTC+14) "today" is that zone's date (often a day ahead of home), and
    /// back in Pago Pago (UTC−11) it's that zone's; a Day goal's today dot follows, and a task
    /// for "tomorrow" keeps its day; nothing is duplicated or lost.
    @MainActor
    func testTimeZonesTodayAndTravel() throws {
        let app = XCUIApplication()
        let id = "edge-tz-\(UUID().uuidString)"
        let ahead = "Pacific/Kiritimati", behind = "Pacific/Pago_Pago"
        launch(app, id: id, tz: ahead)
        let names = ["", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let aheadToday = names[gregorian(ahead).component(.weekday, from: Date())]
        let strip = app.descendants(matching: .any)["Week days"]
        XCTAssertTrue(strip.waitForExistence(timeout: 5))
        print("REVIEW: Kiritimati strip: \(strip.label); expected today \(aheadToday)")
        XCTAssertTrue(strip.label.hasPrefix("Today, \(aheadToday)"), "today is Kiritimati's \(aheadToday)")
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Drink 8 glasses of water a day")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        Thread.sleep(forTimeInterval: 0.5)
        let field2 = app.addTaskField
        field2.tap()
        field2.typeText("Call mom tomorrow\n")
        Thread.sleep(forTimeInterval: 3.5)
        closeKeyboard(app)
        // On the week's last day "tomorrow" is next week's first, and the app goes there with a
        // note (by design); come back to this week, where today is.
        let back = app.buttons["Moved Back to This Week"]
        let inNextWeek = back.waitForExistence(timeout: 2)
        if inNextWeek { back.tap(); Thread.sleep(forTimeInterval: 0.8) }
        app.buttons["Add 1"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(dot(app, aheadToday).value as? String, "today, 1 of 8", "today's dot is the zone's today")
        let mom = app.buttons["Change day of Call mom"].exists ? app.buttons["Change day of Call mom"] : app.buttons["Change date of Call mom"]
        let momBefore = mom.exists ? mom.value as? String ?? "" : "(in next week)"
        print("REVIEW: Kiritimati Call mom mark: \(mom.exists ? mom.label : "Call mom") = \(momBefore)")
        shot("edge-tz-1-kiritimati")
        app.terminate()

        launch(app, id: id, tz: behind)
        let behindToday = names[gregorian(behind).component(.weekday, from: Date())]
        print("REVIEW: Pago Pago strip: \(strip.label); expected today \(behindToday)")
        XCTAssertTrue(strip.label.hasPrefix("Today, \(behindToday)"))
        openCard(app, "Errands")
        shot("edge-tz-2-pagopago")
        dump(app, "pago", prefix: ["Call mom", "glasses", "Today"])
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Call mom")).count, inNextWeek ? 0 : 1,
                       inNextWeek ? "Call mom stays in next week" : "one Call mom")
        XCTAssertEqual(dot(app, aheadToday).value as? String, aheadToday == behindToday ? "today, 1 of 8" : "1 of 8",
                       "the glass stays on the day it was logged")
    }

    // MARK: Smart Add's relative dates

    /// "next Thursday" typed on a Sunday (the week's last day) is next week's Thursday, Dec 3,
    /// and "in two weeks" on Dec 24 is Jan 7 of the next year; both stay in this week.
    @MainActor
    func testRelativeDatesAtWeekAndYearEnd() throws {
        let app = XCUIApplication()
        launch(app, id: "edge-rel-\(UUID().uuidString)", today: "2026-11-29")
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Call plumber next Thursday\n")
        Thread.sleep(forTimeInterval: 3.5)
        closeKeyboard(app)
        shot("edge-rel-1-next-thursday")
        dump(app, "next thu", prefix: ["plumber", "Set date"])
        let plumber = app.buttons["Change date of Call plumber"]
        XCTAssertTrue(plumber.waitForExistence(timeout: 3), "dated, in this week")
        XCTAssertTrue((app.buttons["Complete Call plumber"].value as? String ?? "").contains("Thursday, December 3"), "next week's Thursday")
        app.terminate()

        launch(app, id: "edge-rel2-\(UUID().uuidString)", today: "2026-12-24")
        openCard(app, "Errands")
        let field2 = app.addTaskField
        XCTAssertTrue(field2.waitForExistence(timeout: 3))
        field2.tap()
        field2.typeText("Renew passport in two weeks\n")
        Thread.sleep(forTimeInterval: 3.5)
        field2.typeText("Pay deposit by Friday\n")
        Thread.sleep(forTimeInterval: 3.5)
        closeKeyboard(app)
        shot("edge-rel-2-two-weeks")
        dump(app, "two weeks", prefix: ["passport", "deposit", "Set date"])
        let passport = app.buttons["Change date of Renew passport"]
        XCTAssertTrue(passport.waitForExistence(timeout: 3))
        XCTAssertTrue((app.buttons["Complete Renew passport"].value as? String ?? "").contains("January 7"), "Jan 7, 2027")
        XCTAssertTrue((app.buttons["Complete Pay deposit"].value as? String ?? "").contains("tomorrow"), "by Friday on a Thursday: tomorrow, Dec 25")
    }

    // MARK: An unpaid bill

    /// "pay electric bill dec 31st" set every month, unpaid, then the app isn't opened until
    /// March: one bill, "Dec 31 · late", carried over; Last Week covers the weeks since.
    @MainActor
    func testUnpaidBillOnThe31stAfterMonthsAway() throws {
        let app = XCUIApplication()
        let id = "edge-bill-\(UUID().uuidString)"
        launch(app, id: id, today: "2026-12-28")
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("pay electric bill dec 31st\n")
        Thread.sleep(forTimeInterval: 3.5)
        closeKeyboard(app)
        dump(app, "bill offer", prefix: ["Set date", "bill"])
        let offer = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        XCTAssertTrue(offer.waitForExistence(timeout: 3))
        XCTAssertTrue(offer.label.contains("every month"))
        offer.tap()
        Thread.sleep(forTimeInterval: 1)
        shot("edge-bill-1-dec")
        app.terminate()

        launch(app, id: id, today: "2027-03-03", extra: ["-demoRollUp"])
        Thread.sleep(forTimeInterval: 2)
        shot("edge-bill-2-march-lastweek")
        dump(app, "march sheet", prefix: ["Since", "Week of", "bill", "Left", "Carried", "Done", "Goals"])
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        openCard(app, "Errands")
        shot("edge-bill-3-march-card")
        dump(app, "march card", prefix: ["bill"])
        let bills = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "pay electric bill"))
        XCTAssertEqual(bills.count, 1, "one bill")
        let mark = app.buttons["Change date of pay electric bill"]
        XCTAssertTrue(mark.exists)
        let spoken = app.buttons["Complete pay electric bill"].value as? String ?? ""
        XCTAssertTrue(spoken.contains("late") && spoken.contains("December 31"), "late, due Dec 31: \(spoken)")
    }

    // MARK: Content on the SE

    /// A long name with a link, pinned and a duplicate: the link button stays on the screen
    /// and tappable, the name isn't cut to nothing.
    @MainActor
    func testLongNameWithLinkPinAndDuplicateFits() throws {
        let app = XCUIApplication()
        launch(app, id: "edge-long-\(UUID().uuidString)", extra: ["-fakeLinkNames"])
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        let name = "Pick up the extraordinarily long prescription refill at the downtown pharmacy counter"
        field.typeText(name + " https://www.example.com/pharmacy/refill?id=12345\n")
        Thread.sleep(forTimeInterval: 0.8)
        field.typeText(name + " https://www.example.com/pharmacy/refill?id=12345\n")
        Thread.sleep(forTimeInterval: 0.8)
        closeKeyboard(app)
        let edit = app.buttons["Edit Errands"]
        for _ in 0..<3 where !edit.isHittable || edit.frame.minY < 130 { app.swipeDown(velocity: .slow) }
        app.editCard("Errands")
        let pin = app.buttons["Pin \(name) to the top"].firstMatch
        XCTAssertTrue(pin.waitForExistence(timeout: 3), "the pin in edit mode")
        pin.tap()
        Thread.sleep(forTimeInterval: 0.6)
        if app.buttons["Done editing Errands"].exists { app.buttons["Done editing Errands"].tap() }
        Thread.sleep(forTimeInterval: 1)
        shot("edge-long-1")
        let open = app.buttons["Open link \(name)"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        let screen = app.windows.firstMatch.frame
        print("REVIEW: link button frame \(open.frame), screen \(screen)")
        XCTAssertLessThanOrEqual(open.frame.maxX, screen.maxX, "the link button on the screen")
        XCTAssertGreaterThanOrEqual(open.frame.width, 24)
        dump(app, "long", prefix: ["Pick up", "Duplicate", "Unpin"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "value CONTAINS %@", "duplicate")).firstMatch.exists,
                      "the same name and link: marked Duplicate")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "value CONTAINS %@", "pinned")).firstMatch.exists, "pinned")
    }
}
