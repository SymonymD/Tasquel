import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dev-goals2"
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


    func test01_skipAndLook() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        snap("01a-main-after-skip")
        // Goal 1: look at Fitness
        let fit = app.buttons["Open Fitness, no tasks yet"]
        if fit.waitForExistence(timeout: 3) { fit.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("01b-fitness-open")
    }


    /// The add-task text input, whichever kind it is.
    func inputField() -> XCUIElement {
        let tv = app.textViews.firstMatch
        if tv.exists { return tv }
        return app.textFields.firstMatch
    }

    func openFitness() {
        let fit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
        if fit.waitForExistence(timeout: 3) { fit.tap() }
        Thread.sleep(forTimeInterval: 1.0)
    }

    func test02_firstPhrase() {
        app.launch()
        openFitness()
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("02a-add-tapped")
        let f = inputField()
        f.typeText("Run 20 km a week")
        Thread.sleep(forTimeInterval: 2.5)
        snap("02b-run-typed")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3.0)
        snap("02c-run-returned")
    }


    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func test03_smartAddPushups() {
        app.launch()
        openFitness()
        snap("03a-fitness-relaunch")
        let add = app.textFields["Add task"]
        if !add.exists { app.buttons["Add task"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        add.tap()
        dismissKeyboardTip()
        add.typeText("Push-ups 50 a day")
        Thread.sleep(forTimeInterval: 1.0)
        let smart = app.buttons["Smart Add"]
        if smart.waitForExistence(timeout: 2) { smart.tap() }
        Thread.sleep(forTimeInterval: 3.5)
        snap("03b-pushups-smartadd")
        // Look at the Run task's options
        let opts = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("03c-run-options")
    }


    func test04_runToGoal() {
        app.launch()
        openFitness()
        snap("04a-relaunch")
        let opts = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        let goal = app.buttons["Goal"].firstMatch
        if goal.waitForExistence(timeout: 2) { goal.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("04b-run-goal-picked")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("04c-run-after-done")
    }


    func test05_runUnit() {
        app.launch()
        openFitness()
        snap("05a-relaunch")
        let unit = app.buttons["Goal unit: Quantity"].firstMatch
        if unit.waitForExistence(timeout: 2) { unit.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("05b-unit-menu")
        for name in ["Kilometers", "Kilometres", "km", "Distance", "Miles"] {
            let b = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", name)).firstMatch
            if b.exists && b.isHittable { print("REVIEW: picking unit \(b.label)"); b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 1.0)
        snap("05c-unit-picked")
    }


    func test06_runCustomKm() {
        app.launch()
        openFitness()
        let unit = app.buttons["Goal unit: Quantity"].firstMatch
        if unit.waitForExistence(timeout: 2) { unit.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Custom"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("06a-run-custom")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.exists { target.tap(); target.typeText("20") }
        Thread.sleep(forTimeInterval: 0.5)
        let u = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Unit'")).firstMatch
        if u.exists { u.tap(); Thread.sleep(forTimeInterval: 0.4); u.typeText("km") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("06b-run-20km-typed")
        let set = app.buttons["Set"].firstMatch
        if set.exists && set.isEnabled { set.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        snap("06c-run-set")
    }


    /// Types a phrase in the Add Task field and taps Smart Add; snaps the result, then saves.
    func smartAdd(_ phrase: String, _ name: String) {
        var add = app.textFields["Add task"]
        if !add.exists {
            let b = app.buttons["Add task"].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
            add = app.textFields["Add task"]
        }
        if !add.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.6) }
        add.tap()
        Thread.sleep(forTimeInterval: 0.4)
        dismissKeyboardTip()
        add.typeText(phrase)
        Thread.sleep(forTimeInterval: 1.0)
        let smart = app.buttons["Smart Add"]
        if smart.waitForExistence(timeout: 2) { smart.tap() } else { print("REVIEW: no Smart Add for \(phrase)") }
        Thread.sleep(forTimeInterval: 3.5)
        snap(name)
        let save = app.buttons["Save Goal"].firstMatch
        if save.exists && save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 1.0) }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable && done.identifier != "keyboard.chevron.compact.down" { print("REVIEW: Done visible after \(phrase)") }
        snap(name + "-saved")
    }

    func test07_restOfWeek() {
        app.launch()
        openFitness()
        smartAdd("Gym 3 times a week 45 min", "07a-gym")
        smartAdd("Stretch 10 minutes daily", "07b-stretch")
        smartAdd("Drink 8 glasses of water a day", "07c-water")
        smartAdd("49 pull-ups a week", "07d-pullups")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("07e-all-added")
        app.swipeUp(velocity: .slow)
        snap("07f-all-added-scrolled")
    }


    func test08_logRunTyped() {
        app.launch()
        openFitness()
        snap("08a-relaunch")
        let typeAmt = app.buttons.matching(identifier: "plus").matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: 0)
        typeAmt.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("08b-type-amount-open")
        let f = app.textFields.element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
        if f.exists { f.typeText("6.5") } else { app.typeText("6.5") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("08c-typed-6.5")
    }


    /// The first button matching `label` (or predicate) that sits below the task's progress ring.
    func button(below task: String, where pred: NSPredicate) -> XCUIElement? {
        let ring = app.otherElements["\(task) progress"].firstMatch
        guard ring.exists else { print("REVIEW: no ring for \(task)"); return nil }
        let y = ring.frame.minY
        let all = app.buttons.matching(pred).allElementsBoundByIndex
        return all.filter { $0.frame.minY > y }.min(by: { $0.frame.minY < $1.frame.minY })
    }

    func scrollTo(_ task: String) {
        let ring = app.otherElements["\(task) progress"].firstMatch
        var n = 0
        while ring.exists && (ring.frame.minY > 600) && n < 5 { app.swipeUp(velocity: .slow); n += 1; Thread.sleep(forTimeInterval: 0.5) }
        n = 0
        while ring.exists && (ring.frame.minY < 140) && n < 5 { app.swipeDown(velocity: .slow); n += 1; Thread.sleep(forTimeInterval: 0.5) }
    }

    func typeAmount(_ task: String, _ amount: String, _ name: String) {
        scrollTo(task)
        guard let b = button(below: task, where: NSPredicate(format: "label == 'Type an amount'")) else { print("REVIEW: no type-amount for \(task)"); return }
        b.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let f = app.textFields.element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
        if f.exists { f.typeText(amount) } else { app.typeText(amount) }
        Thread.sleep(forTimeInterval: 0.5)
        snap(name + "-typed")
        let ok = app.buttons["Add amount"].firstMatch
        if ok.exists { ok.tap() } else { print("REVIEW: no Add amount for \(task)") }
        Thread.sleep(forTimeInterval: 1.0)
        snap(name)
    }

    func tapStep(_ task: String, _ name: String) {
        scrollTo(task)
        guard let b = button(below: task, where: NSPredicate(format: "label BEGINSWITH 'Add ' AND NOT (label BEGINSWITH 'Add sub') AND NOT (label == 'Add task') AND NOT (label == 'Add amount')")) else { print("REVIEW: no step button for \(task)"); return }
        print("REVIEW: tapping \(b.label) for \(task)")
        b.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap(name)
    }

    func test09_logWednesday() {
        app.launch()
        openFitness()
        typeAmount("Run 20 km a week", "6.5", "09a-run-6.5")
        typeAmount("Push-ups", "25", "09b-pushups-25-first")
        typeAmount("Push-ups", "25", "09c-pushups-25-second")
        tapStep("Gym", "09d-gym-tap")
        tapStep("49 pull-ups a week", "09e-pullups-tap")
        typeAmount("Drink water", "3", "09f-water-3")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        snap("09g-wed-logged-top")
        app.swipeUp(velocity: .slow)
        snap("09h-wed-logged-bottom")
    }


    func replaceText(_ f: XCUIElement, _ text: String) {
        f.tap()
        Thread.sleep(forTimeInterval: 0.4)
        let current = (f.value as? String) ?? ""
        let ph = f.placeholderValue ?? ""
        let n = (current == ph) ? 0 : current.count
        if n > 0 { f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: n + 2)) }
        Thread.sleep(forTimeInterval: 0.3)
        f.typeText(text)
        Thread.sleep(forTimeInterval: 0.4)
    }

    func openEditor(_ task: String) {
        scrollTo(task)
        if let b = button(below: task, where: NSPredicate(format: "label == 'Edit goal'")) { b.tap() } else { print("REVIEW: no Edit goal for \(task)") }
        Thread.sleep(forTimeInterval: 1.0)
    }

    func test10_run25in5s() {
        app.launch()
        openFitness()
        openEditor("Run 20 km a week")
        snap("10a-run-editor")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        replaceText(target, "25")
        snap("10b-run-target-25")
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.exists { replaceText(step, "5") } else { print("REVIEW: no step field") }
        snap("10c-run-step-5")
        let save = app.buttons["Save Goal"].firstMatch
        if save.exists { if !save.isHittable { app.swipeUp(velocity: .slow) }; save.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("10d-run-saved")
        openEditor("Run 20 km a week")
        snap("10e-run-reopened")
        let cancel = app.buttons["Cancel editing goal"].firstMatch
        if cancel.exists { cancel.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("10f-run-closed")
    }


    func rename(_ old: String, _ new: String, _ name: String) {
        scrollTo(old)
        let t = app.staticTexts[old].firstMatch
        if t.exists { t.tap() } else { print("REVIEW: no title \(old)") }
        Thread.sleep(forTimeInterval: 1.0)
        snap(name + "-tapped")
        let f = app.textFields.element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
        let tv = app.textViews.element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
        let field = f.exists ? f : tv
        if field.exists {
            let cur = (field.value as? String) ?? ""
            print("REVIEW: rename field value '\(cur)' for \(old)")
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: cur.count + 2))
            field.typeText(new + "\n")
        } else { print("REVIEW: no editable field after tapping \(old)") }
        Thread.sleep(forTimeInterval: 1.0)
        snap(name)
    }

    func setStep(_ task: String, _ value: String, _ name: String) {
        openEditor(task)
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.exists { replaceText(step, value) } else { print("REVIEW: no step field for \(task)") }
        snap(name + "-typed")
        let save = app.buttons["Save Goal"].firstMatch
        if save.exists { if !save.isHittable { app.swipeUp(velocity: .slow) }; save.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap(name)
    }

    func test11_fixes() {
        app.launch()
        openFitness()
        rename("Run 20 km a week", "Run", "11a-rename-run")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Goal, Carry Over'")).firstMatch
        if opts.exists { opts.tap() } else { print("REVIEW: no carry-over options button") }
        Thread.sleep(forTimeInterval: 0.8)
        let rep = app.buttons["Repeating"].firstMatch
        if rep.exists { rep.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("11b-run-repeating-picked")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        setStep("Push-ups", "25", "11c-pushups-step-25")
        setStep("Drink water", "1", "11d-water-step-1")
        rename("49 pull-ups a week", "Pull-ups", "11e-rename-pullups")
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        snap("11f-after-fixes-top")
        app.swipeUp(velocity: .slow)
        snap("11g-after-fixes-bottom")
    }


    func test12_mistakes() {
        app.launch()
        openFitness()
        tapStep("Push-ups", "12a-pushups-one-too-many")
        scrollTo("Push-ups")
        if let minus = button(below: "Push-ups", where: NSPredicate(format: "label BEGINSWITH 'Remove '")) {
            print("REVIEW: tapping \(minus.label)")
            minus.tap()
        }
        Thread.sleep(forTimeInterval: 1.0)
        snap("12b-pushups-taken-back")
        // Delete stretching by accident: a swipe on the row
        scrollTo("Stretch")
        let row = app.staticTexts["Stretch"].firstMatch
        row.swipeLeft()
        Thread.sleep(forTimeInterval: 1.0)
        snap("12c-stretch-swiped")
        let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
        if del.exists && del.isHittable {
            print("REVIEW: delete button \(del.label)")
            del.tap()
            Thread.sleep(forTimeInterval: 0.3)
            snap("12d-stretch-deleted")
            let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
            if undo.exists { print("REVIEW: undo \(undo.label) hittable=\(undo.isHittable)"); undo.tap(); Thread.sleep(forTimeInterval: 1.0) }
            snap("12e-after-undo")
        } else { print("REVIEW: no delete after swipe") }
    }


    func test13_deleteStretch() {
        app.launch()
        openFitness()
        snap("13a-relaunch")
        scrollTo("Stretch")
        let row = app.staticTexts["Stretch"].firstMatch
        row.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1.0)
        snap("13b-stretch-longpress")
        let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
        if del.exists && del.isHittable {
            print("REVIEW: delete button \(del.label)")
            del.tap()
            Thread.sleep(forTimeInterval: 0.3)
            snap("13c-stretch-deleted")
            let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
            if undo.exists { print("REVIEW: undo \(undo.label) hittable=\(undo.isHittable)"); undo.tap(); Thread.sleep(forTimeInterval: 1.0) }
            else { print("REVIEW: no undo after delete") }
            snap("13d-after-undo")
        } else { print("REVIEW: no delete after long press") }
    }


    func test14_deleteStretchEditor() {
        app.launch()
        openFitness()
        openEditor("Stretch")
        snap("14a-stretch-editor")
        let del = app.buttons["Delete task"].firstMatch
        if del.exists { if !del.isHittable { app.swipeUp(velocity: .slow) }; del.tap() } else { print("REVIEW: no Delete task") }
        Thread.sleep(forTimeInterval: 0.3)
        snap("14b-stretch-deleted")
        // a confirmation, if any
        let confirm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.filter { $0.isHittable }
        print("REVIEW: delete-ish buttons after tap: \(confirm.map { $0.label })")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
        print("REVIEW: undo exists=\(undo.exists) label=\(undo.exists ? undo.label : "")")
        Thread.sleep(forTimeInterval: 1.5)
        snap("14c-after-delete-wait")
    }


    func test15_getStretchBack() {
        app.launch()
        Thread.sleep(forTimeInterval: 1.0)
        snap("15a-relaunch-after-delete")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
        print("REVIEW: undo after relaunch exists=\(undo.exists)")
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("15b-settings")
        app.swipeUp(velocity: .slow)
        snap("15c-settings-scrolled")
        app.swipeUp(velocity: .slow)
        snap("15d-settings-scrolled2")
    }


    func test16_readdAndUndo() {
        app.launch()
        openFitness()
        smartAdd("Stretch 10 minutes daily", "16a-stretch-readded")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        openEditor("Stretch")
        let del = app.buttons["Delete task"].firstMatch
        if del.exists { if !del.isHittable { app.swipeUp(velocity: .slow) }; del.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        snap("16b-stretch-deleted-again")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
        if undo.exists { undo.tap() } else { print("REVIEW: no undo this time") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("16c-stretch-undone")
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        snap("16d-top")
    }


    func tapStepTimes(_ task: String, _ n: Int) {
        scrollTo(task)
        guard let b = button(below: task, where: NSPredicate(format: "label BEGINSWITH 'Add ' AND NOT (label BEGINSWITH 'Add sub') AND NOT (label == 'Add task') AND NOT (label == 'Add amount')")) else { print("REVIEW: no step button for \(task)"); return }
        print("REVIEW: tapping \(b.label) x\(n) for \(task)")
        for _ in 0..<n { b.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    func closedOverview(_ name: String) {
        let close = app.buttons["Close Fitness"].firstMatch
        if close.exists { if !close.isHittable { app.swipeUp(velocity: .slow) }; close.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap(name)
    }

    func test17_thuFri() {
        launch(on: "2026-12-03")
        Thread.sleep(forTimeInterval: 1.0)
        snap("17a-thu-open-app")
        openFitness()
        snap("17b-thu-fitness-before")
        app.swipeUp(velocity: .slow)
        snap("17c-thu-fitness-before-bottom")
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        tapStepTimes("Run", 1)
        tapStepTimes("Push-ups", 2)
        tapStepTimes("Drink water", 8)
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        snap("17d-thu-logged-top")
        app.swipeUp(velocity: .slow)
        snap("17e-thu-logged-bottom")
        closedOverview("17f-thu-closed-card")
        app.terminate()
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.0)
        snap("17g-fri-open-app")
        openFitness()
        tapStepTimes("Run", 1)
        tapStepTimes("Push-ups", 2)
        tapStepTimes("Drink water", 6)
        tapStepTimes("Pull-ups", 2)
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        snap("17h-fri-logged-top")
        app.swipeUp(velocity: .slow)
        snap("17i-fri-logged-bottom")
        closedOverview("17j-fri-closed-card")
    }


    func dismissSheet() {
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier != 'keyboard.chevron.compact.down'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        else { app.swipeDown(velocity: .fast) }
        Thread.sleep(forTimeInterval: 1.0)
    }

    func test18_friLookAround() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["This Week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("18a-fri-this-week-button")
        app.swipeUp(velocity: .slow)
        snap("18b-fri-this-week-scrolled")
        dismissSheet()
        snap("18c-after-dismiss")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("18d-fri-day-strip-tapped")
        dismissSheet()
        openFitness()
        scrollTo("Drink water")
        if let fri = button(below: "Drink water", where: NSPredicate(format: "label == 'Friday'")) { fri.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("18e-water-friday-dot")
    }


    func test19_friGoalsTab() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Goals"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("19a-fri-goals-tab")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("19b-dropdown-closed")
        openFitness()
        scrollTo("Drink water")
        if let fri = button(below: "Drink water", where: NSPredicate(format: "label == 'Friday'")) { fri.tap() } else { print("REVIEW: no friday dot") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("19c-water-friday-dot")
        if let fri = button(below: "Drink water", where: NSPredicate(format: "label == 'Friday'")) { fri.press(forDuration: 1.0) }
        Thread.sleep(forTimeInterval: 1.0)
        snap("19d-water-friday-dot-longpress")
    }


    func test20_fixWaterFriday() {
        launch(on: "2026-12-04")
        openFitness()
        scrollTo("Drink water")
        for i in 0..<2 {
            if let minus = button(below: "Drink water", where: NSPredicate(format: "label BEGINSWITH 'Remove '")) { minus.tap() }
            Thread.sleep(forTimeInterval: 0.8)
            snap("20\(i == 0 ? "a" : "b")-water-minus-\(i + 1)")
        }
    }


    func test21_streakAndGrid() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.0)
        let close = app.buttons["Close Fitness"].firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("21a-grid")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
        card.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1.0)
        snap("21b-card-longpress")
        app.tap() // nothing
        // Help, after three tries at finding a streak
        let menuDismiss = app.buttons.matching(NSPredicate(format: "label == 'Cancel'")).firstMatch
        if menuDismiss.exists && menuDismiss.isHittable { menuDismiss.tap() }
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow)
        app.buttons["How to Use Tasquel"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("21c-help")
        var texts = Set<String>()
        for i in 0..<8 {
            for t in app.staticTexts.allElementsBoundByIndex { texts.insert(t.label) }
            if i < 7 { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.4) }
            if i == 3 { snap("21d-help-mid") }
        }
        snap("21e-help-end")
        for t in texts.sorted() { print("REVIEW: HELP: \(t)") }
    }


    func test22_helpTabs() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow)
        app.buttons["How to Use Tasquel"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        let tabs = app.buttons.allElementsBoundByIndex.map { $0.label }
        print("REVIEW: HELPBUTTONS: \(tabs)")
        for tab in ["Types", "Tasks", "Weeks", "Cards", "Goals", "Smart Add"] {
            let b = app.buttons[tab].firstMatch
            guard b.exists else { continue }
            if !b.isHittable { continue }
            b.tap(); Thread.sleep(forTimeInterval: 1.0)
            snap("22-help-\(tab.replacingOccurrences(of: " ", with: ""))")
            var texts = [String]()
            for i in 0..<6 {
                for t in app.staticTexts.allElementsBoundByIndex where !texts.contains(t.label) { texts.append(t.label) }
                if i < 5 { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.4) }
            }
            for t in texts { print("REVIEW: HELP[\(tab)]: \(t)") }
            for _ in 0..<6 { app.swipeDown(velocity: .fast) }
            Thread.sleep(forTimeInterval: 0.5)
            if !app.buttons["Types"].exists { print("REVIEW: help sheet closed after scrolling up"); break }
        }
    }


    func dumpTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex { print("REVIEW: \(tag): \(t.label)") }
        for b in app.buttons.allElementsBoundByIndex { print("REVIEW: \(tag) [btn]: \(b.label) | \((b.value as? String) ?? "")") }
    }

    func test23_sundayMonday() {
        launch(on: "2026-12-06")
        Thread.sleep(forTimeInterval: 1.5)
        snap("23a-sun-open")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["Goals"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("23b-sun-goals-tab")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        openFitness()
        snap("23c-sun-fitness-top")
        app.swipeUp(velocity: .slow)
        snap("23d-sun-fitness-bottom")
        app.terminate()
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2.0)
        snap("23e-mon-open")
        dumpTexts("MON")
        app.swipeUp(velocity: .slow)
        snap("23f-mon-open-scrolled")
    }


    func test24_mondayLookBack() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("24a-mon-dropdown")
        dumpTexts("DROP")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        if lw.exists { lw.tap(); Thread.sleep(forTimeInterval: 1.2); snap("24b-mon-last-week"); dumpTexts("LASTWEEK") } else { print("REVIEW: no Last Week button") }
        dismissSheet()
        if app.buttons["Week days"].value as? String == "Open" { app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("24c-prev-week")
        openFitness()
        snap("24d-prev-week-fitness")
        app.swipeUp(velocity: .slow)
        snap("24e-prev-week-fitness-bottom")
    }


    func test25_speedMonday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25a-mon-open-tap0")
        // tap 1: open the card
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Fitness'")).firstMatch
        if card.exists { card.tap() } else { print("REVIEW: Fitness already open on launch") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("25b-mon-tap1-card-open")
        // tap 2: +5 under Run
        tapStep("Run", "25c-mon-tap2-run-logged")
        app.terminate()
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25d-mon-reopen")
    }

}
