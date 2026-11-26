import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-nadia-conflicts"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-02")
    }

    /// Launches with the app's clock on a later day (yyyy-MM-dd), once your goals say it has come.
    func launch(on day: String) {
        app.launchArguments = Self.arguments(on: day)
        app.launch()
    }

    /// A screenshot and the accessibility tree, saved as <name>.png and <name>.txt in the
    /// evidence folder (passed as TEST_RUNNER_SHOT_DIR). Waits a moment for animations.
    func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation
            .write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        try? app.debugDescription
            .write(toFile: "\(shotDir)/\(name).txt", atomically: true, encoding: .utf8)
    }

    /// Taps a system alert's button (notifications, calendar, photos) if one is showing.
    func allowSystemAlert(_ button: String = "Allow") {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let b = springboard.alerts.buttons[button]
        if b.waitForExistence(timeout: 2) { b.tap() }
    }

    /// Types one line at a time, as a person would: one fast typeText with many lines
    /// drops characters in the simulator.
    func typeLines(_ lines: [String], into element: XCUIElement) {
        for line in lines {
            element.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// Closes the tour if it's showing.
    func dismissTour() {
        for label in ["Let's Go!", "Skip"] {
            let b = app.buttons[label]
            if b.waitForExistence(timeout: 2) && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); return }
        }
    }

    /// Taps the first hittable button with this label, if any. Returns whether it tapped.
    @discardableResult
    func tapButton(_ label: String, timeout: TimeInterval = 3) -> Bool {
        let b = app.buttons[label].firstMatch
        if b.waitForExistence(timeout: timeout) && b.isHittable { b.tap(); return true }
        print("REVIEW: no hittable button '\(label)'")
        return false
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Read the tour page by page.
        for i in 1...9 {
            if app.buttons["Let's Go!"].exists && app.buttons["Let's Go!"].isHittable { break }
            var advanced = false
            for label in ["Next", "Continue"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); advanced = true; break }
            }
            if !advanced { app.swipeLeft() }
            snap("00-tour-\(i)")
        }
        dismissTour()
        snap("00-main")
    }

    /// Goal 1, look around: Settings, the day-strip drop-down, then Edit.
    func test01a_lookAround() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        snap("01a-settings")
        app.swipeUp()
        snap("01a-settings-2")
        app.swipeUp()
        snap("01a-settings-3")
        for l in ["Done", "Close"] { if tapButton(l, timeout: 1) { break } }
        Thread.sleep(forTimeInterval: 0.8)
        // The little chevron at the end of the day strip.
        let strip = app.buttons["Week days"]
        if strip.waitForExistence(timeout: 2) {
            strip.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
            snap("01a-dropdown")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap()
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Edit")
        snap("01a-edit")
    }

    /// Goal 1: Edit mode, then Help ("How to Use Tasquel"), read top to bottom.
    func test01b_editAndHelp() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        snap("01b-edit")
        tapButton("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Settings")
        app.swipeUp()
        tapButton("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
        snap("01b-help-0")
        for i in 1...12 {
            app.swipeUp()
            snap("01b-help-\(i)")
        }
    }

    /// Goal 1: create my four spreads as categories.
    func test01d_createSpreads() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        for (i, name) in ["Habits", "Tasks", "Collections", "Future Log"].enumerated() {
            if !app.buttons["Create New Category"].exists { tapButton("Add Category"); Thread.sleep(forTimeInterval: 1) }
            tapButton("Create New Category")
            Thread.sleep(forTimeInterval: 1)
            if i == 0 { snap("01d-create-form") }
            let tf = app.textFields.firstMatch
            if tf.waitForExistence(timeout: 2) {
                tf.tap()
                tf.typeText(name)
                snap("01d-\(i)-typed")
            }
            if app.buttons["Continue"].exists && app.buttons["Continue"].isHittable { app.buttons["Continue"].tap() }
            // Confirm with the sheet's own Add Category button (the bottom bar has one too).
            let adds = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex
            if let b = adds.first(where: { $0.frame.minY < 600 && $0.isEnabled }) { b.tap() } else { print("REVIEW: no sheet Add Category") }
            Thread.sleep(forTimeInterval: 1)
            snap("01d-\(i)-after")
        }
        for l in ["Done"] { tapButton(l, timeout: 1) }
        Thread.sleep(forTimeInterval: 1)
        snap("01d-board-edit")
    }

    /// Goal 1: clear out the starter categories, then open Habits.
    func test01e_clearDefaults() {
        app.launch()
        dismissTour()
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("01e-start")
        if !app.buttons["Done Editing"].exists { tapButton("Edit"); Thread.sleep(forTimeInterval: 1) }
        for name in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            if tapButton("Delete \(name)") {
                Thread.sleep(forTimeInterval: 0.8)
                snap("01e-delete-\(name)")
                // A confirmation, if any.
                for l in ["Delete", "Delete Category", "Remove"] {
                    let b = app.buttons[l].firstMatch
                    if b.exists && b.isHittable { b.tap(); print("REVIEW: confirmed delete with \(l)"); break }
                }
                Thread.sleep(forTimeInterval: 0.8)
            }
        }
        snap("01e-after-deletes")
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        snap("01e-board")
        tapButton("Open Habits, no tasks yet")
        Thread.sleep(forTimeInterval: 1.2)
        snap("01e-habits-open")
    }

    /// Goal 2: first habit, typed my way, with the sparkles.
    func test02a_firstHabit() {
        app.launch()
        dismissTour()
        if !app.buttons["Add task"].exists { tapButton("Open Habits, no tasks yet"); Thread.sleep(forTimeInterval: 1.2) }
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1)
        snap("02a-add-task")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText("Meditate 10 min daily")
        Thread.sleep(forTimeInterval: 0.6)
        snap("02a-typed")
        // The sparkles button, whatever it's called.
        let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'smart' OR label CONTAINS[c] 'sparkle' OR identifier CONTAINS[c] 'sparkle'")).firstMatch
        if sparkle.exists && sparkle.isHittable {
            print("REVIEW: sparkle button label=\(sparkle.label) id=\(sparkle.identifier)")
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3)
            snap("02a-after-sparkles")
        } else {
            print("REVIEW: no sparkles button")
        }
    }

    func smartAdd(_ text: String, shot: String) {
        if !tapButton("Add task") { tapButton("Add Task") }
        Thread.sleep(forTimeInterval: 0.8)
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.5)
        let sparkle = app.buttons["Smart Add"].firstMatch
        if sparkle.exists && sparkle.isHittable { sparkle.tap() } else { print("REVIEW: no Smart Add for \(text)") }
        Thread.sleep(forTimeInterval: 3)
        snap(shot)
    }

    /// Goal 2: the rest of my habits.
    func test02b_restOfHabits() {
        app.launch()
        dismissTour()
        if !app.buttons["Add task"].exists && !app.buttons["Save Goal"].exists {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Habits'")).firstMatch.tap()
            Thread.sleep(forTimeInterval: 1.2)
        }
        snap("02b-start")
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        let habits = [("Run Mon, Wed, Fri", "run"), ("Screen time under 2 hours a day", "screen"),
                      ("Read 20 pages a day", "read"), ("No sugar on weekdays", "sugar")]
        for (text, key) in habits {
            smartAdd(text, shot: "02b-\(key)")
            if app.buttons["Save Goal"].exists && app.buttons["Save Goal"].isHittable {
                app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8)
            }
        }
        if app.keyboards.firstMatch.exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("02b-habits-card")
        app.swipeUp()
        snap("02b-habits-card-2")
    }

    func openCard(_ name: String) {
        Thread.sleep(forTimeInterval: 0.5)
        if app.buttons["Close \(name)"].exists && !app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch.exists { return }
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        if b.waitForExistence(timeout: 3) { b.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: can't open \(name)") }
    }

    func labeled(_ label: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@", label))
    }

    /// Elements with this label on the visible week page (the pager keeps the
    /// neighbouring weeks off to the sides), top to bottom.
    func visible(_ label: String, type: XCUIElement.ElementType = .button) -> [XCUIElement] {
        app.descendants(matching: type).matching(NSPredicate(format: "label == %@", label))
            .allElementsBoundByIndex
            .filter { $0.frame.minX >= 0 && $0.frame.maxX <= 403 && $0.isHittable }
            .sorted { $0.frame.minY < $1.frame.minY }
    }

    /// Scrolls the page content up by about `points` (positive) or down (negative), with a slow drag.
    func scrollBy(_ points: CGFloat) {
        let h = app.frame.height
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: points > 0 ? 0.7 : 0.3))
        let end = start.withOffset(CGVector(dx: 0, dy: -points))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: 300, thenHoldForDuration: 0.3)
        _ = h
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 2: log today's meditation, 12 pages, and Monday's run.
    func test02c_logHabits() {
        app.launch()
        dismissTour()
        openCard("Habits")
        snap("02c-start")
        // Meditation was logged in the first try (10m, done). Read: 12 pages via "Type an amount" (4th row).
        scrollBy(250)
        snap("02c-scrolled")
        let typeAmounts = visible("Type an amount").filter { $0.frame.maxY < 760 }
        print("REVIEW: type-amount buttons on page: \(typeAmounts.count) of \(labeled("Type an amount").count)")
        for e in typeAmounts { print("REVIEW: ta \(e.frame)") }
        // The Read row: the one just under "Today: 0 of 20 pages".
        let readLine = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Today: 0 of 20'")).allElementsBoundByIndex.first { $0.isHittable }
        let target = typeAmounts.first { e in readLine.map { abs(e.frame.minY - $0.frame.maxY) < 40 } ?? false } ?? typeAmounts[min(2, typeAmounts.count - 1)]
        print("REVIEW: tapping type-amount at \(target.frame)")
        target.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("02c-read-type")
        let tf = app.textFields.allElementsBoundByIndex.first { $0.frame.minX >= 0 && $0.frame.maxX <= 403 }
        if let tf = tf {
            tf.typeText("12")
            snap("02c-read-typed")
            var tapped = false
            for l in ["Add", "Done", "Log", "Save", "OK"] {
                if let b = visible(l).first, b.isHittable { b.tap(); tapped = true; print("REVIEW: amount confirmed with \(l)"); break }
            }
            if !tapped { tf.typeText("\n"); print("REVIEW: amount confirmed with return") }
            Thread.sleep(forTimeInterval: 0.8)
        } else { print("REVIEW: no text field after Type an amount") }
        snap("02c-read-logged")
        // Monday's run: the M dot on the Run row (2nd row).
        scrollBy(-250)
        let mondays = visible("Monday").filter { $0.frame.minY > 140 && $0.frame.maxY < 760 }
        print("REVIEW: Monday dots on page: \(mondays.count) of \(labeled("Monday").count)")
        if mondays.count > 1 { mondays[1].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("02c-run-monday")
        if app.keyboards.firstMatch.exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap() }
        snap("02c-card-top")
    }

    /// Goal 2: Monday's run, then how progress shows when the card is closed and in the drop-down.
    func test02d_mondayRunAndOverview() {
        app.launch()
        dismissTour()
        openCard("Habits")
        // Select Monday on the Run row again if needed, then +1.
        let runLine = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Monday:'")).allElementsBoundByIndex.first { $0.isHittable }
        if runLine == nil {
            let mondays = visible("Monday").filter { $0.frame.minY > 140 && $0.frame.maxY < 760 }
            if mondays.count > 1 { mondays[1].tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        snap("02d-monday-selected")
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Monday:'")).allElementsBoundByIndex.first { $0.isHittable }
        if let line = line {
            let add = visible("Add 1").first { $0.frame.minY > line.frame.minY && $0.frame.minY < line.frame.maxY + 40 }
            add?.tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("02d-run-logged")
        // Back to today on the Run row: tap its W.
        let weds = visible("Wednesday").filter { $0.frame.minY > 140 && $0.frame.maxY < 760 }
        if weds.count > 1 { weds[1].tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("02d-run-today")
        tapButton("Close Habits")
        Thread.sleep(forTimeInterval: 1)
        snap("02d-board")
        // The drop-down under the week name, Goals tab.
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("02d-dropdown")
        if tapButton("Goals", timeout: 2) { Thread.sleep(forTimeInterval: 0.8); snap("02d-dropdown-goals") }
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    func closeAll() {
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func dismissKeyboard() {
        if app.keyboards.firstMatch.exists {
            let kb = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
            if kb.exists && kb.isHittable { kb.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
    }

    /// Types lines into a card's add-task field, pressing Return after each.
    func rapidLog(card: String, lines: [String], prefix: String) {
        closeAll()
        openCard(card)
        let add = visible("Add task").first ?? visible("Add Task").first
        add?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let field = app.textFields.allElementsBoundByIndex.first { $0.exists && $0.hasFocus }
            ?? app.textViews.allElementsBoundByIndex.first { $0.exists && $0.hasFocus }
            ?? app.textFields.firstMatch
        for (i, line) in lines.enumerated() {
            field.typeText(line)
            Thread.sleep(forTimeInterval: 0.4)
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 1.0)
            snap("\(prefix)-\(i)")
        }
        dismissKeyboard()
        snap("\(prefix)-card")
    }

    /// Goals 3 and 4: the rapid log into Tasks, the future log into Future Log.
    func test03_rapidAndFutureLog() {
        app.launch()
        dismissTour()
        rapidLog(card: "Tasks", lines: ["Email Prof. Lee", "Laundry", "Lab report due Friday",
                                        "Call grandma Sunday", "Pick up scrubs tomorrow"], prefix: "03")
        rapidLog(card: "Future Log", lines: ["Mom's birthday Jan 14", "Dentist Dec 22", "Conference Feb 3",
                                             "Renew passport by March 31"], prefix: "04")
        closeAll()
        snap("04-board")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("04-dropdown-dates")
        app.swipeUp()
        snap("04-dropdown-dates-2")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Goal 4: the dates weren't read; try Set Date and the sparkles, then tidy up.
    func test04b_futureLogDates() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Future Log")
        snap("04b-start")
        if tapButton("Set Date", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("04b-set-date") }
        for (text, key) in [("Dentist Dec 22", "dentist"), ("Mom's birthday Jan 14", "mom"), ("Conference Feb 3", "conf")] {
            smartAdd(text, shot: "04b-\(key)")
        }
        dismissKeyboard()
        snap("04b-after-smart")
        // Remove the plain, undated copies by swiping.
        for name in ["Dentist Dec 22", "Mom's birthday Jan 14", "Conference Feb 3"] {
            let t = app.staticTexts.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex.first { $0.isHittable }
            guard let row = t else { print("REVIEW: no plain row \(name)"); continue }
            row.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("04b-swiped-\(name.prefix(4))")
            let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.first { $0.isHittable }
            if let del = del { print("REVIEW: delete label \(del.label)"); del.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        snap("04b-card")
    }

    /// Swipes a row (found by its "Complete <name>" button; the last one if several) and taps Delete.
    func swipeDelete(_ name: String, last: Bool = true, shot: String? = nil) {
        let rows = app.buttons.matching(NSPredicate(format: "label == %@", "Complete \(name)")).allElementsBoundByIndex
            .filter { $0.frame.minX >= 0 && $0.frame.maxX <= 403 && $0.frame.minY > 140 && $0.frame.maxY < 760 }
            .sorted { $0.frame.minY < $1.frame.minY }
        guard let row = last ? rows.last : rows.first else { print("REVIEW: no row \(name)"); return }
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 250, dy: row.frame.midY))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: -160, dy: 0)), withVelocity: 600, thenHoldForDuration: 0.1)
        Thread.sleep(forTimeInterval: 0.8)
        if let shot = shot { snap(shot) }
        let del = app.buttons.matching(NSPredicate(format: "label == 'Delete'")).allElementsBoundByIndex.first { $0.isHittable }
        if let del = del { del.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no Delete after swiping \(name)") }
    }

    /// Goal 4: remove the duplicates, then look at a task's options for its calendar.
    func test04c_futureLogOptions() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Future Log")
        snap("04c-open")
        scrollBy(-300)
        snap("04c-start")
        if !app.buttons["Close Future Log"].exists { print("REVIEW: card closed after pull-down"); openCard("Future Log"); snap("04c-reopened") }
        swipeDelete("Dentist Dec 22", shot: "04c-swipe-dentist")
        swipeDelete("Conference Feb 3")
        snap("04c-deduped")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.minY > 140 }.sorted { $0.frame.minY < $1.frame.minY }
        print("REVIEW: options buttons \(opts.count)")
        if opts.count > 1 { opts[1].tap() }   // Dentist Dec 22
        Thread.sleep(forTimeInterval: 1)
        snap("04c-dentist-options")
    }

    /// Opens a task's options popover by the task's name.
    func openOptions(_ name: String) {
        guard let row = app.buttons.matching(NSPredicate(format: "label == %@", "Complete \(name)")).allElementsBoundByIndex
            .first(where: { $0.isHittable && $0.frame.minY > 140 && $0.frame.maxY < 760 }) else { print("REVIEW: no row \(name)"); return }
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
            .first { abs($0.frame.midY - row.frame.midY) < 12 && $0.isHittable }
        opts?.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// Picks a date in the open date picker: moves months forward until the day shows.
    func pickDate(_ dayLabelPart: String, monthsAhead: Int) {
        for _ in 0..<monthsAhead {
            let next = app.buttons["Next Month"].firstMatch
            if next.exists { next.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        let day = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", dayLabelPart)).allElementsBoundByIndex.first { $0.isHittable }
        if let day = day { day.tap(); print("REVIEW: picked \(day.label)") } else { print("REVIEW: no day \(dayLabelPart)") }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 4: give each future-log entry its date with the calendar.
    func test04d_futureLogCalendar() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Future Log")
        openOptions("Dentist Dec 22")
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 1)
        snap("04d-calendar")
        pickDate("December 22", monthsAhead: 0)
        snap("04d-dentist-picked")
    }

    /// Goal 4: dates for all four, Every Year for Mom, then the dentist as an appointment (One-Time).
    func test04e_futureLogAllDates() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Future Log")
        let items: [(String, String, Int, Bool)] = [("Dentist Dec 22", "December 22", 0, false),
                                                    ("Mom's birthday Jan 14", "January 14", 1, true),
                                                    ("Conference Feb 3", "February 3", 2, false),
                                                    ("Renew passport by March 31", "March 31", 3, false)]
        for (name, day, ahead, yearly) in items {
            openOptions(name)
            tapButton("Add a date")
            Thread.sleep(forTimeInterval: 1)
            for _ in 0..<ahead { tapButton("Next month", timeout: 1); Thread.sleep(forTimeInterval: 0.5) }
            let d = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", \(day)")).allElementsBoundByIndex.first { $0.isHittable }
            d?.tap()
            Thread.sleep(forTimeInterval: 0.5)
            if yearly {
                tapButton("Repeat, Never")
                Thread.sleep(forTimeInterval: 0.8)
                snap("04e-repeat-menu")
                let y = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Year'")).allElementsBoundByIndex.first { $0.isHittable }
                y?.tap()
                Thread.sleep(forTimeInterval: 0.6)
            }
            snap("04e-\(name.prefix(5))-set")
            tapButton("Set")
            Thread.sleep(forTimeInterval: 0.8)
            snap("04e-\(name.prefix(5))-after-set")
            if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        snap("04e-card-dated")
        // The dentist is an appointment on that day, not a deadline: make it One-Time.
        openOptions("Dentist Dec 22")
        tapButton("One-Time")
        Thread.sleep(forTimeInterval: 0.8)
        snap("04e-dentist-onetime")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("04e-card-after-onetime")
        closeAll()
        snap("04e-board")
        // Can I see what's coming? The bottom calendar button.
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1)
        snap("04e-go-to-week")
    }

    /// Goal 5: Books to read as a list in Collections.
    func test05a_booksList() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Collections")
        let add = visible("Add task").first
        add?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.typeText("Books to read\n")
        Thread.sleep(forTimeInterval: 1)
        dismissKeyboard()
        snap("05a-added")
        openOptions("Books to read")
        tapButton("List")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05a-list-chosen")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("05a-list")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && (b.label.lowercased().contains("item") || b.label.lowercased().contains("books")) {
            print("REVIEW: btn \(b.label) @ \(b.frame)")
        }
    }

    /// Goal 5: six books, two with links; check two off.
    func test05b_bookItems() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Collections")
        tapButton("Add item to Books to read")
        Thread.sleep(forTimeInterval: 0.8)
        let books = ["The Overstory https://www.example.com/books/overstory", "Piranesi https://www.example.com/books/piranesi",
                     "Circe", "Pachinko", "Klara and the Sun", "The Body Keeps the Score"]
        for (i, b) in books.enumerated() {
            app.typeText(b)
            Thread.sleep(forTimeInterval: 0.4)
            app.typeText("\n")
            Thread.sleep(forTimeInterval: 1.2)
            if i == 0 || i == 1 { snap("05b-item-\(i)") }
        }
        dismissKeyboard()
        snap("05b-items")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 140 && b.frame.maxY < 760 {
            print("REVIEW: btn \(b.label) @ \(Int(b.frame.minY))")
        }
        for name in ["Circe", "Pachinko"] {
            let c = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND (label BEGINSWITH 'Check' OR label BEGINSWITH 'Complete' OR label BEGINSWITH 'Tick')", name)).allElementsBoundByIndex.first { $0.isHittable }
            if let c = c { c.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no checkbox for \(name)") }
        }
        snap("05b-checked")
    }

    /// Goal 5: check off Pachinko too, Body Keeps the Score to the top, collapse, then Gift ideas.
    func test05c_booksTidy() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Collections")
        snap("05c-start")
        for name in ["Circe", "Pachinko"] {
            let c = app.buttons.matching(NSPredicate(format: "label == %@", "Complete \(name)")).allElementsBoundByIndex.first { $0.isHittable }
            if let c = c { c.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no unchecked box for \(name)") }
        }
        snap("05c-checked")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 300 && b.frame.maxY < 760 {
            print("REVIEW: btn \(b.label) @ \(Int(b.frame.minY))")
        }
        // Move The Body Keeps the Score to the top: hold it and drag above The Overstory.
        let body = app.staticTexts["The Body Keeps the Score"].firstMatch
        let top = app.staticTexts["The Overstory"].firstMatch
        if body.exists && top.exists && body.isHittable {
            let from = body.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let to = top.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -0.4))
            from.press(forDuration: 0.8, thenDragTo: to, withVelocity: 150, thenHoldForDuration: 0.6)
            Thread.sleep(forTimeInterval: 1)
        } else { print("REVIEW: body/top not hittable") }
        snap("05c-moved")
        tapButton("Collapse list")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05c-collapsed")
        // Gift ideas, a second list in the same card.
        visible("Add task").first?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.typeText("Gift ideas\n")
        Thread.sleep(forTimeInterval: 1)
        dismissKeyboard()
        openOptions("Gift ideas")
        tapButton("List")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Add item to Gift ideas")
        Thread.sleep(forTimeInterval: 0.8)
        for g in ["Scarf for Mom", "Board game for Sam"] { app.typeText(g); Thread.sleep(forTimeInterval: 0.4); app.typeText("\n"); Thread.sleep(forTimeInterval: 1) }
        dismissKeyboard()
        snap("05c-gifts")
        closeAll()
        snap("05c-board")
    }

    /// Goal 5 (move to top, 2nd and 3rd tries) and goal 6 (Sunday weeks, Retro).
    func test06_reorderSundayRetro() {
        app.launch()
        dismissTour()
        closeAll()
        openCard("Collections")
        let expand = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Expand'")).allElementsBoundByIndex.first { $0.isHittable }
        expand?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Edit Collections")
        Thread.sleep(forTimeInterval: 1)
        snap("06a-card-edit")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 140 && b.frame.maxY < 760 {
            print("REVIEW: btn \(b.label) id=\(b.identifier) @ \(Int(b.frame.minX)),\(Int(b.frame.minY))")
        }
        // A handle on the Body Keeps the Score row, if any; else drag the row itself.
        let body = app.staticTexts["The Body Keeps the Score"].firstMatch
        let top = app.staticTexts["The Overstory"].firstMatch
        let handle = app.buttons.matching(NSPredicate(format: "label CONTAINS 'The Body Keeps the Score' AND (label CONTAINS[c] 'move' OR label CONTAINS[c] 'reorder' OR label CONTAINS[c] 'drag')")).allElementsBoundByIndex.first { $0.isHittable }
        if body.exists && top.exists {
            let fromEl: XCUIElement = handle ?? body
            let from = fromEl.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let to = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: fromEl.frame.midX, dy: top.frame.minY - 8))
            from.press(forDuration: 1.0, thenDragTo: to, withVelocity: 120, thenHoldForDuration: 0.8)
            Thread.sleep(forTimeInterval: 1)
        }
        snap("06a-after-drag")
        for l in ["Done Editing", "Done"] { if tapButton(l, timeout: 1) { break } }
        Thread.sleep(forTimeInterval: 0.8)
        snap("06a-after-edit")
        closeAll()
        // Goal 6: Sunday, then Retro.
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Sunday")
        Thread.sleep(forTimeInterval: 0.8)
        snap("06b-sunday")
        tapButton("Retro")
        Thread.sleep(forTimeInterval: 1.5)
        snap("06b-retro-settings")
        allowSystemAlert("OK")
        for l in ["Done"] { tapButton(l, timeout: 2) }
        Thread.sleep(forTimeInterval: 1.2)
        snap("06c-board-retro")
        openCard("Habits")
        snap("06c-habits-retro")
        closeAll()
        openCard("Future Log")
        snap("06c-future-retro")
        closeAll()
        openCard("Collections")
        snap("06c-collections-retro")
        closeAll()
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("06c-dropdown-retro")
        app.buttons["Week days"].tap()
    }

    /// Goal 7: Saturday, the migration ritual.
    func test07_saturdayMigration() {
        launch(on: "2026-12-05")
        dismissTour()
        Thread.sleep(forTimeInterval: 1)
        snap("07a-board")
        closeAll()
        openCard("Tasks")
        snap("07a-tasks")
        // Laundry: cross it out (delete).
        swipeDelete("Laundry", last: false, shot: "07b-laundry-swiped")
        snap("07b-laundry-gone")
        // Lab report: move it to Wednesday, Dec 9.
        let cd = app.buttons.matching(NSPredicate(format: "label == 'Change date of Lab report'")).allElementsBoundByIndex.first { $0.isHittable }
        cd?.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("07c-lab-calendar")
        let d9 = app.buttons.matching(NSPredicate(format: "label ENDSWITH ', December 9'")).allElementsBoundByIndex.first { $0.isHittable }
        d9?.tap()
        Thread.sleep(forTimeInterval: 0.5)
        snap("07c-lab-dec9")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1)
        // Pick up scrubs: carry it.
        openOptions("Pick up scrubs")
        snap("07d-scrubs-options")
        tapButton("Carry Over")
        Thread.sleep(forTimeInterval: 0.6)
        snap("07d-scrubs-carry")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("07e-tasks-after")
        closeAll()
        openCard("Habits")
        snap("07f-habits")
        scrollBy(300)
        snap("07f-habits-2")
        closeAll()
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("07g-dropdown")
        tapButton("Carry Over", timeout: 2)
        Thread.sleep(forTimeInterval: 0.6)
        snap("07g-dropdown-carry")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        // Where did Call grandma and the dentist go? Peek at next week, then Dec 20.
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07h-next-week")
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1)
        let w20 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Week of December 20'")).firstMatch
        if w20.exists { w20.tap(); tapButton("Go"); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no week of Dec 20 row") }
        snap("07h-week-dec20")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Goal 8: Sunday, a new week. First open, the review, then the board.
    func test08_sundayNewWeek() {
        launch(on: "2026-12-06")
        Thread.sleep(forTimeInterval: 2)
        snap("08a-open")
        if !app.buttons["Left Behind"].exists {
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 1)
            app.swipeUp()
            snap("08c-dropdown-bottom")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).allElementsBoundByIndex.first { $0.isHittable }
            lw?.tap()
            Thread.sleep(forTimeInterval: 1)
        }
        for tab in ["Goals", "Left Behind", "Done"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last { $0.isHittable }
            b?.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("08a-review-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
        tapButton("Close")
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["Week days"].value as? String == "Open" { app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("08b-board")
        closeAll()
        openCard("Tasks")
        snap("08b-tasks")
        closeAll()
        openCard("Habits")
        snap("08b-habits")
        closeAll()
        openCard("Future Log")
        snap("08b-future")
        closeAll()
    }

    /// Goal 9: new routines, and the run logged on the wrong day last week.
    func test09_routinesAndRunFix() {
        launch(on: "2026-12-06")
        dismissTour()
        for l in ["Done", "Close"] { if tapButton(l, timeout: 1) { break } }
        closeAll()
        openCard("Tasks")
        visible("Add task").first?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        smartAdd("Laundry every other Sunday", shot: "09a-laundry")
        smartAdd("Water plants every 2 weeks", shot: "09a-plants")
        dismissKeyboard()
        snap("09a-tasks")
        openOptions("Laundry")
        snap("09a-laundry-options")
        tapButton("Done", timeout: 1)
        closeAll()
        // Last week: the run on Monday vs Tuesday.
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Habits")
        snap("09b-last-week-habits")
        let tues = visible("Tuesday").filter { $0.frame.minY > 140 && $0.frame.maxY < 760 }
        if tues.count > 1 { tues[1].tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09b-tuesday-tapped")
        let mons = visible("Monday").filter { $0.frame.minY > 140 && $0.frame.maxY < 760 }
        if mons.count > 1 { mons[1].tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09b-monday-tapped")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Goal 10: delete a habit by accident, get it back, then a normal morning.
    func test10_undoHabitDelete() {
        launch(on: "2026-12-06")
        dismissTour()
        for l in ["Done", "Close"] { if tapButton(l, timeout: 1) { break } }
        closeAll()
        openCard("Habits")
        scrollBy(250)
        let row = app.staticTexts["No sugar"].firstMatch
        if row.exists && row.isHittable {
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 250, dy: row.frame.midY))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: -160, dy: 0)), withVelocity: 600, thenHoldForDuration: 0.1)
            Thread.sleep(forTimeInterval: 0.8)
            snap("10a-swiped")
            let del = app.buttons.matching(NSPredicate(format: "label == 'Delete'")).allElementsBoundByIndex.first { $0.isHittable }
            del?.tap()
            Thread.sleep(forTimeInterval: 0.6)
        } else { print("REVIEW: No sugar row not hittable") }
        snap("10a-deleted")
        let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).allElementsBoundByIndex.first { $0.isHittable }
        if let undo = undo { print("REVIEW: undo label \(undo.label)"); undo.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no Undo visible") }
        snap("10b-undone")
        closeAll()
        snap("10c-morning-board")
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1.2)
        snap("10c-morning-all-open")
        app.swipeUp()
        snap("10c-morning-all-open-2")
        app.swipeUp()
        snap("10c-morning-all-open-3")
    }

    /// Goal 1: try Add Category; then read the other Help tabs.
    func test01c_addCategoryAndHelpTabs() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        snap("01c-add-category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 2) {
            tf.tap()
            tf.typeText("Habits")
            snap("01c-add-category-typed")
        }
        // Leave without saving for now.
        for l in ["Cancel", "Close"] { if tapButton(l, timeout: 1) { break } }
        Thread.sleep(forTimeInterval: 0.8)
        snap("01c-after-cancel")
        tapButton("Done Editing", timeout: 2)
        tapButton("Settings")
        app.swipeUp()
        tapButton("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
        for tab in ["Weeks", "Cards", "Tasks", "Types", "Modes", "Dates", "Lists", "Goals", "Settings"] {
            let b = app.buttons[tab].firstMatch
            if !b.exists { continue }
            if !b.isHittable { app.buttons["Dates"].firstMatch.swipeLeft() }
            if !b.isHittable { continue }
            b.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("01c-help-\(tab)-0")
            for i in 1...4 { app.swipeUp(); snap("01c-help-\(tab)-\(i)") }
        }
    }
}
