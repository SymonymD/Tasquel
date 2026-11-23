import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-mei-dates"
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

    /// Watch the tour page by page, then look around the main screen.
    func test01_tour() {
        app.launch()
        for i in 1...7 {
            snap("01-tour-\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) && next.isHittable {
                next.tap()
                continue
            }
            // last page: print buttons and tap the primary one
            let labels = app.buttons.allElementsBoundByIndex.map { $0.label }
            print("REVIEW: tour last page buttons: \(labels)")
            for name in ["Get Started", "Start", "Done", "Continue", "Let's Go", "Begin"] {
                let b = app.buttons[name]
                if b.exists && b.isHittable { b.tap(); break }
            }
            break
        }
        allowSystemAlert()
        snap("01-main-after-tour")
        // open the first card to see what's inside
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open '")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() }
        snap("01-card-open")
    }

    func dumpButtons(_ tag: String) {
        let labels = app.buttons.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)" }
        print("REVIEW: \(tag) buttons: \(labels)")
    }

    /// Finish the tour (turning on calendar events, as Things shows my calendar), then look around.
    func test02_lookAround() {
        app.launch()
        // skip forward to the last page
        for _ in 1...5 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap() } else { break }
        }
        let cal = app.buttons["Turn On Calendar Events"]
        if cal.waitForExistence(timeout: 2) { cal.tap(); allowSystemAlert(); allowSystemAlert("Allow Full Access") }
        snap("02a-tour-calendar-on")
        let go = app.buttons["Let's Go!"]
        if go.waitForExistence(timeout: 3) { go.tap() }
        allowSystemAlert()
        snap("02b-main")
        // open Errands
        let card = app.buttons["Open Errands, no tasks yet"]
        if card.waitForExistence(timeout: 3) { card.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("02c-errands-open")
        dumpButtons("errands-open")
        // close it again by tapping its header if there's a close button
        let close = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close'")).firstMatch
        if close.exists { close.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("02d-closed")
        // the week strip
        let strip = app.buttons["Week days"]
        if strip.waitForExistence(timeout: 2) { strip.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("02e-week-strip-tapped")
        dumpButtons("week-strip")
    }

    func dumpFields(_ tag: String) {
        let tf = app.textFields.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)|\(($0.placeholderValue ?? ""))|\(($0.value as? String) ?? "")" }
        let tv = app.textViews.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)|\(($0.value as? String) ?? "")" }
        print("REVIEW: \(tag) textFields: \(tf) textViews: \(tv)")
    }

    /// Goal 1: Lab, Teaching, Personal categories. Explore Edit first.
    func test03_categories() {
        app.launch()
        let edit = app.buttons["Edit"]
        _ = edit.waitForExistence(timeout: 5)
        edit.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("03a-edit")
        dumpButtons("edit")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add' AND label CONTAINS[c] 'Categor'")).firstMatch
        if add.waitForExistence(timeout: 2) {
            add.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("03b-add-category")
            dumpButtons("add-category")
            dumpFields("add-category")
        }
    }

    /// Goal 1 continued: create Lab.
    func test04_createLab() {
        app.launch()
        let edit = app.buttons["Edit"]
        _ = edit.waitForExistence(timeout: 5)
        edit.tap()
        let add = app.buttons["Add Category"]
        _ = add.waitForExistence(timeout: 3)
        add.tap()
        let create = app.buttons["Create New Category"]
        _ = create.waitForExistence(timeout: 3)
        create.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("04a-create-new")
        dumpButtons("create-new")
        dumpFields("create-new")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.tap()
            field.typeText("Lab")
            snap("04b-typed-lab")
            dumpButtons("typed-lab")
        }
    }

    /// Goal 1: create Lab, Teaching, Personal; remove the starter cards I don't use.
    func test05_setupCategories() {
        app.launch()
        let edit = app.buttons["Edit"]
        _ = edit.waitForExistence(timeout: 5)
        edit.tap()
        let add = app.buttons["Add Category"]
        _ = add.waitForExistence(timeout: 3)
        add.tap()
        for name in ["Lab", "Teaching", "Personal"] {
            let create = app.buttons["Create New Category"]
            if create.waitForExistence(timeout: 3) { create.tap() }
            let kbContinue = app.buttons["Continue"]
            if kbContinue.waitForExistence(timeout: 1) && kbContinue.isHittable { kbContinue.tap() }
            let field = app.textFields["Category name"]
            if field.waitForExistence(timeout: 3) {
                field.tap()
                field.typeText(name)
            }
            let sheetAdd = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.filter { $0.frame.minY < 700 && $0.isHittable }.first
            sheetAdd?.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("05a-added-\(name)")
        }
        let done = app.buttons["Done"].firstMatch
        let doneCheck = app.buttons.matching(identifier: "checkmark").firstMatch
        if doneCheck.exists { doneCheck.tap() } else if done.exists { done.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("05b-after-sheet")
        for old in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            let del = app.buttons["Delete \(old)"]
            if del.waitForExistence(timeout: 2) {
                del.tap()
                Thread.sleep(forTimeInterval: 0.6)
                // confirm if asked
                let confirm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.filter { $0.isHittable && !$0.label.hasPrefix("Delete Errands") && $0.identifier != "minus.circle.fill" }.first
                if old == "Errands" { snap("05c-delete-errands"); dumpButtons("delete-errands") }
                if let c = confirm, c.label == "Delete" || c.label.hasPrefix("Delete \"") || c.label == "Delete Category" { c.tap() }
            }
        }
        snap("05d-after-deletes")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists { doneEditing.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("05e-main")
        dumpButtons("main")
    }

    /// Goal 1: remove the starter cards; then look at adding a task in Lab.
    func test06_deleteDefaultsAndLookAtAdd() {
        app.launch()
        let edit = app.buttons["Edit"]
        _ = edit.waitForExistence(timeout: 5)
        edit.tap()
        Thread.sleep(forTimeInterval: 0.8)
        for old in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            let del = app.buttons["Delete \(old)"]
            if del.waitForExistence(timeout: 2) {
                del.tap()
                Thread.sleep(forTimeInterval: 0.8)
                if old == "Errands" { snap("06a-delete-errands"); dumpButtons("delete-errands") }
                // a confirmation, if any
                for label in ["Delete", "Delete Category", "Delete \"\(old)\""] {
                    let c = app.buttons[label]
                    if c.exists && c.isHittable { c.tap(); break }
                    let s = app.sheets.buttons[label]
                    if s.exists { s.tap(); break }
                    let a = app.alerts.buttons[label]
                    if a.exists { a.tap(); break }
                }
                Thread.sleep(forTimeInterval: 0.5)
            }
        }
        snap("06b-after-deletes")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists { doneEditing.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("06c-main")
        let lab = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Lab'")).firstMatch
        if lab.waitForExistence(timeout: 3) { lab.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        let addTask = app.buttons["Add task"]
        if addTask.waitForExistence(timeout: 3) { addTask.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("06d-add-task-tapped")
        dumpButtons("add-task")
        dumpFields("add-task")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() }
        Thread.sleep(forTimeInterval: 1.2)
    }

    /// Puts the keyboard away with the app's own keyboard button, if it's up.
    func hideKeyboard() {
        let kb = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func closeOpenCard() {
        hideKeyboard()
        let close = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close ' AND NOT label BEGINSWITH 'Close all'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.0) }
    }

    /// Goal 2, phrase 1: type it and see what the field offers.
    func test07_phrase1() {
        app.launch()
        openCard("Lab")
        let addTask = app.buttons["Add task"]
        if addTask.waitForExistence(timeout: 3) { addTask.tap() }
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        field.typeText("Lab meeting slides due Thursday")
        Thread.sleep(forTimeInterval: 1.0)
        snap("07a-phrase1-typed")
        dumpButtons("phrase1-typed")
        let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'smart' OR identifier CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'sparkle'")).firstMatch
        if sparkle.exists {
            print("REVIEW: sparkle button label=\(sparkle.label) id=\(sparkle.identifier)")
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3.5)
            snap("07b-phrase1-sparkle")
            dumpButtons("phrase1-sparkle")
        }
    }

    /// Prints what the screen says about tasks: names with their day values, option buttons, notes.
    /// Walks one snapshot, so a screen that changes mid-way can't fail the test.
    func dumpTasks(_ tag: String) {
        guard let root = try? app.snapshot() else { return }
        func walk(_ e: XCUIElementSnapshot) {
            let v = (e.value as? String) ?? ""
            if e.elementType == .staticText && (!v.isEmpty || e.label.contains("Added") || e.label.contains("·") || e.label.contains("?") || e.label.contains("Moved") || e.label.contains("gone by")) {
                print("REVIEW: \(tag) text: '\(e.label)' value='\(v)'")
            }
            if e.elementType == .button && (e.label.hasPrefix("Task options") || e.label.hasPrefix("Change d") || e.label.hasPrefix("Set ") || e.label.hasPrefix("Move") || e.identifier.hasPrefix("Moved")) {
                print("REVIEW: \(tag) button: '\(e.label)'")
            }
            for c in e.children { walk(c) }
        }
        walk(root)
    }

    /// Makes sure `card` is the open card and its Add Task field has focus.
    func focusAdd(in card: String) {
        if !app.buttons["Edit \(card)"].exists {
            closeOpenCard()
            openCard(card)
            _ = app.buttons["Edit \(card)"].waitForExistence(timeout: 3)
        }
        let field = app.textFields["Add task"]
        if field.exists && field.hasFocus { return }
        let addTask = app.buttons["Add task"]
        if addTask.waitForExistence(timeout: 2) && addTask.isHittable { addTask.tap() }
        else if field.exists { field.tap() }
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Types `phrase` into `card` and taps Smart Add, then records what came of it.
    func smartAdd(_ phrase: String, in card: String, tag: String, accept: String? = nil) {
        focusAdd(in: card)
        print("REVIEW: \(tag) week header: \(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of'")).firstMatch.label) | typed: \(phrase)")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        field.typeText(phrase)
        Thread.sleep(forTimeInterval: 0.4)
        let sparkle = app.buttons["Smart Add"]
        if sparkle.waitForExistence(timeout: 2) { sparkle.tap() } else { print("REVIEW: \(tag) no Smart Add button") }
        _ = app.buttons["Undo Smart Add"].waitForExistence(timeout: 6)
        Thread.sleep(forTimeInterval: 0.3)
        snap(tag)
        dumpTasks(tag)
        var all: [String] = []
        if let root = try? app.snapshot() {
            func walkB(_ e: XCUIElementSnapshot) { if e.elementType == .button { all.append(e.label) }; for c in e.children { walkB(c) } }
            walkB(root)
        }
        let others = all.filter { !["Emoji","Dictate","This Week","shift","next","Done","Close all cards","Open all cards","Settings","Previous week","Next week","Calendar and events","Edit"].contains($0) && !$0.hasPrefix("Open ") && !$0.hasPrefix("Today,") }
        print("REVIEW: \(tag) buttons: \(others)")
        if let want = accept {
            let offer = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", want)).allElementsBoundByIndex.filter { $0.isHittable && ($0.label.hasPrefix("Set ") || $0.label.hasPrefix("Move") || $0.label.hasPrefix("Make")) }.first
            if let o = offer {
                print("REVIEW: \(tag) accepting offer: \(o.label)")
                o.tap()
                Thread.sleep(forTimeInterval: 0.8)
                snap(tag + "-accepted")
                dumpTasks(tag + "-accepted")
            } else { print("REVIEW: \(tag) no offer matching \(want)") }
        }
        let back = app.buttons["Moved Back to This Week"]
        if back.exists && back.isHittable {
            print("REVIEW: \(tag) 'Added to next week' prompt shown; tapping Back to This Week")
            back.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap(tag + "-back")
        }
    }

    /// In the open card, enters its edit mode and deletes the named tasks.
    func deleteTasks(_ names: [String], in card: String, tag: String) {
        focusCardOnly(card)
        let edit = app.buttons["Edit \(card)"]
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        for n in names {
            let del = app.buttons["Delete \(n)"].firstMatch
            if del.waitForExistence(timeout: 2) && del.isHittable {
                del.tap(); Thread.sleep(forTimeInterval: 0.8)
                for label in ["Delete", "Delete Task"] {
                    let a = app.alerts.buttons[label]; if a.exists { a.tap(); break }
                    let sh = app.sheets.buttons[label]; if sh.exists { sh.tap(); break }
                }
            } else { print("REVIEW: \(tag) no delete button for \(n)") }
        }
        snap(tag)
        let done = app.buttons["Done editing \(card)"]
        if done.exists { done.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func focusCardOnly(_ card: String) {
        if !app.buttons["Edit \(card)"].exists && !app.buttons["Done editing \(card)"].exists {
            closeOpenCard()
            openCard(card)
            _ = app.buttons["Edit \(card)"].waitForExistence(timeout: 3)
        }
    }

    /// Goal 2, phrases 2-7 (phrase 2 first with plain Return, to compare).
    func test08_phrases2to7() {
        app.launch()
        focusAdd(in: "Teaching")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        field.typeText("Grade quizzes by Sunday night\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("08a-phrase2-return")
        dumpTasks("08a-phrase2-return")
        // try to remove the plain one: swipe left on it
        let row = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Grade quizzes'")).firstMatch
        if row.exists {
            row.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("08b-swipe-left")
            dumpButtons("08b-swipe-left")
            let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).firstMatch
            if del.exists && del.isHittable { del.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("08c-after-delete")
        }
        smartAdd("Grade quizzes by Sunday night", in: "Teaching", tag: "08d-phrase2-smart")
        smartAdd("Committee meeting the 2nd Tuesday of December", in: "Lab", tag: "08e-phrase3")
        smartAdd("Reading group every other Wednesday", in: "Lab", tag: "08f-phrase4")
        smartAdd("Submit abstract by 12/15", in: "Lab", tag: "08g-phrase5")
        smartAdd("Call Mom this weekend", in: "Personal", tag: "08h-phrase6")
        smartAdd("Thesis chapter draft in two weeks", in: "Lab", tag: "08i-phrase7")
    }

    /// Oops: my swipe went to next week and four tasks landed there. Find how to delete a task.
    func test09_findDelete() {
        app.launch()
        snap("09a-today-main")
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("09b-next-week")
        openCard("Lab")
        snap("09c-next-week-lab")
        // 1) long-press a task
        let t = app.staticTexts["Reading group every other Wednesday"]
        if t.waitForExistence(timeout: 3) {
            t.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 0.8)
            snap("09d-long-press")
            dumpButtons("09d-long-press")
            // dismiss whatever came up
            let cancel = app.buttons["Cancel"]
            if cancel.exists && cancel.isHittable { cancel.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
        // 2) the task options button
        let opts = app.buttons["Task options: Checkbox, One-Time"].firstMatch
        if opts.exists && opts.isHittable {
            opts.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("09e-task-options")
            dumpButtons("09e-task-options")
            let cancel = app.buttons["Cancel"]
            if cancel.exists && cancel.isHittable { cancel.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
        // 3) the card's edit button
        let edit = app.buttons["Edit Lab"]
        if edit.exists && edit.isHittable {
            edit.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("09f-edit-lab")
            dumpButtons("09f-edit-lab")
        }
    }

    /// Clean up what landed in next week by mistake, then redo phrases 2-7 from this week.
    func test10_cleanupAndPhrases2to7() {
        app.launch()
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        deleteTasks(["Committee meeting", "Reading group every other Wednesday", "Submit abstract by 12/15"], in: "Lab", tag: "10a-next-week-lab-cleaned")
        deleteTasks(["Grade quizzes by Sunday night", "Grade quizzes by Sunday night"], in: "Teaching", tag: "10b-next-week-teaching-cleaned")
        app.buttons["This Week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        focusCardOnly("Teaching")
        snap("10c-this-week-teaching")
        dumpTasks("10c")
        if app.buttons["Complete Grade quizzes by Sunday night"].exists {
            deleteTasks(["Grade quizzes by Sunday night"], in: "Teaching", tag: "10d-this-week-teaching-cleaned")
        }
        smartAdd("Grade quizzes by Sunday night", in: "Teaching", tag: "10e-p02-grade-quizzes", accept: "December 6")
        smartAdd("Committee meeting the 2nd Tuesday of December", in: "Lab", tag: "10f-p03-committee", accept: "December 8")
        smartAdd("Reading group every other Wednesday", in: "Lab", tag: "10g-p04-reading-group")
        smartAdd("Submit abstract by 12/15", in: "Lab", tag: "10h-p05-abstract", accept: "December 15")
        smartAdd("Call Mom this weekend", in: "Personal", tag: "10i-p06-call-mom")
        smartAdd("Thesis chapter draft in two weeks", in: "Lab", tag: "10j-p07-thesis", accept: "December 16")
    }

    /// Phrases 8-13 and my own.
    func test11_phrases8to16() {
        app.launch()
        let back = app.buttons["Moved Back to This Week"]
        if back.waitForExistence(timeout: 2) { back.tap() }
        let thisWeek = app.buttons["This Week"].firstMatch
        if !app.staticTexts["Week of Nov 30"].exists && thisWeek.exists { thisWeek.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("11c0-start")
        smartAdd("Renew library books before the 10th", in: "Personal", tag: "11c-p10-library", accept: "December 10")
        smartAdd("Conference deadline Jan 8", in: "Lab", tag: "11d-p11-conference", accept: "January 8")
        smartAdd("Laundry tonight", in: "Personal", tag: "11e-p12-laundry")
        smartAdd("Read the Nguyen paper someday", in: "Lab", tag: "11f-p13-nguyen")
        smartAdd("Start the poster Monday, due the 18th", in: "Lab", tag: "11g-p14-poster", accept: "December 18")
        smartAdd("TA meeting Friday at 3pm", in: "Teaching", tag: "11h-p15-ta-meeting")
        smartAdd("Order lab mice by end of next week", in: "Lab", tag: "11i-p16-mice", accept: "December 1")
    }

    /// Goal 3: "next week" and "next Monday"; then start looking at how to fix a task.
    func test12_nextWeekAndExploreFix() {
        app.launch()
        smartAdd("Book flights home next week", in: "Personal", tag: "12a-next-week")
        smartAdd("Book flights home next Monday", in: "Personal", tag: "12b-next-monday")
        // where are they? look at next week
        hideKeyboard()
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("12c-next-week-view")
        dumpTasks("12c")
        app.buttons["This Week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        // Goal 4 exploration: in Lab, tap the name of Lab meeting slides
        closeOpenCard()
        openCard("Lab")
        let name = app.staticTexts["Lab meeting slides"]
        if name.waitForExistence(timeout: 3) {
            name.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("12d-tap-name")
            dumpButtons("12d-tap-name")
            dumpFields("12d-tap-name")
            hideKeyboard()
        }
        let day = app.buttons["Change day of Lab meeting slides"]
        if day.waitForExistence(timeout: 2) {
            day.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("12e-change-day")
            dumpButtons("12e-change-day")
            let cancel = app.buttons["Cancel"]
            if cancel.exists && cancel.isHittable { cancel.tap() }
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("12f-after")
    }

    /// Renames a task by tapping its name, as a person would, and returns.
    func rename(_ old: String, to new: String, tag: String) {
        let name = app.staticTexts[old].firstMatch
        guard name.waitForExistence(timeout: 3) else { print("REVIEW: \(tag) no task named \(old)"); return }
        name.tap()
        let field = app.textFields["Task name"]
        guard field.waitForExistence(timeout: 3) else { print("REVIEW: \(tag) no name field"); return }
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let current = (field.value as? String) ?? old
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2))
        field.typeText(new)
        Thread.sleep(forTimeInterval: 0.3)
        snap(tag + "-typing")
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 0.8)
        hideKeyboard()
        snap(tag)
    }

    /// Opens a task's options panel (from its options button).
    func openOptions(_ task: String) -> Bool {
        // the options button follows the task's Complete button in the tree; find the one in the same row by y
        let complete = app.buttons["Complete \(task)"].firstMatch
        guard complete.waitForExistence(timeout: 3) else { print("REVIEW: no task \(task)"); return false }
        let y = complete.frame.midY
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.min { abs($0.frame.midY - y) < abs($1.frame.midY - y) }
        guard let o = opts else { return false }
        o.tap()
        Thread.sleep(forTimeInterval: 1.0)
        return true
    }

    func tapPanel(_ label: String) {
        let b = app.buttons[label].firstMatch
        if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 0.6) } else { print("REVIEW: panel has no \(label)") }
    }

    /// Goal 4, part 1: the slides and quizzes as deadlines that stay; library books get a date.
    func test13_fixesPart1() {
        app.launch()
        openCard("Lab")
        // Fix 1: slides should stay until done -> Carry Over
        if openOptions("Lab meeting slides") {
            tapPanel("Carry Over")
            snap("13a-slides-carry-over-picked")
            tapPanel("Done")
            snap("13b-slides-fixed")
            dumpTasks("13b")
        }
        closeOpenCard()
        openCard("Teaching")
        rename("Grade quizzes by Sunday night", to: "Grade quizzes", tag: "13c-quizzes-renamed")
        if openOptions("Grade quizzes") {
            tapPanel("Carry Over")
            tapPanel("Done")
            snap("13d-quizzes-fixed")
            dumpTasks("13d")
        }
        closeOpenCard()
        openCard("Personal")
        rename("Renew library books before the 10th", to: "Renew library books", tag: "13e-library-renamed")
        if openOptions("Renew library books") {
            tapPanel("Add a date")
            snap("13f-date-picker")
            dumpButtons("13f-date-picker")
        }
    }

    /// Goal 4, part 2: library date, Call Mom on Saturday, reading group repeating, renames.
    func test14_fixesPart2() {
        app.launch()
        openCard("Personal")
        // Library: Until Wednesday Dec 9 (renew BEFORE the 10th)
        if openOptions("Renew library books") {
            tapPanel("Add a date")
            tapPanel("Wednesday, December 9")
            snap("14a-library-date-picked")
            tapPanel("Set")
            snap("14b-library-set")
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.6) }
            snap("14c-library-fixed")
            dumpTasks("14c")
        }
        // Call Mom: Saturday
        if openOptions("Call Mom") {
            tapPanel("Saturday")
            snap("14d-mom-saturday-picked")
            tapPanel("Done")
            snap("14e-mom-fixed")
            dumpTasks("14e")
        }
        closeOpenCard()
        openCard("Lab")
        rename("Reading group every other Wednesday", to: "Reading group", tag: "14f-reading-renamed")
        if openOptions("Reading group") {
            tapPanel("Repeating")
            snap("14g-reading-repeating")
            let weekly = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Weekly' OR label CONTAINS[c] 'Every'")).firstMatch
            if weekly.exists { print("REVIEW: interval button: \(weekly.label)"); weekly.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("14h-reading-interval")
            dumpButtons("14h-reading-interval")
        }
    }

    /// Goal 4, part 3: every other Wednesday (look in the date picker's Repeat), and the name fixes.
    func test15_fixesPart3() {
        app.launch()
        openCard("Lab")
        snap("15a-lab-before")
        if openOptions("Reading group") {
            snap("15b-reading-options")
            tapPanel("Add a date")
            snap("15c-reading-date-picker")
            let rep = app.buttons["Repeat"].firstMatch
            if rep.waitForExistence(timeout: 2) {
                rep.tap(); Thread.sleep(forTimeInterval: 0.8)
                snap("15d-repeat-menu")
                dumpButtons("15d-repeat-menu")
                let two = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '2 weeks' OR label CONTAINS[c] 'two weeks' OR label CONTAINS[c] 'other week' OR label CONTAINS[c] 'Biweekly' OR label CONTAINS[c] 'fortnight'")).firstMatch
                if two.exists { print("REVIEW: found \(two.label)"); two.tap(); Thread.sleep(forTimeInterval: 0.6) }
                else { app.buttons["Cancel"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
            }
            snap("15e-after-repeat-menu")
            dumpButtons("15e")
        }
    }

    func goNextWeek(_ n: Int = 1) {
        hideKeyboard()
        for _ in 0..<n { app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 0.9) }
    }

    func backToThisWeek() {
        hideKeyboard()
        let b = app.buttons["This Week"].firstMatch
        if b.exists { b.tap(); Thread.sleep(forTimeInterval: 1.0) }
    }

    /// Goal 4, part 4: names, office hours this Thursday, the poster's due date, the conference deadline.
    func test16_fixesPart4() {
        app.launch()
        openCard("Lab")
        rename("Pick up reagents tomorrow morning", to: "Pick up reagents (morning)", tag: "16a-reagents-renamed")
        rename("Order lab mice by end of", to: "Order lab mice", tag: "16b-mice-renamed")
        closeOpenCard()
        openCard("Teaching")
        rename("TA meeting Friday at 3pm", to: "TA meeting 3pm", tag: "16c-ta-renamed")
        smartAdd("Office hours Thursday", in: "Teaching", tag: "16d-office-hours-thursday")
        hideKeyboard()
        closeOpenCard()
        // the poster, next week
        goNextWeek()
        openCard("Lab")
        rename("Start the poster Monday, due the 18th", to: "Start the poster", tag: "16e-poster-renamed")
        if openOptions("Start the poster") {
            tapPanel("Carry Over")
            tapPanel("Add a date")
            snap("16f-poster-date-picker")
            tapPanel("Friday, December 18")
            tapPanel("Set")
            snap("16g-poster-date-set")
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.6) }
            snap("16h-poster-fixed")
            dumpTasks("16h")
            let back = app.buttons["Moved Back to This Week"]
            if back.exists { print("REVIEW: poster moved prompt"); snap("16h2-poster-moved") ; app.buttons["Moved OK"].firstMatch.tap() }
        }
        closeOpenCard()
        // the conference deadline, week of Jan 4
        backToThisWeek()
        goNextWeek(5)
        snap("16i-week-of-jan4")
        openCard("Lab")
        if openOptions("Conference deadline") {
            tapPanel("Carry Over")
            snap("16j-conference-carry-over")
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("16k-conference-after")
            dumpTasks("16k")
        }
        backToThisWeek()
        closeOpenCard()
        openCard("Lab")
        snap("16l-this-week-lab")
        dumpTasks("16l")
    }

    /// Goal 5 (see the week's dates) and goal 6 (a wrong date fixed; a date removed); then Help.
    func test17_weekViewMistakeHelp() {
        app.launch()
        let strip = app.buttons["Week days"]
        strip.tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("17a-dropdown-this-week")
        dumpTasks("17a")
        hideKeyboard()
        strip.tap(); Thread.sleep(forTimeInterval: 0.8)
        goNextWeek()
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("17b-dropdown-next-week")
        dumpTasks("17b")
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 0.8)
        backToThisWeek()
        // goal 6: wrong date on the thesis chapter, then fix it
        openCard("Lab")
        let thesisDate = app.buttons["Change date of Thesis chapter draft"]
        if thesisDate.waitForExistence(timeout: 3) {
            thesisDate.tap(); Thread.sleep(forTimeInterval: 1.0)
            snap("17c-thesis-change-date")
            dumpButtons("17c")
            tapPanel("Thursday, December 17")
            tapPanel("Set")
            snap("17d-thesis-wrong-date")
            dumpTasks("17d")
            app.buttons["Change date of Thesis chapter draft"].tap(); Thread.sleep(forTimeInterval: 1.0)
            tapPanel("Wednesday, December 16")
            tapPanel("Set")
            snap("17e-thesis-fixed")
            dumpTasks("17e")
        }
        closeOpenCard()
        // take the date off one Book flights home entirely
        openCard("Personal")
        let bfDate = app.buttons["Change date of Book flights home"].firstMatch
        if bfDate.waitForExistence(timeout: 3) {
            bfDate.tap(); Thread.sleep(forTimeInterval: 1.0)
            snap("17f-flights-date-picker")
            dumpButtons("17f")
            let remove = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Remove' OR label CONTAINS[c] 'Clear' OR label CONTAINS[c] 'No date' OR label CONTAINS[c] 'Delete date'")).firstMatch
            if remove.exists { print("REVIEW: remove-date control: \(remove.label)"); remove.tap(); Thread.sleep(forTimeInterval: 0.8) }
            else { let c = app.buttons["Cancel"].firstMatch; if c.exists { c.tap(); Thread.sleep(forTimeInterval: 0.6) } }
            snap("17g-flights-after")
            dumpTasks("17g")
        }
        closeOpenCard()
        // Help
        app.buttons["Settings"].tap(); Thread.sleep(forTimeInterval: 1.2)
        snap("17h-settings")
        dumpButtons("17h-settings")
    }

    func dumpTexts(_ tag: String) {
        guard let root = try? app.snapshot() else { return }
        var out: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            if (e.elementType == .staticText || e.elementType == .button || e.elementType == .cell) && !e.label.isEmpty { out.append("[\(e.elementType.rawValue)] \(e.label)") }
            for c in e.children { walk(c) }
        }
        walk(root)
        print("REVIEW: \(tag) texts:\n" + out.joined(separator: "\n"))
    }

    /// Stuck on "every other Wednesday" and on a task with both a do day and a due date: open Help.
    /// Then the end-of-day look at everything.
    func test18_helpAndEndOfDay() {
        app.launch()
        app.buttons["Settings"].tap(); Thread.sleep(forTimeInterval: 1.2)
        var help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        var tries = 0
        while !(help.exists && help.isHittable) && tries < 6 {
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6); tries += 1
            help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        }
        snap("18a-settings-scrolled")
        dumpTexts("18a")
        if help.exists && help.isHittable {
            help.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("18b-help")
            dumpTexts("18b")
        }
    }

    /// Where is Help? Read Settings screen by screen; then try the logo.
    func test19_findHelp() {
        app.launch()
        app.buttons["Settings"].tap(); Thread.sleep(forTimeInterval: 1.2)
        for i in 0..<4 {
            dumpTexts("19-settings-\(i)")
            snap("19a-settings-\(i)")
            let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help' OR label CONTAINS[c] 'Tour' OR label CONTAINS[c] 'How '")).firstMatch
            if help.exists && help.isHittable {
                print("REVIEW: found help: \(help.label)")
                help.tap(); Thread.sleep(forTimeInterval: 1.2)
                snap("19b-help")
                dumpTexts("19b-help")
                return
            }
            app.swipeUp(velocity: 400); Thread.sleep(forTimeInterval: 0.6)
        }
    }

    /// Help's Dates and Modes pages; then the end-of-day look with every card open.
    func test20_helpDatesAndEndOfDay() {
        app.launch()
        app.buttons["Settings"].tap(); Thread.sleep(forTimeInterval: 1.2)
        var help = app.buttons["How to Use Tasquel"]
        var tries = 0
        while !(help.exists && help.isHittable) && tries < 5 { app.swipeUp(velocity: 400); Thread.sleep(forTimeInterval: 0.6); tries += 1; help = app.buttons["How to Use Tasquel"] }
        help.tap(); Thread.sleep(forTimeInterval: 1.2)
        for tab in ["Dates", "Modes"] {
            let t = app.buttons[tab].firstMatch
            if t.waitForExistence(timeout: 2) {
                let w = app.windows.firstMatch.frame.width
                var n = 0
                while (t.frame.maxX > w || t.frame.minX < 0) && n < 3 {
                    let row = app.buttons["Cards"].firstMatch
                    row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.05, thenDragTo: row.coordinate(withNormalizedOffset: CGVector(dx: -3.0, dy: 0.5)))
                    Thread.sleep(forTimeInterval: 0.8); n += 1
                }
                print("REVIEW: tab \(tab) frame \(t.frame)")
                t.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                Thread.sleep(forTimeInterval: 1.0)
            }
            snap("20a-help-\(tab)")
            dumpTexts("20a-help-\(tab)")
            app.swipeUp(velocity: 400); Thread.sleep(forTimeInterval: 0.6)
            dumpTexts("20b-help-\(tab)-more")
        }
        app.terminate()
        app.launch()
        let openAll = app.buttons["Open all cards"]
        if openAll.waitForExistence(timeout: 3) { openAll.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("20c-end-of-day-1")
        app.swipeUp(velocity: 400); Thread.sleep(forTimeInterval: 0.8)
        snap("20d-end-of-day-2")
        app.swipeUp(velocity: 400); Thread.sleep(forTimeInterval: 0.8)
        snap("20e-end-of-day-3")
    }

    /// Goal 7a: Monday, December 7. What opens by itself?
    func test21_dec7() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2.5)
        snap("21a-dec7-open")
        dumpTexts("21a")
        app.swipeUp(velocity: 300); Thread.sleep(forTimeInterval: 0.8)
        snap("21b-dec7-open-scrolled")
        dumpTexts("21b")
    }

    /// Goal 7a continued: what carried over, where are the slides and the quizzes, what's due this week.
    func test22_dec7Details() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2.0)
        let carried = app.buttons["Carried Over"].firstMatch
        if carried.waitForExistence(timeout: 3) {
            carried.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("22a-last-week-carried")
            dumpTexts("22a")
            app.swipeUp(velocity: 300); Thread.sleep(forTimeInterval: 0.6)
            snap("22b-last-week-carried-2")
            dumpTexts("22b")
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("22c-dec7-main")
        openCard("Lab")
        snap("22d-dec7-lab")
        dumpTasks("22d")
        closeOpenCard()
        openCard("Teaching")
        snap("22e-dec7-teaching")
        dumpTasks("22e")
        closeOpenCard()
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("22f-dec7-dates")
        dumpTexts("22f")
    }

    /// Reads the Last Week sheet, all three tabs, if it opened.
    func readLastWeek(_ prefix: String) {
        Thread.sleep(forTimeInterval: 2.0)
        snap(prefix + "a-open")
        dumpTexts(prefix + "a")
        for tab in ["Left Behind", "Carried Over", "Done"] {
            let t = app.buttons[tab].firstMatch
            if t.exists && t.isHittable {
                t.tap(); Thread.sleep(forTimeInterval: 0.8)
                snap(prefix + "b-" + tab.replacingOccurrences(of: " ", with: "-"))
                dumpTexts(prefix + "b-" + tab)
                app.swipeUp(velocity: 300); Thread.sleep(forTimeInterval: 0.6)
                dumpTexts(prefix + "c-" + tab + "-more")
                app.swipeDown(velocity: 300); Thread.sleep(forTimeInterval: 0.6)
            }
        }
        let done = app.buttons.matching(identifier: "checkmark").firstMatch
        if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 1.0) }
    }

    /// Goal 7b: Monday, December 14. Where are the abstract and the library books?
    func test23_dec14() {
        launch(on: "2026-12-14")
        readLastWeek("23")
        snap("23d-main")
        openCard("Lab")
        snap("23e-lab")
        dumpTasks("23e")
        closeOpenCard()
        openCard("Personal")
        snap("23f-personal")
        dumpTasks("23f")
        closeOpenCard()
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("23g-dates")
        dumpTexts("23g")
    }

    /// Goal 7c: Wednesday, December 16. Is the thesis chapter due today, and shown so?
    func test24_dec16() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 2.0)
        snap("24a-open")
        dumpTexts("24a")
        openCard("Lab")
        snap("24b-lab")
        dumpTasks("24b")
        closeOpenCard()
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("24c-dates")
        dumpTexts("24c")
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 0.8)
        // and the week after, at the end of my first look: where is the conference deadline?
        app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("24d-next-week-dates")
        dumpTexts("24d")
    }

    /// Goal 7c continued: the abstract was due yesterday and isn't in Lab. Where is it?
    func test25_dec16WhereIsAbstract() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.0)
        let lw = app.buttons["Last Week"].firstMatch
        print("REVIEW: Last Week button exists: \(lw.exists)")
        if lw.exists { lw.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("25a-last-week-from-dropdown")
        dumpTexts("25a")
        app.swipeUp(velocity: 300); Thread.sleep(forTimeInterval: 0.6)
        dumpTexts("25b")
    }
}
