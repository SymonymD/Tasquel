import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-sofia-goals3"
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


    func test01_tourAndLook() {
        app.launch()
        snap("01a-tour-1")
        for i in 2...6 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) && next.isHittable {
                next.tap()
                snap("01a-tour-\(i)")
            } else {
                break
            }
        }
        // Last page may have a different button
        for label in ["Get Started", "Done", "Start", "Continue", "Let's Go"] {
            let b = app.buttons[label]
            if b.exists && b.isHittable { b.tap(); break }
        }
        snap("01b-main")
        let edit = app.buttons["Edit"]
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        snap("01c-edit-mode")
    }


    func test02_makePlace() {
        app.launch()
        snap("02a-open")
        app.buttons["Edit"].tap()
        snap("02b-edit-mode")
        let addCat = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'add'")).firstMatch
        if addCat.waitForExistence(timeout: 3) {
            print("REVIEW: tapping \(addCat.label)")
            addCat.tap()
            snap("02c-add-category")
        }
    }


    func test03_createPortuguese() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 5))
        create.tap()
        snap("03a-create-form")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Portuguese")
            snap("03b-typed-name")
        }
    }


    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap() }
    }

    func test04_createPortuguese() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 5))
        create.tap()
        Thread.sleep(forTimeInterval: 1)
        dismissKeyboardTip()
        let field = app.textFields["Category name"]
        XCTAssert(field.waitForExistence(timeout: 3))
        field.typeText("Portuguese")
        let icon = app.buttons["Icon: Folder"]
        if icon.exists {
            icon.tap()
            snap("04a-icon-picker")
            let pick = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'globe' OR label CONTAINS[c] 'bubble' OR label CONTAINS[c] 'speech' OR label CONTAINS[c] 'translat' OR label CONTAINS[c] 'language'")).firstMatch
            if pick.exists {
                print("REVIEW: picking icon \(pick.label)")
                pick.tap()
            } else {
                print("REVIEW: no language-ish icon found")
            }
            snap("04b-after-icon")
        }
        let addButtons = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
        for b in addButtons where b.frame.minY < 700 && b.isHittable {
            b.tap(); break
        }
        snap("04c-added")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let de = app.buttons["Done Editing"]
        if de.exists && de.isHittable { de.tap() }
        snap("04d-main-with-portuguese")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Portuguese'")).firstMatch
        if card.waitForExistence(timeout: 3) {
            card.tap()
            snap("04e-portuguese-open")
        }
    }


    func test05_createPortuguese() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 5))
        create.tap()
        Thread.sleep(forTimeInterval: 1)
        dismissKeyboardTip()
        let field = app.textFields["Category name"]
        XCTAssert(field.waitForExistence(timeout: 3))
        field.typeText("Portuguese")
        app.buttons["Icon: Folder"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        let emoji = app.buttons["Choose Emoji…"]
        if emoji.exists {
            emoji.tap()
            snap("05a-choose-emoji")
            app.typeText("🇧🇷")
            snap("05b-flag-typed")
        }
        // close whatever is up, back to the form
        let addButtons = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
        var tapped = false
        for b in addButtons where b.frame.minY < 700 && b.isHittable {
            b.tap(); tapped = true; break
        }
        print("REVIEW: tapped form Add Category: \(tapped)")
        snap("05c-added")
    }


    func test06_openPortuguese() {
        app.launch()
        snap("06a-main")
        let de = app.buttons["Done Editing"]
        if de.exists && de.isHittable { de.tap(); snap("06a2-done-editing") }
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Portuguese'")).firstMatch
        if card.waitForExistence(timeout: 3) {
            print("REVIEW: card label \(card.label)")
            card.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("06b-portuguese-open")
            let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
            if add.waitForExistence(timeout: 3) {
                print("REVIEW: add label \(add.label)")
                add.tap()
                Thread.sleep(forTimeInterval: 1.0)
                dismissKeyboardTip()
                snap("06c-add-task")
            }
        }
    }


    func openPortuguese() {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Portuguese'")).firstMatch
        if card.waitForExistence(timeout: 3) && card.isHittable { card.tap(); Thread.sleep(forTimeInterval: 1.0) }
    }

    func test07_phrase1() {
        app.launch()
        openPortuguese()
        let add = app.textFields["Add task"]
        if !add.exists { app.buttons["Add task"].firstMatch.tap() }
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        dismissKeyboardTip()
        add.typeText("Portuguese 15 minutes every day")
        snap("07a-phrase1-typed")
        let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sparkle' OR identifier CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'Smart'")).firstMatch
        if sparkle.exists {
            print("REVIEW: sparkle \(sparkle.label) / \(sparkle.identifier)")
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3.0)
            snap("07b-phrase1-sparkled")
        } else {
            print("REVIEW: no sparkle button")
        }
    }


    func smartAdd(_ text: String, shot: String) {
        let add = app.textFields["Add task"]
        if !(add.exists && add.isHittable) {
            let b = app.buttons["Add task"].firstMatch
            if b.exists { b.tap() }
        }
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        dismissKeyboardTip()
        add.typeText(text)
        let sparkle = app.buttons["Smart Add"]
        if sparkle.exists && sparkle.isHittable {
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3.0)
        } else {
            print("REVIEW: no Smart Add for \(text)")
        }
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
        print("REVIEW: [\(text)] note: \(note.exists ? note.label : "none")")
        snap(shot)
    }

    func saveGoalIfOpen() {
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func test08_addAll() {
        app.launch()
        openPortuguese()
        snap("08a-card-before")
        saveGoalIfOpen()
        smartAdd("Anki 100 cards a day", shot: "08b-anki")
        saveGoalIfOpen()
        snap("08b2-anki-saved")
        smartAdd("Podcast episode Mon, Wed, Fri", shot: "08c-podcast")
        saveGoalIfOpen()
        snap("08c2-podcast-saved")
        smartAdd("Learn 40 new words this week", shot: "08d-words")
        saveGoalIfOpen()
        snap("08d2-words-saved")
        smartAdd("Call Rafael's mom in Portuguese on Sunday", shot: "08e-call")
        saveGoalIfOpen()
        snap("08e2-call-saved")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { done.tap() }
        snap("08f-card-all")
    }


    func typeAmount(row: Int, _ amount: String, shot: String) {
        let b = app.buttons.matching(identifier: "plus").matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: row)
        guard b.waitForExistence(timeout: 3) else { print("REVIEW: no Type an amount #\(row)"); return }
        if !b.isHittable { app.swipeUp(velocity: .slow) }
        b.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot + "-open")
        app.typeText(amount)
        snap(shot + "-typed")
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot + "-after")
    }

    func test09_tuesdayLog() {
        app.launch()
        openPortuguese()
        snap("09a-start")
        typeAmount(row: 0, "10", shot: "09b-pt-10")
        typeAmount(row: 0, "5", shot: "09c-pt-5")
        let anki = app.buttons["Add 100"]
        if anki.exists { anki.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09d-anki-100")
        typeAmount(row: 3, "12", shot: "09e-words-12")
        snap("09f-tuesday-end")
    }


    func test10_podcastDays() {
        app.launch()
        openPortuguese()
        let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))
        let pod = edits.element(boundBy: 2)
        XCTAssert(pod.waitForExistence(timeout: 3))
        if !pod.isHittable { app.swipeUp(velocity: .slow) }
        pod.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("10a-podcast-editor")
        let days = app.buttons.matching(NSPredicate(format: "label == 'Days'")).firstMatch
        if days.exists {
            days.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("10b-days-menu")
        }
    }


    func test11_wednesday() {
        launch(on: "2026-12-02")
        Thread.sleep(forTimeInterval: 1.0)
        snap("11a-wed-open-app")
        openPortuguese()
        snap("11b-wed-card")
        typeAmount(row: 0, "7", shot: "11c-pt-7")
        typeAmount(row: 1, "60", shot: "11d-anki-60")
        let pod = app.buttons["Add 1"]
        if pod.exists { if !pod.isHittable { app.swipeUp(velocity: .slow) }; pod.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("11e-podcast-1")
        app.swipeUp(velocity: .slow)
        snap("11f-card-bottom")
        let close = app.buttons["Close Portuguese"]
        if close.exists && close.isHittable { close.tap() } else { app.buttons["Close all cards"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("11g-wed-closed")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("11h-week-dropdown")
    }


    func test12_wedGoalsThuFri() {
        launch(on: "2026-12-02")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        let goals = app.buttons["Goals"]
        if goals.exists { goals.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("12a-wed-dropdown-goals")
        // Thursday: sick, just glance
        launch(on: "2026-12-03")
        Thread.sleep(forTimeInterval: 1.0)
        snap("12b-thu-open-app")
        // Friday: make up
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.0)
        snap("12c-fri-open-app")
        openPortuguese()
        snap("12d-fri-card")
        typeAmount(row: 0, "30", shot: "12e-pt-30")
        typeAmount(row: 1, "150", shot: "12f-anki-150")
        app.swipeDown(velocity: .slow)
        snap("12g-fri-after")
    }


    func test13_friThursdayTapAndSettings() {
        launch(on: "2026-12-04")
        openPortuguese()
        let thu = app.buttons.matching(NSPredicate(format: "label == 'Thursday'")).firstMatch
        if thu.exists {
            if !thu.isHittable { app.swipeUp(velocity: .slow) }
            thu.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("13a-tap-thursday")
        }
        // leave: relaunch to clear any state
        launch(on: "2026-12-04")
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("13b-settings")
        app.swipeUp(velocity: .slow)
        snap("13c-settings-2")
        app.swipeUp(velocity: .slow)
        snap("13d-settings-3")
    }


    func test14_help() {
        launch(on: "2026-12-04")
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        let help = app.buttons["How to Use Tasquel"].firstMatch
        if !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("14a-help")
        for i in 1...8 {
            app.swipeUp(velocity: .slow)
            snap("14b-help-\(i)")
        }
    }


    func test15_helpTabs() {
        launch(on: "2026-12-04")
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        let help = app.buttons["How to Use Tasquel"].firstMatch
        if !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.0)
        for tab in ["Types", "Modes", "Tasks", "Weeks"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("15-help-\(tab)-1")
            app.swipeUp(velocity: .slow)
            snap("15-help-\(tab)-2")
            app.swipeUp(velocity: .slow)
            snap("15-help-\(tab)-3")
            app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        }
    }


    func test16_reminderTries() {
        launch(on: "2026-12-04")
        openPortuguese()
        // try 1: long-press the task name
        let name = app.staticTexts.matching(NSPredicate(format: "label == 'Portuguese'")).element(boundBy: 1)
        if name.exists && name.isHittable {
            name.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 0.8)
            snap("16a-longpress-task")
        }
        launch(on: "2026-12-04")
        openPortuguese()
        // try 2: the task's type/mode icons
        let opts = app.buttons["Task options: Goal, Repeating"].firstMatch
        if opts.exists && opts.isHittable {
            opts.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("16b-task-options")
        }
        launch(on: "2026-12-04")
        openPortuguese()
        // try 3: the day button of the dated task (a date picker may have a time)
        let day = app.buttons["Change day of Call Rafael's mom in Portuguese"]
        if day.exists {
            if !day.isHittable { app.swipeUp(velocity: .slow) }
            day.tap()
            Thread.sleep(forTimeInterval: 1.0)
            snap("16c-change-day")
        }
    }


    func test17_anki80_mistake() {
        launch(on: "2026-12-04")
        openPortuguese()
        let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))
        let anki = edits.element(boundBy: 1)
        XCTAssert(anki.waitForExistence(timeout: 3))
        if !anki.isHittable { app.swipeUp(velocity: .slow) }
        anki.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("17a-anki-editor")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        XCTAssert(target.waitForExistence(timeout: 3))
        target.tap()
        dismissKeyboardTip()
        target.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        target.typeText("80")
        snap("17b-anki-80-typed")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("17c-anki-80-saved")
        let rows = app.buttons.matching(NSPredicate(format: "label IN {'Monday','Tuesday','Wednesday','Thursday','Friday'}")).allElementsBoundByIndex
        for r in rows { print("REVIEW: day \(r.label) = \(r.value ?? "")") }
        let ankiProg = app.otherElements["Anki progress"]
        print("REVIEW: anki progress \(ankiProg.exists ? (ankiProg.value as? String ?? "") : "missing")")
        // Goal 8: the mistake
        let add6 = app.buttons["Add 6"]
        if !add6.isHittable { app.swipeUp(velocity: .slow) }
        add6.tap(); Thread.sleep(forTimeInterval: 0.6)
        snap("17d-words-plus6")
        add6.tap(); Thread.sleep(forTimeInterval: 0.6)
        snap("17e-words-plus6-again")
        let rm = app.buttons["Remove 6"]
        print("REVIEW: remove exists \(rm.exists) hittable \(rm.isHittable)")
        rm.tap(); Thread.sleep(forTimeInterval: 0.6)
        snap("17f-words-fixed")
    }


    func test18_sundayMonday() {
        launch(on: "2026-12-06")
        Thread.sleep(forTimeInterval: 1.0)
        snap("18a-sun-open-app")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        let goals = app.buttons["Goals"]
        if goals.exists { goals.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("18b-sun-dropdown-goals")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        openPortuguese()
        snap("18c-sun-card-top")
        app.swipeUp(velocity: .slow)
        snap("18d-sun-card-bottom")
        for name in ["Portuguese progress", "Anki progress", "Podcast episode progress", "Learn progress"] {
            let e = app.otherElements[name]
            print("REVIEW: SUN \(name): \(e.exists ? (e.value as? String ?? "") : "missing")")
        }
        // Monday
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("18e-mon-open-app")
        app.swipeUp(velocity: .slow)
        snap("18f-mon-open-app-2")
    }


    func test19_mondayReview() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("19a-mon-relaunch")
        let goalsTab = app.buttons["Goals"].firstMatch
        if goalsTab.exists && goalsTab.isHittable {
            goalsTab.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("19b-lastweek-goals")
            let doneTab = app.buttons["Done"].firstMatch
            if doneTab.exists && doneTab.isHittable { doneTab.tap(); Thread.sleep(forTimeInterval: 0.8); snap("19c-lastweek-done") }
            let close = app.buttons["Close"]
            if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        openPortuguese()
        snap("19d-mon-card")
        app.swipeUp(velocity: .slow)
        snap("19e-mon-card-2")
        for name in ["Portuguese progress", "Anki progress", "Podcast episode progress", "Learn progress"] {
            let e = app.otherElements[name]
            print("REVIEW: MON \(name): \(e.exists ? (e.value as? String ?? "") : "missing")")
        }
    }


    func test20_lastWeekGoalsAndSpeed() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("20a-dropdown")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        if lw.exists {
            if !lw.isHittable { app.swipeUp(velocity: .slow) }
            lw.tap(); Thread.sleep(forTimeInterval: 1.0)
            let g = app.buttons["Goals"].firstMatch
            if g.exists && g.isHittable { g.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("20b-lastweek-goals")
            let d = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex
            for b in d where b.isHittable && b.frame.minY > 300 { b.tap(); break }
            Thread.sleep(forTimeInterval: 0.6)
            snap("20c-lastweek-done-tab")
        } else {
            print("REVIEW: no Last Week in drop-down")
        }
        // Speed: cold open to a logged 15-minute session
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.0)
        snap("20d-speed-0-open")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Portuguese'")).firstMatch
        card.tap()                                   // tap 1
        Thread.sleep(forTimeInterval: 0.8)
        snap("20e-speed-1-card")
        app.buttons["Add 15 minutes"].firstMatch.tap() // tap 2
        Thread.sleep(forTimeInterval: 0.8)
        snap("20f-speed-2-logged")
        app.buttons["Close all cards"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20g-end-of-day")
    }

}
