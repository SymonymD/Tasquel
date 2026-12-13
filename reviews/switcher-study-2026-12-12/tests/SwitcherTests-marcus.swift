import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-marcus-1212"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-16")
    }

    /// Launches with the app's clock on a later day (yyyy-MM-dd), once your goals say it has
    /// come. The data stays the same, as on a real phone. Never go back to an earlier day.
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

    /// Taps a system alert's button (notifications, calendar, photos, paste) if one is showing.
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
        print("STUDY: no hittable button '\(label)'")
        return false
    }

    /// The last hittable button with this label (sheets sit on top, so later matches win).
    func hittableButton(_ label: String) -> XCUIElement? {
        let all = app.buttons.matching(identifier: label).allElementsBoundByIndex
        for b in all.reversed() where b.exists && b.isHittable { return b }
        let byLabel = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        for b in byLabel.reversed() where b.exists && b.isHittable { return b }
        return nil
    }

    /// Taps at an element's centre, for one that's on screen but not "hittable".
    func tapCenter(_ e: XCUIElement) {
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    /// Goal 1: look around. Skip the tour, look at the main screen, Edit, open a card.
    func test01_lookAround() {
        app.launch()
        tapButton("Skip")
        snap("01a-main")
        // Edit mode: maybe where categories are added/renamed
        if tapButton("Edit") {
            snap("01b-edit")
            if !tapButton("Done") { tapButton("Edit") }
            snap("01b2-after-edit")
        }
        // open the Work card
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        snap("01c-work-open")
        // long press a card (Errands) for a menu
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if errands.waitForExistence(timeout: 2) && errands.isHittable {
            errands.press(forDuration: 1.2)
            snap("01d-errands-longpress")
        }
    }

    /// Adds a category through Edit ▸ +, typing its name. Returns after trying to save.
    func addCategory(_ name: String, shot: String) {
        let plus = app.buttons["Add Category"]
        guard plus.waitForExistence(timeout: 3) else { print("STUDY: no Add Category"); return }
        plus.tap()
        snap("\(shot)-sheet")
        let create = app.buttons["Create New Category"]
        if create.waitForExistence(timeout: 3) { create.tap() }
        snap("\(shot)-create")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText(name)
            snap("\(shot)-typed")
            for label in ["Add", "Save", "Done", "Create"] {
                if let b = hittableButton(label) { b.tap(); print("STUDY: tapped \(label)"); break }
            }
        } else { print("STUDY: no text field in Add Category") }
        snap("\(shot)-after")
    }

    /// Goal 1: set up Work, Personal and Side Project; remove the other starter cards.
    func test02_setupCategories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        addCategory("Personal", shot: "02a-personal")
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        addCategory("Side Project", shot: "02b-sideproject")
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        // delete Errands to see what deleting asks
        if tapButton("Delete Errands") {
            snap("02c-delete-errands")
            for label in ["Delete", "Delete Category", "Remove"] {
                if let b = hittableButton(label) { b.tap(); print("STUDY: confirmed \(label)"); break }
            }
            snap("02c2-after-delete")
        }
    }

    /// Goal 1 end + goal 2 start: remove the other starter cards, open Work, type the first line.
    func test03_cleanupAndFirstAdd() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        for name in ["Fitness", "Study", "Appointments"] {
            if tapButton("Delete \(name)") {
                if let b = hittableButton("Delete Category") { b.tap() }
                Thread.sleep(forTimeInterval: 0.6)
            }
        }
        snap("03a-deleted-starters")
        if let d = hittableButton("Done Editing") { d.tap() }
        snap("03b-three-cards")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.waitForExistence(timeout: 3) { work.tap() }
        snap("03c-work-open")
        // where do I type? try a text field or text view
        let tv = app.textViews.firstMatch
        let tf = app.textFields.firstMatch
        let field: XCUIElement? = tv.waitForExistence(timeout: 2) ? tv : (tf.waitForExistence(timeout: 2) ? tf : nil)
        if let field = field {
            field.tap()
            snap("03d-field-tapped")
            field.typeText("1:1 with Priya every other Tuesday 2pm")
            snap("03e-typed")
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 3)
            snap("03f-after-return")
        } else { print("STUDY: no field in open Work card") }
    }

    /// The field the keyboard is typing into, if any; else the first text view or field.
    func typingField() -> XCUIElement? {
        let focused = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if focused.exists { return focused }
        let tv = app.textViews.firstMatch
        if tv.exists { return tv }
        let tf = app.textFields.firstMatch
        if tf.exists { return tf }
        return nil
    }

    /// Opens a card by name (if closed) and types each line, Return after each, one snap per line.
    func quickAdd(card: String, lines: [String], shot: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card)")).firstMatch
        if open.waitForExistence(timeout: 2) && open.isHittable { open.tap(); Thread.sleep(forTimeInterval: 0.8) }
        for (i, line) in lines.enumerated() {
            if app.keyboards.count == 0 {
                if let add = hittableButton("Add task") ?? hittableButton("Add Task") { add.tap() }
                Thread.sleep(forTimeInterval: 0.6)
            }
            guard let field = typingField() else { print("STUDY: no field for '\(line)'"); snap("\(shot)-\(i)-nofield"); continue }
            if app.keyboards.count == 0 { field.tap() }
            field.typeText(line)
            snap("\(shot)-\(i)-typed")
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 3.0)
            snap("\(shot)-\(i)-added")
        }
    }

    /// Goal 2: Todoist-style quick add, one line at a time.
    func test04_quickAddWork() {
        app.launch()
        dismissTour()
        quickAdd(card: "Work", lines: ["1:1 with Priya every other Tuesday 2pm",
                                       "Team retro every 2nd and 4th Thursday",
                                       "Expense report every 2 weeks Friday",
                                       "Review OKRs every 3 months starting Jan 5"], shot: "04a-work")
    }

    /// Goal 2 cont.: the OKR hide question (if back), Personal lines, then look at the expense report.
    func test05_quickAddPersonal() {
        app.launch()
        dismissTour()
        snap("05a-relaunch")
        if app.alerts.firstMatch.waitForExistence(timeout: 2) {
            if let b = hittableButton("1 Week Before") { b.tap() }
            snap("05a2-okr-hidden")
        }
        // close Work if it's open, so Personal is reachable
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        quickAdd(card: "Personal", lines: ["Water plants every 4 days", "Call mom Sunday"], shot: "05b-personal")
        // dismiss any "moved" note
        if let ok = hittableButton("OK") { ok.tap() }
        if app.keyboards.count > 0 { app.buttons["Close Personal"].firstMatch.tap() }
        snap("05c-after-personal")
        // look at the Team retro's options button
        if let c = hittableButton("Close Personal") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.waitForExistence(timeout: 2) && work.isHittable { work.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("05d-work")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' AND label CONTAINS 'Thursday'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap(); snap("05e-retro-options") }
    }

    /// Taps near the top of the screen, outside any popover, to close it.
    func tapOutside() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.035)).tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 3: find an Upcoming-like view. Try the calendar button, the day strip's chevron, next weeks.
    func test06_upcoming() {
        app.launch()
        dismissTour()
        snap("06a-start")
        if tapButton("Go to week") { snap("06b-go-to-week"); print(app.debugDescription) }
        tapOutside()
        if let x = hittableButton("Close") ?? hittableButton("Done") { x.tap() }
        snap("06c-after-calendar")
        let strip = app.buttons["Week days"]
        if strip.waitForExistence(timeout: 2) {
            app.images["Go Down"].firstMatch.exists ? tapCenter(app.images["Go Down"].firstMatch) : strip.tap()
            snap("06d-strip-chevron")
        }
    }

    /// Prints the label and full value of every button whose label matches, for the report.
    func dumpValues(_ format: String, _ tag: String) {
        for b in app.buttons.matching(NSPredicate(format: format)).allElementsBoundByIndex where b.exists {
            print("STUDY \(tag): \(b.label) = \(String(describing: b.value ?? ""))")
        }
    }

    /// Goal 3 cont.: the week panel's Later tab, then the Go to Week calendar in full.
    func test07_upcomingMore() {
        app.launch()
        dismissTour()
        tapCenter(app.images["Go Down"].firstMatch)
        if tapButton("Later") { snap("07a-later"); dumpValues("label != ''", "later") }
        if tapButton("Once") || tapButton("One-Time") { snap("07b-once") }
        tapCenter(app.images["Go Down"].firstMatch.exists ? app.images["Go Down"].firstMatch : app.images["Go Up"].firstMatch)
        snap("07c-panel-closed")
        if tapButton("Go to week") {
            dumpValues("label BEGINSWITH 'Week of' OR identifier BEGINSWITH 'Calendar chip'", "cal")
            let w28 = app.buttons["Week of December 28, 2026"].firstMatch
            if w28.exists { w28.tap(); snap("07d-cal-dec28"); dumpValues("identifier BEGINSWITH 'Calendar chip'", "chip28") }
            app.swipeUp()
            snap("07e-cal-jan")
            dumpValues("label BEGINSWITH 'Week of' OR identifier BEGINSWITH 'Calendar chip'", "cal2")
            let w4 = app.buttons["Week of January 4, 2027"].firstMatch
            if w4.exists { w4.tap(); snap("07f-cal-jan4"); dumpValues("identifier BEGINSWITH 'Calendar chip'", "chipJan4") }
            let w28b = app.buttons["Week of December 28, 2026"].firstMatch
            if w28b.exists && w28b.isHittable { w28b.tap() }
            if tapButton("Go") { snap("07g-week-dec28") }
        }
    }

    /// Prints every task row's text and value (date, repeat, countdown) on screen.
    func dumpTasks(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            let v = String(describing: t.value ?? "")
            if !v.isEmpty && v != "nil" && v != "Optional(nil)" { print("STUDY \(tag) text: \(t.label) = \(v)") }
        }
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete' OR label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change'")).allElementsBoundByIndex where b.exists {
            print("STUDY \(tag) btn: \(b.label) = \(String(describing: b.value ?? ""))")
        }
    }

    /// Opens a card on the current week, snaps it, dumps its rows, closes it.
    func inspectCard(_ card: String, shot: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card)")).firstMatch
        guard open.waitForExistence(timeout: 2) else { print("STUDY: no card \(card)"); return }
        if open.isHittable { open.tap() } else { tapCenter(open) }
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot)
        dumpTasks(shot)
        if let c = hittableButton("Close \(card)") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Goal 3 cont.: look inside next week and the week after.
    func test08_nextWeeks() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        snap("08a-week-dec21")
        inspectCard("Work", shot: "08b-dec21-work")
        inspectCard("Personal", shot: "08c-dec21-personal")
        tapButton("Next week")
        snap("08d-week-dec28")
        inspectCard("Work", shot: "08e-dec28-work")
        inspectCard("Personal", shot: "08f-dec28-personal")
        tapButton("Back to This Week")
        snap("08g-back-home")
    }

    func openCard(_ card: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card)")).firstMatch
        if open.waitForExistence(timeout: 2) { if open.isHittable { open.tap() } else { tapCenter(open) } }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func taskOptions(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' AND label CONTAINS %@", text)).firstMatch
    }

    /// Goal 3 fix: the expense report should be on Fridays. Then look for a way to hide the OKR review.
    func test09_fixExpenseAndOKR() {
        app.launch()
        dismissTour()
        tapButton("Next week"); tapButton("Next week")
        openCard("Work")
        let opts = taskOptions(containing: "One-Time")
        if opts.waitForExistence(timeout: 2) {
            opts.tap()
            snap("09a-expense-options")
            if tapButton("Friday") { snap("09b-expense-friday") }
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("every") || t.label.contains("Fri")) { print("STUDY summary: \(t.label)") }
            if let d = hittableButton("Done") { d.tap() }
            Thread.sleep(forTimeInterval: 1.5)
            snap("09c-expense-after")
            dumpTasks("09c")
        }
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 0.8)
        snap("09d-home")
        openCard("Work")
        let okr = taskOptions(containing: "3 months")
        if okr.waitForExistence(timeout: 2) {
            okr.tap()
            snap("09e-okr-options")
            tapOutside()
        }
        // long-press the OKR row for a menu
        let row = app.staticTexts["Review OKRs"].firstMatch
        if row.waitForExistence(timeout: 2) {
            row.press(forDuration: 1.2)
            snap("09f-okr-longpress")
            print(app.debugDescription)
        }
    }

    /// Taps the open popover's Done button (the last hittable "Done").
    func popDone() {
        if let d = hittableButton("Done") { d.tap() } else {
            let all = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex
            if let d = all.last, d.exists { tapCenter(d) }
        }
        Thread.sleep(forTimeInterval: 1.0)
    }

    /// Undo my slip (OKR became a List), look for hide in its date; make the expense report every 2 weeks again.
    func test10_repairs() {
        app.launch()
        dismissTour()
        openCard("Work")
        let okr = taskOptions(containing: "3 months")
        if okr.waitForExistence(timeout: 2) {
            okr.tap()
            tapButton("Checkbox")
            snap("10a-okr-checkbox")
            popDone()
        }
        let change = app.buttons["Change date of Review OKRs"]
        if change.waitForExistence(timeout: 2) {
            change.tap()
            snap("10b-okr-change-date")
            print(app.debugDescription)
            popDone()
        }
        snap("10c-work")
        dumpTasks("10c")
        if let c = hittableButton("Close Work") { c.tap() }
        tapButton("Next week"); tapButton("Next week")
        openCard("Work")
        let exp = taskOptions(containing: "One-Time")
        if exp.waitForExistence(timeout: 2) {
            exp.tap()
            let weekly = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'weekly' OR label CONTAINS[c] 'repeat'")).firstMatch
            if weekly.waitForExistence(timeout: 2) {
                print("STUDY weekly chip: \(weekly.label)")
                weekly.tap()
                snap("10d-expense-weekly-tap")
                print(app.debugDescription)
            }
        }
    }

    /// Goal 3 fix, try 2: the expense report's date picker: Fri Jan 1, every 2 weeks.
    func test11_expenseViaDate() {
        app.launch()
        dismissTour()
        tapButton("Next week"); tapButton("Next week")
        openCard("Work")
        let change = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change' AND label CONTAINS 'Expense report'")).firstMatch
        guard change.waitForExistence(timeout: 2) else { print("STUDY: no change date for expense"); snap("11-none"); return }
        change.tap()
        snap("11a-expense-day-picker")
        let fri = app.buttons["Friday, January 1"].firstMatch
        if fri.waitForExistence(timeout: 2) { fri.tap(); snap("11b-jan1") } else { print(app.debugDescription) }
        let rep = app.buttons["Repeat"].firstMatch
        if rep.waitForExistence(timeout: 2) {
            rep.tap()
            snap("11c-repeat-menu")
            for b in app.buttons.allElementsBoundByIndex where b.exists && (b.label.contains("Week") || b.label.contains("Every") || b.label.contains("Month") || b.label.contains("Never")) { print("STUDY menu: \(b.label)") }
            let two = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '2 weeks'")).firstMatch
            if two.waitForExistence(timeout: 2) { two.tap(); snap("11d-2weeks") }
        }
        if tapButton("Set") { Thread.sleep(forTimeInterval: 1.2) }
        snap("11e-after-set")
        dumpTasks("11e")
        if let ok = hittableButton("OK") { ok.tap() }
    }

    /// Goal 3 fix, try 3: the Weekly chip's menu, slowly.
    func test12_expenseRepeatMenu() {
        app.launch()
        dismissTour()
        tapButton("Next week"); tapButton("Next week")
        openCard("Work")
        let change = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change' AND label CONTAINS 'Expense report'")).firstMatch
        guard change.waitForExistence(timeout: 2) else { snap("12-none"); return }
        change.tap()
        let rep = app.buttons["Repeat"].firstMatch
        if rep.waitForExistence(timeout: 2) {
            rep.tap()
            Thread.sleep(forTimeInterval: 1.2)
            let two = app.buttons["Every 2 Weeks"].firstMatch
            if two.waitForExistence(timeout: 3) {
                Thread.sleep(forTimeInterval: 0.8)
                two.tap()
                Thread.sleep(forTimeInterval: 1.0)
                snap("12a-2weeks")
                print("STUDY repeat now: \(String(describing: app.buttons["Repeat"].firstMatch.value ?? ""))")
                for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("every") || t.label.contains("week") || t.label.contains("Fri")) { print("STUDY summary: \(t.label)") }
            }
        }
        popDone()
        snap("12b-after-done")
        dumpTasks("12b")
        // where is it now? this week and next
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Go to week")
        dumpValues("label BEGINSWITH 'Week of'", "cal12")
        if let x = hittableButton("Close") { x.tap() }
    }

    func printButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.isHittable { print("STUDY \(tag) button: \(b.label) [\(b.identifier)]") }
    }

    /// Goal 4 (Thursday Dec 17): skip the Dec 24 retro, tick off today's things, peek at reordering.
    func test13_thursday() {
        launch(on: "2026-12-17")
        dismissTour()
        snap("13a-thursday-home")
        openCard("Work")
        snap("13b-work")
        let retro = app.staticTexts["Team retro Thursday"].firstMatch
        if retro.waitForExistence(timeout: 2) {
            retro.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("13c-retro-swiped")
            printButtons("swipe")
            if let skip = hittableButton("Skip") ?? app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Skip'")).allElementsBoundByIndex.first(where: { $0.isHittable }) {
                print("STUDY tapping \(skip.label)")
                skip.tap()
                Thread.sleep(forTimeInterval: 1.0)
                snap("13d-retro-skipped")
                printButtons("afterskip")
                dumpTasks("13d")
            }
        }
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        openCard("Personal")
        for name in ["Water plants", "Call mom"] {
            let b = app.buttons["Complete \(name)"].firstMatch
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 1.5); snap("13e-ticked-\(name.replacingOccurrences(of: " ", with: "-"))") }
        }
        dumpTasks("13e")
        if let c = hittableButton("Close Personal") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("13f-home-after")
    }

    func skipButton() -> XCUIElement? {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Skip' OR identifier CONTAINS[c] 'skip'")).allElementsBoundByIndex.first(where: { $0.exists && $0.isHittable })
    }

    /// Goal 4 cont.: skip tries 2 and 3 (next week's row; the date picker), then Edit Work for reordering.
    func test14_skipAndReorder() {
        launch(on: "2026-12-17")
        dismissTour()
        tapButton("Next week")
        openCard("Work")
        snap("14a-dec21-work")
        let retro = app.staticTexts["Team retro Thursday"].firstMatch
        if retro.waitForExistence(timeout: 2) {
            retro.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("14b-dec21-retro-swiped")
            printButtons("swipe21")
            if let s = skipButton() {
                print("STUDY tapping \(s.label)")
                s.tap(); Thread.sleep(forTimeInterval: 1.0)
                snap("14c-skipped"); printButtons("afterskip"); dumpTasks("14c")
                if let ok = hittableButton("OK") { ok.tap() }
            } else {
                retro.swipeRight()
                let ch = app.buttons["Change date of Team retro Thursday"].firstMatch
                if ch.waitForExistence(timeout: 2) { ch.tap(); snap("14c-retro-date"); printButtons("retrodate"); if let c = hittableButton("Cancel") { c.tap() } }
            }
        }
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Work")
        if tapButton("Edit Work") { snap("14d-edit-work"); printButtons("editwork") }
    }

    /// Goal 4 cont.: drag the 1:1 to the top in Edit Work; then Help for skipping (3 tries failed).
    func test15_reorderAndHelp() {
        launch(on: "2026-12-17")
        dismissTour()
        openCard("Work")
        if tapButton("Edit Work") {
            Thread.sleep(forTimeInterval: 0.8)
            let pin = app.buttons["Pin 1:1 with Priya"].firstMatch
            let topPin = app.buttons["Pin Review OKRs"].firstMatch
            if pin.exists && topPin.exists {
                let y1 = pin.frame.midY, y0 = topPin.frame.midY
                let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 348, dy: y1))
                let end = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 348, dy: y0 - 18))
                start.press(forDuration: 0.8, thenDragTo: end)
                Thread.sleep(forTimeInterval: 1.0)
            }
            snap("15a-dragged")
            if let d = hittableButton("Done editing Work") { d.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("15b-reordered")
            dumpTasks("15b")
        }
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        if tapButton("Settings") {
            snap("15c-settings")
            printButtons("settings")
            let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'help'")).firstMatch
            if help.waitForExistence(timeout: 2) {
                if !help.isHittable { app.swipeUp() }
                help.tap()
                Thread.sleep(forTimeInterval: 1.0)
                snap("15d-help")
                printButtons("help")
                let sf = app.searchFields.firstMatch
                if sf.waitForExistence(timeout: 2) { sf.tap(); sf.typeText("skip"); Thread.sleep(forTimeInterval: 1.0); snap("15e-help-skip") }
            } else { print("STUDY: no Help in Settings") }
        }
    }

    /// Help, opened after three failed tries at skipping one retro.
    func test16_help() {
        launch(on: "2026-12-17")
        dismissTour()
        tapButton("Settings")
        var help: XCUIElement? = nil
        for i in 0..<6 {
            let h = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'help' OR label CONTAINS[c] 'how'")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.identifier != "Reminders Help" })
            if let h = h { help = h; break }
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.5)
            if i == 2 { snap("16a-settings-lower") ; printButtons("settings2") }
        }
        snap("16b-settings-bottom")
        printButtons("settings3")
        guard let h = help else { print("STUDY: Help not found"); return }
        print("STUDY help button: \(h.label)")
        h.tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("16c-help")
        printButtons("help")
        let sf = app.searchFields.firstMatch
        if sf.waitForExistence(timeout: 2) {
            sf.tap(); sf.typeText("skip"); Thread.sleep(forTimeInterval: 1.0)
            snap("16d-help-skip")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.lowercased().contains("skip") { print("STUDY helptext: \(t.label)") }
            printButtons("helpskip")
        } else {
            for t in app.staticTexts.allElementsBoundByIndex where t.exists { print("STUDY helpall: \(t.label)") }
        }
    }

    /// Help search for "skip".
    func test17_helpSearch() {
        launch(on: "2026-12-17")
        dismissTour()
        tapButton("Settings")
        for _ in 0..<5 {
            if app.buttons["How to Use Tasquel"].firstMatch.isHittable { break }
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.4)
        }
        tapButton("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1.0)
        if tapButton("Search Help") {
            Thread.sleep(forTimeInterval: 0.8)
            snap("17a-help-search")
            if let f = typingField() {
                f.typeText("skip")
                Thread.sleep(forTimeInterval: 1.2)
                snap("17b-help-skip")
                for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 100 { print("STUDY helpskip: \(t.label)") }
            }
        }
    }

    /// Goal 4: move the retro's date to Jan 14 (Skip is only for Repeating tasks). Goal 5: delete + undo the expense report.
    func test18_retroDateAndUndo() {
        launch(on: "2026-12-17")
        dismissTour()
        openCard("Work")
        let ch = app.buttons["Change date of Team retro Thursday"].firstMatch
        if ch.waitForExistence(timeout: 2) {
            ch.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("18a-retro-picker")
            var jan14 = app.buttons["Thursday, January 14"].firstMatch
            if !jan14.exists {
                let nextMonth = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'month' AND NOT (label CONTAINS[c] 'every')")).allElementsBoundByIndex.filter { $0.isHittable }
                for b in nextMonth { print("STUDY month btn: \(b.label)") }
                if let n = nextMonth.first(where: { $0.label.lowercased().contains("next") }) { n.tap(); Thread.sleep(forTimeInterval: 0.6) }
                jan14 = app.buttons["Thursday, January 14"].firstMatch
            }
            if jan14.waitForExistence(timeout: 2) {
                jan14.tap(); Thread.sleep(forTimeInterval: 0.6)
                snap("18b-jan14-picked")
                for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("then") || t.label.contains("Jan")) { print("STUDY picker summary: \(t.label)") }
                print("STUDY repeat value: \(String(describing: app.buttons["Repeat"].firstMatch.value ?? ""))")
                tapButton("Set")
                Thread.sleep(forTimeInterval: 1.5)
            } else { printButtons("picker") }
            snap("18c-after-set")
            printButtons("afterset")
            dumpTasks("18c")
            if let ok = hittableButton("OK") { ok.tap() }
        }
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        if tapButton("Go to week") {
            dumpValues("label BEGINSWITH 'Week of'", "cal18")
            if let x = hittableButton("Close") { x.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        // Goal 5
        tapButton("Next week"); tapButton("Next week")
        openCard("Work")
        let exp = app.staticTexts["Expense report"].firstMatch
        if exp.waitForExistence(timeout: 2) {
            exp.swipeLeft(); Thread.sleep(forTimeInterval: 0.6)
            if let t = hittableButton("Delete Expense report") {
                t.tap(); Thread.sleep(forTimeInterval: 0.5)
                snap("18d-expense-deleted")
                printButtons("deleted")
                let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).allElementsBoundByIndex.first(where: { $0.isHittable })
                if let u = undo { print("STUDY undo: \(u.label)"); u.tap(); Thread.sleep(forTimeInterval: 1.0) }
                snap("18e-expense-undone")
                dumpTasks("18e")
            }
        }
    }

    /// Goal 5 cont.: the Undo note faded. Search for it, ask Help, then re-add and try delete + Undo at a human pace.
    func test19_getItBack() {
        launch(on: "2026-12-17")
        dismissTour()
        if ProcessInfo.processInfo.environment["SKIP_SEARCH"] == nil, tapButton("Search Tasks") {
            Thread.sleep(forTimeInterval: 0.8)
            if let f = typingField() { f.typeText("Expense"); Thread.sleep(forTimeInterval: 1.2) }
            snap("19a-search-expense")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 130 && t.frame.minY < 700 { print("STUDY search: \(t.label)") }
            for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 130 && b.frame.minY < 700 { print("STUDY searchbtn: \(b.label) = \(String(describing: b.value ?? ""))") }
            if let c = hittableButton("Close Search") { c.tap() }
            Thread.sleep(forTimeInterval: 0.6)
            if app.keyboards.count > 0 { tapButton("Close Search") }
        }
        // re-add it, Todoist's other phrasing
        quickAdd(card: "Work", lines: ["Expense report every other Friday"], shot: "19b-readd")
        dumpTasks("19b")
        if let ok = hittableButton("OK") { ok.tap() }
        if app.keyboards.count > 0, let d = app.buttons["keyboard.chevron.compact.down"].firstMatch as XCUIElement?, d.exists { d.tap() }
        snap("19c-after-readd")
        // delete it and Undo straight away
        let exp = app.staticTexts["Expense report"].firstMatch
        if exp.waitForExistence(timeout: 2) && exp.isHittable {
            exp.swipeLeft(); Thread.sleep(forTimeInterval: 0.5)
            let trash = app.buttons["Delete Expense report"].firstMatch
            if trash.exists { trash.tap() }
            let undo = app.buttons["Undo delete"].firstMatch
            if undo.waitForExistence(timeout: 2) { snap("19d-deleted"); undo.tap(); Thread.sleep(forTimeInterval: 1.0) } else { print("STUDY: no Undo delete") }
            snap("19e-undone")
            dumpTasks("19e")
        } else { print("STUDY: expense report not on this week's screen") }
    }

    /// Goal 6 (Monday Dec 21): the weekly review. Goal 7: week starts on Sunday.
    func test20_mondayReview() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 1.5)
        snap("20a-monday-open")
        printButtons("mon")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 120 && t.frame.minY < 780 { print("STUDY montext: \(t.label)") }
        dismissTour()
        if let ok = hittableButton("OK") { ok.tap() }
        snap("20b-monday-home")
        inspectCard("Work", shot: "20c-mon-work")
        inspectCard("Personal", shot: "20d-mon-personal")
        // the week panel
        tapCenter(app.images["Go Down"].firstMatch)
        snap("20e-mon-panel")
        for tab in ["Carry", "Carry Over", "Later"] { if tapButton(tab, timeout: 1) { snap("20f-panel-\(tab.replacingOccurrences(of: " ", with: ""))"); dumpValues("identifier BEGINSWITH 'Show '", "panel-\(tab)") } }
        tapCenter(app.images["Go Up"].firstMatch.exists ? app.images["Go Up"].firstMatch : app.images["Go Down"].firstMatch)
        // Goal 7
        tapButton("Settings")
        for _ in 0..<3 { if app.buttons["Sunday"].firstMatch.isHittable { break }; app.swipeUp() }
        if tapButton("Sunday") {
            Thread.sleep(forTimeInterval: 1.0)
            snap("20g-sunday-picked")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("week") || t.label.contains("Week") || t.label.contains("Sunday")) { print("STUDY settingstext: \(t.label)") }
            if let ok = hittableButton("OK") { ok.tap() }
        }
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1.0)
        snap("20h-after-sunday")
        print("STUDY strip: \(app.buttons["Week days"].firstMatch.label)")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.hasPrefix("Week of") { print("STUDY title: \(t.label)") }
        inspectCard("Work", shot: "20i-sun-work")
        inspectCard("Personal", shot: "20j-sun-personal")
        if tapButton("Go to week") {
            dumpValues("label BEGINSWITH 'Week of'", "cal20")
            if let x = hittableButton("Close") { x.tap() }
        }
    }

    /// Goal 8 (still Monday Dec 21): the Q1 doc, due Jan 8, waiting in the week I'm back.
    func test21_q1Doc() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 1.0)
        snap("21a-open")
        if app.staticTexts["Last Week"].exists, let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        dismissTour()
        quickAdd(card: "Work", lines: ["Q1 planning doc due Jan 8"], shot: "21b-q1")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("Q1") || t.label.contains("Added") || t.label.contains("week")) { print("STUDY q1text: \(t.label)") }
        dumpTasks("21b")
        if let ok = hittableButton("OK") { ok.tap() }
        if app.keyboards.count > 0 { tapButton("Done") }
        snap("21c-after")
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        if tapButton("Go to week") {
            app.swipeUp()
            let w = app.buttons["Week of January 3, 2027"].firstMatch
            if w.waitForExistence(timeout: 2) { if w.isHittable { w.tap() } else { tapCenter(w) } }
            tapButton("Go")
            Thread.sleep(forTimeInterval: 1.0)
        }
        snap("21d-week-jan3")
        inspectCard("Work", shot: "21e-jan3-work")
        inspectCard("Personal", shot: "21f-jan3-personal")
    }

    /// Goal 8 try 2: the Q1 doc's date picker has Date | Week. Put it in the week of Jan 3.
    func test22_q1Week() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 1.0)
        if app.staticTexts["Last Week"].exists, let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        dismissTour()
        openCard("Work")
        let ch = app.buttons["Change date of Q1 planning doc"].firstMatch
        if ch.waitForExistence(timeout: 2) {
            ch.tap(); Thread.sleep(forTimeInterval: 0.8)
            if tapButton("Week") {
                Thread.sleep(forTimeInterval: 0.6)
                snap("22a-q1-week-tab")
                for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 120 && b.frame.minY < 560 && b.isHittable { print("STUDY weektab: \(b.label) = \(String(describing: b.value ?? ""))") }
                for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 120 && t.frame.minY < 560 { print("STUDY weektabtext: \(t.label)") }
                let jan3 = app.buttons.matching(NSPredicate(format: "label CONTAINS 'January 3' OR label CONTAINS 'Jan 3'")).allElementsBoundByIndex.first(where: { $0.isHittable })
                if let j = jan3 { print("STUDY picking \(j.label)"); j.tap(); Thread.sleep(forTimeInterval: 0.6); snap("22b-q1-jan3-picked")
                    for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 120 && t.frame.minY < 560 { print("STUDY pickedtext: \(t.label)") }
                }
                if tapButton("Set") { Thread.sleep(forTimeInterval: 1.5) }
            }
            snap("22c-q1-after")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("Q1") || t.label.contains("week") || t.label.contains("Moved")) { print("STUDY aftertext: \(t.label)") }
            dumpTasks("22c")
            if let ok = hittableButton("OK") { ok.tap() }
        }
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        tapButton("Next week"); tapButton("Next week")
        snap("22d-week-jan3")
        inspectCard("Work", shot: "22e-jan3-work")
    }

    func sheetTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 400 { print("STUDY \(tag): \(t.label)") }
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 400 && (b.label.hasPrefix("Go to") || b.label.hasPrefix("Drop") || b.label.hasPrefix("Bring")) { print("STUDY \(tag) btn: \(b.label)") }
    }

    /// Goal 9 (Monday Jan 4, 2027): back from two weeks away.
    func test23_back() {
        launch(on: "2027-01-04")
        Thread.sleep(forTimeInterval: 1.5)
        snap("23a-back-open")
        sheetTexts("sheet")
        if app.staticTexts["Last Week"].exists {
            for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
                let b = app.buttons[tab].firstMatch
                if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6); snap("23b-sheet-\(tab.replacingOccurrences(of: " ", with: ""))"); sheetTexts("tab-\(tab)") }
            }
            if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        dismissTour()
        snap("23c-back-home")
        inspectCard("Work", shot: "23d-back-work")
        inspectCard("Personal", shot: "23e-back-personal")
        tapCenter(app.images["Go Down"].firstMatch)
        if tapButton("Dates", timeout: 1) { snap("23f-panel-dates"); dumpValues("identifier BEGINSWITH 'Show '", "dates") }
        if tapButton("Later", timeout: 1) { snap("23g-panel-later"); dumpValues("identifier BEGINSWITH 'Show '", "later") }
        tapCenter(app.images["Go Up"].firstMatch.exists ? app.images["Go Up"].firstMatch : app.images["Go Down"].firstMatch)
        if tapButton("Go to week") {
            dumpValues("label BEGINSWITH 'Week of'", "cal23")
            if let x = hittableButton("Close") { x.tap() }
        }
    }

    /// Goal 9 cont.: clear the late copies (the weekly review) and check the series survive.
    func test24_clearLate() {
        launch(on: "2027-01-04")
        Thread.sleep(forTimeInterval: 1.5)
        snap("24a-open")
        let sheet = app.staticTexts["Last Week"].exists
        print("STUDY sheet again: \(sheet)")
        dismissTour()
        if sheet, let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Work")
        // delete the late copies by swiping, one at a time
        for (name, late) in [("1:1 with Priya", "December 22"), ("Expense report", "December 18"), ("Expense report", "January 1")] {
            let row = app.buttons.matching(NSPredicate(format: "label == %@ AND value CONTAINS %@", "Complete \(name)", late)).firstMatch
            guard row.exists else { print("STUDY no late row \(name) \(late)"); continue }
            let start = row.coordinate(withNormalizedOffset: CGVector(dx: 4.0, dy: 0.5))
            let end = row.coordinate(withNormalizedOffset: CGVector(dx: 1.0, dy: 0.5))
            start.press(forDuration: 0.05, thenDragTo: end)
            Thread.sleep(forTimeInterval: 0.6)
            let trash = app.buttons.matching(NSPredicate(format: "label == %@", "Delete \(name)")).allElementsBoundByIndex.first(where: { $0.isHittable })
            if let t = trash { t.tap(); Thread.sleep(forTimeInterval: 1.0); print("STUDY deleted late \(name) \(late)") } else { print("STUDY no trash for \(name) \(late)") }
            snap("24b-deleted-\(name.prefix(3))-\(late.replacingOccurrences(of: " ", with: ""))")
        }
        dumpTasks("24c")
        snap("24c-work-after")
        if tapButton("Go to week") {
            dumpValues("label BEGINSWITH 'Week of'", "cal24")
            if let x = hittableButton("Close") { x.tap() }
        }
    }

    /// Goal 10: count taps from the closed board to a task with a due day; also re-add the expense series
    /// my test deleted by mistake. Then the last-day look.
    func test25_speedAndLastLook() {
        launch(on: "2027-01-04")
        Thread.sleep(forTimeInterval: 1.0)
        dismissTour()
        snap("25a-board")
        var taps = 0
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if open.waitForExistence(timeout: 2) { open.tap(); taps += 1 }
        if let add = hittableButton("Add task") { add.tap(); taps += 1 }
        if let f = typingField() {
            f.typeText("Expense report every other Friday")
            f.typeText("\n"); taps += 1
            Thread.sleep(forTimeInterval: 3.0)
        }
        print("STUDY taps to add with a day: \(taps)")
        snap("25b-added")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.hasPrefix("Added") { print("STUDY added: \(t.label)") }
        dumpTasks("25b")
        if let ok = hittableButton("OK") { ok.tap() }
        if app.keyboards.count > 0 { app.buttons["keyboard.chevron.compact.down"].firstMatch.tap() }
        snap("25c-last-look-work")
        if let c = hittableButton("Close Work") { c.tap(); Thread.sleep(forTimeInterval: 0.6) } else { app.swipeUp(); if let c = hittableButton("Close Work") { c.tap() } }
        Thread.sleep(forTimeInterval: 0.6)
        snap("25d-last-look-board")
    }
}
