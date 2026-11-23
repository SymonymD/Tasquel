import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-priya"
    /// The app's "today" on day one (Wednesday). See `launch(on:)` to come back later.
    static let dayOne = "2026-12-02"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = ["-isolatedDataID", Self.dataID, "-smartAddRules", "-demoToday", Self.dayOne]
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
        app.launchArguments = ["-isolatedDataID", Self.dataID, "-smartAddRules", "-demoToday", day]
        app.launch()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    func test01_tour() {
        app.launch()
        for i in 1...6 {
            snap("01-tour-p\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap() }
            else {
                // last page: whatever the main button is
                let btns = app.buttons.allElementsBoundByIndex.filter { $0.isHittable }
                print("REVIEW: last page buttons: \(btns.map { $0.label })")
                break
            }
        }
        snap("01-tour-end")
    }

    func test02_lookAround() {
        app.launch()
        for _ in 0..<6 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap() } else { break }
        }
        let go = app.buttons["Let's Go!"]
        if go.waitForExistence(timeout: 3) { go.tap() }
        snap("02a-main")
        app.buttons["Edit"].tap()
        snap("02b-edit-mode")
        if app.buttons["Done"].waitForExistence(timeout: 2) { app.buttons["Done"].tap() }
        snap("02c-after-edit")
    }

    /// Goal 1, try 1: rename Study to School? Tap its name in edit mode, then long-press it.
    func test03_schoolTries() {
        app.launch()
        app.buttons["Edit"].tap()
        app.otherElements["Study, no tasks yet"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.15)).tap()
        snap("03a-edit-tap-study-name")
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        else if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
        Thread.sleep(forTimeInterval: 0.5)
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        app.buttons["Open Study, no tasks yet"].press(forDuration: 1.2)
        snap("03b-longpress-study")
    }

    /// Goal 1, try 3: open the Study card and look for its name.
    func test04_openStudy() {
        app.launch()
        app.buttons["Open Study, no tasks yet"].tap()
        snap("04a-study-open")
    }

    /// Prints the visible buttons, texts and fields so I can decide the next step.
    func dump(_ tag: String) {
        for e in app.buttons.allElementsBoundByIndex where e.exists && e.isHittable {
            print("REVIEW: \(tag) button '\(e.label)' id='\(e.identifier)'")
        }
        for e in app.textFields.allElementsBoundByIndex where e.exists {
            print("REVIEW: \(tag) field '\(e.label)' value='\(e.value ?? "")' ph='\(e.placeholderValue ?? "")'")
        }
        for e in app.textViews.allElementsBoundByIndex where e.exists {
            print("REVIEW: \(tag) textview '\(e.label)' value='\(e.value ?? "")'")
        }
    }

    /// Goal 1: the pencil next to Study. Rename it School.
    func test05_renameStudy() {
        app.launch()
        if !app.buttons["Edit Study"].exists { app.buttons["Open Study, no tasks yet"].tap() }
        app.buttons["Edit Study"].tap()
        snap("05a-edit-study-sheet")
        dump("05a")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.tap()
            field.press(forDuration: 1.0)
            if app.menuItems["Select All"].waitForExistence(timeout: 1.5) { app.menuItems["Select All"].tap() }
            field.typeText("School")
            snap("05b-typed-school")
            dump("05b")
        }
    }

    /// Opens the school card if it is closed. Returns nothing; finds the card by its name.
    func openCard(_ name: String) {
        let closed = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if closed.waitForExistence(timeout: 2) { closed.tap() }
    }

    /// Goal 1 finish + goal 2 start: confirm the rename, then tap Add Task.
    func test06_confirmAndAddTask() {
        app.launch()
        snap("06a-after-relaunch")
        dump("06a")
        let done = app.buttons["Done editing Study"]
        if done.exists { done.tap() }
        openCard("School")
        openCard("Study")
        snap("06b-school-card")
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 2) { add.tap() }
        snap("06c-add-task-tapped")
        dump("06c")
    }

    func sparkleButton() -> XCUIElement {
        app.buttons["Smart Add"]
    }

    /// Goal 1 again (rename, this time tapping the green check), then goal 2's first task.
    func test07_renameAndFirstTask() {
        app.launch()
        if app.buttons["Continue"].waitForExistence(timeout: 1) { app.buttons["Continue"].tap() }
        openCard("Study")
        app.buttons["Edit Study"].tap()
        let field = app.textFields["Category name"]
        _ = field.waitForExistence(timeout: 2)
        field.tap()
        field.press(forDuration: 1.0)
        if app.menuItems["Select All"].waitForExistence(timeout: 1.5) { app.menuItems["Select All"].tap() }
        field.typeText("School")
        app.buttons["Done editing Study"].tap()
        snap("07a-renamed-school")
        dump("07a")
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 2) { add.tap() }
        if app.buttons["Continue"].waitForExistence(timeout: 1) { app.buttons["Continue"].tap() }
        let tf = app.textFields["Add task"]
        _ = tf.waitForExistence(timeout: 2)
        tf.typeText("Pharmacology 6 hours this week")
        snap("07b-pharm-typed")
        dump("07b")
        let sp = sparkleButton()
        if sp.exists && sp.isHittable {
            print("REVIEW: sparkle button found: '\(sp.label)' id='\(sp.identifier)'")
            sp.tap()
            Thread.sleep(forTimeInterval: 3)
            snap("07c-pharm-sparkled")
            dump("07c")
        }
    }

    func printTexts(_ tag: String) {
        for e in app.staticTexts.allElementsBoundByIndex where e.exists && e.frame.minY > 130 && e.frame.minY < 780 {
            print("REVIEW: \(tag) text '\(e.label)'")
        }
    }

    /// Goal 2: the other four, each in my own words with the sparkles.
    func test08_restOfPlan() {
        app.launch()
        openCard("School")
        let items = ["Anki 150 cards a day", "Read chapters 12 to 14 of Med-Surg",
                     "Pathophysiology exam Friday", "Care plan for clinical, due Monday"]
        for (n, text) in items.enumerated() {
            let add = app.buttons["Add task"]
            if !app.textFields["Add task"].exists || !(app.textFields["Add task"].value as? String == "Add Task" && app.keyboards.count > 0) {
                if add.waitForExistence(timeout: 2) && add.isHittable { add.tap() }
            }
            if app.buttons["Continue"].waitForExistence(timeout: 1) { app.buttons["Continue"].tap() }
            let tf = app.textFields["Add task"]
            _ = tf.waitForExistence(timeout: 2)
            tf.typeText(text)
            Thread.sleep(forTimeInterval: 0.4)
            let sp = sparkleButton()
            if sp.waitForExistence(timeout: 2) { sp.tap() }
            Thread.sleep(forTimeInterval: 3)
            let tag = "08\(["a","b","c","d"][n])"
            snap("\(tag)-\(["anki","medsurg","exam","careplan"][n])-sparkled")
            for e in app.staticTexts.allElementsBoundByIndex where e.exists && e.label.hasPrefix("Added") {
                print("REVIEW: \(tag) SMARTADD '\(e.label)'")
            }
        }
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("08e-school-full")
        printTexts("08e")
        dump("08e")
    }

    /// Types one task and taps the sparkles; returns the "Added ..." message.
    @discardableResult
    func smartAdd(_ text: String, shot: String) -> String {
        let tf = app.textFields["Add task"]
        if !(tf.exists && tf.hasKeyboardFocusSafe) {
            let add = app.buttons["Add task"]
            _ = add.waitForExistence(timeout: 3)
            var tries = 0
            while add.exists && (!add.isHittable || add.frame.maxY > 760) && tries < 3 {
                app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); tries += 1
            }
            if add.exists && add.isHittable { add.tap() }
        }
        if app.buttons["Continue"].waitForExistence(timeout: 1) { app.buttons["Continue"].tap() }
        _ = tf.waitForExistence(timeout: 6)
        tf.typeText(text)
        Thread.sleep(forTimeInterval: 0.4)
        let sp = app.buttons["Smart Add"]
        if sp.waitForExistence(timeout: 8) { sp.tap() } else {
            print("REVIEW: \(shot) no Smart Add button; clearing the field")
            tf.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: text.count + 2))
            return ""
        }
        Thread.sleep(forTimeInterval: 3)
        snap(shot)
        var msg = ""
        for e in app.staticTexts.allElementsBoundByIndex where e.exists && e.label.hasPrefix("Added") { msg = e.label }
        print("REVIEW: \(shot) SMARTADD '\(msg)'")
        return msg
    }

    /// Cleanup of my own test slip (three lines ran together), then the three again.
    func test09_fixAndReAdd() {
        app.launch()
        openCard("School")
        let merged = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Read chapters'")).firstMatch
        if merged.waitForExistence(timeout: 2) {
            merged.swipeLeft()
            snap("09a-swipe-left-task")
            dump("09a")
            let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            if del.waitForExistence(timeout: 2) { del.tap() }
            snap("09b-after-delete")
        }
        smartAdd("Read chapters 12 to 14 of Med-Surg", shot: "09c-medsurg-sparkled")
        smartAdd("Pathophysiology exam Friday", shot: "09d-exam-sparkled")
        smartAdd("Care plan for clinical, due Monday", shot: "09e-careplan-sparkled")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("09f-school-full")
        printTexts("09f")
        dump("09f")
    }

    /// Oops, the three went into next week. Look for a way to move or delete them.
    func test10_nextWeekOptions() {
        app.launch()
        snap("10a-launch-week")
        app.buttons["Next week"].tap()
        openCard("School")
        snap("10b-next-week")
        let row = app.staticTexts["Read chapters 12 to 14 of Med-Surg"]
        if row.waitForExistence(timeout: 2) {
            row.press(forDuration: 1.2)
            snap("10c-longpress-task")
            dump("10c")
            for e in app.menuItems.allElementsBoundByIndex { print("REVIEW: 10c menuitem '\(e.label)'") }
        }
    }

    func findDelete() -> XCUIElement? {
        let preds = NSPredicate(format: "label CONTAINS[c] 'Delete' OR label CONTAINS[c] 'Remove task'")
        let b = app.buttons.matching(preds).firstMatch
        if b.exists && b.isHittable { return b }
        let m = app.menuItems.matching(preds).firstMatch
        if m.exists { return m }
        return nil
    }

    /// Delete the three from next week (via the task's options), then add them to this week.
    func test11_deleteAndReAddThisWeek() {
        app.launch()
        app.buttons["Next week"].tap()
        openCard("School")
        let names = ["Care plan for clinical, due", "Pathophysiology exam", "Read chapters 12 to 14 of Med-Surg"]
        for (n, name) in names.enumerated() {
            let complete = app.buttons["Complete \(name)"]
            guard complete.waitForExistence(timeout: 2) else { continue }
            // the options button sits on the same row as the checkbox
            let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
                .filter { abs($0.frame.midY - complete.frame.midY) < 30 }
            if let o = opts.first { o.tap() }
            snap("11a\(n)-options-\(n)")
            if n == 0 { dump("11a"); for e in app.menuItems.allElementsBoundByIndex { print("REVIEW: 11a menuitem '\(e.label)'") } }
            if let d = findDelete() { print("REVIEW: 11 deleting via '\(d.label)'"); d.tap(); Thread.sleep(forTimeInterval: 0.6) }
            else { print("REVIEW: 11 no delete in options for \(name)"); app.tap(); break }
            let confirm = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            if confirm.waitForExistence(timeout: 1) && confirm.isHittable { confirm.tap() }
        }
        snap("11b-next-week-after-delete")
        printTexts("11b")
        if app.buttons["Back to This Week"].exists { app.buttons["Back to This Week"].tap() }
        openCard("School")
        snap("11c-this-week")
    }

    /// Try 3 for deleting: the pencil on the card. Help if that fails.
    func test12_deleteViaCardEdit() {
        app.launch()
        app.buttons["Next week"].tap()
        openCard("School")
        app.buttons["Edit School"].tap()
        snap("12a-card-edit-mode")
        dump("12a")
        var deleted = 0
        for name in ["Care plan for clinical, due", "Pathophysiology exam", "Read chapters 12 to 14 of Med-Surg"] {
            let d = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete' AND label CONTAINS %@", name)).firstMatch
            if d.waitForExistence(timeout: 1.5) && d.isHittable { d.tap(); deleted += 1; Thread.sleep(forTimeInterval: 0.6) }
        }
        print("REVIEW: 12 deleted \(deleted)")
        snap("12b-after-deletes")
        let doneEd = app.buttons["Done editing School"]
        if doneEd.exists { doneEd.tap() }
        snap("12c-next-week-done")
        printTexts("12c")
        if deleted == 0 {
            app.buttons["Settings"].tap()
            snap("12d-settings")
            dump("12d")
        }
    }

    func rowButton(_ prefix: String, sameRowAs anchor: XCUIElement) -> XCUIElement? {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).allElementsBoundByIndex
            .filter { $0.exists && abs($0.frame.midY - anchor.frame.midY) < 40 }.first
    }

    /// Goal 2 (this week, for real) and goal 3: the pharmacology goal editor.
    func test13_thisWeekPlanAndPomodoro() {
        app.launch()
        snap("13a-launch")
        openCard("School")
        smartAdd("Read chapters 12 to 14 of Med-Surg", shot: "13b-medsurg")
        smartAdd("Pathophysiology exam Friday", shot: "13c-exam")
        smartAdd("Care plan for clinical, due Monday", shot: "13d-careplan")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("13e-school-this-week")
        printTexts("13e")
        // goal 3: the sliders icon next to pharmacology
        let pharm = app.staticTexts["Pharmacology this week"]
        let edits = app.buttons.matching(identifier: "slider.horizontal.3").allElementsBoundByIndex.filter { $0.exists }
        let e = edits.min(by: { abs($0.frame.minY - pharm.frame.maxY) < abs($1.frame.minY - pharm.frame.maxY) })
        e?.tap()
        snap("13f-pharm-goal-editor")
        printTexts("13f")
        dump("13f")
    }

    /// Cleanup of my test's run-together lines in this week, then the two again, then goal 3.
    func test14_cleanupAndGoal3() {
        app.launch()
        openCard("School")
        app.buttons["Edit School"].tap()
        _ = app.buttons["Done editing School"].waitForExistence(timeout: 6)
        for _ in 0..<3 {
            let d = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete Read chapters'")).firstMatch
            if d.waitForExistence(timeout: 5) { d.tap(); Thread.sleep(forTimeInterval: 1.0) } else { break }
        }
        if app.buttons["Done editing School"].waitForExistence(timeout: 3) { app.buttons["Done editing School"].tap() }
        snap("14a-cleaned")
        printTexts("14a")
        smartAdd("Read chapters 12 to 14 of Med-Surg", shot: "14b-medsurg")
        smartAdd("Pathophysiology exam Friday", shot: "14c-exam")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("14d-school-this-week")
        printTexts("14d")
        let pharm = app.staticTexts["Pharmacology this week"]
        let edits = app.buttons.matching(identifier: "slider.horizontal.3").allElementsBoundByIndex.filter { $0.exists }
        if let e = edits.min(by: { abs($0.frame.minY - pharm.frame.maxY) < abs($1.frame.minY - pharm.frame.maxY) }) { e.tap() }
        snap("14e-pharm-goal-editor")
        printTexts("14e")
        dump("14e")
    }

    func openPharmEditor() {
        let pharm = app.staticTexts["Pharmacology this week"]
        _ = pharm.waitForExistence(timeout: 5)
        let edits = app.buttons.matching(identifier: "slider.horizontal.3").allElementsBoundByIndex.filter { $0.exists }
        if let e = edits.min(by: { abs($0.frame.minY - pharm.frame.maxY) < abs($1.frame.minY - pharm.frame.maxY) }) { e.tap() }
        _ = app.buttons["Save Goal"].waitForExistence(timeout: 5)
    }

    /// Goal 3: a 25-minute step. Goal 4 (part): 3 pomodoros and today's Anki.
    func test15_pomodoroStepAndLog() {
        app.launch()
        openCard("School")
        openPharmEditor()
        let stepMin = app.textFields["Auto minutes"]
        stepMin.tap()
        stepMin.typeText("25")
        Thread.sleep(forTimeInterval: 0.6)
        snap("15a-step-25-typed")
        printTexts("15a")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("15b-step-saved")
        printTexts("15b")
        dump("15b")
        let plus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 25'")).firstMatch
        if plus.waitForExistence(timeout: 4) {
            for i in 1...3 { plus.tap(); Thread.sleep(forTimeInterval: 0.8); if i == 1 { snap("15c-one-pomodoro") } }
        } else { print("REVIEW: 15 no Add 25 button") }
        let anki = app.buttons["Add 150"]
        if anki.waitForExistence(timeout: 3) { anki.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15d-logged-pharm-anki")
        printTexts("15d")
    }

    /// Goal 4 (rest): chapters as sub-tasks, tick chapter 12. Goal 5: pharmacology to 5 hours.
    func test16_chaptersAndFiveHours() {
        app.launch()
        openCard("School")
        let addSub = app.buttons["Add sub-task to Read chapters 12 to 14 of Med-Surg"]
        if addSub.waitForExistence(timeout: 5) { addSub.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("16a-subtask-field")
        dump("16a")
        let f = app.textFields.allElementsBoundByIndex.first { $0.exists && ($0.value as? String ?? "") != "Add Task" && $0.frame.minY > 130 } ?? app.textFields.firstMatch
        typeLines(["Chapter 12", "Chapter 13", "Chapter 14"], into: f)
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("16b-chapters-added")
        printTexts("16b")
        let ch12 = app.buttons["Complete Chapter 12"]
        if ch12.waitForExistence(timeout: 4) { ch12.tap() } else { print("REVIEW: 16 no Complete Chapter 12") }
        Thread.sleep(forTimeInterval: 1)
        snap("16c-ch12-done")
        printTexts("16c")
        // goal 5
        openPharmEditor()
        let th = app.textFields["Target hours"]
        th.tap()
        th.typeText(XCUIKeyboardKey.delete.rawValue)
        th.typeText("5")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("16d-target-5h-typed")
        printTexts("16d")
        for e in app.textFields.allElementsBoundByIndex where e.exists { print("REVIEW: 16d field '\(e.label)' = '\(e.value ?? "")'") }
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("16e-after-5h")
        printTexts("16e")
        dump("16e")
    }

    /// Goal 5 check after relaunch; goal 6: take one pomodoro back and log it as patho.
    func test17_movePomodoro() {
        app.launch()
        openCard("School")
        snap("17a-relaunch-check")
        printTexts("17a")
        dump("17a")
        let minus = app.buttons["Remove 25 minutes"]
        if minus.waitForExistence(timeout: 4) { minus.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("17b-pharm-minus-one")
        printTexts("17b")
        smartAdd("Patho study 25 min", shot: "17c-patho-study-sparkled")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("17d-patho-row")
        printTexts("17d")
        dump("17d")
    }

    /// Goal 6 (cont.): the pomodoro is already taken back (50m); log it as patho.
    func test18_pathoStudy() {
        app.launch()
        openCard("School")
        smartAdd("Patho study 25 min", shot: "18a-patho-study-sparkled")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("18b-patho-row")
        printTexts("18b")
        dump("18b")
    }

    /// Goal 6 finish: tap the patho circle (I did the 25 minutes). Goal 7: Thursday.
    func test19_pathoDoneAndThursday() {
        app.launch()
        openCard("School")
        let c = app.buttons["Complete Patho study"]
        if c.waitForExistence(timeout: 4) { c.tap() } else { print("REVIEW: 19 no Complete Patho study") }
        Thread.sleep(forTimeInterval: 1)
        snap("19a-patho-circle-tapped")
        printTexts("19a")
        app.terminate()
        launch(on: "2026-12-03")
        openCard("School")
        snap("19b-thursday-open")
        printTexts("19b")
        let plus = app.buttons["Add 25 minutes"].firstMatch
        if plus.waitForExistence(timeout: 4) { for _ in 1...4 { plus.tap(); Thread.sleep(forTimeInterval: 0.7) } }
        let anki = app.buttons["Add 150"]
        if anki.waitForExistence(timeout: 3) { anki.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("19c-thursday-logged")
        printTexts("19c")
        dump("19c")
    }

    func pathoValue() -> String { (app.otherElements["Patho study progress"].value as? String) ?? "?" }

    /// Goal 6 (still Thursday's data): get 25 minutes into Patho study. Then Friday (goal 7).
    func test20_pathoAndFriday() {
        launch(on: "2026-12-03")
        openCard("School")
        let ring = app.otherElements["Patho study progress"]
        if ring.waitForExistence(timeout: 4) { ring.tap() }
        Thread.sleep(forTimeInterval: 1)
        print("REVIEW: 20a after ring tap: \(pathoValue())")
        snap("20a-patho-ring-tapped")
        app.staticTexts["0m / 25m"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        print("REVIEW: 20b after amount tap: \(pathoValue())")
        snap("20b-patho-amount-tapped")
        let popDone = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.width > 150 }.first
        popDone?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        if pathoValue().hasPrefix("0m") {
            // try 3: its sliders button, make the step 25 minutes
            let name = app.staticTexts["Patho study"]
            let edits = app.buttons.matching(identifier: "slider.horizontal.3").allElementsBoundByIndex.filter { $0.exists }
            if let e = edits.min(by: { abs($0.frame.minY - name.frame.maxY) < abs($1.frame.minY - name.frame.maxY) }) { e.tap() }
            let sm = app.textFields["Auto minutes"]
            _ = sm.waitForExistence(timeout: 4)
            var t = 0
            while sm.frame.maxY > 700 && t < 3 { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); t += 1; Thread.sleep(forTimeInterval: 0.5) }
            snap("20c0-patho-editor")
            sm.tap(); sm.typeText("25")
            if app.buttons["Save Goal"].waitForExistence(timeout: 2) {
                if app.buttons["Done"].exists { app.buttons["Done"].tap() }
                if app.buttons["Save Goal"].exists && app.buttons["Save Goal"].isHittable { app.buttons["Save Goal"].tap() }
            }
            Thread.sleep(forTimeInterval: 1)
            let p = app.buttons.matching(NSPredicate(format: "label == %@", "Add 25 minutes")).allElementsBoundByIndex.filter { $0.exists }.max(by: { $0.frame.minY < $1.frame.minY })
            p?.tap()
            Thread.sleep(forTimeInterval: 1)
            print("REVIEW: 20c after step edit + tap: \(pathoValue())")
            snap("20c-patho-25-logged")
            printTexts("20c")
        }
        app.terminate()
        launch(on: "2026-12-04")
        openCard("School")
        snap("20d-friday-open")
        let exam = app.buttons["Complete Pathophysiology exam"]
        if exam.waitForExistence(timeout: 4) { exam.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let anki = app.buttons["Add 150"]
        if anki.waitForExistence(timeout: 3) { anki.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let ch13 = app.buttons["Complete Chapter 13"]
        if ch13.waitForExistence(timeout: 3) { if !ch13.isHittable { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow) }; ch13.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("20e-friday-logged")
        printTexts("20e")
        let closeAll = app.buttons["Close all cards"]
        if closeAll.exists { closeAll.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("20f-friday-overview")
        printTexts("20f")
        for e in app.buttons.allElementsBoundByIndex where e.exists && e.label.hasPrefix("Open ") { print("REVIEW: 20f card '\(e.label)'") }
    }

    /// Goal 8: a timer, or the week's hours per subject? Look in Settings and Help.
    func test21_timerAndHours() {
        launch(on: "2026-12-04")
        snap("21a-friday-launch")
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("21b-settings")
        for e in app.staticTexts.allElementsBoundByIndex where e.exists { print("REVIEW: 21b text '\(e.label)'") }
        for e in app.buttons.allElementsBoundByIndex where e.exists { print("REVIEW: 21b button '\(e.label)'") }
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        var sc = 0
        while !(help.exists && help.isHittable) && sc < 5 {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow); sc += 1; Thread.sleep(forTimeInterval: 0.6)
            snap("21b\(sc)-settings-scrolled")
            for e in app.staticTexts.allElementsBoundByIndex where e.exists && e.isHittable { print("REVIEW: 21b\(sc) text '\(e.label)'") }
        }
        if help.waitForExistence(timeout: 3) {
            help.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("21c-help")
            for e in app.staticTexts.allElementsBoundByIndex where e.exists { print("REVIEW: 21c text '\(e.label)'") }
            for e in app.buttons.allElementsBoundByIndex where e.exists { print("REVIEW: 21c button '\(e.label)'") }
            for e in app.searchFields.allElementsBoundByIndex where e.exists { print("REVIEW: 21c search '\(e.label)'") }
        } else { print("REVIEW: 21 no Help button in Settings") }
    }

    /// Goal 8: Help (How to Use Tasquel). Goal 9 + 10: next Monday.
    func test22_helpThenMonday() {
        launch(on: "2026-12-04")
        app.buttons["Settings"].tap()
        let help = app.staticTexts["How to Use Tasquel"]
        var sc = 0
        while !(help.exists && help.isHittable) && sc < 4 { app.collectionViews.firstMatch.swipeUp(velocity: .slow); sc += 1; Thread.sleep(forTimeInterval: 0.5) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("22a-help")
        var seen = Set<String>()
        for round in 0..<8 {
            for e in app.staticTexts.allElementsBoundByIndex where e.exists && !seen.contains(e.label) {
                seen.insert(e.label); print("REVIEW: 22a text '\(e.label)'")
            }
            for e in app.buttons.allElementsBoundByIndex where e.exists && !seen.contains("B" + e.label) {
                seen.insert("B" + e.label); print("REVIEW: 22a button '\(e.label)'")
            }
            if round < 7 { app.swipeUp(velocity: .slow) }
        }
        snap("22b-help-bottom")
        app.terminate()
        // Goal 9: next Monday
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        snap("22c-monday-launch")
        for e in app.buttons.allElementsBoundByIndex where e.exists && e.label.hasPrefix("Open ") { print("REVIEW: 22c card '\(e.label)'") }
        for e in app.staticTexts.allElementsBoundByIndex where e.exists { print("REVIEW: 22c text '\(e.label)'") }
        openCard("School")
        snap("22d-monday-school")
        printTexts("22d")
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1)
        openCard("School")
        snap("22e-last-week-school")
        printTexts("22e")
    }
}

extension XCUIElement {
    var hasKeyboardFocusSafe: Bool { (value(forKey: "hasKeyboardFocus") as? Bool) ?? false }
}
