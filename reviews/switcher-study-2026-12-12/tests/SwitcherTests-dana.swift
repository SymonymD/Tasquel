import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dana-1212"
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
        Thread.sleep(forTimeInterval: 2)
        snap("00b-first-launch-later")
    }

    /// First minute: skim the tour, look at the main screen, peek into Edit, a card and Settings.
    func test01_lookAround() {
        app.launch()
        for i in 1...5 {
            snap("01a-tour-\(i)")
            if app.buttons["Next"].exists && app.buttons["Next"].isHittable { app.buttons["Next"].tap() }
            else { break }
        }
        snap("01a-tour-end")
        dismissTour()
        snap("01b-main")
        // Edit
        if tapButton("Edit") { snap("01c-edit"); print(app.debugDescription) }
        if !tapButton("Done", timeout: 2) { tapButton("Edit", timeout: 2) }
        snap("01d-after-edit")
        // open a card
        let errands = app.buttons["Open Errands, no tasks yet"]
        if errands.waitForExistence(timeout: 3) { errands.tap(); snap("01e-errands-open") }
        // close it again by tapping the same header if present
        XCUIDevice.shared.press(.home); app.activate()
        snap("01f-after-reopen")
    }

    /// Goal 1: set up Bills, Clients and Personal.
    func test02_categories() {
        app.launch()
        dismissTour()
        if app.buttons["Edit"].exists { app.buttons["Edit"].tap() }
        for (i, name) in ["Bills", "Clients", "Personal"].enumerated() {
            if !tapButton("Add Category") { tapCenter(app.buttons["Add Category"]) }
            snap("02b-\(i)-add-category")
            tapButton("Create New Category")
            snap("02c-\(i)-create-new")
            let tf = app.textFields.firstMatch
            if tf.waitForExistence(timeout: 3) {
                if !(tf.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { tf.tap() }
                tf.typeText(name)
                snap("02d-\(i)-typed-\(name)")
                if i == 0 { print(app.debugDescription) }
                tf.typeText("\n")
                snap("02e-\(i)-after-return")
            }
            // close the sheet if still open
            if let done = hittableButton("Done") { done.tap() }
            snap("02f-\(i)-after-done")
        }
    }

    /// Goal 1 continued: Clients and Personal in one go, drop the cards I don't need, open Bills.
    func test03_categoriesMore() {
        app.launch()
        dismissTour()
        if app.buttons["Edit"].exists { app.buttons["Edit"].tap() }
        if !tapButton("Add Category") { tapCenter(app.buttons["Add Category"]) }
        tapButton("Create New Category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            if !(tf.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { tf.tap() }
            typeLines(["Clients", "Personal"], into: tf)
            snap("03a-added-two")
        }
        if let done = hittableButton("Done") { done.tap() }
        snap("03b-after-done")
        if app.buttons["Edit"].exists { app.buttons["Edit"].tap() }
        for name in ["Work", "Fitness", "Study"] {
            let del = app.buttons["Delete \(name)"]
            if del.waitForExistence(timeout: 2) {
                if del.isHittable { del.tap() } else { tapCenter(del) }
                snap("03c-delete-\(name)")
                // a confirmation, if any
                for label in ["Delete", "Delete Category", "Remove"] {
                    if let b = hittableButton(label) { b.tap(); break }
                }
            }
        }
        snap("03d-after-deletes")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists { if doneEditing.isHittable { doneEditing.tap() } else { tapCenter(doneEditing) } }
        snap("03e-main")
        let bills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Bills'")).firstMatch
        if bills.waitForExistence(timeout: 3) { bills.tap() }
        snap("03f-bills-open")
        print(app.debugDescription)
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Goal 2, first bill: say it the way I would.
    func test04_firstBill() {
        app.launch()
        dismissTour()
        openCard("Bills")
        tapButton("Add task")
        snap("04a-add-task")
        print(app.debugDescription)
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.typeText("Rent $1,850 on the 1st of every month")
            snap("04b-typed-rent")
            tapButton("Smart Add")
            Thread.sleep(forTimeInterval: 3)
            snap("04c-smart-add-rent")
            Thread.sleep(forTimeInterval: 2)
            snap("04d-smart-add-rent-later")
        }
    }

    /// Types a sentence into the open card's Add Task field and taps the sparkles.
    /// Picks "1 Week Before" if the app asks when to show it (I want to see bills ahead).
    func smartAdd(_ text: String, shot: String) {
        let field = app.textFields["Add task"].firstMatch
        guard field.waitForExistence(timeout: 3) else { print("STUDY: no Add task field"); return }
        if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
        field.typeText(text)
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3.5)
        snap(shot)
        let added = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).allElementsBoundByIndex.map { $0.label }
        print("STUDY: \(shot) -> \(added)")
        for t in app.staticTexts.allElementsBoundByIndex where t.label.hasPrefix("Hide") { print("STUDY: \(shot) dialog: \(t.label)") }
        if let b = hittableButton("1 Week Before") {
            b.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap(shot + "-hid")
        } else if app.buttons["Don't Hide"].exists || app.alerts.count > 0 {
            snap(shot + "-other-dialog")
        }
    }

    /// Goal 2: the rest of the bills, one at a time, the way I'd say them.
    func test05_bills() {
        app.launch()
        dismissTour()
        openCard("Bills")
        snap("05a-bills-after-relaunch")
        tapButton("Add task")
        smartAdd("Credit card due the 15th", shot: "05b-credit-card")
        smartAdd("Pay my contractor on the 1st and 15th", shot: "05c-contractor")
        smartAdd("Quarterly estimated taxes every 3 months, next January 15", shot: "05d-taxes")
        smartAdd("Car insurance every 6 months, next February 10", shot: "05e-car-insurance")
        smartAdd("Phone bill every 30 days, next December 27", shot: "05f-phone")
        if let d = hittableButton("Done") { d.tap() }
        snap("05g-bills-all")
        print(app.debugDescription)
    }

    func dumpLabels(_ tag: String) {
        for e in app.descendants(matching: .any).allElementsBoundByIndex {
            guard e.exists else { continue }
            let l = e.label
            if l.isEmpty || l.contains("scroll bar") { continue }
            print("STUDY-\(tag): [\(e.elementType.rawValue)] \(l) | \(e.value ?? "")")
        }
    }

    /// Goal 2 fix-up: what can I change on the contractor task?
    func test06_contractorOptions() {
        app.launch()
        dismissTour()
        openCard("Bills")
        let date = app.buttons["Change date of Pay my contractor and 15th"]
        if date.waitForExistence(timeout: 3) {
            if !date.isHittable { app.swipeUp(velocity: .slow) }
            date.tap()
            snap("06a-contractor-date")
            app.buttons["Repeat"].tap()
            snap("06b-repeat-menu")
            dumpLabels("06b")
        }
    }

    /// Goal 2 fix-up: contractor repeats monthly on the 1st, and try to rename it.
    func test07_fixContractor() {
        app.launch()
        dismissTour()
        openCard("Bills")
        let date = app.buttons["Change date of Pay my contractor and 15th"]
        if date.waitForExistence(timeout: 3) {
            date.tap()
            app.buttons["Repeat"].tap()
            let item = app.buttons["Every Month (on the 1st)"].firstMatch
            if item.waitForExistence(timeout: 2) { item.tap() } else { print("STUDY: no menu item") }
            snap("07a-repeat-picked")
            tapButton("Set")
            snap("07b-after-set")
        }
        let title = app.staticTexts["Pay my contractor and 15th"].firstMatch
        if title.waitForExistence(timeout: 3) {
            title.tap()
            snap("07c-tap-title")
            print(app.debugDescription)
        }
    }

    /// Taps a task's title and retypes it.
    func rename(_ old: String, to new: String, shot: String) {
        let title = app.staticTexts[old].firstMatch
        guard title.waitForExistence(timeout: 3) else { print("STUDY: no title \(old)"); return }
        if !title.isHittable { app.swipeUp(velocity: .slow) }
        title.tap()
        let f = app.textFields["Task name"].firstMatch
        guard f.waitForExistence(timeout: 3) else { print("STUDY: no Task name field"); return }
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 2))
        f.typeText(new)
        snap(shot)
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 2 fix-up: clean the names Smart Add garbled, and add the contractor's 15th.
    func test08_cleanNames() {
        app.launch()
        dismissTour()
        openCard("Bills")
        rename("Pay my contractor and 15th", to: "Pay contractor", shot: "08a-rename-contractor")
        rename("Phone bill , next", to: "Phone bill", shot: "08b-rename-phone")
        rename("Car insurance , next", to: "Car insurance", shot: "08c-rename-car")
        rename("Quarterly estimated taxes , next", to: "Quarterly estimated taxes", shot: "08d-rename-taxes")
        snap("08e-renamed")
        let add = app.buttons["Add task"].firstMatch
        if add.exists && !add.isHittable { app.swipeDown(velocity: .slow) }
        if app.buttons["Add task"].exists { app.buttons["Add task"].tap() } else { app.textFields["Add task"].tap() }
        smartAdd("Pay contractor on the 15th of every month", shot: "08f-contractor-15th")
        if let d = hittableButton("Done") { d.tap() }
        snap("08g-bills")
        print(app.debugDescription)
    }

    /// Goal 2 last fix, then goal 3: where can I see which bills fall in which weeks?
    func test09_calendar() {
        app.launch()
        dismissTour()
        openCard("Bills")
        rename("Pay contractor", to: "Pay contractor 15th", shot: "09a-rename-15th")
        rename("Pay contractor", to: "Pay contractor 1st", shot: "09b-rename-1st")
        snap("09c-bills-renamed")
        // try 1: the drop-down on the day strip
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap(); snap("09d-week-strip-dropdown"); print(app.debugDescription) }
    }

    /// Goal 3 continued: the Later tab, the calendar button, and stepping through weeks.
    func test10_calendarMore() {
        app.launch()
        dismissTour()
        let strip = app.buttons["Week days"]
        strip.tap()
        if tapButton("Later") { snap("10a-later-tab"); print(app.debugDescription) }
        if tapButton("Dates") { snap("10b-dates-tab") }
        strip.tap() // close the drop-down
        snap("10c-strip-closed")
        if tapButton("Go to week") { snap("10d-go-to-week"); print(app.debugDescription) }
    }

    /// Goal 3: scroll the Go to Week calendar, then step week by week with Bills open.
    func test11_weeks() {
        app.launch()
        dismissTour()
        if tapButton("Go to week") {
            let sheetGrabber = app.buttons["Sheet Grabber"]
            if sheetGrabber.exists { sheetGrabber.swipeUp() }
            snap("11a-go-to-week-full")
            app.swipeUp(velocity: .slow)
            snap("11b-go-to-week-scrolled")
            tapButton("Close")
        }
        openCard("Bills")
        snap("11c-week-dec14")
        let names = ["dec21", "dec28", "jan04", "jan11", "jan18", "jan25", "feb01", "feb08"]
        for n in names {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 0.6)
            snap("11d-week-\(n)")
            let bills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Bills'")).firstMatch
            if bills.exists { print("STUDY: \(n) closed: \(bills.label)") }
            let tasks = app.staticTexts.allElementsBoundByIndex.filter { $0.frame.minY > 150 }.map { $0.label }
            print("STUDY: \(n) texts: \(tasks)")
        }
        tapButton("This Week")
        snap("11e-back-this-week")
    }

    /// Goal 4: invoices on the 2nd and 4th Monday of every month.
    func test12_invoices() {
        app.launch()
        dismissTour()
        openCard("Clients")
        tapButton("Add task")
        smartAdd("Send invoices on the 2nd and 4th Monday of every month", shot: "12a-invoices")
        if let d = hittableButton("Done") { d.tap() }
        snap("12b-clients")
        print(app.debugDescription)
    }

    /// Goal 4 check: rename, look at its date and repeat, and where it shows next.
    func test13_invoicesCheck() {
        app.launch()
        dismissTour()
        openCard("Clients")
        rename("Send invoices Monday", to: "Send invoices", shot: "13a-rename")
        let date = app.buttons["Change date of Send invoices"]
        if date.waitForExistence(timeout: 3) {
            date.tap()
            snap("13b-invoice-date")
            app.buttons["Repeat"].tap()
            snap("13c-invoice-repeat-menu")
            app.buttons["Repeat"].firstMatch.tap() // close menu? fall back to Cancel
            if let c = hittableButton("Cancel") { c.tap() }
        }
        snap("13d-after-cancel")
        app.buttons["Week days"].tap()
        tapButton("Later")
        snap("13e-later")
        app.buttons["Week days"].tap()
        for _ in 0..<4 { tapButton("Next week"); Thread.sleep(forTimeInterval: 0.4) }
        snap("13f-week-jan11")
        tapButton("Next week"); tapButton("Next week")
        snap("13g-week-jan25")
        tapButton("This Week")
    }

    /// Goal 5 (Friday Dec 18): skip just the Dec 27 phone payment.
    func test14_friday() {
        launch(on: "2026-12-18")
        dismissTour()
        snap("14a-friday-main")
        openCard("Bills")
        snap("14b-friday-bills")
        let phone = app.staticTexts["Phone bill"].firstMatch
        if phone.waitForExistence(timeout: 3) {
            if !phone.isHittable { app.swipeUp(velocity: .slow) }
            phone.swipeLeft()
            snap("14c-phone-swiped-left")
            print(app.debugDescription)
        }
    }

    /// Goal 5, more tries: hold the phone bill row, then its options pill.
    func test15_skipTries() {
        launch(on: "2026-12-18")
        dismissTour()
        openCard("Bills")
        let phone = app.staticTexts["Phone bill"].firstMatch
        if phone.waitForExistence(timeout: 3) {
            phone.press(forDuration: 1.2)
            snap("15a-phone-long-press")
            dumpOverlay("15a")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        // the phone bill's pill is the one on the same row as its title
        let py = app.staticTexts["Phone bill"].firstMatch.frame.midY
        if let pill = opts.first(where: { abs($0.frame.midY - py) < 30 }) {
            pill.tap()
            snap("15b-phone-options")
            dumpOverlay("15b")
        }
    }

    /// Prints the labels of buttons and texts, quickly (no per-element value lookups).
    func dumpOverlay(_ tag: String) {
        let lines = app.debugDescription.components(separatedBy: "\n").filter { $0.contains("label:") && !$0.contains("scroll bar") }
        for l in lines { print("STUDY-\(tag): \(l.trimmingCharacters(in: .whitespaces))") }
    }

    /// Goal 5, third and fourth tries: swipe right, the date popover; then look for Help.
    func test16_skipMore() {
        launch(on: "2026-12-18")
        dismissTour()
        openCard("Bills")
        let phone = app.staticTexts["Phone bill"].firstMatch
        if phone.waitForExistence(timeout: 3) {
            phone.swipeRight()
            snap("16a-phone-swiped-right")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        }
        let date = app.buttons["Change date of Phone bill"]
        if date.waitForExistence(timeout: 3) {
            date.tap()
            snap("16b-phone-date")
            dumpOverlay("16b")
            if let c = hittableButton("Cancel") { c.tap() }
        }
        tapButton("Settings")
        snap("16c-settings")
        dumpOverlay("16c")
    }

    /// Goal 5: the phone bill's date popover (properly), then Settings all the way down.
    func test17_phoneDateAndSettings() {
        launch(on: "2026-12-18")
        dismissTour()
        openCard("Bills")
        let date = app.buttons["Change date of Phone bill"]
        if date.waitForExistence(timeout: 3) {
            tapCenter(date)
            Thread.sleep(forTimeInterval: 0.8)
            snap("17a-phone-date")
            dumpOverlay("17a")
            if let c = hittableButton("Cancel") { c.tap() }
        }
        tapButton("Settings")
        app.swipeUp(velocity: .slow)
        snap("17b-settings-2")
        app.swipeUp(velocity: .slow)
        snap("17c-settings-3")
        app.swipeUp(velocity: .slow)
        snap("17d-settings-4")
        dumpOverlay("17d")
    }

    /// Help: open How to Use Tasquel and read it for skipping one payment.
    func test18_help() {
        launch(on: "2026-12-18")
        dismissTour()
        tapButton("Settings")
        for _ in 0..<2 { app.swipeUp(velocity: .slow) }
        let help = app.buttons["How to Use Tasquel"].firstMatch
        if help.waitForExistence(timeout: 3) { help.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("18a-help-top")
        var seen = Set<String>()
        for i in 0..<14 {
            for t in app.staticTexts.allElementsBoundByIndex where t.exists {
                let l = t.label
                if !l.isEmpty && !seen.contains(l) { seen.insert(l); print("HELP: \(l)") }
            }
            for b in app.buttons.allElementsBoundByIndex where b.exists {
                let l = b.label
                if !l.isEmpty && !seen.contains("B:" + l) { seen.insert("B:" + l); print("HELPBTN: \(l)") }
            }
            if i == 0 { snap("18a-help-top-dump") }
            app.swipeUp(velocity: .fast)
        }
        snap("18b-help-end")
    }

    func openHelp() {
        tapButton("Settings")
        for _ in 0..<2 { app.swipeUp(velocity: .slow) }
        let help = app.buttons["How to Use Tasquel"].firstMatch
        if help.waitForExistence(timeout: 3) { help.tap() }
        Thread.sleep(forTimeInterval: 1)
    }

    /// Help: search it for "skip".
    func test19_helpSearch() {
        launch(on: "2026-12-18")
        dismissTour()
        openHelp()
        if tapButton("Search Help") {
            let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
            if f.waitForExistence(timeout: 3) { f.typeText("skip") }
            Thread.sleep(forTimeInterval: 1)
            snap("19a-help-search-skip")
            dumpOverlay("19a")
        }
    }

    /// Goal 5 workaround: move the phone bill's date to Jan 27 (keeping every month),
    /// then see what's due in the next two weeks.
    func test20_movePhone() {
        launch(on: "2026-12-18")
        dismissTour()
        openCard("Bills")
        let date = app.buttons["Change date of Phone bill"]
        if date.waitForExistence(timeout: 3) {
            tapCenter(date)
            Thread.sleep(forTimeInterval: 0.8)
            tapButton("Next month")
            let jan27 = app.buttons["Wednesday, January 27"].firstMatch
            if jan27.waitForExistence(timeout: 2) { jan27.tap() }
            snap("20a-phone-jan27-picked")
            tapButton("Set")
            Thread.sleep(forTimeInterval: 0.8)
            snap("20b-phone-after-set")
        }
        app.buttons["Week days"].tap()
        tapButton("Dates")
        snap("20c-dates-this-week")
        tapButton("Later")
        snap("20d-later")
        app.buttons["Week days"].tap()
        tapButton("Next week")
        snap("20e-next-week")
        tapButton("Next week")
        snap("20f-week-after")
        tapButton("This Week")
    }

    /// Goal 6: tidy the saved names the app offers when adding a category.
    func test21_savedNames() {
        launch(on: "2026-12-18")
        dismissTour()
        tapButton("Settings")
        app.swipeUp(velocity: .slow)
        let saved = app.buttons["Saved Categories"].firstMatch
        if saved.waitForExistence(timeout: 3) { saved.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("21a-saved-categories")
        dumpOverlay("21a")
        let study = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Study'")).firstMatch
        let studyText = app.staticTexts["Study"].firstMatch
        let row = study.exists ? study : studyText
        if row.waitForExistence(timeout: 2) {
            row.swipeLeft()
            snap("21b-study-swiped")
            dumpOverlay("21b")
        }
    }

    /// Goal 6: Saved Categories > Edit > remove Study.
    func test22_removeSaved() {
        launch(on: "2026-12-18")
        dismissTour()
        tapButton("Settings")
        app.swipeUp(velocity: .slow)
        let saved = app.buttons["Saved Categories"].firstMatch
        if saved.waitForExistence(timeout: 3) { saved.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Edit Saved Categories")
        snap("22a-saved-edit")
        dumpOverlay("22a")
        let minus = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Study' AND (label BEGINSWITH 'Delete' OR label BEGINSWITH 'Remove')")).firstMatch
        if minus.waitForExistence(timeout: 2) {
            minus.tap()
            snap("22b-study-minus")
            dumpOverlay("22b")
            for label in ["Remove Saved Category", "Delete", "Remove"] { if let b = hittableButton(label) { b.tap(); break } }
            snap("22c-study-removed")
        } else { print("STUDY: no minus for Study") }
        for label in ["Done", "Done Editing"] { if let b = hittableButton(label) { b.tap(); break } }
        snap("22d-saved-after")
        tapButton("Settings") // back
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        if app.buttons["Edit"].exists { app.buttons["Edit"].tap() }
        tapCenter(app.buttons["Add Category"])
        snap("22e-add-category-list")
        if let d = hittableButton("Done") { d.tap() }
        let de = app.buttons["Done Editing"]
        if de.exists { tapCenter(de) }
        snap("22f-main")
    }

    func texts(_ tag: String) {
        let lines = app.debugDescription.components(separatedBy: "\n").filter { ($0.contains("StaticText") || $0.contains("Button")) && $0.contains("label:") && !$0.contains("scroll bar") }
        for l in lines {
            if let r = l.range(of: "label: ") { print("STUDY-\(tag): \(l[r.lowerBound...])") }
        }
    }

    /// Goal 7 (Mon Dec 28): what's here after the weekend? Mark the invoices sent.
    func test23_dec28() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 1.5)
        snap("23a-dec28-launch")
        texts("23a")
        dismissTour()
        snap("23b-dec28-main")
        texts("23b")
    }

    /// Goal 7 continued: close Last Week, check Clients and Bills, mark the invoices sent.
    func test24_dec28b() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 1.5)
        snap("24a-relaunch")
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        dismissTour()
        openCard("Clients")
        snap("24b-clients")
        texts("24b")
        let inv = app.buttons["Complete Send invoices"].firstMatch
        if inv.waitForExistence(timeout: 3) {
            print("STUDY: invoice value before: \(inv.value ?? "")")
            inv.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("24c-invoices-checked")
            texts("24c")
        }
        tapButton("Close Clients")
        openCard("Bills")
        snap("24d-bills")
        texts("24d")
        app.swipeUp(velocity: .slow)
        snap("24e-bills-scrolled")
        app.buttons["Week days"].tap()
        tapButton("Dates")
        snap("24f-dates-this-week")
        texts("24f")
        app.buttons["Week days"].tap()
        tapButton("Next week")
        snap("24g-next-week")
        texts("24g")
        tapButton("This Week")
    }

    /// Goal 8 (still Dec 28): put the year-end statements into the week of Jan 11.
    func test25_yearEnd() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 1.0)
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        dismissTour()
        tapButton("Next week"); tapButton("Next week")
        Thread.sleep(forTimeInterval: 0.6)
        snap("25a-week-jan11")
        openCard("Clients")
        snap("25b-jan11-clients")
        tapButton("Add task")
        smartAdd("Send year-end statements to clients by Jan 12", shot: "25c-year-end")
        if let d = hittableButton("Done") { d.tap() }
        snap("25d-jan11-after")
        texts("25d")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Clients")
        snap("25e-this-week-clients")
        texts("25e")
        tapButton("Next week")
        snap("25f-week-jan04")
        texts("25f")
    }

    /// Goal 9 (Fri Jan 15): back after two weeks away. What's here?
    func test26_jan15() {
        launch(on: "2027-01-15")
        Thread.sleep(forTimeInterval: 1.5)
        snap("26a-jan15-launch")
        texts("26a")
        if app.staticTexts["Last Week"].exists {
            for tab in ["Done", "Left Behind"] {
                let b = app.buttons[tab].firstMatch
                if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.5); snap("26b-lastweek-\(tab)"); texts("26b-\(tab)") }
            }
            let sheet = app.buttons["Sheet Grabber"]
            if sheet.exists { sheet.swipeUp(); snap("26c-lastweek-full") }
            tapButton("Close")
        }
        dismissTour()
        snap("26d-main")
        texts("26d")
        openCard("Bills")
        snap("26e-bills")
        texts("26e")
        app.swipeUp(velocity: .slow)
        snap("26f-bills-scrolled")
        tapButton("Close Bills")
        openCard("Clients")
        snap("26g-clients")
        texts("26g")
        tapButton("Close Clients")
        app.buttons["Week days"].tap()
        tapButton("Dates")
        snap("26h-dates")
        texts("26h")
        tapButton("Later")
        snap("26i-later")
        texts("26i")
        app.buttons["Week days"].tap()
    }

    /// Goal 9 follow-up: where did the Jan 11 invoices go? Then goal 10: pay one bill, counting taps.
    func test27_whereInvoices() {
        launch(on: "2027-01-15")
        Thread.sleep(forTimeInterval: 1.0)
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        dismissTour()
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Clients")
        snap("27a-week-jan04-clients")
        texts("27a")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Search Tasks")
        let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        if f.waitForExistence(timeout: 3) { f.typeText("invoice") }
        Thread.sleep(forTimeInterval: 1)
        snap("27b-search-invoice")
        texts("27b")
        // close search
        for l in ["Cancel", "Close", "Done"] { if let b = hittableButton(l) { b.tap(); break } }
        Thread.sleep(forTimeInterval: 0.6)
        if app.buttons["Close Clients"].exists { tapButton("Close Clients") }
        snap("27c-main-before-pay")
        // Goal 10: tap 1 = open Bills, tap 2 = the credit card's circle
        openCard("Bills")
        let cc = app.buttons["Complete Credit card"].firstMatch
        if cc.waitForExistence(timeout: 3) {
            if !cc.isHittable { app.swipeUp(velocity: .slow) }
            cc.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("27d-credit-card-paid")
            texts("27d")
        }
    }

    /// Last day: the whole board, and a look ahead for doubled rent.
    func test28_lastLook() {
        launch(on: "2027-01-15")
        Thread.sleep(forTimeInterval: 1.0)
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        dismissTour()
        if app.buttons["Close Bills"].exists { tapButton("Close Bills") }
        if app.buttons["Close Clients"].exists { tapButton("Close Clients") }
        snap("28a-board")
        texts("28a")
        openCard("Bills")
        for n in ["jan18", "jan25", "feb01"] {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 0.6)
            snap("28b-\(n)")
            texts("28b-\(n)")
        }
        tapButton("This Week")
    }

    /// Reminders: what will remind me of a bill? The rent's Reminder button and Settings' "?".
    func test29_reminders() {
        launch(on: "2027-01-15")
        Thread.sleep(forTimeInterval: 1.0)
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        dismissTour()
        openCard("Bills")
        let date = app.buttons["Change date of Rent $1,850"].firstMatch
        if date.waitForExistence(timeout: 3) {
            var n = 0
            while date.frame.midY > 600 && n < 4 { app.swipeUp(velocity: .slow); n += 1 }
            tapCenter(date)
            Thread.sleep(forTimeInterval: 0.8)
            snap("29a-rent-date")
            let r = app.buttons["Date Reminder"].firstMatch
            if r.exists { print("STUDY: rent reminder value: \(r.value ?? "")"); r.tap(); Thread.sleep(forTimeInterval: 0.6); snap("29b-rent-reminder-menu"); texts("29b") }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap()
            Thread.sleep(forTimeInterval: 0.5)
            if let c = hittableButton("Cancel") { c.tap() }
        }
        app.terminate(); launch(on: "2027-01-15")
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        tapButton("Settings")
        app.swipeUp(velocity: .slow)
        let q = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Reminders' OR label CONTAINS[c] 'About Reminders' OR label CONTAINS[c] 'help'")).firstMatch
        if q.waitForExistence(timeout: 2) { print("STUDY: tapping \(q.label)"); q.tap(); Thread.sleep(forTimeInterval: 0.8); snap("29c-reminders-help"); texts("29c") }
    }

    /// Help's Dates section, read to the end: does it say what happens to a repeat while I'm away?
    func test30_helpDates() {
        launch(on: "2027-01-15")
        if app.staticTexts["Last Week"].exists { tapButton("Close") }
        openHelp()
        tapButton("Dates")
        Thread.sleep(forTimeInterval: 0.6)
        for i in 0..<5 {
            texts("30-\(i)")
            app.swipeUp(velocity: .slow)
        }
        snap("30a-help-dates-end")
    }
}
