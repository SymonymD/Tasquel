import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dev"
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
    func test01_skipAndLook() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        snap("01a-home-after-skip")
        let fit = app.buttons["Open Fitness, no tasks yet"]
        if fit.waitForExistence(timeout: 5) { fit.tap() }
        snap("01b-fitness-opened")
    }
    /// The field that has the keyboard focus, if any.
    func focusedField() -> XCUIElement? {
        let tf = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if tf.exists { return tf }
        let tv = app.textViews.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if tv.exists { return tv }
        return nil
    }

    func test02_addHabits() {
        app.launch()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        // Fitness was left open last time; open it if not.
        if !app.buttons["Add task"].waitForExistence(timeout: 3) {
            let fit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
            if fit.exists { fit.tap() }
        }
        app.buttons["Add task"].tap()
        snap("02a-add-task-tapped")
        guard let field = focusedField() else { print("REVIEW: no focused field after Add task"); return }
        print("REVIEW: field placeholder=\(field.placeholderValue ?? "nil") id=\(field.identifier)")
        field.typeText("Run 20 km a week")
        snap("02b-run-typed")
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("02c-run-added")
        let lines = ["Push-ups 50 a day", "Gym 3 times a week 45 min", "Stretch 10 minutes daily", "Drink 8 glasses of water a day"]
        for (i, line) in lines.enumerated() {
            guard let f = focusedField() else { print("REVIEW: no focused field before line \(i)"); break }
            f.typeText(line)
            Thread.sleep(forTimeInterval: 0.4)
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 3)
            snap("02d-added-\(i+1)")
        }
        snap("02e-all-added")
    }
    /// Opens the Fitness card if it isn't open, and skips the tour if it shows.
    func openFitness() {
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        if !app.staticTexts["Fitness"].waitForExistence(timeout: 2) || !app.buttons["Close Fitness"].exists {
            let fit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
            if fit.waitForExistence(timeout: 3) { fit.tap() }
        }
    }

    func dismissKeyboardIntro() {
        let c = app.buttons["Continue"]
        if c.exists { c.tap() }
    }

    func test03_optionsAndSmartAdd() {
        app.launch()
        openFitness()
        snap("03a-start")
        let pill = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        pill.tap()
        snap("03b-task-options-run")
        // tap outside to close whatever opened
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        snap("03c-after-dismiss")
        let add = app.textFields["Add task"]
        if !add.exists { app.buttons["Add task"].tap() }
        add.tap()
        dismissKeyboardIntro()
        add.typeText("Run 20 km a week")
        let smart = app.buttons["Smart Add"]
        if smart.waitForExistence(timeout: 3) { smart.tap() } else { print("REVIEW: no Smart Add button") }
        Thread.sleep(forTimeInterval: 1)
        snap("03d-smart-add-1s")
        Thread.sleep(forTimeInterval: 3)
        snap("03e-smart-add-4s")
    }
    func test04_smartAddRun() {
        app.launch()
        openFitness()
        let addBtn = app.buttons["Add task"]
        if addBtn.waitForExistence(timeout: 3) { addBtn.tap() }
        let add = app.textFields["Add task"]
        guard add.waitForExistence(timeout: 3) else { snap("04x-no-field"); return }
        dismissKeyboardIntro()
        add.typeText("Run 20 km a week")
        let smart = app.buttons["Smart Add"]
        if smart.waitForExistence(timeout: 3) { smart.tap() } else { print("REVIEW: no Smart Add button") }
        Thread.sleep(forTimeInterval: 0.5)
        snap("04a-smart-add-run-0s")
        Thread.sleep(forTimeInterval: 3.5)
        snap("04b-smart-add-run-4s")
    }
    func test05_smartAddRest() {
        app.launch()
        openFitness()
        let addBtn = app.buttons["Add task"]
        if addBtn.waitForExistence(timeout: 3) { addBtn.tap() }
        let add = app.textFields["Add task"]
        guard add.waitForExistence(timeout: 3) else { snap("05x-no-field"); return }
        dismissKeyboardIntro()
        let lines = ["Push-ups 50 a day", "Gym 3 times a week 45 min", "Stretch 10 minutes daily", "Drink 8 glasses of water a day"]
        for (i, line) in lines.enumerated() {
            let f = app.textFields["Add task"]
            if !f.exists { print("REVIEW: field gone before \(line)"); break }
            if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
            f.typeText(line)
            let smart = app.buttons["Smart Add"]
            if smart.waitForExistence(timeout: 3) { smart.tap() } else { print("REVIEW: no Smart Add for \(line)") }
            Thread.sleep(forTimeInterval: 3.5)
            snap("05\(["a","b","c","d"][i])-smart-\(i+1)")
            let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
            print("REVIEW: \(line) -> \(note.exists ? note.label : "no note")")
        }
        app.buttons["Done"].firstMatch.tap()
        snap("05e-after-smart-adds")
    }
    func buttonLabels() -> [String] {
        app.buttons.allElementsBoundByIndex.map { $0.label }
    }

    func test06_cleanupPlain() {
        app.launch()
        openFitness()
        let before = Set(buttonLabels())
        let row = app.staticTexts["Run 20 km a week"]
        guard row.waitForExistence(timeout: 3) else { snap("06x-no-row"); return }
        if !row.isHittable { app.swipeDown() }
        row.swipeLeft()
        snap("06a-swipe-left-run")
        let after = Set(buttonLabels())
        print("REVIEW: new buttons after swipe: \(after.subtracting(before))")
        let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
        if del.exists {
            del.tap()
            snap("06b-after-delete-run")
            for name in ["Gym 3 times a week 45 min", "Stretch 10 minutes daily", "Drink 8 glasses of water a day"] {
                let r = app.staticTexts[name]
                if r.exists {
                    r.swipeLeft()
                    let d = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
                    if d.waitForExistence(timeout: 2) { d.tap() } else { print("REVIEW: no delete for \(name)") }
                    Thread.sleep(forTimeInterval: 0.6)
                }
            }
            // one of the two push-ups copies
            let p = app.staticTexts.matching(identifier: "Push-ups 50 a day").firstMatch
            if p.exists {
                p.swipeLeft()
                let d = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
                if d.waitForExistence(timeout: 2) { d.tap() }
            }
            snap("06c-after-cleanup")
        }
    }
    func test07_deleteTries() {
        app.launch()
        openFitness()
        if app.buttons["Back to This Week"].exists { app.buttons["Back to This Week"].tap() }
        let before = Set(buttonLabels())
        let row = app.staticTexts["Run 20 km a week"]
        guard row.waitForExistence(timeout: 3) else { snap("07x-no-row"); return }
        row.press(forDuration: 1.2)
        snap("07a-longpress-run")
        let after = Set(buttonLabels())
        print("REVIEW: new buttons after long press: \(after.subtracting(before))")
        let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
        if del.exists { print("REVIEW: delete found in long press: \(del.label)"); return }
        // close the menu if any, then try Edit
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let edit = app.buttons["Edit"]
        if edit.exists {
            edit.tap()
            snap("07b-edit-mode")
            print("REVIEW: new buttons in Edit: \(Set(buttonLabels()).subtracting(before))")
        }
    }
    func test08_editMode() {
        app.launch()
        openFitness()
        snap("08a-start")
        let before = Set(buttonLabels())
        let edit = app.buttons["Edit"]
        guard edit.waitForExistence(timeout: 3) else { print("REVIEW: no Edit"); return }
        edit.tap()
        snap("08b-edit-mode")
        print("REVIEW: new buttons in Edit: \(Set(buttonLabels()).subtracting(before))")
        print("REVIEW: gone in Edit: \(before.subtracting(Set(buttonLabels())))")
    }
    func test09_findHelp() {
        app.launch()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        app.buttons["Settings"].tap()
        snap("09a-settings")
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        if help.waitForExistence(timeout: 3) {
            help.tap()
            snap("09b-help")
        } else {
            app.swipeUp()
            snap("09a2-settings-scrolled")
        }
    }
    func openHelp() {
        app.buttons["Settings"].tap()
        let h = app.buttons["How to Use Tasquel"]
        var n = 0
        while !h.isHittable && n < 4 { app.swipeUp(); n += 1 }
        h.tap()
    }

    func test10_readHelp() {
        app.launch()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        openHelp()
        snap("10a-help-top")
        // dump every text on the help screen (a reader scrolling through)
        var seen = [String]()
        for i in 0..<12 {
            for t in app.staticTexts.allElementsBoundByIndex where !seen.contains(t.label) { seen.append(t.label) }
            for b in app.buttons.allElementsBoundByIndex where !seen.contains("[b] " + b.label) { seen.append("[b] " + b.label) }
            app.swipeUp()
            if i == 3 { snap("10b-help-scrolled") }
        }
        try? seen.joined(separator: "\n").write(toFile: "\(shotDir)/10-help-text.txt", atomically: true, encoding: .utf8)
    }
    func dumpTexts(_ file: String, swipes: Int = 8) {
        var seen = [String]()
        for _ in 0..<swipes {
            for t in app.staticTexts.allElementsBoundByIndex where !seen.contains(t.label) { seen.append(t.label) }
            app.swipeUp()
        }
        try? seen.joined(separator: "\n").write(toFile: "\(shotDir)/\(file).txt", atomically: true, encoding: .utf8)
    }

    func test11_helpTasksTypes() {
        app.launch()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        openHelp()
        for tab in ["Tasks", "Types"] {
            let b = app.buttons[tab]
            if b.waitForExistence(timeout: 3) { b.tap() } else { print("REVIEW: no tab \(tab)") }
            snap("11-help-\(tab.lowercased())")
            dumpTexts("11-help-\(tab.lowercased())-text")
            // back to the top so the tab bar is reachable
            for _ in 0..<8 { app.swipeDown() }
        }
    }
    func test12_cardEditDelete() {
        app.launch()
        openFitness()
        let before = Set(buttonLabels())
        app.buttons["Edit Fitness"].tap()
        snap("12a-card-edit")
        let new = Set(buttonLabels()).subtracting(before)
        print("REVIEW: card edit buttons: \(new.sorted())")
        for name in ["Run 20 km a week", "Gym 3 times a week 45 min", "Stretch 10 minutes daily", "Drink 8 glasses of water a day", "Push-ups 50 a day"] {
            let d = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete' AND label CONTAINS %@", name)).firstMatch
            if d.exists {
                if !d.isHittable { app.swipeUp() }
                d.tap()
                Thread.sleep(forTimeInterval: 0.8)
                print("REVIEW: deleted \(name)")
            } else { print("REVIEW: no delete button for \(name)") }
        }
        snap("12b-after-deletes")
        let done = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Done'")).firstMatch
        print("REVIEW: done button: \(done.exists ? done.label : "none")")
        if done.exists { done.tap() }
        snap("12c-after-done")
    }
    func test13_pushupsAgainAndGoalEditor() {
        app.launch()
        openFitness()
        if app.staticTexts["Push-ups 50 a day"].exists {
            app.buttons["Edit Fitness"].tap()
            let d = app.buttons["Delete Push-ups 50 a day"]
            if d.waitForExistence(timeout: 3) { d.tap() }
            snap("13x-after-delete-pushups")
            let done = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Done editing'")).firstMatch
            if done.exists { done.tap() }
        }
        let addBtn = app.buttons["Add task"]
        var n = 0
        while !addBtn.isHittable && n < 3 { app.swipeUp(); n += 1 }
        addBtn.tap()
        let f = app.textFields["Add task"]
        _ = f.waitForExistence(timeout: 3)
        dismissKeyboardIntro()
        f.typeText("Push-ups 50 a day")
        app.buttons["Smart Add"].tap()
        Thread.sleep(forTimeInterval: 3.5)
        snap("13a-pushups-smart-again")
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
        print("REVIEW: pushups again -> \(note.exists ? note.label : "no note")")
        // finish typing
        let kb = app.buttons["Done"].firstMatch
        if kb.exists { kb.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        n = 0
        let runEdit = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).firstMatch
        while !runEdit.isHittable && n < 3 { app.swipeDown(); n += 1 }
        runEdit.tap()
        snap("13b-run-goal-editor")
    }
    func test14_pushupsGoalAndEditor() {
        app.launch()
        openFitness()
        let pill = app.buttons["Task options: Checkbox, One-Time"]
        if pill.waitForExistence(timeout: 3) {
            pill.tap()
            app.buttons["Goal"].tap()
            snap("14a-pushups-goal-picked")
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            if done.exists { done.tap() }
            snap("14b-pushups-after-done")
        }
        let runEdit = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).firstMatch
        if runEdit.waitForExistence(timeout: 3) {
            runEdit.tap()
            snap("14c-run-goal-editor")
        }
    }
    /// The first element of `query` whose top is below the static text `name` (the row it belongs to).
    func below(_ name: String, _ query: XCUIElementQuery) -> XCUIElement? {
        let t = app.staticTexts[name]
        guard t.exists else { return nil }
        let y = t.frame.minY
        let all = query.allElementsBoundByIndex.filter { $0.frame.minY > y - 4 }
        return all.min(by: { $0.frame.minY < $1.frame.minY })
    }

    func scrollTo(_ e: XCUIElement) {
        var n = 0
        while !e.isHittable && n < 4 { app.swipeUp(); n += 1 }
    }

    func test15_logWednesday() {
        app.launch()
        openFitness()
        // Run: two taps of +3
        let run3 = app.buttons["Add 3"]
        run3.tap(); Thread.sleep(forTimeInterval: 0.5); run3.tap()
        snap("15a-run-two-taps")
        let before = Set(buttonLabels())
        let prog = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '6/'")).firstMatch
        if prog.exists { prog.tap(); snap("15b-run-tap-number") }
        print("REVIEW: after tapping number, new buttons: \(Set(buttonLabels()).subtracting(before)), textfields: \(app.textFields.count)")
        run3.press(forDuration: 1.0)
        snap("15c-run-longpress-plus")
        print("REVIEW: after long press +3, new buttons: \(Set(buttonLabels()).subtracting(before)), textfields: \(app.textFields.count)")
        // Push-ups target 50
        if let tf = below("Push-ups 50 a day", app.textFields), tf.placeholderValue == "Target" {
            scrollTo(tf)
            tf.tap()
            tf.typeText("50")
            snap("15d-pushups-target-typed")
            let set = app.buttons["Set"]
            if set.exists { set.tap() }
            Thread.sleep(forTimeInterval: 0.6)
            snap("15e-pushups-target-set")
            let step = below("Push-ups 50 a day", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '")))
            print("REVIEW: pushups step button: \(step?.label ?? "none")")
        } else { print("REVIEW: no target field under push-ups") }
        let kb = app.buttons["Done"].firstMatch
        if kb.exists && kb.identifier == "keyboard.chevron.compact.down" { kb.tap() }
        // Gym one session
        let gym = app.buttons["Add 45 minutes"]
        scrollTo(gym)
        gym.tap()
        snap("15f-gym-one")
        // Water: open its goal editor
        if let ed = below("Drink water", app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))) {
            scrollTo(ed); ed.tap()
            snap("15g-water-editor")
        }
    }
    /// Scrolls with short drags until `e` sits between the header and the floating bottom bar.
    func ensureVisible(_ e: XCUIElement) {
        var n = 0
        while e.exists && e.frame.maxY > 760 && n < 8 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
            n += 1
        }
        while e.exists && e.frame.minY < 150 && n < 12 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)))
            n += 1
        }
    }

    func editGoal(of name: String, target: String?, step: String?, shot: String) {
        guard let ed = below(name, app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))) else { print("REVIEW: no editor for \(name)"); return }
        ensureVisible(ed); ed.tap()
        Thread.sleep(forTimeInterval: 0.6)
        let fields = app.textFields.allElementsBoundByIndex.filter { $0.frame.minY > ed.frame.minY && $0.frame.minY < ed.frame.minY + 160 }
        let tgt = fields.first { $0.placeholderValue == "Target" }
        let stp = fields.first { $0.placeholderValue == "Auto" || $0.placeholderValue == "Step" } ?? fields.filter { $0.placeholderValue != "Target" && $0.placeholderValue != "Unit" }.first
        let del = String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8)
        if let t = target, let f = tgt { f.tap(); f.typeText(del + t) }
        if let s = step, let f = stp { f.tap(); f.typeText(del + s) }
        snap(shot + "-editing")
        let save = app.buttons["Save Goal"]
        if save.exists { save.tap() } else { print("REVIEW: no Save Goal for \(name)") }
        Thread.sleep(forTimeInterval: 0.6)
        snap(shot + "-saved")
        let pv = app.otherElements["\(name) progress"]
        print("REVIEW: \(name) after edit: \(pv.exists ? (pv.value as? String ?? "?") : "no progress")")
    }

    func progress(_ name: String) -> String {
        let pv = app.otherElements["\(name) progress"]
        return pv.exists ? (pv.value as? String ?? "?") : "missing"
    }

    func test16_fixAndLog() {
        app.launch()
        openFitness()
        // Run back to 0
        let rm3 = app.buttons["Remove 3"]
        var n = 0
        while rm3.exists && rm3.isEnabled && n < 5 { rm3.tap(); Thread.sleep(forTimeInterval: 0.3); n += 1 }
        print("REVIEW: run after removes: \(progress("Run a week"))")
        editGoal(of: "Run a week", target: "25", step: "6.5", shot: "16a-run-step-6.5")
        let addRun = below("Run a week", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '")))
        print("REVIEW: run add button: \(addRun?.label ?? "none")")
        addRun?.tap()
        print("REVIEW: run after one tap: \(progress("Run a week"))")
        editGoal(of: "Run a week", target: nil, step: "5", shot: "16b-run-step-5")
        // Repeating
        if let pill = below("Run a week", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'"))) {
            ensureVisible(pill); pill.tap()
            app.buttons["Repeating"].tap()
            snap("16c-run-repeating-picked")
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            if done.exists { done.tap() }
        }
        let addRun2 = below("Run a week", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '")))
        print("REVIEW: run after repeating: \(progress("Run a week")) step \(addRun2?.label ?? "none")")
        snap("16d-run-after-repeating")
        // Push-ups: 350 a week in sets of 25
        editGoal(of: "Push-ups 50 a day", target: "350", step: "25", shot: "16e-pushups")
        if let addP = below("Push-ups 50 a day", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '"))) {
            ensureVisible(addP)
            print("REVIEW: pushups step: \(addP.label)")
            addP.tap(); Thread.sleep(forTimeInterval: 0.4); addP.tap()
        }
        print("REVIEW: pushups after two sets: \(progress("Push-ups 50 a day"))")
        // Water: step 1
        editGoal(of: "Drink water", target: nil, step: "1", shot: "16f-water")
        if let addW = below("Drink water", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '"))) {
            ensureVisible(addW)
            print("REVIEW: water step: \(addW.label)")
            for _ in 0..<3 { addW.tap(); Thread.sleep(forTimeInterval: 0.3) }
        }
        print("REVIEW: water after three: \(progress("Drink water"))")
        for t in ["Run a week", "Push-ups 50 a day", "Gym", "Stretch", "Drink water"] { print("REVIEW: END \(t): \(progress(t))") }
        snap("16g-wednesday-logged")
    }
    func test17_fixesAndMistakes() {
        app.launch()
        openFitness()
        // Water back to 56 a week, 1 a tap
        editGoal(of: "Drink water", target: "56", step: "1", shot: "17a-water-56")
        // Push-ups weekly
        if let pill = below("Push-ups 50 a day", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'"))) {
            ensureVisible(pill); pill.tap()
            app.buttons["Repeating"].tap()
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            if done.exists { done.tap() }
            print("REVIEW: pushups pill now: \(below("Push-ups 50 a day", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")))?.label ?? "?")")
        }
        // Rename "Run a week" to "Run"
        let runName = app.staticTexts["Run a week"]
        ensureVisible(runName)
        runName.tap()
        Thread.sleep(forTimeInterval: 0.5)
        if let f = focusedField() {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "Run\n")
        } else { print("REVIEW: no rename field") }
        Thread.sleep(forTimeInterval: 0.5)
        let kb = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kb.exists { kb.tap() }
        snap("17b-after-fixes")
        print("REVIEW: run renamed: \(app.staticTexts["Run"].exists)")
        // Mistake 1: one too many push-ups
        if let addP = below("Push-ups 50 a day", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '"))) {
            ensureVisible(addP); addP.tap()
            print("REVIEW: pushups one too many: \(progress("Push-ups 50 a day"))")
            snap("17c-pushups-too-many")
            if let rm = below("Push-ups 50 a day", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove '"))) { rm.tap() }
            print("REVIEW: pushups taken back: \(progress("Push-ups 50 a day"))")
            snap("17d-pushups-taken-back")
        }
        // Mistake 2: delete Stretch, get it back
        let edit = app.buttons["Edit Fitness"]
        ensureVisible(edit)
        edit.tap()
        let d = app.buttons["Delete Stretch"]
        if d.waitForExistence(timeout: 3) {
            ensureVisible(d); d.tap()
            Thread.sleep(forTimeInterval: 0.5)
            snap("17e-stretch-deleted")
            let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
            print("REVIEW: undo after delete: \(undo.exists ? undo.label : "none")")
            let msg = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Stretch' OR label CONTAINS[c] 'Deleted'")).allElementsBoundByIndex.map { $0.label }
            print("REVIEW: message: \(msg)")
            if undo.exists { undo.tap() }
            Thread.sleep(forTimeInterval: 0.5)
            snap("17f-stretch-undone")
            print("REVIEW: stretch back: \(progress("Stretch"))")
        } else { print("REVIEW: no Delete Stretch") ; snap("17e-no-delete") }
        let done = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Done editing'")).firstMatch
        if done.exists { done.tap() }
        for t in ["Run", "Push-ups 50 a day", "Gym", "Stretch", "Drink water"] { print("REVIEW: END \(t): \(progress(t))") }
        snap("17g-end")
    }
    func tapAdd(_ name: String, times: Int) {
        guard let b = below(name, app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '"))) else { print("REVIEW: no add for \(name)"); return }
        ensureVisible(b)
        for _ in 0..<times { b.tap(); Thread.sleep(forTimeInterval: 0.3) }
    }

    func logDay(_ day: String, prefix: String, water: Int) {
        launch(on: day)
        openFitness()
        snap("\(prefix)a-open")
        let card = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'complete'")).firstMatch
        print("REVIEW: \(day) open: card \(card.exists ? card.label : "?") days \(app.otherElements["Week days"].label)")
        for t in ["Run", "Push-ups 50 a day", "Gym", "Stretch", "Drink water"] { print("REVIEW: \(day) start \(t): \(progress(t))") }
        tapAdd("Run", times: 1)
        tapAdd("Push-ups 50 a day", times: 2)
        tapAdd("Drink water", times: water)
        for t in ["Run", "Push-ups 50 a day", "Gym", "Stretch", "Drink water"] { print("REVIEW: \(day) end \(t): \(progress(t))") }
        snap("\(prefix)b-logged")
    }

    func test18_thursdayFriday() {
        logDay("2026-12-03", prefix: "18", water: 8)
        app.terminate()
        logDay("2026-12-04", prefix: "19", water: 6)
        // Is there a summary? The This Week button at the top left.
        app.buttons["This Week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("19c-this-week")
        dumpTexts("19c-this-week-text", swipes: 3)
    }
    /// The element of `query` on the same row as the static text `name` (nearest centre line).
    func sameRow(_ name: String, _ query: XCUIElementQuery) -> XCUIElement? {
        let t = app.staticTexts[name]
        guard t.exists else { return nil }
        let y = t.frame.midY
        return query.allElementsBoundByIndex.min(by: { abs($0.frame.midY - y) < abs($1.frame.midY - y) })
    }

    func test19_fridayStreakHunt() {
        launch(on: "2026-12-04")
        openFitness()
        // Run should come back every week
        if let pill = sameRow("Run", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'"))) {
            print("REVIEW: run pill before: \(pill.label)")
            ensureVisible(pill); pill.tap()
            app.buttons["Repeating"].tap()
            snap("20a-run-repeating")
            app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.6)
            print("REVIEW: run pill after: \(sameRow("Run", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")))?.label ?? "?") progress \(progress("Run"))")
        }
        // Streak hunt 1: the ring at the top right of the card
        let edit = app.buttons["Edit Fitness"]
        ensureVisible(edit)
        let before = Set(buttonLabels())
        let ring = edit.coordinate(withNormalizedOffset: CGVector(dx: 1.0, dy: 0.5)).withOffset(CGVector(dx: 14, dy: 0))
        ring.tap()
        snap("20b-tap-card-ring")
        print("REVIEW: after ring tap new: \(Set(buttonLabels()).subtracting(before)) gone: \(before.subtracting(Set(buttonLabels())).count)")
        // Streak hunt 2: hold the run's progress bar
        let bar = app.progressIndicators.firstMatch
        if bar.exists { bar.press(forDuration: 1.2); snap("20c-hold-bar") }
        print("REVIEW: after hold bar new: \(Set(buttonLabels()).subtracting(before))  run \(progress("Run"))")
        // Streak hunt 3: Go to week (calendar)
        app.buttons["Go to week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20d-go-to-week")
        print("REVIEW: go to week new: \(Set(buttonLabels()).subtracting(before))")
    }
    func allProgress(_ tag: String) {
        for t in ["Run", "Push-ups 50 a day", "Gym", "Stretch", "Drink water"] { print("REVIEW: \(tag) \(t): \(progress(t))") }
        let c = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'complete'")).firstMatch
        print("REVIEW: \(tag) card: \(c.exists ? c.label : "?")")
    }

    func test20_sundayMonday() {
        launch(on: "2026-12-06")
        if app.buttons["Skip"].waitForExistence(timeout: 2) { app.buttons["Skip"].tap() }
        snap("21a-sunday-launch")
        print("REVIEW: sunday fitness open at launch: \(app.buttons["Close Fitness"].exists)")
        openFitness()
        let doneEd = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Done editing'")).firstMatch
        if doneEd.exists { doneEd.tap() }
        // take back the accidental +5 from the bar hold
        if let rm = below("Run", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove '"))) { ensureVisible(rm); rm.tap() }
        allProgress("SUN")
        snap("21b-sunday-review")
        app.buttons["Close Fitness"].tap()
        snap("21c-sunday-closed")
        print("REVIEW: sunday closed card: \(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch.label)")
        app.terminate()
        // Monday
        launch(on: "2026-12-07")
        if app.buttons["Skip"].waitForExistence(timeout: 2) { app.buttons["Skip"].tap() }
        snap("22a-monday-launch")
        let closedLabel = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
        print("REVIEW: monday closed card: \(closedLabel.exists ? closedLabel.label : "open")  header \(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of'")).firstMatch.label)")
        // Goal 10: taps to log a run from launch
        var taps = 0
        if closedLabel.exists { closedLabel.tap(); taps += 1 }
        if let add = below("Run", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add '"))) {
            print("REVIEW: monday run step \(add.label) hittable \(add.isHittable)")
            snap("22b-monday-fitness")
            allProgress("MON")
            ensureVisible(add); add.tap(); taps += 1
            print("REVIEW: taps to log a run: \(taps); run now \(progress("Run"))")
            // undo so the week stays honest (no run yet Monday)
            if let rm = below("Run", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove '"))) { rm.tap() }
        } else { print("REVIEW: no Run on Monday"); snap("22b-monday-fitness"); allProgress("MON") }
        // Look back at last week
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        let fitPrev = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
        if fitPrev.exists { fitPrev.tap() }
        snap("22c-last-week")
        allProgress("PREV")
        dumpTexts("22c-last-week-text", swipes: 2)
    }
}
