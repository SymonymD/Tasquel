import XCTest

/// Leftovers of the switcher study at Accessibility L ("AX L", 2026-12-13): the Welcome Tour's
/// words end above its page dots and button; the date pop-up's picked day sits inside its
/// circle; the date pop-up shown as a sheet opens on the picked day's week; and a days goal's
/// planned days change from the options' Day row. The day is fixed: Wednesday, Dec 16, 2026.
/// Screenshots are kept as attachments, and written to `SHOT_DIR` (`TEST_RUNNER_SHOT_DIR`)
/// when it names a folder.
final class LargeTextLeftoversUITests: XCTestCase {
    private let largeText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    private let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"]

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private func launch(_ arguments: [String] = [], skipTour: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-demoToday", "2026-12-16"] + arguments
        app.launch()
        if skipTour, app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        return app
    }

    private func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let shotDir { try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png")) }
    }

    /// Settings ▸ Appearance ▸ `look`, and Settings closed again.
    private func choose(_ look: String, in app: XCUIApplication) {
        app.buttons["Settings"].firstMatch.tap()
        let button = app.buttons[look].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func openCard(_ name: String, in app: XCUIApplication) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 5), "the \(name) card")
        open.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Types each line into the open card's Add Task field, then puts the keyboard away.
    private func addTasks(_ lines: [String], in app: XCUIApplication) {
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        for line in lines {
            field.typeText(line + "\n")
            XCTAssertTrue(app.staticTexts[line].waitForExistence(timeout: 3), line)
        }
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    // MARK: 1. The Welcome Tour's words above its dots and button

    func testTourWordsEndAboveTheDots() throws {
        let app = launch(skipTour: false)
        XCTAssertTrue(app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5))
        walkTour(app, shots: "1-tour-default")
    }

    func testTourWordsEndAboveTheDotsAtLargeText() throws {
        let app = launch(largeText, skipTour: false)
        XCTAssertTrue(app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5))
        walkTour(app, shots: "1-tour-ax-l")
    }

    /// From Settings ▸ Show Welcome Tour: its extra pages (Smart Add, Tidy Up, Goals) too.
    func testReplayedTourWordsEndAboveTheDotsAtLargeText() throws {
        let app = launch(largeText)
        openTourFromSettings(app)
        walkTour(app, shots: "1-tour-replay-ax-l")
    }

    /// Retro's monospaced words take about half as many lines again: at Accessibility L four of
    /// its eight pages are still too long for the room, even without their drawings. They scroll
    /// in the room above the dots, and at the end their last words are above the dots.
    func testReplayedTourWordsEndAboveTheDotsInRetroAtLargeText() throws {
        let app = launch(largeText)
        choose("Retro", in: app)
        openTourFromSettings(app)
        walkTour(app, shots: "1-tour-replay-retro-ax-l", mayScroll: true)
    }

    func testReplayedTourInRetro() throws {
        let app = launch()
        choose("Retro", in: app)
        openTourFromSettings(app)
        walkTour(app, shots: "1-tour-replay-retro-default")
    }

    private func openTourFromSettings(_ app: XCUIApplication) {
        app.buttons["Settings"].firstMatch.tap()
        app.settingsButton("Show Welcome Tour").tap()
        XCTAssertTrue(app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5))
    }

    /// Every page of the tour: its words (every text on the page) end above the page dots, and
    /// so above Next / Let's Go!, with no scrolling. The calendar page's Turn On stays in sight.
    /// `mayScroll`: a page too long for the room scrolls in it, its last words ending above the
    /// dots once scrolled to the end.
    private func walkTour(_ app: XCUIApplication, shots: String, mayScroll: Bool = false) {
        // Every page is checked, whichever fail.
        continueAfterFailure = true
        let dots = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Page ")).firstMatch
        XCTAssertTrue(dots.waitForExistence(timeout: 3), "the page dots")
        let width = app.windows.firstMatch.frame.width
        var page = 1
        while true {
            Thread.sleep(forTimeInterval: 0.7)
            let label = dots.label
            snap("\(shots)-page-\(page)")
            // The page on screen (its neighbors are laid out beside it); its words.
            let shown = app.otherElements.matching(identifier: "Tour Page").allElementsBoundByIndex
                .first { $0.frame.midX > 0 && $0.frame.midX < width }
            let texts = (shown?.staticTexts.allElementsBoundByIndex ?? []).filter { !$0.frame.isEmpty && $0.frame.maxY.isFinite }
            print("TOUR \(shots) \(label): dots top \(dots.frame.minY), words end \(texts.map(\.frame.maxY).max() ?? 0)")
            XCTAssertFalse(texts.isEmpty, "\(label): its words")
            // (Before any scrolling: Turn On is under the title, in sight as the page opens.)
            let turnOn = app.buttons["Turn On Calendar Events"].firstMatch
            if turnOn.exists, turnOn.frame.midX > 0, turnOn.frame.midX < width {
                XCTAssertLessThanOrEqual(turnOn.frame.maxY, dots.frame.minY + 0.5, "Turn On above the dots: \(turnOn.frame)")
                XCTAssertTrue(turnOn.isHittable)
            }
            if mayScroll, let lastWords = texts.max(by: { $0.frame.maxY < $1.frame.maxY }), lastWords.frame.maxY > dots.frame.minY {
                // Scrolled to its end (a drag in the page's middle, until its words stop moving).
                let window = app.windows.firstMatch
                var end = lastWords.frame.maxY
                for _ in 0..<5 {
                    window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                        .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
                    Thread.sleep(forTimeInterval: 0.8)
                    if abs(lastWords.frame.maxY - end) < 1 { break }
                    end = lastWords.frame.maxY
                }
                snap("\(shots)-page-\(page)-scrolled")
                print("TOUR \(shots) \(label): scrolled, words end \(lastWords.frame.maxY)")
                XCTAssertLessThanOrEqual(lastWords.frame.maxY, dots.frame.minY + 0.5, "\(label): scrolled to the end, its words end above the dots")
                XCTAssertGreaterThan(lastWords.frame.maxY, dots.frame.minY - 200, "\(label): its last words in view")
            } else {
                for text in texts {
                    // (A drawing's words come and go as it plays: gone, one has no frame.)
                    guard text.frame.maxY.isFinite else { continue }
                    XCTAssertLessThanOrEqual(text.frame.maxY, dots.frame.minY + 0.5,
                                             "\(label): “\(text.label.prefix(40))” ends above the dots: \(text.frame) dots \(dots.frame)")
                }
            }
            let next = app.buttons["Next"].firstMatch
            guard next.exists, next.isHittable else { break }
            XCTAssertGreaterThanOrEqual(next.frame.minY, dots.frame.maxY - 0.5, "Next under the dots")
            next.tap()
            page += 1
            let moved = NSPredicate(format: "label != %@", label)
            XCTAssertEqual(XCTWaiter.wait(for: [expectation(for: moved, evaluatedWith: dots)], timeout: 3), .completed, "the next page")
        }
        let last = app.buttons.matching(NSPredicate(format: "label IN %@", ["Let's Go!", "Done"])).firstMatch
        XCTAssertTrue(last.exists, "the last page's button")
        XCTAssertGreaterThan(page, 4, "walked the pages")
    }

    // MARK: 2. The picked day's circle holds its digits

    /// Gives a new task in Errands a date, Monday Dec 28, through its options, and leaves the
    /// date's calendar open on it. Returns the picked day's button.
    @discardableResult
    private func pickDec28(in app: XCUIApplication, task: String = "Refill Frank's prescription") -> XCUIElement {
        openCard("Errands", in: app)
        addTasks([task], in: app)
        app.buttons["Task options: Checkbox, Carry Over"].firstMatch.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        // At larger text on an SE the options scroll above Move and Done, which stay at the
        // bottom (the new task field, 2026-12-14), and the day grid builds its last row, the
        // calendar's, once it's scrolled to.
        if !addDate.waitForExistence(timeout: 2) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        let day = app.buttons["Monday, December 28"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        if !day.isHittable { app.swipeUp(velocity: .slow) }
        day.tap()
        Thread.sleep(forTimeInterval: 0.6)
        return day
    }

    func testPickedDayCircleHoldsItsDigitsAtLargeText() throws {
        // Dark: the digits are white on the circle and would show past its edge on the dark page.
        let app = launch(largeText)
        choose("Dark", in: app)
        let day = pickDec28(in: app)
        snap("2-picked-day-dark-ax-l")
        let measure = try circleAndDigits(of: day, in: app)
        XCTAssertGreaterThanOrEqual(measure.circle, measure.digits + 4, "the circle (\(measure.circle)pt) holds the digits (\(measure.digits)pt)")
        // Round, not cut flat at its foot or top.
        XCTAssertEqual(measure.circleHeight, measure.circle, accuracy: 1.5, "as tall as it's wide")
        // The week still fits the page: Sunday Jan 3 is there, to the right of Monday.
        let sunday = app.buttons["Sunday, January 3"].firstMatch
        XCTAssertTrue(sunday.exists)
        XCTAssertGreaterThan(sunday.frame.minX, day.frame.maxX - 1)
        XCTAssertLessThanOrEqual(sunday.frame.maxX, app.windows.firstMatch.frame.maxX)
    }

    /// At Accessibility XL "28" broke into two lines and the circle grew past its column: now the
    /// digits stay on one line and the circle in its column.
    func testPickedDayCircleStaysInItsColumnAtLargerText() throws {
        let app = launch(largerText)
        choose("Dark", in: app)
        pickDec28(in: app)
        // Set, and open the calendar again: it opens with the week in view (picked, the day may
        // be half scrolled out of the month, its circle with it).
        let set = app.buttons["Set"].firstMatch
        if !set.isHittable { app.swipeUp(velocity: .slow) }
        set.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let dateButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Date:")).firstMatch
        // Its row, the day grid's last, is built once it's scrolled to (as "Add a date" above).
        if !dateButton.waitForExistence(timeout: 2) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(dateButton.waitForExistence(timeout: 3))
        if !dateButton.isHittable { app.swipeUp(velocity: .slow) }
        dateButton.tap()
        let day = app.buttons["Monday, December 28"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        snap("2-picked-day-dark-ax-xl")
        let measure = try circleAndDigits(of: day, in: app)
        XCTAssertLessThanOrEqual(measure.circle, day.frame.width + 1, "the circle (\(measure.circle)pt) in its column (\(day.frame.width)pt)")
        XCTAssertGreaterThanOrEqual(measure.circle, measure.digits + 2, "the circle (\(measure.circle)pt) holds the digits (\(measure.digits)pt)")
        XCTAssertEqual(measure.circleHeight, measure.circle, accuracy: 1.5, "round: as tall as it's wide")
        let sunday = app.buttons["Sunday, January 3"].firstMatch
        XCTAssertLessThan(day.frame.height, sunday.frame.height * 1.5 + 1, "one line, as a one-digit day: \(day.frame) \(sunday.frame)")
        XCTAssertLessThan(day.frame.height, 80, "one line: \(day.frame)")
    }

    func testPickedDayCircleAtDefaultSize() throws {
        let app = launch()
        choose("Dark", in: app)
        let day = pickDec28(in: app)
        snap("2-picked-day-dark-default")
        let measure = try circleAndDigits(of: day, in: app)
        // Unchanged at the default size: 30pt.
        XCTAssertEqual(measure.circle, 30, accuracy: 1.5, "the default circle")
        XCTAssertGreaterThanOrEqual(measure.circle, measure.digits + 4)
    }

    func testPickedDayCircleShots() throws {
        for (look, text, name) in [("System", [String](), "2-picked-day-default"), ("System", largeText, "2-picked-day-ax-l"),
                                   ("Retro", [], "2-picked-day-retro-default"), ("Retro", largeText, "2-picked-day-retro-ax-l"),
                                   ("Retro", largerText, "2-picked-day-retro-ax-xl")] {
            let app = launch(text)
            if look != "System" { choose(look, in: app) }
            pickDec28(in: app)
            snap(name)
            app.terminate()
        }
    }

    /// The picked day's circle and its digits, in points across, from a screenshot: the circle's
    /// pixels are the cell's most common color but the page's, the digits' the white ones.
    private func circleAndDigits(of day: XCUIElement, in app: XCUIApplication) throws -> (circle: CGFloat, digits: CGFloat, circleHeight: CGFloat) {
        Thread.sleep(forTimeInterval: 0.5)
        let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let points = app.windows.firstMatch.frame
        let scale = CGFloat(image.width) / points.width
        let pixels = Pixels(image)
        let frame = day.frame
        // Wider than the cell: a circle may reach past its column.
        let x0 = Int(((frame.minX - frame.width * 0.3) * scale).rounded()), x1 = Int(((frame.maxX + frame.width * 0.3) * scale).rounded())
        // Taller than the cell too: the circle may reach past its row.
        let y0 = Int(((frame.minY - frame.height * 0.3) * scale).rounded()), y1 = Int(((frame.maxY + frame.height * 0.3) * scale).rounded())
        let page = pixels.color(x: Int((frame.minX + 2) * scale), y: Int((frame.minY * scale).rounded()) + 2)
        var counts: [Int: Int] = [:]
        for y in stride(from: y0, to: y1, by: 2) {
            for x in stride(from: x0, to: x1, by: 2) {
                let c = pixels.color(x: x, y: y)
                guard c.distance(to: page) > 60, !c.isWhite else { continue }
                counts[c.bucket, default: 0] += 1
            }
        }
        let circleBucket = try XCTUnwrap(counts.max { $0.value < $1.value }?.key, "the circle's color")
        // The digits within their own column (the neighbors' are white too, in Dark).
        let cell = Int((frame.minX * scale).rounded())..<Int((frame.maxX * scale).rounded())
        var circle = (min: Int.max, max: Int.min), digits = (min: Int.max, max: Int.min), rows = (min: Int.max, max: Int.min)
        for y in y0..<y1 {
            for x in x0..<x1 {
                let c = pixels.color(x: x, y: y)
                if c.bucket == circleBucket {
                    circle = (min(circle.min, x), max(circle.max, x))
                    rows = (min(rows.min, y), max(rows.max, y))
                }
                else if c.isWhite, cell.contains(x) { digits = (min(digits.min, x), max(digits.max, x)) }
            }
        }
        XCTAssertLessThan(circle.min, circle.max, "found the circle")
        XCTAssertLessThan(digits.min, digits.max, "found the digits")
        return (CGFloat(circle.max - circle.min + 1) / scale, CGFloat(digits.max - digits.min + 1) / scale,
                CGFloat(rows.max - rows.min + 1) / scale)
    }

    // MARK: 3. The date sheet opens on the picked week

    func testDateSheetOpensOnThePickedWeekAtLargeText() throws {
        try dateSheetOpensOnThePickedWeek(retro: false)
    }

    func testDateSheetOpensOnThePickedWeekInRetroAtLargeText() throws {
        try dateSheetOpensOnThePickedWeek(retro: true)
    }

    /// At Accessibility XL the month scrolls on this phone in both looks, Dec 28's week below the
    /// fold unless the calendar scrolls to it (on a 17 Pro at Accessibility L it fits but for a
    /// line or so; on a smaller phone it scrolls there too).
    func testDateSheetOpensOnThePickedWeekAtLargerText() throws {
        try dateSheetOpensOnThePickedWeek(retro: false, text: largerText, size: "ax-xl")
    }

    func testDateSheetOpensOnThePickedWeekInRetroAtLargerText() throws {
        try dateSheetOpensOnThePickedWeek(retro: true, text: largerText, size: "ax-xl")
    }

    private var largerText: [String] { ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }

    private func dateSheetOpensOnThePickedWeek(retro: Bool, text: [String]? = nil, size: String = "ax-l") throws {
        let app = launch(text ?? largeText)
        if retro { choose("Retro", in: app) }
        pickDec28(in: app)
        let set = app.buttons["Set"].firstMatch
        if !set.isHittable { app.swipeUp(velocity: .slow) }
        set.tap()
        Thread.sleep(forTimeInterval: 0.8)
        // The options again (still open), then its date: the calendar opens on the date.
        let dateButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Date:")).firstMatch
        // Its row, the day grid's last, is built once it's scrolled to (as "Add a date" above).
        if !dateButton.waitForExistence(timeout: 2) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(dateButton.waitForExistence(timeout: 3))
        if !dateButton.isHittable { app.swipeUp(velocity: .slow) }
        dateButton.tap()
        let day = app.buttons["Monday, December 28"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        snap(retro ? "3-date-sheet-retro-\(size)" : "3-date-sheet-\(size)")
        XCTAssertTrue(day.isHittable, "the picked day in view as it opens: \(day.frame)")
        XCTAssertTrue(day.isSelected)
        // And opened again, once the options are closed.
        let done = app.buttons["Done"].firstMatch
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists, cancel.isHittable { cancel.tap() } else { app.swipeUp(velocity: .slow); cancel.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        if done.exists {
            // (At Accessibility XL in Retro the options' Done is at the sheet's foot.)
            if !done.isHittable { app.swipeUp(velocity: .slow) }
            if done.isHittable { done.tap() } else { done.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap() }
        }
        Thread.sleep(forTimeInterval: 0.8)
        // (Its mark opened the calendar until cad118d; now its options do, the mark being text.)
        let options = app.taskOptions(for: "Refill Frank's prescription")
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        if !options.isHittable { app.swipeDown(velocity: .slow) }
        options.tap()
        let again = app.optionsDateButton
        // As above: its row is built once it's scrolled to.
        if !again.waitForExistence(timeout: 2) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(again.waitForExistence(timeout: 3))
        if !again.isHittable { app.swipeUp(velocity: .slow) }
        again.tap()
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        snap(retro ? "3-date-sheet-again-retro-\(size)" : "3-date-sheet-again-\(size)")
        XCTAssertTrue(day.isHittable, "the picked day in view, opened again: \(day.frame)")
    }

    /// A new task, One-Time, dated Dec 28 from the add row's options: the calendar opened again
    /// says it moves to that week, a line more, and the month scrolls (the study's case).
    func testNewTaskDateSheetOpensOnThePickedWeekAtLargeText() throws {
        try newTaskDateSheetOpensOnThePickedWeek(retro: false)
    }

    func testNewTaskDateSheetOpensOnThePickedWeekInRetroAtLargeText() throws {
        try newTaskDateSheetOpensOnThePickedWeek(retro: true)
    }

    private func newTaskDateSheetOpensOnThePickedWeek(retro: Bool) throws {
        let app = launch(largeText)
        if retro { choose("Retro", in: app) }
        openCard("Errands", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Pay parking ticket")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let oneTime = app.buttons["One-Time"].firstMatch
        XCTAssertTrue(oneTime.waitForExistence(timeout: 3))
        oneTime.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        if !addDate.isHittable { app.swipeUp(velocity: .slow) }
        addDate.tap()
        let day = app.buttons["Monday, December 28"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        if !day.isHittable { app.swipeUp(velocity: .slow) }
        day.tap()
        let set = app.buttons["Set"].firstMatch
        if !set.isHittable { app.swipeUp(velocity: .slow) }
        set.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let dateButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Date:")).firstMatch
        // Its row, the day grid's last, is built once it's scrolled to (as "Add a date" above).
        if !dateButton.waitForExistence(timeout: 2) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(dateButton.waitForExistence(timeout: 3))
        if !dateButton.isHittable { app.swipeUp(velocity: .slow) }
        dateButton.tap()
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        snap(retro ? "3-new-task-date-sheet-retro-ax-l" : "3-new-task-date-sheet-ax-l")
        XCTAssertTrue(day.isHittable, "the picked day in view as it opens: \(day.frame)")
        XCTAssertTrue(day.isSelected)
    }

    // MARK: 4. A days goal's planned days from the Day row

    func testDayRowChangesAPlanDay() throws {
        try dayRowChangesAPlanDay(arguments: [], shots: "4-plan-days")
    }

    func testDayRowChangesAPlanDayAtLargeText() throws {
        try dayRowChangesAPlanDay(arguments: largeText, shots: "4-plan-days-ax-l")
    }

    func testDayRowChangesAPlanDayInRetro() throws {
        try dayRowChangesAPlanDay(arguments: [], retro: true, shots: "4-plan-days-retro")
    }

    private func dayRowChangesAPlanDay(arguments: [String], retro: Bool = false, shots: String) throws {
        let app = launch(arguments)
        if retro { choose("Retro", in: app) }
        openCard("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Leo swim mon wed\n")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options: Goal")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 5), "a days goal")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        // Its days, read with its name since cad118d (the mark is text).
        let mark = app.taskName("Leo swim")
        XCTAssertTrue(mark.waitForExistence(timeout: 3))
        XCTAssertEqual(mark.value as? String, "Monday, Wednesday")

        // At large text on an SE the row's top is under the header once the keyboard has gone
        // (the grid kept the note under the task above the keys): scrolled back, as by hand, a
        // little at a time (a long pull past the top closes every card).
        // Under the header the button is still "hittable" to XCUITest, so the header's edge decides.
        let header = app.buttons["Week days"].firstMatch
        for _ in 0..<4 where options.frame.minY < header.frame.maxY + 8 {
            let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            middle.press(forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: 80)))
            Thread.sleep(forTimeInterval: 0.6)
        }
        options.tap()
        let popup = app.popovers.firstMatch.exists ? app.popovers.firstMatch : app.otherElements.containing(.button, identifier: "Any day").firstMatch
        let friday = planDay("Friday", in: app)
        XCTAssertTrue(friday.waitForExistence(timeout: 3))
        if !friday.isHittable { popup.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertFalse(friday.isSelected)
        XCTAssertEqual(friday.value as? String, "Not one of its days")
        XCTAssertEqual(planDay("Monday", in: app).value as? String, "One of its days")
        // Friday into the plan: Monday and Wednesday stay.
        friday.tap()
        let fridayIn = NSPredicate(format: "value == %@", "One of its days")
        XCTAssertEqual(XCTWaiter.wait(for: [expectation(for: fridayIn, evaluatedWith: friday)], timeout: 3), .completed, "Friday added")
        XCTAssertTrue(friday.isSelected)
        XCTAssertTrue(planDay("Monday", in: app).isSelected)
        XCTAssertTrue(planDay("Wednesday", in: app).isSelected)
        XCTAssertFalse(app.buttons["Any day"].firstMatch.isSelected)
        snap("\(shots)-friday-added")
        // Monday out of it.
        planDay("Monday", in: app).tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertFalse(planDay("Monday", in: app).isSelected, "Monday taken off")
        // The last day stays: Wednesday off, then Friday can't go.
        planDay("Wednesday", in: app).tap()
        Thread.sleep(forTimeInterval: 0.6)
        friday.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertTrue(friday.isSelected, "at least one day stays")
        planDay("Tuesday", in: app).tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(shots)-tuesday-friday")
        let done = app.buttons["Done"].firstMatch
        if !done.isHittable { popup.swipeUp(velocity: .slow) }
        done.tap()
        Thread.sleep(forTimeInterval: 0.8)
        // The row says its new days, and its dots outline them.
        let plain = { (text: String?) in text?.replacingOccurrences(of: "\u{202F}", with: " ") }
        XCTAssertEqual(plain(mark.value as? String), "Tuesday, Friday", "the row's days")
        snap("\(shots)-row")
    }
}

extension LargeTextLeftoversUITests {
    /// A weekday of the options' Day row while it changes a goal's days (by its value: the
    /// row's own dots are named for their days too, and today's is a button).
    func planDay(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND (value == %@ OR value == %@)",
                                         name, "One of its days", "Not one of its days")).firstMatch
    }
}

// MARK: - Pixels

/// A screenshot's pixels as RGBA bytes.
private struct Pixels {
    struct Color {
        let r: Int, g: Int, b: Int
        func distance(to other: Color) -> Int { abs(r - other.r) + abs(g - other.g) + abs(b - other.b) }
        var isWhite: Bool { r > 225 && g > 225 && b > 225 }
        /// The color to 16 shades a channel, for counting.
        var bucket: Int { (r / 16) << 8 | (g / 16) << 4 | b / 16 }
    }

    private let data: [UInt8]
    private let width: Int, height: Int

    init(_ image: CGImage) {
        width = image.width
        height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        data = bytes
    }

    func color(x: Int, y: Int) -> Color {
        let x = min(max(x, 0), width - 1), y = min(max(y, 0), height - 1)
        let i = (y * width + x) * 4
        return Color(r: Int(data[i]), g: Int(data[i + 1]), b: Int(data[i + 2]))
    }
}
