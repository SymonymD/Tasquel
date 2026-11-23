import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-luis-dates"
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

    /// Taps the first existing button among the labels.
    @discardableResult
    func tapIf(_ labels: [String], timeout: TimeInterval = 2) -> Bool {
        for l in labels {
            let b = app.buttons[l]
            if b.waitForExistence(timeout: timeout) && b.isHittable { b.tap(); return true }
        }
        return false
    }

    func test01_tourAndLook() {
        app.launch()
        snap("01a-tour-1")
        for i in 2...5 {
            app.swipeLeft()
            snap("01a-tour-\(i)")
        }
        // Last page: whatever finishes the tour
        if !tapIf(["Get Started", "Start", "Done", "Continue", "Let's Go", "Next"]) { tapIf(["Skip"]) }
        Thread.sleep(forTimeInterval: 1)
        snap("01b-main")
        if app.buttons["Edit"].waitForExistence(timeout: 2) {
            app.buttons["Edit"].tap()
            snap("01c-edit-mode")
            tapIf(["Done", "Edit"])
            snap("01d-after-edit")
        }
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if errands.waitForExistence(timeout: 2) {
            errands.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("01e-errands-open")
        }
    }

    func dumpButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists {
            print("REVIEW: \(tag) button '\(b.label)' id='\(b.identifier)' hit=\(b.isHittable)")
        }
    }

    func addCategory(_ name: String, step: String) {
        tapIf(["Add Category"])
        Thread.sleep(forTimeInterval: 1)
        snap("\(step)-sheet")
        tapIf(["Create New Category"])
        Thread.sleep(forTimeInterval: 1)
        snap("\(step)-create")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText(name)
            snap("\(step)-typed")
            dumpButtons(step)
            if !tapIf(["Add", "Save", "Create", "Done"]) { field.typeText("\n") }
            Thread.sleep(forTimeInterval: 1)
        } else {
            dumpButtons(step)
        }
        snap("\(step)-after")
    }

    func test02_categories() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Done Editing"].exists { tapIf(["Edit"]) }
        addCategory("Jobs", step: "02a-jobs")
        addCategory("Shop", step: "02b-shop")
        tapIf(["Done Editing"])
        snap("02c-main")
        let jobs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Jobs'")).firstMatch
        if jobs.waitForExistence(timeout: 2) {
            if !jobs.isHittable { app.swipeUp() }
            jobs.tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("02d-jobs-open")
        }
    }

    func dumpFields(_ tag: String) {
        for f in app.textFields.allElementsBoundByIndex where f.exists {
            print("REVIEW: \(tag) field '\(f.label)' ph='\(f.placeholderValue ?? "")' val='\(f.value as? String ?? "")' id='\(f.identifier)'")
        }
        for f in app.textViews.allElementsBoundByIndex where f.exists {
            print("REVIEW: \(tag) textview '\(f.label)' val='\(f.value as? String ?? "")' id='\(f.identifier)'")
        }
    }

    func card(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
    }

    func test03_openJobs() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        tapIf(["Done Editing"], timeout: 1)
        snap("03a-main")
        let jobs = card("Jobs")
        if jobs.waitForExistence(timeout: 2) {
            if !jobs.isHittable { app.swipeUp() }
            jobs.tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("03b-jobs-open")
            dumpButtons("03b")
            dumpFields("03b")
            if tapIf(["Add Task"]) {
                Thread.sleep(forTimeInterval: 1)
                snap("03c-add-task")
                dumpButtons("03c")
                dumpFields("03c")
            }
        }
    }

    func sparkles() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == 'sparkles' OR label == 'Smart Add'")).firstMatch
    }

    func openCard(_ name: String) {
        let c = card(name)
        if c.waitForExistence(timeout: 2) {
            if !c.isHittable { app.swipeUp() }
            c.tap()
            Thread.sleep(forTimeInterval: 1.5)
        }
    }

    func test04_firstPhrase() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        openCard("Jobs")
        tapIf(["Add task"])
        Thread.sleep(forTimeInterval: 1)
        snap("04a-add-task")
        dumpButtons("04a")
        dumpFields("04a")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText("mow smith yd thurs")
        snap("04b-typed")
        dumpButtons("04b")
        let sp = sparkles()
        if sp.waitForExistence(timeout: 2) {
            sp.tap()
            Thread.sleep(forTimeInterval: 3)
            snap("04c-after-sparkles")
            dumpButtons("04c")
            dumpFields("04c")
        } else {
            print("REVIEW: no sparkles found")
        }
    }

    func report(_ tag: String) {
        let skip = ["Completed: 0/0", "No tasks yet · Tap to add", "No tasks yet", "30", "1", "2nd", "3", "4", "5", "6", "Week of Nov 30"]
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            let l = t.label
            if l.isEmpty || skip.contains(l) || l.count == 1 { continue }
            print("REVIEW: \(tag) text '\(l)' y=\(Int(t.frame.minY))")
        }
        for b in app.buttons.allElementsBoundByIndex where b.exists {
            let l = b.label
            if l.hasPrefix("Task options") || l.hasPrefix("Complete ") || l.contains("Undo") || l.hasPrefix("New task options") {
                print("REVIEW: \(tag) btn '\(l)' y=\(Int(b.frame.minY))")
            }
        }
        for a in app.alerts.allElementsBoundByIndex where a.exists {
            print("REVIEW: \(tag) ALERT '\(a.label)'")
            for b in a.buttons.allElementsBoundByIndex { print("REVIEW: \(tag) ALERT btn '\(b.label)'") }
        }
    }

    func addPhrase(_ text: String, smart: Bool, step: String, accept: Bool = false, expect: [String] = []) {
        let field = app.textFields["Add task"]
        if !field.waitForExistence(timeout: 2) {
            let b = app.buttons["Add task"]
            if b.exists { _ = safeTap(b) }
        }
        if field.waitForExistence(timeout: 2) { field.tap() }
        field.typeText(text)
        if smart {
            let sp = sparkles()
            if sp.waitForExistence(timeout: 2) { sp.tap() } else { print("REVIEW: \(step) no sparkles") }
            Thread.sleep(forTimeInterval: 3)
        } else {
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 1)
        }
        snap(step)
        print("REVIEW: ===== \(step) typed '\(text)' smart=\(smart)")
        report(step)
        let offer = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date' OR label BEGINSWITH 'Set '")).firstMatch
        if offer.exists {
            print("REVIEW: \(step) OFFER '\(offer.label)'")
            if accept || expect.contains(where: { offer.label.contains($0) }) {
                offer.tap()
                Thread.sleep(forTimeInterval: 1)
                snap("\(step)-accepted")
                print("REVIEW: ===== \(step) after accepting")
                report("\(step)-acc")
            }
        }
    }

    func switchCard(to name: String) {
        tapIf(["Done"], timeout: 1)  // keyboard down
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close ' AND NOT label BEGINSWITH 'Close all'")).firstMatch
        if open.exists && open.isHittable { open.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard(name)
    }

    func test05_phrases1() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        openCard("Jobs")
        addPhrase("invoice 12/5", smart: true, step: "05a-invoice")
        addPhrase("est 22 oak st fri", smart: true, step: "05b-est-oak")
        addPhrase("pay crew fri", smart: false, step: "05c-pay-crew-return")
        switchCard(to: "Shop")
        snap("05d-shop-open")
        addPhrase("order 40 bags mulch wed", smart: true, step: "05e-mulch")
        addPhrase("fix trailer light this wknd", smart: true, step: "05f-trailer")
    }

    func test06_jobsPhrases() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        openCard("Jobs")
        snap("06a-jobs")
        // clean up my own typo row from test05 (two phrases ran together)
        let bad = app.staticTexts["est 22 oak st fripay crew fri"]
        if bad.waitForExistence(timeout: 2) {
            bad.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
            snap("06b-swipe-left")
            dumpButtons("06b")
            tapIf(["Delete"])
            Thread.sleep(forTimeInterval: 1)
            snap("06c-deleted")
        }
        addPhrase("invoice 12/5", smart: true, step: "06d-invoice", accept: true)
        addPhrase("est 22 oak st fri", smart: true, step: "06e-est-oak")
        addPhrase("pay crew fri", smart: false, step: "06f-pay-crew-return")
        addPhrase("call supplier mon am", smart: true, step: "06g-call-supplier")
        addPhrase("aeration jobs 2wks", smart: true, step: "06h-aeration")
        addPhrase("henderson job 3 days", smart: true, step: "06i-henderson")
        addPhrase("leaf cleanup sat 8am", smart: true, step: "06j-leaf")
        addPhrase("bid on park contract by the 15th", smart: true, step: "06k-bid", accept: true)
    }

    func optionsButton(for task: String) -> XCUIElement {
        // the options button sits on the same row as the task's Complete button
        let complete = app.buttons["Complete \(task)"]
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        var best: XCUIElement? = nil
        var bestD = CGFloat.greatestFiniteMagnitude
        for b in all where b.exists {
            let d = abs(b.frame.midY - complete.frame.midY)
            if d < bestD { bestD = d; best = b }
        }
        return best ?? app.buttons["Task options"]
    }

    func test07_whereDidTheyGo() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        snap("07a-main")
        openCard("Jobs")
        snap("07b-jobs-thisweek")
        report("07b")
        tapIf(["Next week"])
        Thread.sleep(forTimeInterval: 1.5)
        snap("07c-jobs-nextweek")
        report("07c")
        let opt = optionsButton(for: "aeration jobs 2wks")
        if opt.exists {
            if !opt.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 1) }
            opt.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("07d-options-menu")
            dumpButtons("07d")
            report("07d")
            // close the menu
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
            Thread.sleep(forTimeInterval: 1)
        }
        let t = app.staticTexts["aeration jobs 2wks"]
        if t.exists {
            t.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 1)
            snap("07e-longpress")
            dumpButtons("07e")
        }
    }

    func safeTap(_ e: XCUIElement) -> Bool {
        var tries = 0
        while e.exists && (e.frame.midY > 740 || e.frame.midY < 160) && tries < 4 {
            if e.frame.midY > 740 { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
            Thread.sleep(forTimeInterval: 0.8); tries += 1
        }
        if e.exists && e.isHittable { e.tap(); return true }
        return false
    }

    func test08_optionsMenu() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        tapIf(["Done Editing"], timeout: 1)
        snap("08a-main")
        tapIf(["Next week"])
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Jobs")
        let opt = optionsButton(for: "invoice 12/5")
        if safeTap(opt) {
            Thread.sleep(forTimeInterval: 1.2)
            snap("08b-options-menu")
            dumpButtons("08b")
            report("08b")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
            Thread.sleep(forTimeInterval: 1)
            snap("08c-menu-closed")
        }
        let t = app.staticTexts["invoice 12/5"]
        if t.exists {
            t.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 1)
            snap("08d-longpress")
            dumpButtons("08d")
            report("08d")
        }
    }

    func deleteInEdit(_ names: [String], step: String) {
        for n in names {
            let d = app.buttons.matching(NSPredicate(format: "(label CONTAINS[c] 'Delete' OR label CONTAINS[c] 'Remove') AND label CONTAINS[c] %@", n)).firstMatch
            if d.exists {
                print("REVIEW: \(step) deleting via '\(d.label)'")
                if safeTap(d) { Thread.sleep(forTimeInterval: 0.8) }
                tapIf(["Delete", "Delete Task"], timeout: 0.5)
            } else { print("REVIEW: \(step) no delete button for '\(n)'") }
        }
    }

    func test09_findDelete() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        tapIf(["Done Editing"], timeout: 1)
        tapIf(["Next week"])
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Jobs")
        tapIf(["Edit Jobs"])
        Thread.sleep(forTimeInterval: 1.2)
        snap("09a-edit-jobs")
        dumpButtons("09a")
        deleteInEdit(["invoice 12/5", "est 22 oak st fri", "pay crew fri", "call supplier mon am", "aeration jobs 2wks", "Henderson job 3 days", "leaf cleanup sat 8am", "bid on park contract by the 15th"], step: "09b")
        snap("09b-after-deletes")
        report("09b")
    }

    func test10_jobsThisWeek() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        tapIf(["Next week"])
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Jobs")
        tapIf(["Edit Jobs"])
        Thread.sleep(forTimeInterval: 1)
        deleteInEdit(["est 22 oak st fri"], step: "10a")
        tapIf(["Done editing Jobs"])
        tapIf(["Back to This Week"])
        Thread.sleep(forTimeInterval: 1.5)
        snap("10a-this-week")
        report("10a")
        if app.staticTexts["est 22 oak st fripay crew fri"].exists {
            tapIf(["Edit Jobs"])
            deleteInEdit(["est 22 oak st fripay crew fri"], step: "10a2")
            tapIf(["Done editing Jobs"])
        }
        if !app.buttons["Add task"].exists { openCard("Jobs") }
        addPhrase("invoice 12/5", smart: true, step: "10b-invoice", expect: ["December 5"])
        addPhrase("est 22 oak st fri", smart: true, step: "10c-est-oak", expect: ["Friday", "December 4"])
        addPhrase("pay crew fri", smart: false, step: "10d-pay-crew-return", expect: ["Friday", "December 4"])
        addPhrase("call supplier mon am", smart: true, step: "10e-call-supplier", expect: ["Monday", "December 7"])
        addPhrase("aeration jobs 2wks", smart: true, step: "10f-aeration")
        addPhrase("henderson job 3 days", smart: true, step: "10g-henderson")
        addPhrase("leaf cleanup sat 8am", smart: true, step: "10h-leaf", expect: ["Saturday", "December 5"])
        addPhrase("bid on park contract by the 15th", smart: true, step: "10i-bid", expect: ["December 15"])
    }

    func test11_shopAndOwn() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Shop")
        snap("11a-shop")
        report("11a")
        addPhrase("fix trailer light this wknd", smart: true, step: "11b-trailer", expect: ["Saturday", "Sunday", "December 5", "December 6"])
        addPhrase("renew truck reg by 12/31", smart: true, step: "11c-truck-reg", expect: ["December 31"])
        addPhrase("pick up 3 yds topsoil", smart: true, step: "11d-topsoil")
        addPhrase("2 gal roundup + 50:1 oil", smart: true, step: "11e-roundup")
        switchCard(to: "Jobs")
        addPhrase("edging 114 maple 60 ft", smart: true, step: "11f-edging")
        addPhrase("seed 5000 sqft lot 7 tues", smart: true, step: "11g-seed", expect: ["Tuesday", "December 8"])
    }

    func test12_ownNextWeekRepeats() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Jobs")
        addPhrase("edging 114 maple 60 ft", smart: true, step: "12a-edging")
        addPhrase("seed 5000 sqft lot 7 tues", smart: true, step: "12b-seed", expect: ["Tuesday", "December 8"])
        addPhrase("start johnson patio next week", smart: true, step: "12c-next-week", expect: ["next week", "Next Week", "December 7"])
        addPhrase("start johnson patio next monday", smart: true, step: "12d-next-monday", expect: ["Monday", "December 7"])
        addPhrase("mow patel every thurs", smart: true, step: "12e-patel")
        addPhrase("check irrigation every other mon", smart: true, step: "12f-irrigation")
    }

    func menuDone() {
        let d = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier == ''")).allElementsBoundByIndex
            .filter { $0.exists && $0.frame.width > 150 }
        if let b = d.first { b.tap() } else { print("REVIEW: no menu Done") }
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Opens a task's options, taps the given buttons in order, snaps, then Done.
    func setOptions(_ task: String, _ taps: [String], step: String) {
        tapIf(["Done"], timeout: 0.5) // keyboard down if up
        let opt = optionsButton(for: task)
        guard safeTap(opt) else { print("REVIEW: \(step) cannot reach options for \(task)"); return }
        Thread.sleep(forTimeInterval: 1)
        for t in taps {
            let b = app.buttons[t]
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 0.6) } else { print("REVIEW: \(step) no button \(t)") }
        }
        snap(step)
        menuDone()
        print("REVIEW: \(step) after: text='\(app.staticTexts[task].value as? String ?? "")'")
    }

    func test13_fixDays() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Jobs")
        setOptions("mow smith yd thurs", ["Thursday"], step: "13a-mow-thu")
        setOptions("est 22 oak st fri", ["Friday"], step: "13b-est-fri")
        setOptions("pay crew fri", ["Friday"], step: "13c-pay-fri")
        setOptions("leaf cleanup sat 8am", ["Saturday"], step: "13d-leaf-sat")
        // a real date: the 15th
        tapIf(["Done"], timeout: 0.5)
        let opt = optionsButton(for: "bid on park contract by the 15th")
        if safeTap(opt) {
            Thread.sleep(forTimeInterval: 1)
            tapIf(["Add a date"])
            Thread.sleep(forTimeInterval: 1.2)
            snap("13e-add-a-date")
            dumpButtons("13e")
            report("13e")
        }
    }

    func pickDate(_ task: String, _ date: String, step: String) {
        tapIf(["Done"], timeout: 0.5)
        let opt = optionsButton(for: task)
        guard safeTap(opt) else { print("REVIEW: \(step) cannot reach options for \(task)"); return }
        Thread.sleep(forTimeInterval: 1)
        tapIf(["Add a date"])
        Thread.sleep(forTimeInterval: 1)
        let d = app.buttons[date]
        if d.waitForExistence(timeout: 2) { d.tap() } else { print("REVIEW: \(step) no date \(date)") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(step)-picked")
        tapIf(["Set"])
        Thread.sleep(forTimeInterval: 0.8)
        snap("\(step)-set")
        menuDone()
        print("REVIEW: \(step) after: text='\(app.staticTexts[task].value as? String ?? "")'")
    }

    func test14_fixDates() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Jobs")
        pickDate("bid on park contract by the 15th", "Tuesday, December 15", step: "14a-bid")
        pickDate("call supplier mon am", "Monday, December 7", step: "14b-call")
        setOptions("check irrigation every other mon", ["Repeating", "Monday"], step: "14c-irrigation")
        snap("14d-jobs-after")
    }

    func test15_weekViewAndMistake() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        // Goal 6: where can I see what's due when?
        tapIf(["Close all cards"], timeout: 1)
        snap("15a-main-closed")
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1.2); snap("15b-week-strip-tapped") }
        tapIf(["Close", "Done"], timeout: 1)
        if app.buttons["Go to week"].exists { tapIf(["Go to week"]); Thread.sleep(forTimeInterval: 1.5); snap("15c-calendar-button") }
        // close whatever opened by swiping it down
        app.swipeDown(velocity: .fast)
        Thread.sleep(forTimeInterval: 1)
        snap("15d-back")
        // Goal 7: wrong day, then fix; take a date off
        openCard("Jobs")
        setOptions("est 22 oak st fri", ["Saturday"], step: "15e-est-wrong-sat")
        setOptions("est 22 oak st fri", ["Friday"], step: "15f-est-back-fri")
        let ch = app.buttons["Change date of invoice"]
        if safeTap(ch) {
            Thread.sleep(forTimeInterval: 1)
            snap("15g-change-date-invoice")
            for l in ["Remove Date", "Remove date", "Clear", "No date", "Remove", "Any day"] where app.buttons[l].exists {
                print("REVIEW: 15g found '\(l)'")
            }
        }
    }

    func test16_friday() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 2)
        snap("16a-dec4-open")
        openCard("Jobs")
        // rain: Smith mowing from Thursday to Saturday — tap the day beside it
        let chip = app.buttons["Change day of mow smith yd thurs"]
        if safeTap(chip) {
            Thread.sleep(forTimeInterval: 1)
            snap("16b-smith-day-chip")
            tapIf(["Saturday"])
            Thread.sleep(forTimeInterval: 0.6)
            snap("16c-smith-sat")
            menuDone()
        } else { print("REVIEW: 16 no smith chip") }
        print("REVIEW: 16 smith now '\(app.staticTexts["mow smith yd thurs"].value as? String ?? "")'")
        snap("16d-jobs")
        // what's for today?
        tapIf(["Close all cards"], timeout: 1)
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1.2); snap("16e-due-list") }
        strip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        // take the date off the next-week Johnson patio
        openCard("Jobs")
        let ch = app.buttons.matching(NSPredicate(format: "label == 'Change date of start Johnson patio'")).firstMatch
        if safeTap(ch) {
            Thread.sleep(forTimeInterval: 1)
            tapIf(["Remove date"])
            Thread.sleep(forTimeInterval: 0.8)
            snap("16f-removed-date")
            tapIf(["Set"], timeout: 0.5)
        }
        // every OTHER Monday?
        let opt = optionsButton(for: "check irrigation every other mon")
        if safeTap(opt) {
            Thread.sleep(forTimeInterval: 1)
            let wk = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Weekly'")).firstMatch
            if wk.exists { wk.tap(); Thread.sleep(forTimeInterval: 1); snap("16g-weekly-menu") }
        }
    }

    func test17_mondayAndFriday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2.5)
        snap("17a-dec7-open")
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.8)
        snap("17b-dec7-open-scrolled")
        tapIf(["Done", "Close", "Continue", "OK", "Got It", "Not Now"], timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        snap("17c-dec7-main")
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1.2); snap("17d-dec7-due-list"); strip.tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Jobs")
        snap("17e-dec7-jobs-top")
        app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8)
        snap("17f-dec7-jobs-more")
        app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8)
        snap("17g-dec7-jobs-end")
        let opt = optionsButton(for: "check irrigation every other mon")
        if safeTap(opt) {
            Thread.sleep(forTimeInterval: 1)
            let wk = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Weekly'")).firstMatch
            if wk.exists { wk.tap(); Thread.sleep(forTimeInterval: 1); snap("17h-weekly-menu") }
        }
        app.terminate()
        launch(on: "2026-12-11")
        Thread.sleep(forTimeInterval: 2.5)
        snap("17i-dec11-open")
        tapIf(["Done", "Close", "Continue", "OK", "Got It", "Not Now"], timeout: 1)
        let strip2 = app.buttons["Week days"]
        if strip2.waitForExistence(timeout: 2) { strip2.tap(); Thread.sleep(forTimeInterval: 1.2); snap("17j-dec11-due-list") }
    }

    func closeSheet() {
        let c = app.buttons.matching(NSPredicate(format: "identifier == 'checkmark' AND label == 'Done'")).firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test18_mondayAgainAndFriday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2.5)
        snap("18a-dec7-open")
        tapIf(["Carried Over"], timeout: 1)
        Thread.sleep(forTimeInterval: 0.8)
        snap("18b-dec7-carried-over")
        tapIf(["Left Behind"], timeout: 1)
        tapIf(["Bring invoice to this week"], timeout: 1)
        Thread.sleep(forTimeInterval: 0.8)
        snap("18c-dec7-brought-invoice")
        closeSheet()
        snap("18d-dec7-main")
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1.2); snap("18e-dec7-due-list"); strip.tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Jobs")
        snap("18f-dec7-jobs-top")
        app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8)
        snap("18g-dec7-jobs-more")
        app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8)
        snap("18h-dec7-jobs-end")
        app.terminate()
        launch(on: "2026-12-11")
        Thread.sleep(forTimeInterval: 2.5)
        snap("18i-dec11-open")
        closeSheet()
        let strip2 = app.buttons["Week days"]
        if strip2.waitForExistence(timeout: 2) { strip2.tap(); Thread.sleep(forTimeInterval: 1.2); snap("18j-dec11-due-list") }
    }

    func test19_help() {
        launch(on: "2026-12-11")
        Thread.sleep(forTimeInterval: 2)
        closeSheet()
        tapIf(["Settings"])
        Thread.sleep(forTimeInterval: 1.2)
        snap("19a-settings")
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help' OR label CONTAINS[c] 'How'")).firstMatch
        if help.waitForExistence(timeout: 2) {
            print("REVIEW: help button '\(help.label)'")
            _ = safeTap(help)
            Thread.sleep(forTimeInterval: 1.2)
            snap("19b-help")
            let smart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Smart' OR label CONTAINS[c] 'own words' OR label CONTAINS[c] 'date' OR label CONTAINS[c] 'day'")).firstMatch
            if smart.exists { print("REVIEW: help topic '\(smart.label)'"); _ = safeTap(smart); Thread.sleep(forTimeInterval: 1.2); snap("19c-help-topic"); app.swipeUp(velocity: .slow); snap("19d-help-topic-more") }
        } else {
            app.swipeUp(velocity: .slow)
            snap("19b-settings-more")
        }
    }

    func test20_howTo() {
        launch(on: "2026-12-11")
        Thread.sleep(forTimeInterval: 2)
        closeSheet()
        tapIf(["Settings"])
        Thread.sleep(forTimeInterval: 1.2)
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"]
        if h.waitForExistence(timeout: 3) {
            _ = safeTap(h)
            Thread.sleep(forTimeInterval: 1.5)
            snap("20a-howto")
            let topic = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Smart' OR label CONTAINS[c] 'words' OR label CONTAINS[c] 'Date' OR label CONTAINS[c] 'Day'")).firstMatch
            if topic.exists {
                print("REVIEW: topic '\(topic.label)'")
                _ = safeTap(topic)
                Thread.sleep(forTimeInterval: 1.5)
                snap("20b-topic")
                app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8)
                snap("20c-topic-more")
            }
        }
    }

    func test21_helpDates() {
        launch(on: "2026-12-11")
        Thread.sleep(forTimeInterval: 2)
        closeSheet()
        tapIf(["Settings"])
        Thread.sleep(forTimeInterval: 1.2)
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"]
        if h.waitForExistence(timeout: 3) {
            _ = safeTap(h)
            Thread.sleep(forTimeInterval: 1.5)
            for tab in ["Tasks", "Dates"] {
                let t = app.buttons[tab]
                if t.exists && !t.isHittable { app.buttons["Types"].swipeLeft(); Thread.sleep(forTimeInterval: 0.8) }
                if t.exists && t.isHittable { t.tap() } else { print("REVIEW: no tab \(tab)") }
                Thread.sleep(forTimeInterval: 1.2)
                snap("21-help-\(tab)")
                app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8)
                snap("21-help-\(tab)-more")
                app.swipeDown(velocity: .slow); Thread.sleep(forTimeInterval: 0.5)
            }
        }
    }
}
