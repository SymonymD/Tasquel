import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-ken-goals3"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-01")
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

    /// The tour comes back until it's finished: page through it and tap Let's Go!.
    func finishTour() {
        for _ in 0..<6 {
            let go = app.buttons["Let's Go!"]
            if go.exists && go.isHittable { go.tap(); return }
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap(); Thread.sleep(forTimeInterval: 0.4) } else { return }
        }
    }

    func collect(_ e: XCUIElementSnapshot, _ type: XCUIElement.ElementType, into out: inout [String]) {
        if e.elementType == type { out.append("\(e.label)|\(e.identifier)") }
        for c in e.children { collect(c, type, into: &out) }
    }

    func printButtons(_ tag: String) {
        guard let snap = try? app.snapshot() else { print("REVIEW: \(tag) no snapshot"); return }
        var out: [String] = []
        collect(snap, .button, into: &out)
        print("REVIEW: \(tag) buttons: \(out)")
    }

    /// Read the tour page by page, then look at the main screen and the Fitness card.
    func test01_tour() {
        app.launch()
        for i in 1...7 {
            snap("01-tour-\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable {
                next.tap()
            } else {
                printButtons("tour-last")
                break
            }
        }
        for name in ["Get Started", "Start", "Done", "Continue", "Let's Go", "Start Planning"] {
            let b = app.buttons[name]
            if b.exists && b.isHittable { b.tap(); break }
        }
        snap("01-main")
        printButtons("main")
        let fitness = app.buttons["Open Fitness, no tasks yet"]
        if fitness.waitForExistence(timeout: 3) {
            fitness.tap()
            snap("01-fitness-open")
            printButtons("fitness-open")
        }
    }

    /// First minute: finish the tour, look at the main screen, peek into Fitness, then Edit.
    func test02_look() {
        app.launch()
        finishTour()
        snap("02a-main")
        let fitness = app.buttons["Open Fitness, no tasks yet"]
        if fitness.waitForExistence(timeout: 3) {
            fitness.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("02b-fitness-open")
            printButtons("fitness-open")
        }
        let edit = app.buttons["Edit"]
        if edit.exists && edit.isHittable {
            edit.tap()
            snap("02c-edit")
            printButtons("edit")
        }
    }

    func printFields(_ tag: String) {
        let tf = app.textFields.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)|\($0.placeholderValue ?? "")|\(($0.value as? String) ?? "")" }
        let tv = app.textViews.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)|\(($0.value as? String) ?? "")" }
        print("REVIEW: \(tag) textFields: \(tf) textViews: \(tv)")
    }

    func tapIf(_ label: String) -> Bool {
        let q = app.buttons.matching(NSPredicate(format: "label == %@", label))
        _ = q.firstMatch.waitForExistence(timeout: 2)
        let n = q.count
        for i in stride(from: n - 1, through: 0, by: -1) {
            let b = q.element(boundBy: i)
            if b.exists && b.isHittable { b.tap(); return true }
        }
        print("REVIEW: no hittable button \(label)")
        return false
    }

    /// Goal 1: a place for the doctor's targets. Fitness is there, but sleep and weigh-ins
    /// aren't fitness, so a Health card.
    func test03_goal1_category() {
        app.launch()
        finishTour()
        _ = tapIf("Edit")
        _ = tapIf("Add Category")
        Thread.sleep(forTimeInterval: 1)
        snap("03a-add-category")
        _ = tapIf("Create New Category")
        Thread.sleep(forTimeInterval: 1)
        snap("03c-create-new")
        printButtons("create-new")
        printFields("create-new")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.tap()
            field.typeText("Health")
            snap("03b-typed-health")
            printButtons("typed")
        }
        // the keyboard's own slide-to-type tip
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap() }
        if tapIf("Icon: Folder") {
            Thread.sleep(forTimeInterval: 1)
            snap("03d-icon-picker")
            let all = app.buttons.allElementsBoundByIndex.map { $0.label }
            print("REVIEW: icon buttons: \(all)")
            let heart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'heart'")).firstMatch
            if heart.exists && heart.isHittable {
                heart.tap()
                Thread.sleep(forTimeInterval: 0.8)
                snap("03e-heart-picked")
            } else {
                print("REVIEW: no heart icon")
            }
        }
        let adds = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
        if let add = adds.first(where: { $0.frame.minY < 500 && $0.isHittable }) {
            add.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("03f-after-add")
            _ = tapIf("Done")
            _ = tapIf("Done Editing")
            snap("03g-main-with-health")
            printButtons("main-with-health")
        } else {
            print("REVIEW: Add Category in sheet not found")
            printButtons("noadd")
        }
    }

    func openCard(_ name: String) -> Bool {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) && card.isHittable { card.tap(); Thread.sleep(forTimeInterval: 1); return true }
        print("REVIEW: card \(name) not openable")
        return false
    }

    func sparkles() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == 'Smart Add'")).firstMatch
    }

    /// Goal 2, first phrase: see what Add Task looks like.
    func test04_goal2_first() {
        app.launch()
        finishTour()
        snap("04a-main")
        _ = openCard("Health")
        snap("04b-health-open")
        printButtons("health-open")
        _ = tapIf("Add task")
        Thread.sleep(forTimeInterval: 1)
        snap("04c-add-task")
        printButtons("add-task")
        printFields("add-task")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.typeText("Close my exercise ring every day (30 min)")
            Thread.sleep(forTimeInterval: 0.5)
            snap("04d-phrase1-typed")
            printButtons("phrase1-typed")
            let sp = sparkles()
            if sp.exists && sp.isHittable {
                sp.tap()
                Thread.sleep(forTimeInterval: 4)
                snap("04e-phrase1-sparkles")
                printButtons("phrase1-sparkles")
                printFields("phrase1-sparkles")
            } else {
                print("REVIEW: no sparkles button")
            }
        }
    }

    func printTexts(_ tag: String, containing: String) {
        let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", containing)).allElementsBoundByIndex.map { $0.label }
        print("REVIEW: \(tag) texts[\(containing)]: \(t)")
    }

    /// Scrolls the cards up a little until the element can be tapped.
    func reach(_ el: XCUIElement) -> Bool {
        for _ in 0..<4 {
            if el.exists && el.isHittable && el.frame.minY > 130 && el.frame.maxY < 780 { return true }
            if el.exists && el.frame.minY < 130 {
                app.swipeDown(velocity: .slow)
            } else {
                app.swipeUp(velocity: .slow)
            }
            Thread.sleep(forTimeInterval: 0.6)
        }
        return el.exists && el.isHittable
    }

    func smartAdd(_ phrase: String, shot: String) {
        let add = app.buttons["Add task"]
        guard reach(add) else { print("REVIEW: Add task not reachable for \(shot)"); return }
        add.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let field = app.textFields["Add task"]
        guard field.waitForExistence(timeout: 3) else { print("REVIEW: no Add task field"); return }
        field.typeText(phrase)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(shot)-typed")
        let sp = sparkles()
        if sp.exists && sp.isHittable {
            sp.tap()
            Thread.sleep(forTimeInterval: 5)
        } else {
            print("REVIEW: no sparkles for \(shot)")
        }
        snap("\(shot)-smart")
        printTexts(shot, containing: "Added")
        printFields(shot)
        printButtons(shot)
    }

    /// Goal 2: the other four targets, one Smart Add each.
    func test05_goal2_rest() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        snap("05a-health-relaunch")
        printButtons("05a")
        let phrases = ["10,000 steps a day", "Strength training 3 times a week", "Sleep 7 hours a night", "Weigh in every Monday"]
        for (n, phrase) in phrases.enumerated() {
            let save = app.buttons["Save Goal"]
            if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
            smartAdd(phrase, shot: "05-p\(n + 2)")
        }
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let kb = app.buttons["Done"]
        if kb.exists && kb.isHittable { kb.tap() }
        snap("05z-health-all")
        printButtons("05z")
    }

    /// Goal 2, continued after the listing helper broke: phrases 3-5.
    func test06_goal2_rest() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        snap("06a-health-relaunch")
        let phrases = ["Strength training 3 times a week", "Sleep 7 hours a night", "Weigh in every Monday"]
        for (n, phrase) in phrases.enumerated() {
            let save = app.buttons["Save Goal"]
            if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
            smartAdd(phrase, shot: "05-p\(n + 3)")
        }
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let kb = app.buttons["Done"]
        if kb.exists && kb.isHittable { kb.tap() }
        snap("06z-health-all")
        printButtons("06z")
        app.swipeDown(velocity: .slow)
        snap("06z2-health-all-top")
    }

    /// Goal 2, fixing up: my sleep phrase went in as a plain checkbox (my test tapped the wrong
    /// button), so delete it and Smart Add it again; then the weigh-in; then the "( )" title.
    func test07_goal2_fix() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        let sleepRow = app.staticTexts["Sleep 7 hours a night"]
        if reach(sleepRow) {
            sleepRow.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("07a-sleep-swiped")
            printButtons("07a")
            let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.label != "Delete task" })
            if let del = del { print("REVIEW: tapping \(del.label)"); del.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("07b-sleep-deleted")
        }
        smartAdd("Sleep 7 hours a night", shot: "07-p4")
        var save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
        smartAdd("Weigh in every Monday", shot: "07-p5")
        save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let kb = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("07c-after-adds")
        let title = app.staticTexts["Close my exercise ring ( )"]
        if reach(title) {
            title.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("07d-title-tapped")
            printFields("07d")
            printButtons("07d")
        }
    }

    func dismissKeyboard() {
        let kb = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Back on this week: are Sleep and Weigh in here? Fix the "( )" title, and find how to
    /// delete the plain "Sleep 7 hours a night" checkbox.
    func test08_thisweek_cleanup() {
        app.launch()
        finishTour()
        snap("08a-relaunch")
        _ = openCard("Health")
        snap("08b-health")
        printTexts("08b", containing: "")
        let title = app.staticTexts["Close my exercise ring ( )"]
        if reach(title) {
            title.tap()
            Thread.sleep(forTimeInterval: 0.8)
            let f = app.textFields["Task name"]
            if f.waitForExistence(timeout: 2) {
                f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
                Thread.sleep(forTimeInterval: 0.4)
                f.typeText("\n")
                Thread.sleep(forTimeInterval: 0.8)
            }
            dismissKeyboard()
            snap("08c-renamed")
        }
        let sleepRow = app.staticTexts["Sleep 7 hours a night"]
        if reach(sleepRow) {
            sleepRow.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 0.8)
            snap("08d-sleep-longpress")
            printButtons("08d")
        }
    }

    /// Delete the plain sleep checkbox via the card's pencil, then add Sleep and Weigh in
    /// again here, since they ended up in next week.
    func test09_delete_and_readd() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        let pencil = app.buttons["Edit Health"]
        if reach(pencil) {
            pencil.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("09a-edit-health")
            printButtons("09a")
            printFields("09a")
        }
        let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete' AND label CONTAINS[c] 'Sleep'")).firstMatch
        if del.exists && reach(del) {
            del.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("09b-sleep-deleted")
            printButtons("09b")
        } else {
            print("REVIEW: no delete for sleep in pencil mode")
        }
    }

    /// Where did Sleep and Weigh in go? Peek at next week, come back, add them here.
    func test10_readd_here() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        _ = tapIf("Next week")
        Thread.sleep(forTimeInterval: 1)
        snap("10a-next-week")
        app.swipeUp(velocity: .slow)
        snap("10b-next-week-lower")
        _ = tapIf("This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("10c-back-this-week")
        smartAdd("Sleep 7 hours a night", shot: "10-p4")
        var save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
        smartAdd("Weigh in every Monday", shot: "10-p5")
        save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
        dismissKeyboard()
        snap("10d-health-lower")
        app.swipeDown(velocity: .slow)
        snap("10e-health-upper")
    }

    func allTexts(_ tag: String) {
        guard let snap = try? app.snapshot() else { return }
        var out: [String] = []
        collect(snap, .staticText, into: &out)
        print("REVIEW: \(tag) texts: \(out.map { $0.replacingOccurrences(of: "|", with: "") })")
    }

    /// Goal 3: is there a way to hook up the Watch / Health? Look in the goal editor's unit
    /// menu, then Settings.
    func test11_goal3_connect() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        let editGoals = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).allElementsBoundByIndex
        if editGoals.count >= 2 {
            let stepsEdit = editGoals[1]
            if reach(stepsEdit) {
                stepsEdit.tap()
                Thread.sleep(forTimeInterval: 1)
                snap("11a-steps-editor")
                let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
                if unit.exists && unit.isHittable {
                    unit.tap()
                    Thread.sleep(forTimeInterval: 1)
                    snap("11b-unit-menu")
                    printButtons("11b")
                    // close the menu without choosing
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
                    Thread.sleep(forTimeInterval: 0.6)
                }
                _ = tapIf("Cancel editing goal")
            }
        }
        _ = tapIf("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("11c-settings-1")
        allTexts("11c")
        printButtons("11c")
        for n in 2...5 {
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.6)
            snap("11c-settings-\(n)")
            allTexts("11c-\(n)")
        }
    }

    /// Goal 3: Help, looking for Health / Watch.
    func test12_goal3_help() {
        app.launch()
        finishTour()
        _ = tapIf("Settings")
        Thread.sleep(forTimeInterval: 1)
        let help = app.buttons["How to Use Tasquel"]
        _ = reach(help)
        if help.exists { help.tap() } else { print("REVIEW: no help button") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("12a-help-1")
        allTexts("12a")
        printButtons("12a")
        for n in 2...9 {
            app.swipeUp(velocity: .fast)
            Thread.sleep(forTimeInterval: 0.6)
            snap("12a-help-\(n)")
            allTexts("12a-\(n)")
        }
    }

    func focusedField() -> XCUIElement {
        app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
    }

    /// Taps the n-th "Type an amount" (+) button in the open card and types an amount.
    func typeAmount(index: Int, amount: String, shot: String) {
        let pluses = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'"))
        guard pluses.count > index else { print("REVIEW: no + #\(index)"); return }
        let plus = pluses.element(boundBy: index)
        guard reach(plus) else { print("REVIEW: + #\(index) not reachable"); return }
        plus.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("\(shot)-a-plus")
        printFields(shot)
        let f = focusedField()
        if f.waitForExistence(timeout: 2) {
            print("REVIEW: \(shot) focused field: \(f.label) | \(f.placeholderValue ?? "") | \(f.value as? String ?? "")")
            f.typeText(amount)
            Thread.sleep(forTimeInterval: 0.5)
            snap("\(shot)-b-typed")
            printButtons(shot)
        } else {
            print("REVIEW: \(shot) no focused field")
        }
    }

    /// Goal 4 (Tuesday): Help's Types tab was read in the earlier run of this test; now type
    /// today's exercise.
    func test13_goal4_today() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        typeAmount(index: 0, amount: "34", shot: "13b-ring")
    }

    func commitAmount(_ shot: String) {
        if tapIf("Add amount") {
            Thread.sleep(forTimeInterval: 1)
            snap("\(shot)-c-added")
        }
    }

    /// Goal 4 (Tuesday): 34 min exercise, 8,240 steps, slept 6h30 last night.
    func test14_goal4_log() {
        app.launch()
        finishTour()
        _ = openCard("Health")
        typeAmount(index: 0, amount: "34", shot: "14a-ring")
        commitAmount("14a-ring")
        typeAmount(index: 1, amount: "8240", shot: "14b-steps")
        commitAmount("14b-steps")
        // sleep: hours and minutes
        let pluses = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'"))
        print("REVIEW: plus count \(pluses.count)")
        let plus = pluses.element(boundBy: 3)
        if reach(plus) {
            plus.tap()
            Thread.sleep(forTimeInterval: 1)
            let h = app.textFields["Amount hours"]
            if h.exists {
                h.tap(); Thread.sleep(forTimeInterval: 0.4)
                h.typeText("6")
                let m = app.textFields["Amount minutes"]
                m.tap(); Thread.sleep(forTimeInterval: 0.4)
                m.typeText("30")
                Thread.sleep(forTimeInterval: 0.5)
                snap("14c-sleep-b-typed")
                printFields("14c")
                commitAmount("14c-sleep")
            }
        }
        dismissKeyboard()
        app.swipeDown(velocity: .slow)
        snap("14d-health-today-1")
        allTexts("14d")
        app.swipeUp(velocity: .slow)
        snap("14d-health-today-2")
    }

    func typeTime(index: Int, hours: String, minutes: String, shot: String) {
        let pluses = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'"))
        let plus = pluses.element(boundBy: index)
        guard reach(plus) else { print("REVIEW: \(shot) + not reachable"); return }
        plus.tap()
        Thread.sleep(forTimeInterval: 1)
        let h = app.textFields["Amount hours"]
        guard h.exists else { print("REVIEW: \(shot) no hours field"); return }
        h.tap(); Thread.sleep(forTimeInterval: 0.4)
        h.typeText(hours)
        let m = app.textFields["Amount minutes"]
        m.tap(); Thread.sleep(forTimeInterval: 0.4)
        m.typeText(minutes)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(shot)-b-typed")
        commitAmount(shot)
    }

    /// Goal 5: Wednesday's numbers on Wednesday, except steps, which I only get to on
    /// Thursday morning (that's the mistake goal 8 fixes). Then Thursday's.
    func test15_goal5_wed_thu() {
        launch(on: "2026-12-02")
        finishTour()
        snap("15a-wed-launch")
        _ = openCard("Health")
        snap("15b-wed-health")
        typeAmount(index: 0, amount: "41", shot: "15c-wed-ring")
        commitAmount("15c-wed-ring")
        let add1 = app.buttons["Add 1"]
        if reach(add1) { add1.tap(); Thread.sleep(forTimeInterval: 1); snap("15d-wed-strength") }
        typeTime(index: 3, hours: "7", minutes: "10", shot: "15e-wed-sleep")
        dismissKeyboard()
        app.swipeDown(velocity: .slow)
        snap("15f-wed-done-1")
        allTexts("15f")
        app.swipeUp(velocity: .slow)
        snap("15f-wed-done-2")

        app.terminate()
        launch(on: "2026-12-03")
        finishTour()
        snap("15g-thu-launch")
        _ = openCard("Health")
        snap("15h-thu-health")
        allTexts("15h")
        typeAmount(index: 0, amount: "20", shot: "15i-thu-ring")
        commitAmount("15i-thu-ring")
        // yesterday's steps, typed this morning
        typeAmount(index: 1, amount: "11300", shot: "15j-thu-wedsteps")
        commitAmount("15j-thu-wedsteps")
        typeAmount(index: 1, amount: "6000", shot: "15k-thu-steps")
        commitAmount("15k-thu-steps")
        // sleep: the day's whole amount is one tap
        let sleep7 = app.buttons["Add 420 minutes"]
        if reach(sleep7) { sleep7.tap(); Thread.sleep(forTimeInterval: 1); snap("15l-thu-sleep") }
        dismissKeyboard()
        app.swipeDown(velocity: .slow)
        snap("15m-thu-done-1")
        allTexts("15m")
        app.swipeUp(velocity: .slow)
        snap("15m-thu-done-2")
    }

    /// Thursday still: Wednesday's sleep never went in (my test missed the + under the bar).
    /// Help says a tap on a day's dot lets you fill in a day you forgot. Then Friday: goal 6.
    func test16_wedsleep_and_friday() {
        launch(on: "2026-12-03")
        finishTour()
        _ = openCard("Health")
        let weds = app.buttons.matching(NSPredicate(format: "label == 'Wednesday'"))
        print("REVIEW: wednesday buttons \(weds.count)")
        if weds.count >= 3 {
            let w = weds.element(boundBy: 2)
            if reach(w) {
                w.tap()
                Thread.sleep(forTimeInterval: 1)
                snap("16a-sleep-wed-dot")
                printButtons("16a")
                printFields("16a")
                allTexts("16a")
                if tapIf("Mark Wednesday Done") {
                    Thread.sleep(forTimeInterval: 1)
                    snap("16b-sleep-wed-marked")
                    allTexts("16b")
                }
            }
        }
        app.terminate()

        // Goal 6, Friday: am I on track? How many days did I reach 10,000 steps?
        launch(on: "2026-12-04")
        finishTour()
        snap("16c-fri-main")
        _ = openCard("Health")
        app.swipeDown(velocity: .slow)
        snap("16d-fri-health-1")
        allTexts("16d")
        app.swipeUp(velocity: .slow)
        snap("16d-fri-health-2")
        let days = app.buttons["Week days"]
        if days.exists && days.isHittable {
            days.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("16e-fri-dropdown")
            allTexts("16e")
            printButtons("16e")
        }
    }

    /// Opens the n-th goal's settings (the sliders), sets its Target, saves.
    func editTarget(goalIndex: Int, to value: String, shot: String) {
        let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))
        guard edits.count > goalIndex else { print("REVIEW: \(shot) no edit goal #\(goalIndex)"); return }
        let e = edits.element(boundBy: goalIndex)
        guard reach(e) else { print("REVIEW: \(shot) edit not reachable"); return }
        e.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("\(shot)-a-editor")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        guard target.exists else { print("REVIEW: \(shot) no Target field"); printFields(shot); return }
        target.tap()
        Thread.sleep(forTimeInterval: 0.4)
        let old = (target.value as? String) ?? ""
        target.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 2))
        target.typeText(value)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(shot)-b-typed")
        allTexts("\(shot)-b")
        if tapIf("Save Goal") {
            Thread.sleep(forTimeInterval: 1.2)
            snap("\(shot)-c-saved")
            allTexts("\(shot)-c")
            printButtons("\(shot)-c")
        }
    }

    /// Friday. Goal 6: the drop-down's Goals list. Goal 7: next week 12,000 steps and
    /// strength 4 times, this week left alone.
    func test17_goal6_goal7() {
        launch(on: "2026-12-04")
        finishTour()
        _ = openCard("Health")
        let days = app.buttons["Week days"]
        if days.exists && days.isHittable {
            days.tap()
            Thread.sleep(forTimeInterval: 1)
            if tapIf("Goals") {
                Thread.sleep(forTimeInterval: 1)
                snap("17a-fri-dropdown-goals")
                allTexts("17a")
            }
            days.tap()
            Thread.sleep(forTimeInterval: 1)
        }
        _ = tapIf("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("17b-next-week")
        if !app.buttons["Edit goal"].exists { _ = openCard("Health") }
        editTarget(goalIndex: 1, to: "12000", shot: "17c-steps12k")
        editTarget(goalIndex: 2, to: "4", shot: "17d-strength4")
        dismissKeyboard()
        app.swipeDown(velocity: .slow)
        snap("17e-next-week-after-1")
        allTexts("17e")
        app.swipeUp(velocity: .slow)
        snap("17e-next-week-after-2")
        _ = tapIf("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        app.swipeDown(velocity: .slow)
        snap("17f-this-week-check-1")
        allTexts("17f")
        app.swipeUp(velocity: .slow)
        snap("17f-this-week-check-2")
    }

    func tapDay(_ day: String, goal: Int, shot: String) -> Bool {
        let q = app.buttons.matching(NSPredicate(format: "label == %@", day))
        guard q.count > goal else { print("REVIEW: \(shot) no \(day) #\(goal)"); return false }
        let b = q.element(boundBy: goal)
        guard reach(b) else { return false }
        b.tap()
        Thread.sleep(forTimeInterval: 1)
        snap(shot)
        allTexts(shot)
        printButtons(shot)
        printFields(shot)
        return true
    }

    /// Goal 8 (Friday): Wednesday's 11,300 steps went in on Thursday. Look at both days' dots.
    func test18_goal8_look() {
        launch(on: "2026-12-04")
        finishTour()
        _ = openCard("Health")
        _ = tapDay("Thursday", goal: 1, shot: "18a-steps-thu-dot")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        _ = tapDay("Wednesday", goal: 1, shot: "18b-steps-wed-dot")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("18c-after")
    }

    /// Goal 8 (Friday): clear Thursday, mark Wednesday done (the dots offer nothing else).
    func test19_goal8_fix() {
        launch(on: "2026-12-04")
        finishTour()
        _ = openCard("Health")
        if tapDay("Thursday", goal: 1, shot: "19a-thu-dot") {
            if tapIf("Clear Thursday") { Thread.sleep(forTimeInterval: 1); snap("19b-thu-cleared"); allTexts("19b") }
        }
        if tapDay("Wednesday", goal: 1, shot: "19c-wed-dot") {
            if tapIf("Mark Wednesday Done") { Thread.sleep(forTimeInterval: 1); snap("19d-wed-marked"); allTexts("19d") }
        }
        _ = tapDay("Wednesday", goal: 1, shot: "19e-wed-dot-after")
    }

    /// Goal 9, Monday: the first open of the new week. Read whatever it shows, all of it.
    func test20_goal9_monday_open() {
        launch(on: "2026-12-07")
        finishTour()
        Thread.sleep(forTimeInterval: 1.5)
        snap("20a-mon-first-open")
        allTexts("20a")
        printButtons("20a")
        for n in 2...4 {
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.6)
            snap("20a-mon-first-open-\(n)")
            allTexts("20a-\(n)")
        }
    }

    /// Goal 9, Monday: the other tabs of Last Week, then the new week, the duplicate weigh-in,
    /// and somewhere to keep 214 lb.
    func test21_goal9_monday() {
        launch(on: "2026-12-07")
        // (the Last Week sheet shows once only; its other tabs are looked at from the drop-down later)
        finishTour()
        Thread.sleep(forTimeInterval: 1.5)
        if app.staticTexts["Last Week"].exists {
            for tab in ["Carried Over", "Left Behind", "Done"] {
                if tapIf(tab) { Thread.sleep(forTimeInterval: 0.8); snap("21a-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))"); allTexts("21a-\(tab)") }
            }
            _ = tapIf("Close")
            Thread.sleep(forTimeInterval: 1)
        } else {
            print("REVIEW: Last Week sheet not shown on second open")
        }
        snap("21b-mon-main")
        _ = openCard("Health")
        app.swipeDown(velocity: .slow)
        snap("21c-mon-health-1")
        allTexts("21c")
        app.swipeUp(velocity: .slow)
        snap("21c-mon-health-2")
        // the duplicate weigh-in: pencil, delete the second one
        let pencil = app.buttons["Edit Health"]
        if reach(pencil) {
            pencil.tap()
            Thread.sleep(forTimeInterval: 1)
            let dels = app.buttons.matching(NSPredicate(format: "label == 'Delete Weigh in'"))
            print("REVIEW: weigh-in deletes \(dels.count)")
            if dels.count >= 2 {
                let d = dels.element(boundBy: 1)
                if reach(d) { d.tap(); Thread.sleep(forTimeInterval: 1); snap("21d-dup-deleted") }
            }
            _ = tapIf("Done editing Health")
            Thread.sleep(forTimeInterval: 0.8)
        }
        // 214 lb: the + beside Weigh in
        let plus = app.buttons.matching(NSPredicate(format: "label == 'Add sub-task to Weigh in'")).firstMatch
        if reach(plus) {
            plus.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("21e-weighin-plus")
            printFields("21e")
            let f = focusedField()
            if f.waitForExistence(timeout: 2) {
                f.typeText("214 lb")
                Thread.sleep(forTimeInterval: 0.4)
                snap("21f-weighin-typed")
                f.typeText("\n")
                Thread.sleep(forTimeInterval: 0.8)
                let f2 = focusedField()
                if f2.exists { f2.typeText("\n"); Thread.sleep(forTimeInterval: 0.8) }
            }
            dismissKeyboard()
            snap("21g-weighin-kept")
            allTexts("21g")
            printButtons("21g")
        }
    }

    /// Goal 9, Monday: somewhere to keep 214 lb. The + beside Weigh in.
    func test22_goal9_weight() {
        launch(on: "2026-12-07")
        finishTour()
        _ = openCard("Health")
        let doneEdit = app.buttons["Done editing Health"]
        if doneEdit.exists && reach(doneEdit) { doneEdit.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let plus = app.buttons.matching(NSPredicate(format: "label == 'Add sub-task to Weigh in'")).firstMatch
        if reach(plus) {
            plus.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("22a-weighin-plus")
            printFields("22a")
            let f = focusedField()
            if f.waitForExistence(timeout: 2) {
                f.typeText("214 lb")
                Thread.sleep(forTimeInterval: 0.4)
                snap("22b-weighin-typed")
                f.typeText("\n")
                Thread.sleep(forTimeInterval: 0.8)
                let f2 = focusedField()
                if f2.exists { f2.typeText("\n"); Thread.sleep(forTimeInterval: 0.8) }
            }
            dismissKeyboard()
            snap("22c-weighin-kept")
            allTexts("22c")
        } else {
            print("REVIEW: weigh-in + not reachable")
        }
    }

    /// Goal 9, Monday: tick the weigh-in, then last week again (drop-down and ‹), and what
    /// next week's weigh-in will look like.
    func test23_goal9_lastweek() {
        launch(on: "2026-12-07")
        finishTour()
        _ = openCard("Health")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Complete Weigh in'")).firstMatch
        if reach(done) { done.tap(); Thread.sleep(forTimeInterval: 1); snap("23a-weighin-checked"); allTexts("23a") }
        let days = app.buttons["Week days"]
        if days.exists && days.isHittable {
            days.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("23b-dropdown")
            printButtons("23b")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
            if lw.exists && lw.isHittable {
                lw.tap()
                Thread.sleep(forTimeInterval: 1.2)
                snap("23c-lastweek-again")
                allTexts("23c")
                for tab in ["Carried Over", "Left Behind", "Done"] {
                    if tapIf(tab) { Thread.sleep(forTimeInterval: 0.8); snap("23d-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))"); allTexts("23d-\(tab)") }
                }
                _ = tapIf("Close")
                Thread.sleep(forTimeInterval: 1)
            } else {
                print("REVIEW: no Last Week in drop-down")
                days.tap()
                Thread.sleep(forTimeInterval: 0.8)
            }
        }
        _ = tapIf("Previous week")
        Thread.sleep(forTimeInterval: 1.2)
        app.swipeDown(velocity: .slow)
        snap("23e-prev-week-1")
        allTexts("23e")
        app.swipeUp(velocity: .slow)
        snap("23e-prev-week-2")
        _ = tapIf("Next week")
        Thread.sleep(forTimeInterval: 1)
        _ = tapIf("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        app.swipeUp(velocity: .slow)
        snap("23f-week-after")
        allTexts("23f")
        _ = tapIf("Back to This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("23g-back")
    }
}
