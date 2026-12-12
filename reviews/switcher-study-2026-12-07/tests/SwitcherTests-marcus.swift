import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-marcus-1207"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-09")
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
        print("REVIEW: no hittable button '\(label)'")
        return false
    }


    /// Taps the hittable match of a button label among all matches.
    @discardableResult
    func tapAny(_ label: String, timeout: TimeInterval = 3) -> Bool {
        let q = app.buttons.matching(identifier: label)
        _ = q.firstMatch.waitForExistence(timeout: timeout)
        for i in 0..<q.count {
            let b = q.element(boundBy: i)
            if b.exists && b.isHittable { b.tap(); return true }
        }
        let q2 = app.buttons.matching(NSPredicate(format: "label == %@", label))
        for i in 0..<q2.count {
            let b = q2.element(boundBy: i)
            if b.exists && b.isHittable { b.tap(); return true }
        }
        if q2.count > 0 && q2.firstMatch.exists {
            let b = q2.firstMatch
            print("REVIEW: coordinate tap on '\(label)' \(b.frame)")
            b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            return true
        }
        print("REVIEW: no hittable button '\(label)'")
        return false
    }

    func dumpButtons(_ tag: String) {
        let bs = app.buttons.allElementsBoundByIndex
        for b in bs { print("REVIEW: [\(tag)] button '\(b.label)' id='\(b.identifier)' hit=\(b.isHittable) \(b.frame)") }
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: [\(tag)] textField '\(t.label)' ph='\(t.placeholderValue ?? "")' val='\(t.value ?? "")'") }
        for t in app.textViews.allElementsBoundByIndex { print("REVIEW: [\(tag)] textView '\(t.label)' id='\(t.identifier)' val='\(t.value ?? "")'") }
    }

    func test01_setupProjects() {
        app.launch()
        dismissTour()
        tapAny("Edit")
        Thread.sleep(forTimeInterval: 2)
        guard tapAny("Add Category") else { return }
        Thread.sleep(forTimeInterval: 1)
        tapAny("Create New Category")
        snap("01b-create-new")
        dumpButtons("create")
        for name in ["Personal", "Side Project"] {
            let field = app.textFields.firstMatch
            guard field.waitForExistence(timeout: 3) else { print("REVIEW: no field"); return }
            if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
            field.typeText(name)
            snap("01c-typed-\(name)")
            tapAny("Add Category")
            Thread.sleep(forTimeInterval: 1)
            snap("01d-added-\(name)")
        }
        dumpButtons("after-adds")
        tapAny("Done")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Done Editing"].exists { tapAny("Done Editing") }
        Thread.sleep(forTimeInterval: 1.5)
        snap("01e-projects-set-up")
    }

    /// The text field or view that has the keyboard.
    func focusedField() -> XCUIElement? {
        let p = NSPredicate(format: "hasKeyboardFocus == true")
        let tv = app.textViews.matching(p).firstMatch
        if tv.waitForExistence(timeout: 2) { return tv }
        let tf = app.textFields.matching(p).firstMatch
        if tf.exists { return tf }
        return nil
    }

    func openCard(_ name: String) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        guard b.waitForExistence(timeout: 3) else { print("REVIEW: no card \(name)"); return false }
        b.tap(); Thread.sleep(forTimeInterval: 1.2); return true
    }

    func test02_quickAddWork() {
        app.launch()
        dismissTour()
        snap("02a-main")
        guard openCard("Work") else { return }
        snap("02b-work-open")
        dumpButtons("work-open")
        let plus = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Add task")).firstMatch
        if plus.waitForExistence(timeout: 2) { plus.tap() } else { print("REVIEW: no add task button") }
        Thread.sleep(forTimeInterval: 1)
        guard let f = focusedField() else { snap("02c-no-field"); dumpButtons("nofield"); return }
        snap("02c-add-field")
        let lines = ["Draft Q1 roadmap by Friday", "1:1 with Priya every other Thursday 3:30pm", "Gym Mon Wed Fri", "Call mom Sunday", "Standup notes tmrw 9:45am", "Ship pricing page in 2 weeks"]
        for (i, line) in lines.enumerated() {
            f.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 2.5)
            snap("02d-work-line\(i+1)")
        }
        dumpButtons("after-lines")
    }

    func tapAddTask() -> XCUIElement? {
        let plus = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Add task")).firstMatch
        if plus.waitForExistence(timeout: 2) && plus.isHittable { plus.tap() } else { print("REVIEW: no add task button") }
        Thread.sleep(forTimeInterval: 1)
        return focusedField()
    }

    func test03_quickAddPersonal() {
        app.launch()
        dismissTour()
        guard openCard("Personal") else { return }
        guard let f = tapAddTask() else { snap("03-no-field"); return }
        f.typeText("Pay Amex on the 15th every month")
        Thread.sleep(forTimeInterval: 1)
        snap("03a-amex-typed")
        dumpButtons("amex-typed")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("03b-amex-added")
        f.typeText("Renew passport by Feb 26\n")
        Thread.sleep(forTimeInterval: 3)
        snap("03c-passport-added")
        tapAny("Done")
        Thread.sleep(forTimeInterval: 1.5)
        snap("03d-personal-card")
    }

    func tapPrefix(_ prefix: String) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        if b.waitForExistence(timeout: 3) {
            if b.isHittable { b.tap() } else { b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            return true
        }
        print("REVIEW: no button starting '\(prefix)'")
        return false
    }

    func closeKeyboard() {
        let k = app.buttons["keyboard.chevron.compact.down"]
        if k.exists && k.isHittable { k.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func text(_ label: String) -> XCUIElement { app.staticTexts[label].firstMatch }

    func test04_setDatesAndTryMove() {
        app.launch()
        dismissTour()
        guard openCard("Personal") else { return }
        tapPrefix("Set date to Tuesday, December 15")
        Thread.sleep(forTimeInterval: 1.5)
        tapPrefix("Set date to Friday, February 26")
        Thread.sleep(forTimeInterval: 1.5)
        snap("04a-personal-dates-set")
        tapPrefix("Close Personal")
        Thread.sleep(forTimeInterval: 1)
        guard openCard("Work") else { return }
        snap("04b-work-open")
        // Try 1: tap the task, as in Todoist (opens details there)
        let mom = text("Call mom")
        mom.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("04c-try1-tap-name")
        dumpButtons("try1")
        closeKeyboard()
        // Try 2: long-press the task
        mom.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("04d-try2-longpress")
        dumpButtons("try2")
        closeKeyboard()
    }

    /// The button starting with `prefix` on the same line as `el`.
    func rowButton(_ prefix: String, near el: XCUIElement) -> XCUIElement? {
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix))
        var best: XCUIElement? = nil
        var bestD = CGFloat.greatestFiniteMagnitude
        for b in q.allElementsBoundByIndex {
            let d = abs(b.frame.midY - el.frame.midY)
            if d < bestD { bestD = d; best = b }
        }
        return bestD < 30 ? best : nil
    }

    func test05_tryMoveCallMom() {
        app.launch()
        dismissTour()
        guard openCard("Personal") else { return }
        snap("05a-personal-this-week")
        tapPrefix("Close Personal")
        Thread.sleep(forTimeInterval: 1)
        guard openCard("Work") else { return }
        snap("05b-work-this-week")
        let mom = text("Call mom")
        guard mom.waitForExistence(timeout: 3) else { print("REVIEW: no Call mom"); return }
        // Try 1: tap the task, as in Todoist (opens its details there)
        mom.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("05c-try1-tap-name")
        dumpButtons("try1")
        closeKeyboard()
        // Try 2: long-press the task
        text("Call mom").press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("05d-try2-longpress")
        dumpButtons("try2")
        closeKeyboard()
        // Try 3: the task's options button
        if let opt = rowButton("Task options", near: text("Call mom")) {
            opt.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("05e-try3-options")
            dumpButtons("try3")
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            if done.exists && done.isHittable { done.tap() } else { app.staticTexts["Week of Dec 7"].tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        // Try 4: swipe left, then right, on the row
        text("Call mom").swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        snap("05f-try4-swipe-left")
        dumpButtons("try4L")
        text("Call mom").swipeRight()
        Thread.sleep(forTimeInterval: 1)
        snap("05g-try4-swipe-right-after-left")
        text("Call mom").swipeRight()
        Thread.sleep(forTimeInterval: 1)
        snap("05h-try4-swipe-right")
        dumpButtons("try4R")
    }

    /// Picks `card` in whatever the Move button shows.
    func pickCard(_ card: String, tag: String) -> Bool {
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(tag)-picker")
        let preds = [NSPredicate(format: "label == %@", card), NSPredicate(format: "label BEGINSWITH %@ AND NOT (label BEGINSWITH 'Open')", card), NSPredicate(format: "label CONTAINS %@ AND NOT (label BEGINSWITH 'Open')", card)]
        for p in preds {
            for el in [app.buttons.matching(p), app.menuItems.matching(p), app.cells.matching(p)] {
                for b in el.allElementsBoundByIndex where b.exists && b.isHittable {
                    print("REVIEW: picking '\(b.label)' \(b.frame)")
                    b.tap(); Thread.sleep(forTimeInterval: 1.5); return true
                }
            }
        }
        dumpButtons(tag)
        for m in app.menuItems.allElementsBoundByIndex { print("REVIEW: [\(tag)] menuItem '\(m.label)'") }
        return false
    }

    /// Moves a task through its options popup's Move button.
    func moveViaOptions(_ task: String, to card: String, tag: String) -> Bool {
        let t = text(task)
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no task \(task)"); return false }
        if !t.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        guard let opt = rowButton("Task options", near: t) else { print("REVIEW: no options for \(task)"); return false }
        opt.tap()
        Thread.sleep(forTimeInterval: 1.2)
        guard tapAny("Move to another card") else { return false }
        let ok = pickCard(card, tag: tag)
        snap("\(tag)-after")
        return ok
    }

    func test06_moveTasks() {
        app.launch()
        dismissTour()
        guard openCard("Personal") else { return }
        tapPrefix("Set date to Friday, February 26")
        Thread.sleep(forTimeInterval: 2)
        snap("06a-passport-date-set")
        dumpButtons("06a")
        if app.buttons["OK"].exists { app.buttons["OK"].tap() }
        tapPrefix("Close Personal")
        Thread.sleep(forTimeInterval: 1)
        guard openCard("Work") else { return }
        guard moveViaOptions("Call mom", to: "Personal", tag: "06b-callmom") else { return }
        // Gym, by the swipe right this time
        let gym = text("Gym Mon Wed Fri")
        if gym.waitForExistence(timeout: 3) {
            gym.swipeRight()
            Thread.sleep(forTimeInterval: 1)
            if tapPrefix("Move Gym") { _ = pickCard("Personal", tag: "06c-gym") }
            snap("06c-gym-after")
        }
        _ = moveViaOptions("Ship pricing page", to: "Side Project", tag: "06d-pricing")
        _ = moveViaOptions("1:1 with Priya", to: "Side Project", tag: "06e-priya-to-side")
        snap("06f-work-after-moves")
        dumpButtons("06f")
    }

    func walk(_ e: XCUIElementSnapshot, _ f: (XCUIElementSnapshot) -> Void) {
        f(e); for c in e.children { walk(c, f) }
    }

    func dumpTasks(_ tag: String) {
        guard let root = try? app.snapshot() else { return }
        walk(root) { e in
            if e.elementType == .staticText && e.frame.minY > 140 && e.frame.minY < 780 {
                print("REVIEW: [\(tag)] text '\(e.label)' value='\((e.value as? String) ?? "")'")
            }
            if e.elementType == .button && (e.label.hasPrefix("Task options") || e.label.hasPrefix("Complete") || e.label.hasPrefix("Open ") || e.label.hasPrefix("Mark ")) {
                print("REVIEW: [\(tag)] btn '\(e.label)' value='\((e.value as? String) ?? "")'")
            }
        }
    }

    func quickShot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
    }

    func test07_priyaBackAndTimes() {
        app.launch()
        dismissTour()
        guard openCard("Side Project") else { return }
        snap("07a-side-project")
        dumpTasks("07a")
        let priya = text("1:1 with Priya")
        priya.swipeRight()
        Thread.sleep(forTimeInterval: 1)
        if tapPrefix("Move 1:1") { _ = pickCard("Work", tag: "07b-priya-back") }
        snap("07b-priya-back-after")
        tapPrefix("Close Side Project")
        Thread.sleep(forTimeInterval: 1)
        guard openCard("Work") else { return }
        snap("07c-work-with-priya")
        dumpTasks("07c")
        // Goal 3: the nudge 15 minutes before the 1:1
        if let opt = rowButton("Task options", near: text("1:1 with Priya")) {
            opt.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("07d-priya-options")
            dumpButtons("07d")
        }
    }

    func dumpAll(_ tag: String) {
        guard let root = try? app.snapshot() else { return }
        let window = app.frame
        walk(root) { e in
            guard e.frame.intersects(window), e.frame.width > 0 else { return }
            switch e.elementType {
            case .button: print("REVIEW: [\(tag)] button '\(e.label)' value='\((e.value as? String) ?? "")' \(e.frame)")
            case .staticText: print("REVIEW: [\(tag)] text '\(e.label)' value='\((e.value as? String) ?? "")'")
            case .switch: print("REVIEW: [\(tag)] switch '\(e.label)' value='\((e.value as? String) ?? "")'")
            case .textField, .textView: print("REVIEW: [\(tag)] field '\(e.label)' value='\((e.value as? String) ?? "")'")
            case .pickerWheel: print("REVIEW: [\(tag)] wheel value='\((e.value as? String) ?? "")'")
            default: break
            }
        }
    }

    func test08_nudges() {
        app.launch()
        dismissTour()
        guard openCard("Work") else { return }
        guard let opt = rowButton("Task options", near: text("1:1 with Priya")) else { return }
        opt.tap()
        Thread.sleep(forTimeInterval: 1.2)
        guard tapPrefix("Time:") else { return }
        Thread.sleep(forTimeInterval: 1.2)
        snap("08a-priya-time-page")
        dumpAll("08a")
    }

    func test09_setNudges() {
        app.launch()
        dismissTour()
        guard openCard("Work") else { return }
        guard let opt = rowButton("Task options", near: text("1:1 with Priya")) else { return }
        opt.tap()
        Thread.sleep(forTimeInterval: 1.2)
        guard tapPrefix("Time:") else { return }
        Thread.sleep(forTimeInterval: 1.2)
        tapPrefix("Alert")
        Thread.sleep(forTimeInterval: 1)
        snap("09a-alert-menu")
        for m in app.buttons.allElementsBoundByIndex where m.isHittable { print("REVIEW: [09a] '\(m.label)'") }
        let fifteen = app.buttons.matching(NSPredicate(format: "label CONTAINS '15'")).firstMatch
        if fifteen.exists { fifteen.tap() } else { print("REVIEW: no 15-minute choice") }
        Thread.sleep(forTimeInterval: 1)
        snap("09b-alert-15-picked")
        dumpAll("09b")
        tapAny("Set")
        Thread.sleep(forTimeInterval: 1.2)
        snap("09c-options-after-set")
        tapAny("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("09d-work-after-priya-nudge")
        dumpTasks("09d")
        // The standup notes already show 9:45 with a bell: look at what it holds
        if let o2 = rowButton("Task options", near: text("Standup notes")) {
            o2.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("09e-standup-options")
            if tapPrefix("Time:") {
                Thread.sleep(forTimeInterval: 1.2)
                snap("09f-standup-time")
                dumpAll("09f")
                tapAny("Cancel")
                Thread.sleep(forTimeInterval: 1)
            }
            tapAny("Done")
            Thread.sleep(forTimeInterval: 1)
        }
        // Settings: anything about reminders?
        tapAny("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        snap("09g-settings")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        snap("09h-settings-2")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        snap("09i-settings-3")
        dumpAll("09i")
    }

    /// Opens search in the week's drop-down (once found), types `term`, taps the first result.
    func search(_ term: String, tag: String, tapResult: Bool = true) {
        let strip = app.buttons["Week days"]
        if !app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'search'")).firstMatch.exists {
            if strip.waitForExistence(timeout: 3) { strip.tap(); Thread.sleep(forTimeInterval: 1.2) }
        }
        let sb = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'search'")).firstMatch
        guard sb.waitForExistence(timeout: 3) else { print("REVIEW: no search button"); snap("\(tag)-no-search"); return }
        sb.tap()
        Thread.sleep(forTimeInterval: 1)
        guard let f = focusedField() else { print("REVIEW: no search field"); snap("\(tag)-no-field"); return }
        f.typeText(term)
        let found = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'found' OR label CONTAINS[c] 'nothing' OR label CONTAINS[c] 'no task'")).firstMatch
        if !found.waitForExistence(timeout: 8) { print("REVIEW: no result count shown for \(term)") }
        Thread.sleep(forTimeInterval: 1)
        snap("\(tag)-results")
        dumpAll("\(tag)")
        guard tapResult else { return }
        let r = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@ AND NOT (label BEGINSWITH 'Open')", term)).allElementsBoundByIndex.first { $0.isHittable }
        if let r { print("REVIEW: tapping result '\(r.label)'"); r.tap() } else { print("REVIEW: no result button for \(term)") }
        Thread.sleep(forTimeInterval: 2)
        snap("\(tag)-after-tap")
        dumpTasks("\(tag)-after")
    }

    func test10_search() {
        app.launch()
        dismissTour()
        snap("10a-main")
        // Try 1: pull down on the cards, as iOS lists hide search there
        app.scrollViews.element(boundBy: 1).swipeDown()
        Thread.sleep(forTimeInterval: 1)
        snap("10b-try1-pull-down")
        // Try 2: the day strip's chevron
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("10c-try2-week-dropdown")
        dumpAll("10c")
        search("passp", tag: "10d-passport")
    }

    func test11_searchThree() {
        app.launch()
        dismissTour()
        search("passp", tag: "11a-passport")
        search("Amex", tag: "11b-amex")
        search("pricing", tag: "11c-pricing")
    }

    func test12_searchFromNextWeek() {
        app.launch()
        dismissTour()
        tapAny("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        // From this week, cards closed
        search("pricing", tag: "12a-pricing-from-this-week")
        Thread.sleep(forTimeInterval: 3)
        snap("12a-pricing-from-this-week-later")
        tapAny("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        // From next week, cards closed
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 2)
        search("pricing", tag: "12b-pricing-from-next-week")
        Thread.sleep(forTimeInterval: 3)
        snap("12b-pricing-from-next-week-later")
        dumpTasks("12b-later")
    }

    func test13_thursday() {
        launch(on: "2026-12-10")
        dismissTour()
        Thread.sleep(forTimeInterval: 2)
        snap("13a-thursday-launch")
        dumpAll("13a")
        tapAny("Close all cards")
        guard openCard("Work") else { return }
        snap("13b-work-thursday")
        dumpTasks("13b")
        tapPrefix("Complete Standup notes")
        Thread.sleep(forTimeInterval: 1.5)
        snap("13c-standup-ticked")
        tapPrefix("Close Work")
        Thread.sleep(forTimeInterval: 1)
        guard openCard("Personal") else { return }
        snap("13d-personal-before-gym")
        // Can Gym get its three days? Look at its options first.
        if let o = rowButton("Task options", near: text("Gym Mon Wed Fri")) {
            o.tap(); Thread.sleep(forTimeInterval: 1.2)
            tapAny("Monday"); Thread.sleep(forTimeInterval: 0.8)
            tapAny("Wednesday"); Thread.sleep(forTimeInterval: 0.8)
            snap("13e-gym-days-tried")
            dumpAll("13e")
            tapAny("Done"); Thread.sleep(forTimeInterval: 1.2)
        }
        snap("13f-personal-after-gym-days")
        dumpTasks("13f")
        let gymBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Gym'")).firstMatch
        if gymBtn.exists { gymBtn.tap() }
        Thread.sleep(forTimeInterval: 1.5)
        snap("13g-gym-ticked")
        dumpTasks("13g")
        tapPrefix("Close Personal")
        Thread.sleep(forTimeInterval: 1)
        guard openCard("Work") else { return }
        // The roadmap is p1: keep it at the top
        tapAny("Edit Work")
        Thread.sleep(forTimeInterval: 1.5)
        snap("13h-work-edit-mode")
        dumpAll("13h")
    }

    func swipeDelete(_ task: String, tag: String) {
        let t = text(task)
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no \(task) to delete"); return }
        t.swipeLeft()
        Thread.sleep(forTimeInterval: 0.6)
        let del = app.buttons["Delete \(task)"]
        if del.waitForExistence(timeout: 2) { del.tap() } else { print("REVIEW: no delete for \(task)") }
        Thread.sleep(forTimeInterval: 0.4)
        snap(tag)
    }

    func test14_thursdayPinAddPlanCleanup() {
        launch(on: "2026-12-10")
        dismissTour()
        tapAny("Close all cards")
        guard openCard("Work") else { return }
        tapAny("Edit Work")
        Thread.sleep(forTimeInterval: 1.5)
        tapAny("Pin Draft Q1 roadmap to the top")
        Thread.sleep(forTimeInterval: 1)
        snap("14a-roadmap-pinned-edit")
        tapAny("Done editing Work")
        Thread.sleep(forTimeInterval: 1.5)
        snap("14b-work-roadmap-pinned")
        dumpTasks("14b")
        guard let f = tapAddTask() else { return }
        for (i, line) in ["Review Q1 OKRs", "Email legal re DPA", "Pick up dry cleaning"].enumerated() {
            f.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 2)
            snap("14c-work-added-\(i+1)")
        }
        closeKeyboard()
        snap("14d-work-after-three")
        dumpTasks("14d")
        // Goal 6: plan ahead in next week
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 2)
        snap("14e-next-week")
        if !app.buttons["Add task"].exists { _ = openCard("Work") }
        guard let f2 = tapAddTask() else { snap("14e-no-add"); return }
        snap("14f-next-week-add-field")
        f2.typeText("Prep sprint demo Monday\n")
        Thread.sleep(forTimeInterval: 3)
        snap("14g-sprint-demo-added")
        dumpAll("14g")
        closeKeyboard()
        if app.buttons["OK"].exists { app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("14h-after-sprint-demo")
        dumpTasks("14h")
        // Back to this week for the inbox cleanup
        if app.staticTexts["Week of Dec 14"].exists { tapAny("Previous week"); Thread.sleep(forTimeInterval: 2) }
        if !app.staticTexts["Review Q1 OKRs"].exists { _ = openCard("Work") }
        snap("14i-cleanup-start")
        swipeDelete("Review Q1 OKRs", tag: "14j-deleted-okrs")
        swipeDelete("Email legal re DPA", tag: "14k-deleted-legal-by-mistake")
        dumpAll("14k")
        let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).firstMatch
        if undo.exists { undo.tap() } else { print("REVIEW: no Undo") }
        Thread.sleep(forTimeInterval: 0.5)
        snap("14l-after-undo")
        let dry = text("Pick up dry cleaning")
        dry.swipeRight()
        Thread.sleep(forTimeInterval: 0.6)
        if tapPrefix("Move Pick up") { _ = pickCard("Personal", tag: "14m-move-dry") }
        snap("14n-after-move")
        dumpTasks("14n")
        Thread.sleep(forTimeInterval: 6)
        snap("14o-settled")
        dumpTasks("14o")
        tapPrefix("Close Work")
        Thread.sleep(forTimeInterval: 1)
        _ = openCard("Personal")
        snap("14p-personal")
        dumpTasks("14p")
    }

    func test15_cleanupAgain() {
        launch(on: "2026-12-10")
        dismissTour()
        tapAny("Close all cards")
        // Peek: next week after this week's deletes and move
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 2)
        _ = openCard("Work")
        snap("15a-next-week-work-after-cleanup")
        dumpTasks("15a")
        tapAny("Previous week")
        Thread.sleep(forTimeInterval: 2)
        if !app.buttons["Add task"].exists { _ = openCard("Work") }
        guard let f = tapAddTask() else { return }
        for line in ["Email legal re DPA", "Book offsite venue", "Buy birthday gift for Sam"] {
            f.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 1.5)
        }
        closeKeyboard()
        snap("15b-work-readded")
        // As fast as a person: delete two, one by mistake, Undo, then a move
        text("Book offsite venue").swipeLeft()
        app.buttons["Delete Book offsite venue"].tap()
        quickShot("15c-deleted-offsite")
        text("Email legal re DPA").swipeLeft()
        app.buttons["Delete Email legal re DPA"].tap()
        quickShot("15d-deleted-legal")
        let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).firstMatch
        if undo.waitForExistence(timeout: 2) { print("REVIEW: undo label '\(undo.label)'"); undo.tap() } else { print("REVIEW: no Undo") }
        quickShot("15e-after-undo")
        text("Buy birthday gift for Sam").swipeRight()
        app.buttons["Move Buy birthday gift for Sam"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        let pers = app.buttons.matching(NSPredicate(format: "label == 'Personal'")).allElementsBoundByIndex.first { $0.isHittable }
        pers?.tap()
        quickShot("15f-after-move")
        Thread.sleep(forTimeInterval: 7)
        snap("15g-work-settled")
        dumpTasks("15g")
        tapPrefix("Close Work")
        Thread.sleep(forTimeInterval: 1)
        _ = openCard("Personal")
        snap("15h-personal")
        dumpTasks("15h")
        tapAny("Close all cards")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 2)
        tapAny("Open all cards")
        Thread.sleep(forTimeInterval: 2)
        snap("15i-next-week-all-open")
        dumpTasks("15i")
    }

    func test16_mondayReview() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 3)
        snap("16a-monday-launch")
        dumpAll("16a")
        var i = 0
        for name in ["Left Behind", "Carried Over", "Goals", "Done"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY < 400 }
            if let b { b.tap(); i += 1; Thread.sleep(forTimeInterval: 1.2); snap("16b-review-\(i)-\(name.replacingOccurrences(of: " ", with: ""))"); dumpTasks("16b-\(name)") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.5) }
        snap("16c-monday-main")
        tapAny("Open all cards")
        Thread.sleep(forTimeInterval: 2)
        snap("16d-monday-all-open-1")
        dumpTasks("16d")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("16e-monday-all-open-2")
        dumpTasks("16e")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("16f-monday-all-open-3")
        dumpTasks("16f")
    }

    func test17_mondayBringAndMove() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 3)
        // The roll-up may open by itself again; else from the drop-down
        if !app.staticTexts["Last Week"].exists {
            app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.5)
            snap("17a-dropdown-monday")
            dumpAll("17a")
            tapPrefix("Last Week")
            Thread.sleep(forTimeInterval: 1.5)
        }
        let grab = app.buttons["Sheet Grabber"]
        if grab.exists { grab.swipeUp(); Thread.sleep(forTimeInterval: 1) }
        snap("17b-lastweek-full")
        var i = 0
        for name in ["Done", "Goals", "Carried", "Carried Over", "Left", "Left Behind"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY < 500 && $0.frame.height < 60 }
            if let b { b.tap(); i += 1; Thread.sleep(forTimeInterval: 1.2); snap("17c-group-\(i)-\(name.replacingOccurrences(of: " ", with: ""))"); dumpAll("17c-\(name)") }
        }
        tapAny("Bring Draft Q1 roadmap to this week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("17d-roadmap-brought")
        dumpAll("17d")
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.5) }
        tapAny("Close all cards")
        guard openCard("Work") else { return }
        snap("17e-work-after-bring")
        dumpTasks("17e")
        // Goal 8: Email legal belongs to Side Project now
        text("Email legal re DPA").swipeRight()
        Thread.sleep(forTimeInterval: 0.8)
        if tapPrefix("Move Email legal") { _ = pickCard("Side Project", tag: "17f-move-legal") }
        snap("17g-after-move")
        tapAny("Close all cards")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 2)
        tapAny("Open all cards")
        Thread.sleep(forTimeInterval: 2)
        snap("17h-next-week-1")
        dumpTasks("17h")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("17i-next-week-2")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("17j-next-week-3")
        dumpTasks("17j")
    }

    func test18_wednesday() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 3)
        snap("18a-wednesday-launch")
        dumpAll("18a")
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.5) }
        tapAny("Close all cards")
        snap("18b-wednesday-grid")
        guard openCard("Personal") else { return }
        snap("18c-personal-amex")
        dumpTasks("18c")
        tapPrefix("Close Personal")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Week days"].tap(); Thread.sleep(forTimeInterval: 1.5)
        snap("18d-dropdown-dates")
        dumpAll("18d")
        search("Amex", tag: "18e-search-amex", tapResult: false)
        tapAny("Close Search")
        Thread.sleep(forTimeInterval: 1)
        search("Priya", tag: "18f-search-priya")
        // Goal 10: the most common entry, timed — a task for a day, with a nudge
        tapAny("Close all cards")
        guard openCard("Personal") else { return }
        guard let f = tapAddTask() else { return }
        f.typeText("Call dentist Friday 2pm\n")
        Thread.sleep(forTimeInterval: 3)
        snap("18g-dentist-added")
        dumpTasks("18g")
        closeKeyboard()
        // Last look at everything
        tapAny("Open all cards")
        Thread.sleep(forTimeInterval: 2)
        snap("18h-last-look-1")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("18i-last-look-2")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("18j-last-look-3")
        dumpTasks("18j")
    }

    func test19_wednesdayFixups() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 3)
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.5) }
        if !app.staticTexts["Week of Dec 14"].exists { tapAny("This Week"); Thread.sleep(forTimeInterval: 2) }
        tapAny("Close all cards")
        // Goal 10, counted: card (1), + (2), type, Return (3)
        guard openCard("Personal") else { return }
        guard let f = tapAddTask() else { return }
        f.typeText("Call dentist Friday 2pm\n")
        Thread.sleep(forTimeInterval: 3)
        snap("19a-dentist-this-week")
        dumpTasks("19a")
        // Gym on three days: Return didn't read it, the Day row takes one day; try the sparkle button
        f.typeText("Gym Mon Wed Fri")
        Thread.sleep(forTimeInterval: 0.8)
        tapAny("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("19b-gym-smart-add")
        dumpTasks("19b")
        closeKeyboard()
        snap("19c-personal-after-gym")
        dumpAll("19c")
    }

    func test20_lastLook() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 3)
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.5) }
        if !app.staticTexts["Week of Dec 14"].exists { tapAny("This Week"); Thread.sleep(forTimeInterval: 2) }
        if app.buttons["Save Goal"].exists { tapAny("Save Goal"); Thread.sleep(forTimeInterval: 1) }
        tapAny("Close all cards")
        // The dentist that landed in next week after the search jump: delete it there
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 2)
        _ = openCard("Personal")
        snap("20a-next-week-personal-before")
        dumpTasks("20a")
        if text("Call dentist").exists {
            text("Call dentist").swipeLeft()
            Thread.sleep(forTimeInterval: 0.6)
            if app.buttons["Delete Call dentist"].exists { app.buttons["Delete Call dentist"].tap() }
            Thread.sleep(forTimeInterval: 1)
            snap("20b-next-week-dentist-deleted")
        }
        tapAny("This Week")
        Thread.sleep(forTimeInterval: 2)
        tapAny("Open all cards")
        Thread.sleep(forTimeInterval: 2)
        snap("20c-last-look-1")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("20d-last-look-2")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("20e-last-look-3")
        dumpTasks("20e")
        tapAny("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("20f-last-look-closed")
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        Thread.sleep(forTimeInterval: 1.5)
        snap("00b-after-skip")
    }
}
