import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dana-dates"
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

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    /// First minute: skip the tour, look at the main screen, open the Work card, then Edit.
    func test01_look() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        snap("01a-main")
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        sleep(1)
        snap("01b-work-open")
        app.buttons["Edit"].firstMatch.tap()
        sleep(1)
        snap("01c-edit")
    }

    func tapFirst(_ labels: [String]) -> Bool {
        for l in labels {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { b.tap(); return true }
        }
        return false
    }

    /// Goal 1: add a Home category; then open Work and tap Add task to see the add UI.
    func test02_home() {
        app.launch()
        app.buttons["Edit"].firstMatch.tap()
        sleep(1)
        app.buttons["Add Category"].tap()
        sleep(1)
        snap("02a-add-category-sheet")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) { tf.tap(); tf.typeText("Home") }
        snap("02b-home-typed")
        _ = tapFirst(["Add", "Save", "Done", "Create"])
        sleep(1)
        snap("02c-after-add")
        _ = tapFirst(["Done Editing"])
        sleep(1)
        snap("02d-main")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.exists { work.tap() }
        sleep(1)
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        snap("02e-add-task-tapped")
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); sleep(1) }
    }

    func dumpButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists {
            print("REVIEW: \(tag) button '\(b.label)' id='\(b.identifier)'")
        }
    }

    /// Goal 1 for real: Create New Category "Home". Then look at the new-task options button.
    func test03_createHome() {
        app.launch()
        app.buttons["Edit"].firstMatch.tap()
        sleep(1)
        app.buttons["Add Category"].tap()
        sleep(1)
        app.buttons["Create New Category"].tap()
        sleep(1)
        snap("03a-create-new-category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) { tf.tap(); tf.typeText("Home") }
        dismissKeyboardTip()
        snap("03b-home-typed")
        dumpButtons("03b")
    }

    /// Goal 1 done: save Home. Then open Work, look at the add row and its options button.
    func test04_saveHomeAndOptions() {
        app.launch()
        app.buttons["Edit"].firstMatch.tap()
        sleep(1)
        app.buttons["Add Category"].tap()
        sleep(1)
        app.buttons["Create New Category"].tap()
        sleep(1)
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) { tf.tap(); tf.typeText("Home") }
        dismissKeyboardTip()
        app.buttons.matching(identifier: "Add Category").element(boundBy: 1).tap()
        sleep(1)
        snap("04a-home-added")
        app.buttons["checkmark"].firstMatch.tap()
        sleep(1)
        app.buttons["Done Editing"].tap()
        sleep(1)
        snap("04b-main-with-home")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        work.tap()
        sleep(1)
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        dismissKeyboardTip()
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        opts.tap()
        sleep(1)
        snap("04c-new-task-options")
        dumpButtons("04c")
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); sleep(1) }
    }

    /// Look at the main screen with Home, then the new-task options in Work.
    func test05_options() {
        app.launch()
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap(); sleep(1) }
        snap("05a-main-with-home")
        openCard("Work")
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        dismissKeyboardTip()
        snap("05b-add-row")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        opts.tap()
        sleep(1)
        snap("05c-new-task-options")
        dumpButtons("05c")
    }

    var addField: XCUIElement { app.textFields["Add task"].firstMatch }

    /// Goal 2, phrase 1: type it in Work's add row and look before pressing anything.
    func test06_phrase1Look() {
        app.launch()
        openCard("Work")
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        dismissKeyboardTip()
        addField.typeText("Board deck due next Fri")
        sleep(3)
        snap("06a-phrase1-typed")
        dumpButtons("06a")
    }

    func dumpTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            print("REVIEW: \(tag) text '\(t.label)'")
        }
    }

    /// Phrase 1 with the Smart Add (sparkles) button that appears while typing.
    func test07_phrase1Smart() {
        app.launch()
        openCard("Work")
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        dismissKeyboardTip()
        addField.typeText("Board deck due next Fri")
        sleep(1)
        app.buttons["Smart Add"].tap()
        sleep(4)
        snap("07a-phrase1-smart-tapped")
        dumpButtons("07a")
        dumpTexts("07a")
    }

    /// Prints every task row: its complete button (with value), date button and options.
    func dumpTasks(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists {
            let l = b.label
            if l.hasPrefix("Complete ") || l.hasPrefix("Change date") || l.hasPrefix("Task options") || l.hasPrefix("Undo") || l.hasPrefix("Uncomplete") {
                print("REVIEW: \(tag) task-btn '\(l)' value='\(b.value ?? "")'")
            }
        }
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            let l = t.label
            if l.contains("·") || l.contains("?") || l.hasPrefix("Added") || l.lowercased().contains("did you") || l.count > 30 || l.hasPrefix("Week of") {
                print("REVIEW: \(tag) note '\(l)'")
            }
        }
    }

    /// Types a phrase in the focused add row and taps Smart Add (sparkles) if it shows up;
    /// otherwise presses Return. Snaps the result.
    func smartAdd(_ phrase: String, _ shot: String, acceptOffer: Bool = true) {
        handleAddedAlert(shot)
        if !addField.exists {
            let b = app.buttons["Add task"].firstMatch
            if b.exists { b.tap(); sleep(1) }
        }
        let f = addField
        if !f.exists { print("REVIEW: \(shot) no add field"); snap(shot + "-nofield"); return }
        if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap(); sleep(1) }
        f.typeText(phrase)
        let sa = app.buttons["Smart Add"]
        if sa.waitForExistence(timeout: 3) {
            sa.tap()
            print("REVIEW: \(shot) used Smart Add for '\(phrase)'")
        } else {
            print("REVIEW: \(shot) NO Smart Add button for '\(phrase)', pressed Return")
            f.typeText("\n")
        }
        sleep(4)
        snap(shot)
        dumpTasks(shot)
        if acceptOffer {
            let sd = app.buttons["Set Date"]
            if sd.exists && sd.isHittable {
                print("REVIEW: \(shot) offer Set Date present; tapping it")
                sd.tap(); sleep(2)
                snap(shot + "-setdate")
                dumpTasks(shot + "-setdate")
                dumpButtons(shot + "-setdate")
            }
        }
    }

    /// Goal 2: the Work phrases with Smart Add.
    func test08_workPhrases() {
        app.launch()
        openCard("Work")
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        dismissKeyboardTip()
        smartAdd("Call donor tmrw 3pm", "08a-p2-call-donor")
        smartAdd("Budget review every other Tuesday", "08b-p3-budget-review")
        smartAdd("Submit grant Dec 15", "08c-p4-submit-grant")
        smartAdd("Payroll every 2nd Friday", "08d-p6-payroll")
        smartAdd("Quarterly report end of month", "08e-p7-quarterly")
        smartAdd("Follow up with Sam in a few days", "08f-p8-follow-up-sam")
        smartAdd("Inbox zero every weekday", "08g-p9-inbox-zero")
    }

    /// The "Added to next week" note: record it and go back to this week.
    func handleAddedAlert(_ tag: String) {
        let back = app.buttons["Back to This Week"]
        if back.exists {
            print("REVIEW: \(tag) alert present before typing; tapping Back to This Week")
            back.tap(); sleep(1)
        }
    }

    /// Goal 2: the rest of the Work phrases with Smart Add.
    func test09_workPhrases2() {
        app.launch()
        openCard("Work")
        snap("09-start")
        dumpTasks("09-start")
        smartAdd("Submit grant Dec 15", "09a-p4-submit-grant")
        smartAdd("Payroll every 2nd Friday", "09b-p6-payroll")
        smartAdd("Quarterly report end of month", "09c-p7-quarterly")
        smartAdd("Follow up with Sam in a few days", "09d-p8-follow-up-sam")
        smartAdd("Inbox zero every weekday", "09e-p9-inbox-zero")
        handleAddedAlert("09-end")
        snap("09f-end")
    }

    /// Goal 2: my own Work phrases, then the Home ones.
    func test10_ownAndHome() {
        app.launch()
        openCard("Work")
        smartAdd("Expense report eow", "10a-own1-expense-eow")
        smartAdd("Prep agenda for mon mtg", "10b-own2-agenda-mon")
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists { kb.tap(); sleep(1) }
        handleAddedAlert("10-close")
        app.buttons["Close Work"].tap()
        sleep(1)
        openCard("Home")
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        smartAdd("Renew insurance in 3 weeks", "10c-p5-renew-insurance")
        smartAdd("Dentist 12/9 at 2", "10d-p10-dentist")
        smartAdd("Book flights nxt wk", "10e-own3-flights-nxt-wk")
        smartAdd("Pick up dry cleaning sat", "10f-own4-dry-cleaning-sat")
        smartAdd("Pay Amex on the 20th", "10g-own5-amex-20th")
        handleAddedAlert("10-end")
        if kb.exists { kb.tap(); sleep(1) }
        snap("10h-home-end")
    }

    func dumpAlert(_ tag: String) {
        if app.buttons["Back to This Week"].exists || app.buttons["OK"].exists {
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.count > 8 {
                print("REVIEW: \(tag) screen-text '\(t.label)'")
            }
        }
    }

    /// Goal 3 (next week / next Monday with Smart Add) and goal 4 (Return only).
    func test11_nextWeekAndReturn() {
        app.launch()
        openCard("Work")
        app.buttons["Add task"].firstMatch.tap()
        sleep(1)
        smartAdd("Plan offsite next week", "11a-g3-next-week")
        dumpAlert("11a")
        smartAdd("Plan offsite next Monday", "11b-g3-next-monday")
        dumpAlert("11b")
        handleAddedAlert("11b-after")
        if !addField.exists { app.buttons["Add task"].firstMatch.tap(); sleep(1) }
        addField.typeText("Send board packet Thu")
        sleep(1)
        snap("11c-g4-typed")
        addField.typeText("\n")
        sleep(4)
        snap("11d-g4-return")
        dumpTasks("11d")
        dumpAlert("11d")
        handleAddedAlert("11d-after")
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists { kb.tap(); sleep(1) }
        app.buttons["Next week"].tap()
        sleep(2)
        snap("11e-next-week-view")
        dumpTasks("11e")
        app.swipeUp()
        sleep(1)
        snap("11f-next-week-view-scrolled")
        dumpTasks("11f")
    }

    /// The button with `prefix` in the same row as the task named `name`.
    func rowButton(_ prefix: String, task name: String) -> XCUIElement? {
        let c = app.buttons["Complete \(name)"].firstMatch
        guard c.exists else { print("REVIEW: no row for '\(name)'"); return nil }
        let y = c.frame.midY
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix))
        for b in q.allElementsBoundByIndex where b.exists && abs(b.frame.midY - y) < 26 { return b }
        return nil
    }

    func dumpFields(_ tag: String) {
        for t in app.textFields.allElementsBoundByIndex where t.exists {
            print("REVIEW: \(tag) field id='\(t.identifier)' value='\(t.value ?? "")'")
        }
        for t in app.textViews.allElementsBoundByIndex where t.exists {
            print("REVIEW: \(tag) textview id='\(t.identifier)' value='\(t.value ?? "")'")
        }
    }

    /// Goal 5, first fix: Call donor tmrw 3pm. What does a tap on the name do? Then options.
    func test12_fixCallDonor() {
        app.launch()
        openCard("Work")
        let name = app.staticTexts["Call donor tmrw 3pm"].firstMatch
        name.tap()
        sleep(1)
        dismissKeyboardTip()
        snap("12a-tap-name")
        dumpFields("12a")
        let f = app.textFields["Task name"].firstMatch
        if f.exists {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 9))
            f.typeText("\n")
            sleep(1)
            snap("12b-renamed")
        } else {
            print("REVIEW: 12a tap on name did not give a field")
        }
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists { kb.tap(); sleep(1) }
        let nm = app.buttons["Complete Call donor"].exists ? "Call donor" : "Call donor tmrw 3pm"
        if let o = rowButton("Task options", task: nm) {
            o.tap(); sleep(1)
            snap("12c-options")
            let thu = app.buttons["Thursday"]
            if thu.exists { thu.tap(); sleep(1); snap("12d-thursday-picked") }
            app.buttons["Done"].firstMatch.tap()
            sleep(1)
        }
        snap("12e-after")
        dumpTasks("12e")
    }

    func rename(_ old: String, to new: String, _ shot: String) {
        let t = app.staticTexts[old].firstMatch
        guard t.exists else { print("REVIEW: \(shot) no task text '\(old)'"); return }
        if !t.isHittable { app.swipeUp(); sleep(1) }
        t.tap(); sleep(1)
        dismissKeyboardTip()
        let f = app.textFields["Task name"].firstMatch
        guard f.waitForExistence(timeout: 2) else { print("REVIEW: \(shot) no name field"); return }
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 2))
        f.typeText(new + "\n")
        sleep(1)
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists { kb.tap(); sleep(1) }
        snap(shot)
    }

    func openOptions(_ task: String) -> Bool {
        let c = app.buttons["Complete \(task)"].firstMatch
        if c.exists && !c.isHittable { app.swipeUp(); sleep(1) }
        guard let o = rowButton("Task options", task: task) else { return false }
        o.tap(); sleep(1)
        return true
    }

    /// Goal 5: Submit grant gets its date via the options' calendar; look at Repeating for Payroll.
    func test13_fixDates() {
        app.launch()
        openCard("Work")
        rename("Submit grant Dec 15", to: "Submit grant", "13a-renamed-grant")
        if openOptions("Submit grant") {
            app.buttons["Add a date"].tap()
            sleep(1)
            snap("13b-add-a-date")
            dumpButtons("13b")
            dumpTexts("13b")
        }
    }

    /// Options ▸ Add a date ▸ the day ▸ Set.
    func setDate(_ task: String, _ dayLabel: String, _ shot: String) {
        guard openOptions(task) else { print("REVIEW: \(shot) no options for \(task)"); return }
        app.buttons["Add a date"].tap(); sleep(1)
        let d = app.buttons[dayLabel].firstMatch
        if d.exists { d.tap(); sleep(1) } else { print("REVIEW: \(shot) no day \(dayLabel)") }
        snap(shot + "-picker")
        app.buttons["Set"].firstMatch.tap(); sleep(1)
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { snap(shot + "-options-after-set"); done.tap(); sleep(1) }
        snap(shot)
        dumpTasks(shot)
    }

    /// Goal 5: dates for Submit grant, Quarterly report; Payroll's repeat.
    func test14_fixDates2() {
        app.launch()
        openCard("Work")
        setDate("Submit grant", "Tuesday, December 15", "14a-grant-dec15")
        rename("Quarterly report end of month", to: "Quarterly report", "14b-renamed-quarterly")
        setDate("Quarterly report", "Thursday, December 31", "14c-quarterly-dec31")
        rename("Payroll every 2nd", to: "Payroll", "14d-renamed-payroll")
        if openOptions("Payroll") {
            app.buttons["Add a date"].tap(); sleep(1)
            app.buttons["Friday, December 11"].firstMatch.tap(); sleep(1)
            app.buttons["Repeat"].firstMatch.tap(); sleep(1)
            snap("14e-payroll-repeat-menu")
            dumpButtons("14e")
        }
    }

    /// Options ▸ a weekday ▸ Done.
    func setDay(_ task: String, _ day: String, _ shot: String) {
        guard openOptions(task) else { print("REVIEW: \(shot) no options for \(task)"); return }
        app.buttons[day].firstMatch.tap(); sleep(1)
        snap(shot + "-options")
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        snap(shot)
        dumpTasks(shot)
    }

    /// Goal 5: Payroll and Budget review as repeats; Sam, Expense report, agenda, board packet.
    func test15_fixMore() {
        app.launch()
        openCard("Work")
        if openOptions("Payroll") {
            app.buttons["Repeating"].firstMatch.tap(); sleep(1)
            snap("15a-payroll-repeating")
            dumpButtons("15a")
            dumpTexts("15a")
            app.buttons["Friday"].firstMatch.tap(); sleep(1)
            snap("15b-payroll-repeating-fri")
            app.buttons["Done"].firstMatch.tap(); sleep(1)
        }
        rename("Follow up with Sam in a few days", to: "Follow up with Sam", "15c-renamed-sam")
        setDay("Follow up with Sam", "Saturday", "15d-sam-sat")
        rename("Expense report eow", to: "Expense report", "15e-renamed-expense")
        setDay("Expense report", "Friday", "15f-expense-fri")
        rename("Prep agenda for mon mtg", to: "Prep agenda for Mon mtg", "15g-renamed-agenda")
        setDate("Prep agenda for Mon mtg", "Monday, December 7", "15h-agenda-dec7")
        rename("Send board packet Thu", to: "Send board packet", "15i-renamed-packet")
        setDay("Send board packet", "Thursday", "15j-packet-thu")
    }

    /// Picks "every 2 weeks" (or the closest) from the Weekly menu if it has one.
    func pickEveryOtherWeek(_ shot: String) {
        let w = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Weekly'")).firstMatch
        guard w.exists else { print("REVIEW: \(shot) no Weekly element"); return }
        print("REVIEW: \(shot) Weekly element type \(w.elementType.rawValue) frame \(w.frame)")
        w.tap(); sleep(1)
        snap(shot + "-weekly-menu")
        dumpButtons(shot + "-menu")
        let q = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '2 weeks' OR label CONTAINS[c] 'other week' OR label CONTAINS[c] 'two weeks' OR label CONTAINS[c] 'biweekly'"))
        if q.firstMatch.exists { print("REVIEW: \(shot) picking '\(q.firstMatch.label)'"); q.firstMatch.tap(); sleep(1) }
        snap(shot + "-picked")
    }

    /// Goal 5: Payroll every other week; remove the duplicate offsite; Budget review.
    func test16_repeatsAndDuplicate() {
        app.launch()
        openCard("Work")
        if openOptions("Payroll") {
            pickEveryOtherWeek("16a-payroll")
            dumpTexts("16a")
            app.buttons["Done"].firstMatch.tap(); sleep(1)
        }
        // the Plan offsite dated Dec 13
        let offsites = app.buttons.matching(identifier: "Complete Plan offsite")
        var target: XCUIElement? = nil
        for b in offsites.allElementsBoundByIndex where (b.value as? String ?? "").contains("December 13") { target = b }
        if let t = target {
            if !t.isHittable { app.swipeUp(); sleep(1) }
            let row = app.staticTexts.matching(identifier: "Plan offsite").allElementsBoundByIndex.first { abs($0.frame.midY - t.frame.midY) < 26 }
            (row ?? t).swipeLeft(); sleep(1)
            snap("16b-offsite-swiped")
            dumpButtons("16b")
        }
    }

    /// The Plan offsite row dated Dec 13, scrolled to the middle of the screen.
    func offsiteDec13() -> XCUIElement? {
        for _ in 0..<3 {
            let offsites = app.buttons.matching(identifier: "Complete Plan offsite")
            for b in offsites.allElementsBoundByIndex where (b.value as? String ?? "").contains("December 13") {
                if b.frame.midY > 200 && b.frame.midY < 700 { return b }
            }
            app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); sleep(1)
        }
        return nil
    }

    /// Goal 5: the Weekly menu again; delete the duplicate offsite (swipe, then long-press).
    func test17_weeklyAndDuplicate() {
        app.launch()
        openCard("Work")
        if openOptions("Payroll") {
            pickEveryOtherWeek("17a-payroll")
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1) }
            dumpTasks("17a")
        }
        if let t = offsiteDec13() {
            let row = app.staticTexts.matching(identifier: "Plan offsite").allElementsBoundByIndex.first { abs($0.frame.midY - t.frame.midY) < 30 }
            snap("17b-before-swipe")
            (row ?? t).swipeLeft(); sleep(1)
            snap("17c-offsite-swiped")
            dumpButtons("17c")
            if let r = row, r.exists {
                r.press(forDuration: 1.2); sleep(1)
                snap("17d-offsite-longpress")
                dumpButtons("17d")
            }
        } else { print("REVIEW: 17 no offsite row found") }
    }

    /// Goal 5/7: Payroll back to repeating; delete the duplicate via Edit Work; a wrong date fixed
    /// with the date chip; a date taken off.
    func test18_mistakeAndDelete() {
        app.launch()
        openCard("Work")
        if openOptions("Payroll") {
            app.buttons["Repeating"].firstMatch.tap(); sleep(1)
            app.buttons["Friday"].firstMatch.tap(); sleep(1)
            app.buttons["Done"].firstMatch.tap(); sleep(1)
        }
        // Goal 7: Submit grant by mistake to Dec 16, via its date chip
        let chip = app.buttons["Change date of Submit grant"].firstMatch
        if chip.exists {
            if !chip.isHittable { app.swipeDown(); sleep(1) }
            chip.tap(); sleep(1)
            snap("18a-grant-chip-tapped")
            dumpButtons("18a")
            let d16 = app.buttons["Wednesday, December 16"].firstMatch
            if d16.exists { d16.tap(); sleep(1); app.buttons["Set"].firstMatch.tap(); sleep(1) }
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); sleep(1) }
            snap("18b-grant-wrong-dec16")
            dumpTasks("18b")
            // and back to Dec 15
            app.buttons["Change date of Submit grant"].firstMatch.tap(); sleep(1)
            let d15 = app.buttons["Tuesday, December 15"].firstMatch
            if d15.exists { d15.tap(); sleep(1); app.buttons["Set"].firstMatch.tap(); sleep(1) }
            if done.exists && done.isHittable { done.tap(); sleep(1) }
            snap("18c-grant-back-dec15")
        }
        // Goal 7: take the date off Quarterly report: options, Any day
        if openOptions("Quarterly report") {
            snap("18d-quarterly-options")
            app.buttons["Any day"].firstMatch.tap(); sleep(1)
            snap("18e-quarterly-any")
            dumpTexts("18e")
            app.buttons["Done"].firstMatch.tap(); sleep(1)
        }
        dumpTasks("18f")
        // Delete the duplicate: try the card's edit button
        app.buttons["Edit Work"].firstMatch.tap(); sleep(1)
        snap("18g-edit-work")
        dumpButtons("18g")
    }

    /// Goal 5: delete the duplicate offsite; Home fixes; Goal 6: the week strip and next week.
    func test19_homeFixesAndWeek() {
        app.launch()
        openCard("Work")
        app.buttons["Edit Work"].firstMatch.tap(); sleep(1)
        let del = app.buttons.matching(identifier: "trash").matching(NSPredicate(format: "label == 'Delete Plan offsite'")).firstMatch
        if del.exists {
            if !del.isHittable { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); sleep(1) }
            del.tap(); sleep(1)
            snap("19a-deleted-offsite")
            dumpButtons("19a-dialog")
            let confirm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.first { $0.frame.minY > 500 && $0.label == "Delete" }
            if let c = confirm { c.tap(); sleep(1) }
        }
        app.buttons["Done editing Work"].firstMatch.tap(); sleep(1)
        dumpTasks("19b")
        app.buttons["Close Work"].firstMatch.tap(); sleep(1)
        openCard("Home")
        rename("Dentist 12/9 at 2", to: "Dentist 2pm", "19c-renamed-dentist")
        setDate("Dentist 2pm", "Wednesday, December 9", "19d-dentist-dec9")
        rename("Book flights nxt wk", to: "Book flights", "19e-renamed-flights")
        if openOptions("Book flights") {
            app.buttons["Add a date"].tap(); sleep(1)
            app.buttons["Week"].firstMatch.tap(); sleep(1)
            snap("19f-flights-week-picker")
            dumpButtons("19f")
            dumpTexts("19f")
        }
    }

    /// Goal 5 (rest of Home) and Goal 6: where to see what's due when.
    func test20_homeRestAndWeekView() {
        app.launch()
        openCard("Home")
        if openOptions("Book flights") {
            app.buttons["Add a date"].tap(); sleep(1)
            app.buttons["Week"].firstMatch.tap(); sleep(1)
            app.buttons["Week of December 7"].firstMatch.tap(); sleep(1)
            app.buttons["Set"].firstMatch.tap(); sleep(1)
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1) }
        }
        rename("Pick up dry cleaning sat", to: "Pick up dry cleaning", "20a-renamed-dry")
        setDay("Pick up dry cleaning", "Saturday", "20b-dry-sat")
        rename("Pay Amex on the 20th", to: "Pay Amex", "20c-renamed-amex")
        setDate("Pay Amex", "Sunday, December 20", "20d-amex-dec20")
        app.buttons["Close all cards"].firstMatch.tap(); sleep(1)
        snap("20e-main-closed")
        app.buttons["Week days"].firstMatch.tap(); sleep(2)
        snap("20f-week-strip-tapped")
        dumpButtons("20f")
        dumpTexts("20f")
    }

    /// Goal 5 end (Home), Goal 9 speed phrases, Goal 6 week strip.
    func test21_finishDay1() {
        app.launch()
        openCard("Home")
        setDay("Pick up dry cleaning", "Saturday", "21a-dry-sat")
        rename("Pay Amex on the 20th", to: "Pay Amex", "21b-renamed-amex")
        setDate("Pay Amex", "Sunday, December 20", "21c-amex-dec20")
        app.buttons["Close Home"].firstMatch.tap(); sleep(1)
        openCard("Work")
        app.buttons["Add task"].firstMatch.tap(); sleep(1)
        smartAdd("Grant report due Friday", "21d-g9-due-friday")
        smartAdd("Call board chair Thu", "21e-g9-thu")
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists { kb.tap(); sleep(1) }
        app.buttons["Close all cards"].firstMatch.tap(); sleep(1)
        snap("21f-main-closed")
        app.buttons["Week days"].firstMatch.tap(); sleep(2)
        snap("21g-week-strip-tapped")
        dumpTexts("21g")
    }

    func lookAround(_ p: String) {
        sleep(2)
        snap("\(p)a-launch")
        dumpTexts("\(p)a")
        dumpButtons("\(p)a")
    }

    func test22_dec3() {
        launch(on: "2026-12-03")
        lookAround("22")
        let close = app.buttons.matching(NSPredicate(format: "label IN {'OK','Done','Close','Got It','Continue'}")).firstMatch
        if close.exists && close.isHittable { close.tap(); sleep(1) }
        openCard("Work")
        snap("22b-work")
        dumpTasks("22b")
        app.buttons["Close all cards"].firstMatch.tap(); sleep(1)
        app.buttons["Week days"].firstMatch.tap(); sleep(2)
        snap("22c-week-strip")
        dumpTexts("22c")
        app.buttons["Week days"].firstMatch.tap(); sleep(1)
        app.buttons["Next week"].firstMatch.tap(); sleep(2)
        snap("22d-next-week")
        app.buttons["Week days"].firstMatch.tap(); sleep(2)
        snap("22e-next-week-strip")
        dumpTexts("22e")
    }

    func dismissPopups(_ p: String) {
        for l in ["OK", "Got It", "Continue", "Close", "Not Now"] {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { print("REVIEW: \(p) dismissing '\(l)'"); b.tap(); sleep(1) }
        }
    }

    func test23_dec7() {
        launch(on: "2026-12-07")
        lookAround("23")
        let sheetDone = app.buttons["Done"].firstMatch
        if sheetDone.exists && sheetDone.isHittable { snap("23a2-before-done"); sheetDone.tap(); sleep(1) }
        dismissPopups("23")
        snap("23b-main")
        app.buttons["Week days"].firstMatch.tap(); sleep(2)
        snap("23c-week-strip")
        dumpTexts("23c")
        app.buttons["Week days"].firstMatch.tap(); sleep(1)
        openCard("Work")
        snap("23d-work")
        dumpTasks("23d")
        app.buttons["Close Work"].firstMatch.tap(); sleep(1)
        openCard("Home")
        snap("23e-home")
        dumpTasks("23e")
    }

    func test24_dec16() {
        launch(on: "2026-12-16")
        lookAround("24")
        let sheetDone = app.buttons["Done"].firstMatch
        if sheetDone.exists && sheetDone.isHittable { snap("24a2-before-done"); sheetDone.tap(); sleep(1) }
        dismissPopups("24")
        snap("24b-main")
        openCard("Work")
        snap("24d-work")
        dumpTasks("24d")
        app.buttons["Close Work"].firstMatch.tap(); sleep(1)
        openCard("Home")
        snap("24e-home")
        dumpTasks("24e")
        app.buttons["Close Home"].firstMatch.tap(); sleep(1)
        app.buttons["Week days"].firstMatch.tap(); sleep(2)
        snap("24f-week-strip")
        dumpTexts("24f")
    }

    /// Where did Submit grant (dated Dec 15) go? Left-behind list in full; Work card; last week.
    func test25_whereIsGrant() {
        launch(on: "2026-12-16")
        sleep(2)
        app.swipeUp(); sleep(1)
        snap("25a-left-behind-scrolled")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists { print("REVIEW: 25a text '\(t.label)'") }
        let done = app.buttons["checkmark"].firstMatch
        if done.exists && done.isHittable { done.tap(); sleep(1) }
        openCard("Work")
        app.swipeUp(); sleep(1)
        snap("25b-work-bottom")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.lowercased().contains("grant") { print("REVIEW: 25b grant text '\(t.label)'") }
        app.buttons["Previous week"].firstMatch.tap(); sleep(2)
        snap("25c-previous-week")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.lowercased().contains("grant") { print("REVIEW: 25c grant text '\(t.label)'") }
        dumpTasks("25c")
    }

    /// Three failed tries at "every other week": open Help (never Privacy Policy, Support or Feature Ideas).
    func test26_help() {
        launch(on: "2026-12-16")
        sleep(2)
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        snap("26a-settings")
        dumpButtons("26a")
        let pred = NSPredicate(format: "label BEGINSWITH 'Help' OR label CONTAINS 'How to' OR label CONTAINS 'Guide' OR label CONTAINS 'Tour'")
        var help = app.descendants(matching: .any).matching(pred).firstMatch
        for i in 0..<4 where !(help.exists && help.isHittable) {
            app.swipeUp(velocity: .slow); sleep(1)
            snap("26a-settings-\(i)")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { print("REVIEW: 26a\(i) text '\(t.label)'") }
            help = app.descendants(matching: .any).matching(pred).firstMatch
        }
        if help.exists && help.isHittable {
            print("REVIEW: 26 opening '\(help.label)'")
            if !help.isHittable { app.swipeUp(); sleep(1) }
            help.tap(); sleep(2)
            snap("26b-help")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists { print("REVIEW: 26b text '\(t.label)'") }
            dumpButtons("26b")
        } else { print("REVIEW: 26 no Help button seen") }
    }

    func test27_howToUse() {
        launch(on: "2026-12-16")
        sleep(2)
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        let h = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<3 where !(h.exists && h.isHittable) { app.swipeUp(velocity: .slow); sleep(1) }
        h.tap(); sleep(2)
        snap("27a-how-to-use")
        var seen = Set<String>()
        for i in 0..<8 {
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && !seen.contains(t.label) {
                seen.insert(t.label); print("REVIEW: 27 text '\(t.label)'")
            }
            for b in app.buttons.allElementsBoundByIndex where b.exists && !seen.contains(b.label) {
                seen.insert(b.label); print("REVIEW: 27 button '\(b.label)'")
            }
            app.swipeUp(velocity: .slow); sleep(1)
            if i == 2 { snap("27b-how-to-use-scrolled") }
        }
    }
}
