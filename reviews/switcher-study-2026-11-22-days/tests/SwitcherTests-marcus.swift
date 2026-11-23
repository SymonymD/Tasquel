import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-marcus-days"
    /// The app's "today" on day one (Wednesday). See `launch(on:)` to come back later.
    static let dayOne = "2026-12-02"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: Self.dayOne)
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

    /// Launches the app as if today were `day` ("2026-12-03" is Thursday), with the same
    /// saved data, to come back on a later day.
    func launch(on day: String) {
        app.launchArguments = Self.arguments(on: day)
        app.launch()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    func test01_look() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        snap("01a-main")
        // Tap the day strip under the week title
        let days = app.buttons["Week days"]
        if days.waitForExistence(timeout: 3) { days.tap() }
        snap("01b-day-strip-tapped")
        if days.exists && days.isHittable { days.tap() }
        snap("01c-day-strip-again")
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        snap("01d-work-open")
    }

    func dumpButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.width > 0 {
            print("REVIEW: [\(tag)] button '\(b.label)' id='\(b.identifier)' \(b.frame)")
        }
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: [\(tag)] textField '\(t.label)' ph='\(t.placeholderValue ?? "")' val='\(t.value ?? "")'") }
        for t in app.textViews.allElementsBoundByIndex { print("REVIEW: [\(tag)] textView '\(t.label)' id='\(t.identifier)' val='\(t.value ?? "")'") }
    }

    func test02_goal1_places() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        let close = app.buttons["Close Work"]
        if close.waitForExistence(timeout: 2) { close.tap() }
        snap("02a-start")
        app.buttons["Edit"].tap()
        snap("02b-edit-tapped")
        dumpButtons("edit")
        let addCat = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'category' OR label CONTAINS[c] 'add' OR label CONTAINS[c] 'new'")).firstMatch
        if addCat.waitForExistence(timeout: 2) {
            print("REVIEW: tapping \(addCat.label)")
            addCat.tap()
            snap("02c-add-category")
            dumpButtons("addcat")
            let tf = app.textFields.firstMatch
            if tf.waitForExistence(timeout: 2) {
                tf.tap()
                tf.typeText("Personal")
                snap("02d-typed-personal")
            }
        }
    }

    func test03_goal1_personal() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        if app.buttons["Done Editing"].waitForExistence(timeout: 2) { snap("03a-still-editing") } else { app.buttons["Edit"].tap() }
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 3))
        // look further down the saved list first
        app.swipeUp()
        snap("03b-saved-categories-scrolled")
        if create.isHittable { create.tap() } else { app.swipeDown(); create.tap() }
        snap("03c-create-new")
        dumpButtons("create")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Personal")
            snap("03d-typed")
            dumpButtons("typed")
            for name in ["Add", "Save", "Create", "Done"] {
                let b = app.buttons[name]
                if b.exists && b.isHittable && b.isEnabled { print("REVIEW: confirm with \(name)"); b.tap(); break }
            }
            snap("03e-after-confirm")
            dumpButtons("after")
        }
    }

    func dismissKeyboardTip() {
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap() }
    }

    func test04_goal1_addPersonal() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        if !app.buttons["Done Editing"].waitForExistence(timeout: 2) { app.buttons["Edit"].tap() }
        app.buttons["Add Category"].firstMatch.tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 3))
        create.tap()
        let tf = app.textFields["Category name"].firstMatch
        XCTAssert(tf.waitForExistence(timeout: 3))
        dismissKeyboardTip()
        tf.tap()
        tf.typeText("Personal")
        dismissKeyboardTip()
        // the sheet's own Add Category button (not the bottom bar one)
        let sheetAdd = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.filter { $0.frame.minY < 700 }.first
        sheetAdd?.tap()
        snap("04a-after-add-category")
        dumpButtons("afteradd")
        let done = app.buttons.matching(identifier: "checkmark").firstMatch
        if done.exists && done.isHittable { done.tap() }
        snap("04b-sheet-closed")
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        snap("04c-main-with-personal")
        dumpButtons("main")
        // peek at adding a task in Work
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.exists { work.tap() }
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        dismissKeyboardTip()
        snap("04d-add-task-tapped")
        dumpButtons("addtask")
    }

    func dumpTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.width > 0 && t.frame.minY > 130 && t.frame.minY < 780 {
            print("REVIEW: [\(tag)] text '\(t.label)' \(Int(t.frame.minX)),\(Int(t.frame.minY))")
        }
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.width > 0 && b.frame.minY > 130 && b.frame.minY < 780 {
            print("REVIEW: [\(tag)] button '\(b.label)' id='\(b.identifier)' \(Int(b.frame.minX)),\(Int(b.frame.minY))")
        }
    }

    func addTasks(_ lines: [String], to card: String, prefix: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card)")).firstMatch
        if open.exists { open.tap() }
        let add = app.buttons["Add task"].firstMatch
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        for (i, line) in lines.enumerated() {
            field.typeText(line)
            Thread.sleep(forTimeInterval: 0.5)
            snap("\(prefix)\(i)a-typed")
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 3.0)
            snap("\(prefix)\(i)b-entered")
            dismissKeyboardTip()
        }
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
        snap("\(prefix)z-list")
        dumpTexts(prefix)
    }

    func test05_goal2_addWeek() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        addTasks(["Send invoice every Friday", "1:1 with Priya every Tuesday", "Draft Q1 roadmap by Dec 11"], to: "Work", prefix: "05w")
        let closeWork = app.buttons["Close Work"]
        if closeWork.exists { closeWork.tap() }
        addTasks(["Dentist Thursday", "Pay rent on the 1st of every month", "Renew domain every year on Jan 15", "Call the bank tomorrow"], to: "Personal", prefix: "05p")
    }

    func openCard(_ name: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if open.exists { open.tap() }
    }

    func test06_goal2_smartAddOne() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        openCard("Work")
        snap("06a-work-open")
        // try to delete the literal "Send invoice every Friday": swipe left on its row
        let row = app.staticTexts["Send invoice every Friday"].firstMatch
        if row.waitForExistence(timeout: 3) {
            row.swipeLeft()
            snap("06b-swiped-left")
            dumpTexts("swipe")
        }
    }

    func start() {
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        let home = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'this week' OR identifier == 'house.fill' OR identifier == 'house'")).allElementsBoundByIndex.filter { $0.frame.minY > 700 }.first
        if let h = home, h.isHittable { h.tap() }
    }

    func tapAway() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
    }

    func test07_goal2_explore() {
        app.launch()
        start()
        snap("07a-start")
        openCard("Work")
        let row = app.staticTexts["Send invoice every Friday"].firstMatch
        XCTAssert(row.waitForExistence(timeout: 3))
        row.press(forDuration: 1.2)
        snap("07b-long-press")
        dumpButtons("longpress")
        tapAway()
        snap("07c-after-dismiss")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.exists { opts.tap() }
        snap("07d-task-options")
        dumpButtons("options")
    }

    func test08_goal2_editAndSmartAdd() {
        app.launch()
        start()
        openCard("Work")
        let edit = app.buttons["Edit Work"]
        XCTAssert(edit.waitForExistence(timeout: 3))
        edit.tap()
        snap("08a-edit-work")
        dumpButtons("editwork")
        // leave edit mode
        for name in ["Done", "Done Editing"] {
            let b = app.buttons[name].firstMatch
            if b.exists && b.isHittable { b.tap(); break }
        }
        if app.buttons["Edit Work"].exists == false { tapAway() }
        snap("08b-after-edit")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        field.typeText("Send invoice every Friday")
        let smart = app.buttons["Smart Add"].firstMatch
        XCTAssert(smart.waitForExistence(timeout: 3))
        smart.tap()
        snap("08c-smart-add-0s")
        Thread.sleep(forTimeInterval: 2.5)
        snap("08d-smart-add-3s")
        dumpButtons("smart")
        dumpTexts("smart")
    }

    func deleteAllTasks(in card: String, prefix: String) {
        openCard(card)
        let edit = app.buttons["Edit \(card)"]
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        var n = 0
        while n < 10 {
            let trash = app.buttons.matching(NSPredicate(format: "identifier == 'trash' AND label BEGINSWITH 'Delete '")).firstMatch
            if !trash.waitForExistence(timeout: 2) { break }
            print("REVIEW: deleting \(trash.label)")
            trash.tap()
            snap("\(prefix)-del\(n)")
            let confirm = app.buttons["Delete"].firstMatch
            if confirm.waitForExistence(timeout: 1) { print("REVIEW: confirm dialog"); confirm.tap() }
            n += 1
        }
        let done = app.buttons["Done editing \(card)"]
        if done.exists { done.tap() }
        snap("\(prefix)-empty")
    }

    func test09_goal2_cleanupAndSmartAdd() {
        app.launch()
        start()
        deleteAllTasks(in: "Work", prefix: "09w")
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        deleteAllTasks(in: "Personal", prefix: "09p")
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        openCard("Work")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        field.typeText("Send invoice every Friday")
        let smart = app.buttons["Smart Add"].firstMatch
        XCTAssert(smart.waitForExistence(timeout: 3))
        smart.tap()
        snap("09c-smart-add-0s")
        Thread.sleep(forTimeInterval: 3)
        snap("09d-smart-add-3s")
        dumpButtons("smart")
        dumpTexts("smart")
    }

    func smartAdd(_ lines: [String], to card: String, prefix: String) {
        openCard(card)
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        for (i, line) in lines.enumerated() {
            if !field.hasFocusSafe { field.tap() }
            field.typeText(line)
            let smart = app.buttons["Smart Add"].firstMatch
            if smart.waitForExistence(timeout: 3) { smart.tap() } else { print("REVIEW: no Smart Add button for \(line)") }
            Thread.sleep(forTimeInterval: 3.5)
            snap("\(prefix)\(i)-\(line.prefix(12).replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: ":", with: ""))")
            let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added' OR label CONTAINS[c] 'couldn'")).firstMatch
            print("REVIEW: [\(prefix)] '\(line)' -> note: '\(note.exists ? note.label : "none")'")
            for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change day of'")).allElementsBoundByIndex {
                print("REVIEW: [\(prefix)]   \(b.label)")
            }
            let back = app.buttons["Back to This Week"]
            if back.exists {
                for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 250 && t.frame.minY < 380 { print("REVIEW: [\(prefix)]   dialog: \(t.label)") }
                back.tap()
                Thread.sleep(forTimeInterval: 1)
                snap("\(prefix)\(i)-back-to-this-week")
                openCard(card)
                let add2 = app.buttons["Add task"].firstMatch
                if add2.waitForExistence(timeout: 3) { add2.tap() }
            }
        }
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
        snap("\(prefix)z-list")
        dumpTexts(prefix)
    }

    func test10_goal2_smartAddRest() {
        app.launch()
        start()
        smartAdd(["Draft Q1 roadmap by Dec 11"], to: "Work", prefix: "10w2")
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        smartAdd(["Dentist Thursday", "Pay rent on the 1st of every month", "Renew domain every year on Jan 15", "Call the bank tomorrow"], to: "Personal", prefix: "10p")
    }
    func deleteTask(_ name: String, in card: String) {
        openCard(card)
        let edit = app.buttons["Edit \(card)"]
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        let trash = app.buttons["Delete \(name)"].firstMatch
        if trash.waitForExistence(timeout: 2) { trash.tap() } else { print("REVIEW: no trash for \(name)") }
        let done = app.buttons["Done editing \(card)"]
        if done.exists { done.tap() }
    }

    func smartAddAndAccept(_ line: String, to card: String, prefix: String) {
        openCard(card)
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        field.typeText(line)
        app.buttons["Smart Add"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 3.5)
        snap("\(prefix)a-offer")
        let offer = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date'")).firstMatch
        if offer.exists {
            print("REVIEW: [\(prefix)] tapping offer '\(offer.label)'")
            offer.tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("\(prefix)b-after-set")
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.width > 0 && t.frame.minY > 130 && t.frame.minY < 520 { print("REVIEW: [\(prefix)]   text: \(t.label) \(t.value as? String ?? "")") }
            for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change day of' OR label == 'Back to This Week' OR label == 'OK'")).allElementsBoundByIndex { print("REVIEW: [\(prefix)]   \(b.label)") }
            if let back = app.buttons.matching(NSPredicate(format: "label == 'Back to This Week'")).allElementsBoundByIndex.filter({ $0.frame.minY < 600 }).first {
                back.tap(); Thread.sleep(forTimeInterval: 1); snap("\(prefix)c-back")
            }
        } else { print("REVIEW: [\(prefix)] no offer") }
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
    }

    func test11_goal2_acceptOffers() {
        app.launch()
        start()
        deleteTask("Draft Q1 roadmap by Dec 11", in: "Work")
        smartAddAndAccept("Draft Q1 roadmap by Dec 11", to: "Work", prefix: "11w")
        snap("11w-z")
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        deleteTask("Pay rent on the 1st of every month", in: "Personal")
        deleteTask("Renew domain every year on Jan 15", in: "Personal")
        smartAddAndAccept("Pay rent on the 1st of every month", to: "Personal", prefix: "11p1")
        smartAddAndAccept("Renew domain every year on Jan 15", to: "Personal", prefix: "11p2")
        snap("11z-final")
        dumpTexts("final")
    }
    func test12_goal2_domain() {
        app.launch()
        start()
        snap("12a-start")
        smartAddAndAccept("Renew domain every year on Jan 15", to: "Personal", prefix: "12p")
        snap("12z-final")
        dumpTexts("final")
        // the whole week at a glance
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        let openAll = app.buttons["Open all cards"]
        if openAll.exists { openAll.tap() }
        snap("12y-all-open")
        dumpTexts("allopen")
    }

    func dumpAll(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.width > 0 && t.frame.minY > 50 && t.frame.minY < 860 {
            print("REVIEW: [\(tag)] text '\(t.label)' val='\(t.value as? String ?? "")' \(Int(t.frame.minX)),\(Int(t.frame.minY))")
        }
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.width > 0 && b.frame.minY > 50 && b.frame.minY < 860 {
            print("REVIEW: [\(tag)] button '\(b.label)' id='\(b.identifier)' val='\(b.value as? String ?? "")' \(Int(b.frame.minX)),\(Int(b.frame.minY))")
        }
    }

    func test13_goal3_today() {
        app.launch()
        start()
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        let days = app.buttons["Week days"]
        XCTAssert(days.waitForExistence(timeout: 3))
        days.tap()
        snap("13a-dropdown-dates")
        dumpAll("dates")
        for tab in ["Goals", "One-Time", "Carry Over", "Dates"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { b.tap(); snap("13b-dropdown-\(tab.replacingOccurrences(of: " ", with: ""))"); dumpAll("tab-\(tab)") }
        }
        days.tap()
        snap("13c-dropdown-closed")
        app.buttons["This Week"].firstMatch.tap()
        snap("13d-this-week-button")
        dumpAll("thisweek")
    }

    func test14_goal4_checkFromList() {
        app.launch()
        start()
        let days = app.buttons["Week days"]
        XCTAssert(days.waitForExistence(timeout: 3))
        days.tap()
        app.buttons["Dates"].firstMatch.tap()
        let check = app.buttons["Check Call the bank"].firstMatch
        XCTAssert(check.waitForExistence(timeout: 3))
        check.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("14a-checked-bank-in-dates")
        dumpAll("afterCheck")
        // Look for Priya in the other tabs
        var found = false
        for tab in ["Dates", "Goals", "One-Time", "Carry Over"] {
            app.buttons[tab].firstMatch.tap()
            if app.buttons["Show 1:1 with Priya"].exists { found = true; print("REVIEW: Priya in \(tab)"); break }
        }
        print("REVIEW: Priya found this week: \(found)")
        app.buttons["Dates"].firstMatch.tap()
        // Try next week
        days.tap()
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1)
        let days2 = app.buttons["Week days"]
        days2.tap()
        app.buttons["Dates"].firstMatch.tap()
        snap("14b-next-week-dates")
        dumpAll("nextDates")
        let show = app.buttons["Show 1:1 with Priya"].firstMatch
        if show.exists { show.tap(); Thread.sleep(forTimeInterval: 1); snap("14c-show-priya"); dumpAll("showPriya") }
        // back to this week, check the bank call in its card
        if let home = app.buttons.matching(NSPredicate(format: "label == 'Back to This Week'")).allElementsBoundByIndex.first { home.tap() }
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        snap("14d-personal-card")
        dumpTexts("personal")
    }

    func test15_goal4_priya() {
        app.launch()
        start()
        snap("15a-start")
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("15b-next-week")
        dumpTexts("nextweek")
        let days = app.buttons["Week days"]
        days.tap()
        Thread.sleep(forTimeInterval: 0.5)
        if app.buttons["Dates"].exists { app.buttons["Dates"].firstMatch.tap() }
        snap("15c-next-week-dates")
        dumpAll("nextDates")
        let show = app.buttons["Show 1:1 with Priya"].firstMatch
        if show.exists { show.tap(); Thread.sleep(forTimeInterval: 1.2); snap("15d-show-priya"); dumpTexts("showPriya") }
        else { days.tap() }
        if let home = app.buttons.matching(NSPredicate(format: "label == 'Back to This Week'")).allElementsBoundByIndex.first { home.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        Thread.sleep(forTimeInterval: 0.5)
        snap("15e-personal-card")
        dumpTexts("personal")
    }

    func popoverTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.width > 0 && t.frame.minY > 60 && t.frame.minY < 420 && t.frame.minX < 300 {
            print("REVIEW: [\(tag)] text '\(t.label)'")
        }
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.isSelected { print("REVIEW: [\(tag)] selected '\(b.label)'") }
    }

    func test16_goal5_plants() {
        app.launch()
        start()
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        let add = app.buttons["Add task"].firstMatch
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        field.typeText("Water the plants Sunday")
        app.buttons["Smart Add"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 3.5)
        snap("16a-plants-sunday")
        dumpTexts("plantsAdded")
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
        // make it come back every Sunday: open its options
        let rowOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.last
        rowOpts?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16b-plants-options")
        popoverTexts("plantsOpts")
        app.buttons["Repeating"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16c-plants-repeating")
        popoverTexts("plantsRepeating")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16d-plants-done")
        dumpTexts("afterPlants")
        // the dentist: check it is a one-off
        let dentOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first
        dentOpts?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16e-dentist-options")
        popoverTexts("dentOpts")
        app.buttons["Done"].firstMatch.tap()
    }

    func rowOrder(_ tag: String) {
        let names = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete ' OR label BEGINSWITH 'Mark '")).allElementsBoundByIndex.filter { $0.exists && $0.frame.width > 0 }.sorted { $0.frame.minY < $1.frame.minY }.map { $0.label }
        print("REVIEW: [\(tag)] order: \(names)")
    }

    func test17_goal6_fixes() {
        app.launch()
        start()
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        rowOrder("personalBefore")
        let chip = app.buttons["Change day of Dentist"].firstMatch
        XCTAssert(chip.waitForExistence(timeout: 3))
        chip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("17a-dentist-day-chip")
        dumpAll("dentChip")
    }

    func test18_goal6_fixes() {
        app.launch()
        start()
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        rowOrder("personalBefore")
        app.buttons["Change day of Dentist"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Friday"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("18a-dentist-friday-picked")
        popoverTexts("dentFri")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("18b-dentist-after")
        rowOrder("personalAfter")
        dumpTexts("personalAfter")
        // roadmap: due today
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        openCard("Work")
        rowOrder("workBefore")
        let dateChip = app.buttons["Change date of Draft Q1 roadmap"].firstMatch
        XCTAssert(dateChip.waitForExistence(timeout: 3))
        dateChip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("18c-roadmap-date-chip")
        dumpAll("roadChip")
        let addDate = app.buttons.matching(identifier: "calendar").allElementsBoundByIndex.filter { $0.frame.minY < 700 }.first
        if let d = addDate { print("REVIEW: calendar button '\(d.label)'"); d.tap(); Thread.sleep(forTimeInterval: 1); snap("18d-roadmap-calendar"); dumpAll("roadCal") }
    }

    func test19_goal6_roadmapToday() {
        app.launch()
        start()
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        openCard("Work")
        rowOrder("workBefore")
        app.buttons["Change date of Draft Q1 roadmap"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Wednesday, December 2"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("19a-roadmap-today-picked")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.contains("Until") || t.label.contains("gone") || t.label.contains("today") { print("REVIEW: [pick] \(t.label)") }
        app.buttons["Set"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("19b-roadmap-after-set")
        rowOrder("workAfter")
        dumpAll("workAfter")
        // the day list
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Dates"].firstMatch.tap()
        snap("19c-dates-after-fixes")
        dumpAll("datesAfter")
        app.buttons["Carry Over"].firstMatch.tap()
        snap("19d-carryover-after-fixes")
        dumpAll("carryAfter")
    }

    func test20_goal7_rentDomain() {
        app.launch()
        start()
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        app.buttons["Go to week"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("20a-go-to-week")
        dumpAll("goto")
        // close whatever opened
        for name in ["Cancel", "Done", "Close"] { let b = app.buttons[name].firstMatch; if b.exists && b.isHittable { b.tap(); break } }
        Thread.sleep(forTimeInterval: 0.8)
        snap("20b-after-close")
        // walk forward to the week of Dec 28
        for _ in 0..<4 { app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("20c-week-dec28")
        openCard("Personal")
        Thread.sleep(forTimeInterval: 0.6)
        snap("20d-dec28-personal")
        dumpTexts("dec28")
        let rentChip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change date of Pay rent' OR label BEGINSWITH 'Change day of Pay rent'")).firstMatch
        if rentChip.exists { rentChip.tap(); Thread.sleep(forTimeInterval: 0.8); snap("20e-rent-date"); dumpAll("rentDate")
            app.buttons["Cancel"].firstMatch.tap() }
        let rentOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first
        rentOpts?.tap(); Thread.sleep(forTimeInterval: 0.8); snap("20f-rent-options"); popoverTexts("rentOpts")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        for _ in 0..<2 { app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Personal")
        Thread.sleep(forTimeInterval: 0.6)
        snap("20g-jan11-personal")
        dumpTexts("jan11")
        let domChip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change date of Renew domain' OR label BEGINSWITH 'Change day of Renew domain'")).firstMatch
        if domChip.exists { domChip.tap(); Thread.sleep(forTimeInterval: 0.8); snap("20h-domain-date"); dumpAll("domDate")
            app.buttons["Cancel"].firstMatch.tap() }
    }

    func test21_goal8_and_10() {
        app.launch()
        start()
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        // Goal 8a: check off the wrong task, then take it back
        openCard("Work")
        app.buttons["Complete Send invoice"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.3)
        snap("21a-wrong-check")
        dumpAll("wrongCheck")
        let undoNote = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'undo'")).firstMatch
        print("REVIEW: undo after check exists: \(undoNote.exists) '\(undoNote.exists ? undoNote.label : "")'")
        let uncheck = app.buttons["Mark Send invoice incomplete"].firstMatch
        if uncheck.exists { uncheck.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("21b-unchecked")
        rowOrder("afterUncheck")
        // Goal 8b: delete one I needed (Dentist), then look for a way back
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        app.buttons["Edit Personal"].tap()
        app.buttons["Delete Dentist"].firstMatch.tap()
        snap("21c-deleted-dentist")
        dumpAll("afterDelete")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'undo' OR label CONTAINS[c] 'restore' OR label CONTAINS[c] 'bring back'")).firstMatch
        if undo.exists { print("REVIEW: undo button '\(undo.label)'"); undo.tap(); Thread.sleep(forTimeInterval: 0.8); snap("21d-after-undo"); dumpTexts("afterUndo") }
        else { print("REVIEW: no undo after delete") }
        if app.buttons["Done editing Personal"].exists { app.buttons["Done editing Personal"].tap() }
        snap("21e-personal-final")
        rowOrder("personalFinal")
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        // Goal 10: one task for this Friday, repeating every week. Count taps.
        var taps = 0
        openCard("Work"); taps += 1
        app.buttons["Add task"].firstMatch.tap(); taps += 1
        dismissKeyboardTip()
        app.textFields["Add task"].firstMatch.typeText("Timesheet every Friday")
        app.buttons["Smart Add"].firstMatch.tap(); taps += 1
        Thread.sleep(forTimeInterval: 3.5)
        snap("21f-timesheet-smart-add")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change day of Timesheet'")).allElementsBoundByIndex { print("REVIEW: [tap10] \(b.label)") }
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
        print("REVIEW: [tap10] note '\(note.exists ? note.label : "none")' taps=\(taps) (+ typing)")
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
        snap("21g-work-final")
        rowOrder("workFinal")
    }

    func test22_goal8_retry() {
        app.launch()
        start()
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
        openCard("Work")
        Thread.sleep(forTimeInterval: 1.5)
        snap("22a-work-open")
        let c = app.buttons["Complete Send invoice"].firstMatch
        print("REVIEW: complete frame \(c.frame)")
        c.tap()
        Thread.sleep(forTimeInterval: 0.3)
        snap("22b-wrong-check")
        dumpAll("wrongCheck")
        let uncheck = app.buttons["Mark Send invoice incomplete"].firstMatch
        if uncheck.exists { uncheck.tap(); print("REVIEW: unchecked") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("22c-unchecked")
        rowOrder("afterUncheck")
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Edit Personal"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Delete Dentist"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.2)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/22d-deleted-fast.png"))
        snap("22e-deleted")
        dumpAll("afterDelete")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'undo' OR label CONTAINS[c] 'restore' OR label CONTAINS[c] 'bring back'")).firstMatch
        if undo.exists { print("REVIEW: undo button '\(undo.label)'"); undo.tap(); Thread.sleep(forTimeInterval: 0.8); snap("22f-after-undo"); dumpTexts("afterUndo") }
        else { print("REVIEW: no undo after delete") }
        if app.buttons["Done editing Personal"].exists { app.buttons["Done editing Personal"].tap() }
        snap("22g-personal-final")
        rowOrder("personalFinal")
    }

    func test23_goal8_bringBack() {
        app.launch()
        start()
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        // try 2: is there a deleted list somewhere? Look in Settings (look only)
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("23a-settings")
        dumpAll("settings")
        app.swipeUp()
        snap("23b-settings-scrolled")
        dumpAll("settings2")
        let recently = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'deleted' OR label CONTAINS[c] 'trash' OR label CONTAINS[c] 'bring back'")).firstMatch
        if recently.exists { print("REVIEW: found '\(recently.label)'"); recently.tap(); Thread.sleep(forTimeInterval: 1); snap("23c-recently-deleted"); dumpAll("recent") }
        for name in ["Done", "Close"] { let b = app.buttons[name].firstMatch; if b.exists && b.isHittable { b.tap(); break } }
        Thread.sleep(forTimeInterval: 1)
        snap("23d-back-main")
    }

    func test24_goal8_undoAtHumanPace() {
        app.launch()
        start()
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        Thread.sleep(forTimeInterval: 1.2)
        rowOrder("before")
        app.buttons["Edit Personal"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Delete Water the plants"].firstMatch.tap()
        let undo = app.buttons["Undo delete"].firstMatch
        if undo.waitForExistence(timeout: 2) { undo.tap(); print("REVIEW: tapped Undo delete") } else { print("REVIEW: no Undo delete") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("24a-after-undo")
        rowOrder("afterUndo")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change day of'")).allElementsBoundByIndex { print("REVIEW: [afterUndo] \(b.label)") }
        if app.buttons["Done editing Personal"].exists { app.buttons["Done editing Personal"].tap() }
        // re-add the dentist I lost
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        dismissKeyboardTip()
        app.textFields["Add task"].firstMatch.typeText("Dentist Friday")
        app.buttons["Smart Add"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 3.5)
        let kbDone = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kbDone.exists && kbDone.isHittable { kbDone.tap() }
        snap("24b-dentist-readded")
        rowOrder("final")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change day of'")).allElementsBoundByIndex { print("REVIEW: [final] \(b.label)") }
        // End of day one: the whole week
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        app.buttons["Open all cards"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("24c-end-of-day-all-open")
        app.swipeUp()
        snap("24d-end-of-day-all-open-2")
    }

    func test25_goal9_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        snap("25a-monday-first-screen")
        dumpAll("mon1")
        app.swipeUp()
        snap("25b-monday-first-screen-scrolled")
        dumpAll("mon2")
        for name in ["Done", "Close", "OK", "Continue", "Got It"] {
            let b = app.buttons[name].firstMatch
            if b.exists && b.isHittable { print("REVIEW: dismiss with \(name)"); b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("25c-monday-main")
        dumpAll("monMain")
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        openCard("Work")
        Thread.sleep(forTimeInterval: 1)
        snap("25d-monday-work")
        dumpTexts("monWork")
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        openCard("Personal")
        Thread.sleep(forTimeInterval: 1)
        snap("25e-monday-personal")
        dumpTexts("monPersonal")
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Dates"].firstMatch.tap()
        snap("25f-monday-dates")
        dumpAll("monDates")
        app.buttons["Carry Over"].firstMatch.tap()
        snap("25g-monday-carry")
        dumpAll("monCarry")
    }

    func test26_goal9_dec28() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 2)
        snap("26a-dec28-first-screen")
        dumpAll("d28first")
        for name in ["Done", "Close", "OK", "Continue", "Got It"] {
            let b = app.buttons[name].firstMatch
            if b.exists && b.isHittable { print("REVIEW: dismiss with \(name)"); b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        openCard("Personal")
        Thread.sleep(forTimeInterval: 1)
        snap("26b-dec28-personal")
        dumpTexts("d28Personal")
        if app.buttons["Close Personal"].exists { app.buttons["Close Personal"].tap() }
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Dates"].firstMatch.tap()
        snap("26c-dec28-dates")
        dumpAll("d28Dates")
    }

    func test27_goal9_whereIsRoadmap_thenDec28() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        for name in ["Done"] { let b = app.buttons[name].firstMatch; if b.exists && b.isHittable { b.tap() } }
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Work")
        Thread.sleep(forTimeInterval: 1)
        snap("27a-last-week-work")
        dumpTexts("lastWork")
        if app.buttons["Close Work"].exists { app.buttons["Close Work"].tap() }
        app.terminate()
        test26_goal9_dec28()
    }

}

extension XCUIElement {
    var hasFocusSafe: Bool { (value(forKey: "hasKeyboardFocus") as? Bool) ?? false }
}
