import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-rosa-goals2"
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


    func test01_tour() {
        app.launch()
        for i in 1...5 {
            snap("01-tour-page\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) { next.tap() }
            else {
                // last page may have a different button
                let done = app.buttons.matching(NSPredicate(format: "label IN {'Get Started','Done','Start','Continue'}")).firstMatch
                if done.exists { done.tap() }
            }
        }
        snap("01-after-tour")
        let b = app.buttons.matching(NSPredicate(format: "label IN {'Get Started','Done','Start','Continue','Let\\'s Go'}")).firstMatch
        if b.exists { b.tap() }
        snap("01-home")
        app.buttons["Edit"].tap()
        snap("01-edit-mode")
    }


    func test02_editLook() {
        app.launch()
        snap("02a-home")
        app.buttons["Edit"].tap()
        snap("02b-edit-mode")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add'")).firstMatch
        if add.waitForExistence(timeout: 2) {
            print("REVIEW: add button: \(add.label)")
            add.tap()
            snap("02c-add-category")
        }
    }


    func test03_createMoney() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 3))
        create.tap()
        snap("03a-new-category-form")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            print("REVIEW: field placeholder \(field.placeholderValue ?? "-") label \(field.label)")
            field.tap()
            field.typeText("Money")
            snap("03b-typed-money")
        }
    }


    /// Creates a category from the Add Category sheet (already open), picking an icon whose label matches.
    func createCategory(_ name: String, iconWords: [String], step: String) {
        let create = app.buttons["Create New Category"]
        if create.waitForExistence(timeout: 3) { create.tap() }
        let field = app.textFields["Category name"].exists ? app.textFields["Category name"] : app.textFields.firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        field.tap()
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 1) { cont.tap() }
        field.typeText(name)
        let iconButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if iconButton.exists {
            iconButton.tap()
            snap("\(step)-icon-picker")
            var picked = false
            for w in iconWords {
                let b = app.buttons.matching(NSPredicate(format: "label == %@", w)).firstMatch
                if b.exists && !b.isHittable {
                    let star = app.buttons.matching(NSPredicate(format: "label == 'Exercise'")).firstMatch
                    if star.exists { star.swipeUp(velocity: .slow) }
                    Thread.sleep(forTimeInterval: 0.5)
                }
                if b.exists && b.isHittable {
                    print("REVIEW: picking icon \(b.label) for \(w)")
                    b.tap(); picked = true; break
                }
            }
            if !picked { print("REVIEW: no icon matched \(iconWords)") }
            snap("\(step)-icon-picked")
        }
        // the form's own Add Category button (not the toolbar one)
        let adds = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
        print("REVIEW: Add Category buttons: \(adds.map { $0.frame })")
        if let formAdd = adds.filter({ $0.isHittable && $0.frame.minY < 700 }).first { formAdd.tap() }
        else { app.buttons["Add Category"].firstMatch.tap() }
        snap("\(step)-added")
    }

    func test04_createCategories() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        createCategory("Book Club", iconWords: ["Reading"], step: "04b-bookclub")
        let done = app.buttons["Done"]
        if done.exists { done.tap() }
        snap("04c-after-sheet")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.waitForExistence(timeout: 2) { doneEditing.tap() }
        snap("04d-home-with-categories")
    }


    func card(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
    }

    func test05_openMoney() {
        app.launch()
        snap("05a-home")
        card("Money").tap()
        snap("05b-money-open")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if add.waitForExistence(timeout: 3) {
            add.tap()
            snap("05c-add-task")
        } else { print("REVIEW: no Add Task button") }
    }


    func dumpButtons(_ tag: String) {
        let labels = app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }
        print("REVIEW: [\(tag)] buttons: \(labels)")
    }

    func test06_phrase1() {
        app.launch()
        snap("06-start")
        let field = openCard("Money")
        field.typeText("Save $150 a week for the trip")
        snap("06a-phrase1-typed")
        dumpButtons("typed")
        let sparkles = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sparkle' OR identifier CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'Smart'")).firstMatch
        if sparkles.exists {
            print("REVIEW: sparkles button: \(sparkles.label) / \(sparkles.identifier)")
            sparkles.tap()
            Thread.sleep(forTimeInterval: 3)
            snap("06b-phrase1-sparkles")
            dumpButtons("after sparkles")
        }
    }


    /// Scrolls the page until `el` is comfortably on screen (above the bottom bar).
    func scrollTo(_ el: XCUIElement, maxY: CGFloat = 760) {
        var tries = 0
        while el.exists && (el.frame.maxY > maxY || !el.isHittable) && tries < 6 {
            app.swipeUp(velocity: .slow); tries += 1
        }
        tries = 0
        while el.exists && el.frame.minY < 140 && tries < 6 {
            app.swipeDown(velocity: .slow); tries += 1
        }
    }

    /// Opens a card if it's closed; returns the Add Task field (focused).
    @discardableResult
    func openCard(_ name: String, focusAdd: Bool = true) -> XCUIElement {
        if !app.buttons["Close \(name)"].exists {
            let c = card(name)
            scrollTo(c)
            c.tap()
            _ = app.buttons["Close \(name)"].waitForExistence(timeout: 3)
        }
        let field = app.textFields["Add task"]
        guard focusAdd else { return field }
        if field.exists && field.hasFocus { return field }
        let addBtn = app.buttons["Add task"]
        if addBtn.exists {
            scrollTo(addBtn)
            addBtn.tap()
        }
        _ = field.waitForExistence(timeout: 3)
        if field.exists && !field.hasFocus { field.tap() }
        if !field.exists { snap("debug-open-\(name)") }
        return field
    }


    func noteText() -> String {
        let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added' OR label CONTAINS 'Smart Add' OR label CONTAINS[c] 'couldn'")).allElementsBoundByIndex.map { $0.label }
        return t.joined(separator: " | ")
    }

    func smartAdd(_ phrase: String, in category: String, step: String, save: Bool = true) {
        let field = openCard(category)
        if !field.exists { print("REVIEW: no add field for \(phrase)"); return }
        field.typeText(phrase)
        snap("\(step)-typed")
        let sparkles = app.buttons["Smart Add"]
        if sparkles.exists {
            sparkles.tap()
            Thread.sleep(forTimeInterval: 3.5)
        } else { print("REVIEW: no Smart Add for \(phrase)") }
        snap("\(step)-smart")
        print("REVIEW: [\(phrase)] note: \(noteText())")
        if save {
            let sg = app.buttons["Save Goal"]
            if sg.exists { sg.tap(); Thread.sleep(forTimeInterval: 0.5); snap("\(step)-saved") }
        }
    }

    func test07_phrases() {
        app.launch()
        snap("07-start")
        smartAdd("Trip fund $3,000 by June", in: "Money", step: "07a-tripfund")
        smartAdd("No-spend days: 3 this week", in: "Money", step: "07b-nospend")
        smartAdd("Pay the electric bill Friday", in: "Money", step: "07c-bill")
        let close = app.buttons["Close Money"]
        if close.exists && close.isHittable { close.tap() }
        smartAdd("Read 50 pages a week for book club", in: "Book Club", step: "07d-read")
        snap("07e-end")
    }


    func test08_phrases2() {
        app.launch()
        snap("08-start")
        smartAdd("Pay the electric bill Friday", in: "Money", step: "08a-bill")
        let close = app.buttons["Close Money"]
        if close.exists && close.isHittable { close.tap() }
        smartAdd("Read 50 pages a week for book club", in: "Book Club", step: "08b-read")
        let done = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if done.exists { done.tap() }
        snap("08c-end")
    }


    func test09_lookMoney() {
        app.launch()
        card("Money").tap()
        snap("09a-money-open")
        app.swipeUp(velocity: .slow)
        snap("09b-money-scrolled")
    }


    func hideKeyboard() {
        let k = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if k.exists && k.isHittable { k.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func closeCard(_ name: String) {
        hideKeyboard()
        let c = app.buttons["Close \(name)"]
        if c.exists { scrollTo(c); if c.isHittable { c.tap() } }
        Thread.sleep(forTimeInterval: 0.5)
    }

    func test10_read() {
        app.launch()
        closeCard("Money")
        smartAdd("Read 50 pages a week for book club", in: "Book Club", step: "10a-read")
        hideKeyboard()
        snap("10b-end")
    }


    /// The button labelled `label` belonging to the task row titled `task` (the first one below its title).
    func rowButton(_ label: String, task: String) -> XCUIElement? {
        let title = app.staticTexts[task]
        guard title.exists else { print("REVIEW: no task titled \(task)"); return nil }
        let y = title.frame.minY
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        return all.filter { $0.frame.minY > y - 30 }.min(by: { $0.frame.minY < $1.frame.minY })
    }

    /// Taps "Type an amount" under a task and types the amount, as a person would.
    func typeAmount(_ amount: String, task: String, step: String) {
        if let t = Optional(app.staticTexts[task]), t.exists { scrollTo(t, maxY: 600) }
        guard let plus = rowButton("Type an amount", task: task) else { return }
        plus.tap()
        snap("\(step)-amount-open")
        let focused = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        let f = focused.exists ? focused : app.textFields.allElementsBoundByIndex.last!
        print("REVIEW: amount field: label=\(f.label) placeholder=\(f.placeholderValue ?? "-") value=\(String(describing: f.value))")
        f.typeText(amount)
        snap("\(step)-amount-typed")
        let ok = app.buttons["Add amount"]
        if ok.exists && ok.isHittable { ok.tap() } else { f.typeText("\n") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(step)-amount-done")
    }

    func test11_wednesdayLog() {
        app.launch()
        openCard("Money", focusAdd: false)
        typeAmount("40", task: "Save for the trip", step: "11a-save40")
        typeAmount("40", task: "Trip fund by June", step: "11b-fund40")
        hideKeyboard()
        closeCard("Money")
        openCard("Book Club", focusAdd: false)
        typeAmount("18", task: "Read for book club", step: "11c-read18")
        hideKeyboard()
        snap("11d-end")
    }


    func clearAndType(_ f: XCUIElement, _ text: String) {
        f.tap()
        Thread.sleep(forTimeInterval: 0.3)
        let current = (f.value as? String) ?? ""
        let n = max(current.count, 6)
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: n))
        f.typeText(text)
    }

    func test12_changeReading() {
        app.launch()
        snap("12a-start")
        openCard("Book Club", focusAdd: false)
        guard let edit = rowButton("Edit goal", task: "Read for book club") else { return }
        edit.tap()
        snap("12b-goal-editor")
        let target = app.textFields["Target"]
        clearAndType(target, "70")
        snap("12c-target-70")
        let stepField = app.textFields["Auto"].exists ? app.textFields["Auto"] : app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        clearAndType(stepField, "10")
        snap("12d-step-10")
        hideKeyboard()
        snap("12e-before-save")
        app.buttons["Save Goal"].tap()
        snap("12f-saved")
        openCard("Money", focusAdd: false)
        snap("12g-money-check")
    }


    func dismissMenu() {
        // tap an empty spot near the top title, as a person would
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    func test13_lookForAlert() {
        app.launch()
        closeCard("Book Club")
        openCard("Money", focusAdd: false)
        snap("13a-money-check")
        if let opt = rowButton("Task options: Goal, Repeating", task: "Save for the trip") {
            opt.tap()
            snap("13b-task-options")
            dismissMenu()
        }
        let title = app.staticTexts["Save for the trip"]
        title.press(forDuration: 1.2)
        snap("13c-longpress-task")
        dismissMenu()
        snap("13c2-after-dismiss")
        app.staticTexts["Save for the trip"].tap()
        snap("13d-tap-title")
        hideKeyboard()
        dismissMenu()
        if let edit = rowButton("Edit goal", task: "Save for the trip") {
            edit.tap()
            snap("13e-goal-editor")
            app.swipeUp(velocity: .slow)
            snap("13e2-goal-editor-scrolled")
            let cancel = app.buttons["Cancel editing goal"]
            if cancel.exists && cancel.isHittable { cancel.tap() }
        }
    }


    func test14_alertTries() {
        app.launch()
        openCard("Money", focusAdd: false)
        // try 1: the task options' date button, hoping for a time
        if let opt = rowButton("Task options: Goal, Repeating", task: "Save for the trip") {
            opt.tap()
            let addDate = app.buttons["Add a date"]
            if addDate.waitForExistence(timeout: 2) {
                addDate.tap()
                snap("14a-add-a-date")
                let dp = app.datePickers.firstMatch
                print("REVIEW: datepickers=\(app.datePickers.count)")
                _ = dp
                // back out without choosing
                let cancel = app.buttons.matching(NSPredicate(format: "label IN {'Cancel','Back','Close'}")).firstMatch
                if cancel.exists && cancel.isHittable { cancel.tap() }
                snap("14b-after-date")
            }
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.filter { $0.isHittable }.first
            done?.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        snap("14c-after-options")
        // try 2: say it the Reminders way
        smartAdd("Transfer $150 to savings every Friday at 9 AM", in: "Money", step: "14d-transfer")
        hideKeyboard()
        snap("14e-after-transfer")
    }


    func test15_settingsHelp() {
        app.launch()
        openCard("Money", focusAdd: false)
        let t = app.staticTexts["Transfer to savings at 9 AM"]
        if t.exists {
            scrollTo(t, maxY: 500)
            if let edit = rowButton("Edit goal", task: "Transfer to savings at 9 AM") {
                edit.tap()
                let del = app.buttons["Delete task"]
                if del.waitForExistence(timeout: 2) { scrollTo(del); del.tap() }
                snap("15a-deleted-transfer")
                let confirm = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).allElementsBoundByIndex.filter { $0.isHittable && $0.label != "Delete task" }
                print("REVIEW: delete confirm candidates: \(confirm.map { $0.label })")
            }
        }
        closeCard("Money")
        app.buttons["Settings"].tap()
        snap("15b-settings")
        app.swipeUp(velocity: .slow)
        snap("15c-settings-scrolled")
        app.swipeUp(velocity: .slow)
        snap("15d-settings-scrolled2")
    }


    func openHelp() {
        app.buttons["Settings"].tap()
        let help = app.buttons["How to Use Tasquel"]
        var tries = 0
        while !(help.exists && help.isHittable) && tries < 5 { app.swipeUp(velocity: .slow); tries += 1 }
        help.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func test16_helpAlert() {
        app.launch()
        openHelp()
        snap("16a-help")
        var all: [String] = []
        for i in 0..<12 {
            let texts = app.staticTexts.allElementsBoundByIndex.map { $0.label }
            all.append(contentsOf: texts)
            if i < 3 { snap("16b-help-page\(i)") }
            app.swipeUp(velocity: .fast)
        }
        var seen = Set<String>()
        let uniq = all.filter { seen.insert($0).inserted }
        try? uniq.joined(separator: "\n").write(toFile: "\(shotDir)/16-help-text.txt", atomically: true, encoding: .utf8)
    }


    func test17_helpTabs() {
        app.launch()
        openHelp()
        let tabNames = ["Weeks", "Cards", "Tasks", "Types", "Goals", "Lists", "Dates", "Smart Add", "Calendar", "Tips"]
        let allButtons = app.buttons.allElementsBoundByIndex.map { $0.label }
        print("REVIEW: help buttons: \(allButtons)")
        for name in tabNames {
            let tab = app.buttons[name]
            if !tab.exists { continue }
            if !tab.isHittable {
                app.buttons["Weeks"].swipeLeft(velocity: .slow)
            }
            if !tab.isHittable { continue }
            tab.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("17-help-\(name)")
            var all: [String] = []
            for _ in 0..<10 {
                all.append(contentsOf: app.staticTexts.allElementsBoundByIndex.map { $0.label })
                app.swipeUp(velocity: .fast)
            }
            var seen = Set<String>()
            let uniq = all.filter { seen.insert($0).inserted }
            try? uniq.joined(separator: "\n").write(toFile: "\(shotDir)/17-help-\(name).txt.md", atomically: true, encoding: .utf8)
            // back to the top
            for _ in 0..<10 { app.swipeDown(velocity: .fast) }
        }
    }


    func test18_helpTabs2() {
        app.launch()
        for name in ["Tasks", "Types", "Modes", "Dates", "Cards"] {
            openHelp()
            let tab = app.buttons[name]
            if !tab.isHittable { app.buttons["Weeks"].swipeLeft(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            if !tab.isHittable { print("REVIEW: tab \(name) not hittable"); continue }
            tab.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("18-help-\(name)")
            var all: [String] = []
            for _ in 0..<10 {
                all.append(contentsOf: app.staticTexts.allElementsBoundByIndex.map { $0.label })
                app.swipeUp(velocity: .fast)
            }
            var seen = Set<String>()
            let uniq = all.filter { seen.insert($0).inserted }
            try? uniq.joined(separator: "\n").write(toFile: "\(shotDir)/18-help-\(name).txt.md", atomically: true, encoding: .utf8)
            // close Help and Settings with their Done buttons
            for _ in 0..<2 {
                let d = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.filter { $0.isHittable }.first
                d?.tap(); Thread.sleep(forTimeInterval: 0.8)
            }
        }
    }


    func test19_deleteFund() {
        app.launch()
        openCard("Money", focusAdd: false)
        snap("19a-before")
        guard let edit = rowButton("Edit goal", task: "Trip fund by June") else { return }
        edit.tap()
        let del = app.buttons["Delete task"]
        XCTAssert(del.waitForExistence(timeout: 2))
        scrollTo(del)
        del.tap()
        let t0 = Date()
        snap("19b-deleted")
        let undo = app.buttons["Undo delete"]
        print("REVIEW: undo exists right after: \(undo.exists)")
        Thread.sleep(forTimeInterval: 2.5)
        print("REVIEW: undo exists after \(Date().timeIntervalSince(t0))s: \(undo.exists) hittable=\(undo.exists && undo.isHittable)")
        snap("19c-deleted-later")
        if undo.exists && undo.isHittable { undo.tap() } else { print("REVIEW: Undo gone") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("19d-after-undo")
        let fund = app.otherElements["Trip fund by June progress"]
        print("REVIEW: fund after undo: exists=\(fund.exists) value=\(String(describing: fund.value))")
    }


    func test20_getFundBack() {
        app.launch()
        openCard("Money", focusAdd: false)
        // try 1: the card's pencil
        let pencil = app.buttons["Edit Money"]
        if pencil.exists { scrollTo(pencil); pencil.tap(); snap("20a-card-pencil") }
        let doneEd = app.buttons["Done editing Money"]
        if doneEd.exists { doneEd.tap(); Thread.sleep(forTimeInterval: 0.5) }
        hideKeyboard()
        // try 2: the week drop-down (Last Week lives there, per the Help)
        let days = app.buttons["Week days"]
        days.tap()
        snap("20b-week-dropdown")
        app.swipeUp(velocity: .slow)
        snap("20b2-week-dropdown-scrolled")
        days.tap()
        Thread.sleep(forTimeInterval: 0.6)
        // try 3: previous week
        app.buttons["Previous week"].tap()
        snap("20c-previous-week")
        app.buttons["This Week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20d-back-this-week")
    }


    func test21_recreateAndUndo() {
        app.launch()
        smartAdd("Trip fund $3,000 by June", in: "Money", step: "21a-recreate")
        hideKeyboard()
        typeAmount("40", task: "Trip fund by June", step: "21b-fund40")
        hideKeyboard()
        snap("21c-recreated")
        // delete it again, and this time tap Undo straight away
        guard let edit = rowButton("Edit goal", task: "Trip fund by June") else { return }
        edit.tap()
        let del = app.buttons["Delete task"]
        XCTAssert(del.waitForExistence(timeout: 2))
        scrollTo(del)
        del.tap()
        let undo = app.buttons["Undo delete"]
        if undo.waitForExistence(timeout: 2) { undo.tap() } else { print("REVIEW: no undo") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("21d-after-undo")
        let fund = app.otherElements["Trip fund by June progress"]
        print("REVIEW: fund after undo: exists=\(fund.exists) value=\(fund.exists ? String(describing: fund.value) : "-")")
    }


    func progress(_ task: String) -> String {
        let p = app.otherElements["\(task) progress"]
        return p.exists ? String(describing: p.value ?? "-") : "missing"
    }

    func report(_ tag: String) {
        for t in ["Save for the trip", "Trip fund by June", "No-spend days", "Read for book club"] {
            print("REVIEW: [\(tag)] \(t): \(progress(t))")
        }
    }

    func tapRow(_ label: String, task: String) {
        if let t = Optional(app.staticTexts[task]), t.exists { scrollTo(t, maxY: 600) }
        rowButton(label, task: task)?.tap()
        Thread.sleep(forTimeInterval: 0.5)
    }

    func test22_thursday() {
        launch(on: "2026-12-03")
        snap("22a-thursday-open")
        openCard("Money", focusAdd: false)
        snap("22b-thursday-money")
        tapRow("Add 25", task: "Save for the trip")
        snap("22c-save-plus25")
        typeAmount("25", task: "Trip fund by June", step: "22d-fund25")
        hideKeyboard()
        tapRow("Add 1", task: "No-spend days")
        snap("22e-nospend-1")
        openCard("Book Club", focusAdd: false)
        tapRow("Add 10", task: "Read for book club")
        tapRow("Add 10", task: "Read for book club")
        snap("22f-read-20")
        report("thu")
    }


    func test23_friday() {
        launch(on: "2026-12-04")
        snap("23a-friday-open")
        openCard("Money", focusAdd: false)
        snap("23b-friday-money")
        let bill = app.buttons["Complete Pay the electric bill"]
        if bill.exists { scrollTo(bill); bill.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("23c-bill-paid")
        typeAmount("85", task: "Save for the trip", step: "23d-save85")
        hideKeyboard()
        typeAmount("85", task: "Trip fund by June", step: "23e-fund85")
        hideKeyboard()
        snap("23f-friday-done")
        report("fri")
        closeCard("Money")
        closeCard("Book Club")
        snap("23g-friday-home")
    }


    func test24_sundayMonday() {
        launch(on: "2026-12-06")
        snap("24a-sunday-home")
        let days = app.buttons["Week days"]
        days.tap()
        snap("24b-sunday-dropdown")
        let goals = app.buttons["Goals"]
        if goals.exists && goals.isHittable { goals.tap(); snap("24c-sunday-goals-tab") }
        days.tap()
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Money", focusAdd: false)
        snap("24d-sunday-money")
        openCard("Book Club", focusAdd: false)
        snap("24e-sunday-bookclub")
        report("sun")
        closeCard("Money"); closeCard("Book Club")
        app.terminate()
        // Monday
        launch(on: "2026-12-07")
        snap("25a-monday-open")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25b-monday-open-later")
        var all: [String] = app.staticTexts.allElementsBoundByIndex.map { $0.label }
        try? all.joined(separator: "\n").write(toFile: "\(shotDir)/25-monday-texts.txt.md", atomically: true, encoding: .utf8)
        all = []
        _ = all
    }


    func test25_mondayLook() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        snap("26a-monday-open")
        for tab in ["Carried Over", "Done"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 500 }.first
            b?.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("26b-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
        let done = app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.filter { $0.isHittable }.first
        done?.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("26c-monday-home")
        openCard("Money", focusAdd: false)
        snap("26d-monday-money")
        openCard("Book Club", focusAdd: false)
        snap("26e-monday-bookclub")
        report("mon")
    }

    /// Goal 10: from opening the app to $25 in savings (and the fund), counting taps.
    func test26_speed() {
        launch(on: "2026-12-07")
        snap("27a-open")
        var taps = 0
        // the Last Week sheet only shows on the first open of a week
        if app.staticTexts["Last Week"].exists {
            app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.filter { $0.isHittable }.first?.tap(); taps += 1
        }
        if !app.buttons["Close Money"].exists { card("Money").tap(); taps += 1 }
        Thread.sleep(forTimeInterval: 0.6)
        snap("27b-money-open")
        rowButton("Add 25", task: "Save for the trip")?.tap(); taps += 1
        Thread.sleep(forTimeInterval: 0.5)
        snap("27c-save-25")
        print("REVIEW: taps to $25 in weekly savings: \(taps)")
        rowButton("Type an amount", task: "Trip fund by June")?.tap(); taps += 1
        let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        f.typeText("25"); taps += 2
        app.buttons["Add amount"].tap(); taps += 1
        Thread.sleep(forTimeInterval: 0.5)
        snap("27d-fund-25")
        print("REVIEW: taps incl. trip fund: \(taps)")
        report("speed")
    }


    func test27_lastWeekAndEnd() {
        launch(on: "2026-12-07")
        let days = app.buttons["Week days"]
        days.tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.swipeUp(velocity: .slow)
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        snap("28a-dropdown")
        if lw.exists && lw.isHittable { lw.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no Last Week button") }
        snap("28b-lastweek")
        for tab in ["Carried Over", "Done"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 300 }.first
            b?.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("28c-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
        app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.filter { $0.isHittable }.first?.tap()
        Thread.sleep(forTimeInterval: 0.6)
        if days.isHittable && app.otherElements["dismiss popup"].exists { days.tap() }
        closeCard("Money"); closeCard("Book Club")
        snap("28d-end-home")
    }

}
