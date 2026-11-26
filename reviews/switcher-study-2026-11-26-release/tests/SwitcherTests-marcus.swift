import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-marcus-release"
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

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Marcus taps Skip on any tour at once.
        if !tapButton("Skip") { dismissTour() }
        snap("00b-after-skip")
    }

    func buttonLabels() -> String {
        guard let snap = try? app.snapshot() else { return "?" }
        var out: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .button { out.append(e.label) }
            e.children.forEach(walk)
        }
        walk(snap)
        return out.joined(separator: " | ")
    }

    // First minute: just looking, then goal 1 starts by tapping Edit.
    func test01_lookAndEdit() {
        app.launch()
        dismissTour()
        snap("01a-board")
        print("REVIEW: buttons: \(buttonLabels())")
        // Look at the logo/top-left and the day strip drop-down
        tapButton("Edit")
        snap("01b-edit-mode")
        print("REVIEW: edit buttons: \(buttonLabels())")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'add' OR label CONTAINS[c] 'new'")).firstMatch
        if add.waitForExistence(timeout: 2) && add.isHittable {
            print("REVIEW: tapping \(add.label)")
            add.tap()
            snap("01c-add-category")
        }
    }

    // Goal 1: Work exists. Look for Personal among saved categories, else create.
    func test02_categories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        app.swipeUp()
        snap("02a-saved-categories-scrolled")
        print("REVIEW: sheet buttons: \(buttonLabels())")
        tapButton("Create New Category")
        snap("02b-create-new")
        print("REVIEW: fields: \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? $0.label })")
        print("REVIEW: create buttons: \(buttonLabels())")
    }

    func addCategory(_ name: String) {
        tapButton("Create New Category")
        let field = app.textFields["Category name"]
        _ = field.waitForExistence(timeout: 3)
        if app.buttons["Continue"].exists && app.buttons["Continue"].isHittable { app.buttons["Continue"].tap() }
        field.tap()
        field.typeText(name)
        Thread.sleep(forTimeInterval: 0.5)
        let inner = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex.last
        let innerByLabel = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.last
        (inner ?? innerByLabel)?.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    // Goal 1: create Personal and Side Project, drop the ones I don't use.
    func test03_setupProjects() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        addCategory("Personal")
        snap("03a-personal-added")
        addCategory("Side Project")
        snap("03b-side-project-added")
        tapButton("Done")
        snap("03c-board-after-adding")
        // Delete the presets I don't use (Todoist me: just Work / Personal / Side Project)
        tapButton("Delete Errands")
        snap("03d-delete-errands-dialog")
        print("REVIEW: dialog buttons: \(buttonLabels())")
        print("REVIEW: alerts: \(app.alerts.count) sheets: \(app.sheets.count)")
    }

    func confirmDialog() {
        Thread.sleep(forTimeInterval: 0.6)
        print("REVIEW: dialog buttons now: \(buttonLabels())")
        let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete' AND NOT (label CONTAINS 'Errands' OR label CONTAINS 'Work' OR label CONTAINS 'Fitness' OR label CONTAINS 'Study' OR label CONTAINS 'Appointments' OR label CONTAINS 'Personal' OR label CONTAINS 'Side Project')")).firstMatch
        if del.waitForExistence(timeout: 2) { print("REVIEW: confirming \(del.label)"); del.tap() }
        else if app.alerts.buttons.count > 0 { print("REVIEW: alert \(app.alerts.buttons.allElementsBoundByIndex.map{$0.label})") }
        Thread.sleep(forTimeInterval: 0.6)
    }

    // Goal 1 (cont.): delete the presets I don't use.
    func test04_deletePresets() {
        app.launch()
        dismissTour()
        snap("04a-board-start")
        tapButton("Edit")
        tapButton("Delete Errands")
        snap("04b-delete-errands-dialog")
        confirmDialog()
        snap("04c-after-delete-errands")
        for c in ["Study", "Appointments", "Fitness"] {
            if tapButton("Delete \(c)") { confirmDialog() }
        }
        snap("04d-after-deletes")
        tapButton("Done Editing")
        snap("04e-board-three-projects")
    }

    func fieldInfo() -> String {
        guard let snap = try? app.snapshot() else { return "?" }
        var out: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .textField || e.elementType == .textView {
                out.append("\(e.elementType == .textField ? "TF" : "TV") id=\(e.identifier) label=\(e.label) ph=\(e.placeholderValue ?? "") val=\(e.value ?? "")")
            }
            e.children.forEach(walk)
        }
        walk(snap)
        return out.joined(separator: " || ")
    }

    // Goal 2: where is Quick Add? Look for a global add first, then open a card.
    func test05_findQuickAdd() {
        app.launch()
        dismissTour()
        // Todoist reflex: look for a red + . None on the board; try the logo button.
        tapButton("This Week")
        snap("05a-logo-tapped")
        print("REVIEW: after logo: \(buttonLabels())")
        // close whatever opened
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        else if app.buttons["Close"].exists && app.buttons["Close"].isHittable { app.buttons["Close"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("05b-after-close")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("05c-work-open")
        print("REVIEW: work buttons: \(buttonLabels())")
        print("REVIEW: work fields: \(fieldInfo())")
    }

    func focused() -> XCUIElement {
        let f = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        return f
    }

    func openCard(_ name: String) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if b.waitForExistence(timeout: 3) { b.tap(); Thread.sleep(forTimeInterval: 1.2) }
        else { print("REVIEW: no card button Open \(name)") }
    }

    // Goal 2: Quick-Add style lines into the Work card (where I am), first two lines.
    func test06_quickAddFirst() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        snap("06a-add-task-field")
        print("REVIEW: fields: \(fieldInfo())")
        let f = focused()
        f.typeText("Draft Q1 roadmap by Friday")
        Thread.sleep(forTimeInterval: 2.5)
        snap("06b-roadmap-typed")
        print("REVIEW: typed fields: \(fieldInfo())")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("06c-roadmap-entered")
        print("REVIEW: after return: \(fieldInfo())")
        print("REVIEW: after return buttons: \(buttonLabels())")
    }

    func texts(_ filter: ((String) -> Bool)? = nil) -> String {
        guard let snap = try? app.snapshot() else { return "?" }
        var out: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .staticText && !e.label.isEmpty && (filter?(e.label) ?? true) { out.append(e.label) }
            e.children.forEach(walk)
        }
        walk(snap)
        return out.joined(separator: " | ")
    }

    func quickAdd(_ line: String, shot: String) {
        let f = focused()
        f.typeText(line)
        Thread.sleep(forTimeInterval: 0.5)
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 2.8)
        print("REVIEW: [\(line)] notes: \(texts { $0.contains("Added") || $0.contains("·") || $0.contains("?") })")
        print("REVIEW: [\(line)] buttons: \(buttonLabels())")
        snap(shot)
    }

    // Goal 2 (cont.): the rest of the lines, Quick Add style, in the same box.
    func test07_quickAddRest() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        quickAdd("1:1 with Priya every other Thursday", shot: "07a-priya")
        quickAdd("Gym 3x this week", shot: "07b-gym")
        quickAdd("Pay Amex on the 15th every month", shot: "07c-amex")
        quickAdd("Call mom Sunday", shot: "07d-call-mom")
        quickAdd("Standup notes tmrw", shot: "07e-standup")
        quickAdd("Ship pricing page in 2 weeks", shot: "07f-pricing")
        quickAdd("Read the config recap https://www.example.com/config-recap", shot: "07g-config-link")
        // my own
        quickAdd("Review PRD with design p1", shot: "07h-own-p1")
        quickAdd("Book flights home #Personal", shot: "07i-own-project-tag")
        quickAdd("Prep sprint demo Monday 10am", shot: "07j-own-time")
        print("REVIEW: card texts: \(texts())")
    }

    // Goal 2 (cont.): see what everything became; accept the Amex offer; look at Gym's options.
    func test08_reviewAdded() {
        app.launch()
        dismissTour()
        snap("08a-board-closed-cards")
        print("REVIEW: board buttons: \(buttonLabels())")
        openCard("Work")
        snap("08b-work-top")
        app.swipeUp()
        snap("08c-work-scrolled")
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to'")).firstMatch
        if setDate.waitForExistence(timeout: 2) {
            if !setDate.isHittable { app.swipeDown() }
            setDate.tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("08d-amex-offer-accepted")
            print("REVIEW: after set date: \(texts { $0.contains("Amex") || $0.contains("15") || $0.contains("month") || $0.contains("Added") })")
        }
        let gymOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).element(boundBy: 2)
        // find the Gym row's options by position: the one right after 'Add sub-task to Gym 3x this week'
        let gymAdd = app.buttons["Add sub-task to Gym 3x this week"]
        if gymAdd.exists {
            let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
            let target = opts.min(by: { abs($0.frame.midY - gymAdd.frame.midY) < abs($1.frame.midY - gymAdd.frame.midY) }) ?? gymOpts
            if !target.isHittable { app.swipeDown(); Thread.sleep(forTimeInterval: 0.5) }
            target.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("08e-gym-task-options")
            print("REVIEW: gym options buttons: \(buttonLabels())")
            print("REVIEW: gym options texts: \(texts())")
        }
    }

    func rowOptions(_ title: String) -> XCUIElement? {
        let add = app.buttons["Add sub-task to \(title)"]
        guard add.waitForExistence(timeout: 2) else { print("REVIEW: no row \(title)"); return nil }
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        return opts.min(by: { abs($0.frame.midY - add.frame.midY) < abs($1.frame.midY - add.frame.midY) })
    }

    // Goal 2 (cont.): make Gym a 3x goal for this week.
    func test09_gymGoal() {
        app.launch()
        dismissTour()
        snap("09a-start-week")
        print("REVIEW: start header: \(texts { $0.hasPrefix("Week of") })")
        openCard("Work")
        guard let o = rowOptions("Gym 3x this week") else { return }
        print("REVIEW: gym opts label: \(o.label)")
        if !o.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
        o.tap()
        Thread.sleep(forTimeInterval: 1)
        tapButton("Goal")
        Thread.sleep(forTimeInterval: 1)
        snap("09b-gym-goal-picked")
        print("REVIEW: goal buttons: \(buttonLabels())")
        print("REVIEW: goal texts: \(texts())")
        print("REVIEW: goal fields: \(fieldInfo())")
    }

    // Goal 2 (cont.): set the Gym goal's target.
    func test10_gymTarget() {
        app.launch()
        dismissTour()
        openCard("Work")
        snap("10a-work-with-gym-goal")
        print("REVIEW: buttons: \(buttonLabels())")
        let set = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Set' AND label CONTAINS[c] 'Gym'")).firstMatch
        let set2 = app.buttons["Set"].firstMatch
        let b = set.exists ? set : set2
        if b.waitForExistence(timeout: 2) {
            print("REVIEW: tapping \(b.label)")
            if !b.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            b.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("10b-gym-set-tapped")
            print("REVIEW: set buttons: \(buttonLabels())")
            print("REVIEW: set texts: \(texts())")
            print("REVIEW: set fields: \(fieldInfo())")
        }
    }

    func test11_gymTargetSet() {
        app.launch()
        dismissTour()
        openCard("Work")
        let unit = app.buttons["Goal unit: Quantity"]
        if unit.waitForExistence(timeout: 2) {
            unit.tap(); Thread.sleep(forTimeInterval: 1)
            snap("11a-goal-unit-menu")
            print("REVIEW: unit menu: \(buttonLabels())")
            let times = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'time' OR label CONTAINS[c] 'session' OR label CONTAINS[c] 'days'")).firstMatch
            if times.exists && times.isHittable { print("REVIEW: picking unit \(times.label)"); times.tap() }
            else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.waitForExistence(timeout: 2) {
            target.tap(); target.typeText("3")
            Thread.sleep(forTimeInterval: 0.5)
            snap("11b-target-typed")
            tapButton("Set")
            Thread.sleep(forTimeInterval: 1)
            snap("11c-gym-goal-set")
            print("REVIEW: after set: \(buttonLabels())")
            print("REVIEW: after set texts: \(texts())")
        }
    }

    func test12_gymTargetQuantity() {
        app.launch()
        dismissTour()
        openCard("Work")
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        if unit.waitForExistence(timeout: 2) {
            print("REVIEW: unit now: \(unit.label)")
            if unit.label != "Goal unit: Quantity" {
                unit.tap(); Thread.sleep(forTimeInterval: 1)
                app.buttons["Quantity"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
            }
        }
        snap("12a-unit-quantity")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.waitForExistence(timeout: 2) {
            target.tap(); Thread.sleep(forTimeInterval: 1.0)
            if !target.hasFocus { target.tap(); Thread.sleep(forTimeInterval: 1.0) }
            target.typeText("3")
            Thread.sleep(forTimeInterval: 0.5)
            snap("12b-target-typed")
            tapButton("Set")
            Thread.sleep(forTimeInterval: 1)
            snap("12c-gym-goal-set")
            print("REVIEW: after set: \(buttonLabels())")
            print("REVIEW: after set texts: \(texts())")
        } else { print("REVIEW: no target field; fields: \(fieldInfo())") }
    }

    func tapText(_ label: String) {
        let t = app.staticTexts[label].firstMatch
        if t.waitForExistence(timeout: 2) { t.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        else { print("REVIEW: no text \(label)") }
    }

    // Goal 3: Today / Upcoming. Try the day strip.
    func test13_todayUpcoming() {
        app.launch()
        dismissTour()
        tapText("9th")
        Thread.sleep(forTimeInterval: 1)
        snap("13a-tap-today-9th")
        print("REVIEW: after 9th: \(texts())")
        print("REVIEW: after 9th buttons: \(buttonLabels())")
        tapText("10")
        Thread.sleep(forTimeInterval: 1)
        snap("13b-tap-thu-10")
        print("REVIEW: after 10: \(texts())")
        // the drop-down chevron at the end of the strip
        let chev = app.images["Go Down"]
        if chev.exists { chev.tap() } else { tapButton("Today, Wednesday, December 9, 2026, day 3 of 7") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("13c-strip-dropdown")
        print("REVIEW: dropdown texts: \(texts())")
        print("REVIEW: dropdown buttons: \(buttonLabels())")
    }

    func openWeekSheet() {
        tapButton("Today, Wednesday, December 9, 2026, day 3 of 7")
        Thread.sleep(forTimeInterval: 1.2)
    }

    // Goal 3 (cont.): the tabs, then check two things off from the drop-down.
    func test14_weekSheetTabsAndCheck() {
        app.launch()
        dismissTour()
        openWeekSheet()
        for tab in ["Goals", "One-Time", "Carry Over", "Later"] {
            let b = app.buttons[tab].firstMatch
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("14-tab-\(tab.replacingOccurrences(of: " ", with: ""))")
            print("REVIEW: tab \(tab): \(texts())")
        }
        app.buttons["Dates"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Check Standup notes"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("14a-checked-standup")
        print("REVIEW: after standup: \(texts())")
        app.buttons["Check Call mom"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("14b-checked-call-mom")
        print("REVIEW: after call mom: \(texts())")
        print("REVIEW: after call mom buttons: \(buttonLabels())")
        // close the sheet by tapping the strip again, see the card
        openWeekSheet()
        snap("14c-board-after-checks")
        print("REVIEW: board: \(buttonLabels())")
    }

    // Goal 4: make the roadmap a p1. Try long-press on it, then the card's pencil.
    func test15_priority() {
        app.launch()
        dismissTour()
        openCard("Work")
        let t = app.staticTexts["Draft Q1 roadmap"].firstMatch
        t.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("15a-longpress-roadmap")
        print("REVIEW: longpress buttons: \(buttonLabels())")
        print("REVIEW: longpress texts: \(texts())")
        // dismiss whatever is up
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
        else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("15b-after-dismiss")
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        snap("15c-edit-work-pencil")
        print("REVIEW: pencil buttons: \(buttonLabels())")
        print("REVIEW: pencil texts: \(texts())")
    }

    // Goal 4 (cont.): pin the roadmap to the top.
    func test16_pinRoadmap() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Pin Draft Q1 roadmap to the top")
        Thread.sleep(forTimeInterval: 1)
        snap("16a-roadmap-pinned-edit")
        print("REVIEW: after pin: \(buttonLabels())")
        tapButton("Done editing Work")
        Thread.sleep(forTimeInterval: 1)
        snap("16b-card-after-pin")
        print("REVIEW: card texts: \(texts())")
        tapButton("Close Work")
        Thread.sleep(forTimeInterval: 1)
        snap("16c-board-after-pin")
        print("REVIEW: board: \(buttonLabels())")
        openWeekSheet()
        snap("16d-week-sheet-after-pin")
        print("REVIEW: sheet: \(texts())")
    }

    // Goal 5: move Call mom to Personal. Try tap, long-press, swipe on the row.
    func test17_moveCallMom() {
        app.launch()
        dismissTour()
        openCard("Work")
        let t = app.staticTexts["Call mom"].firstMatch
        t.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("17a-tap-call-mom")
        print("REVIEW: tap: \(buttonLabels())")
        print("REVIEW: tap fields: \(fieldInfo())")
        if focused().exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap(); Thread.sleep(forTimeInterval: 0.8) }
        t.press(forDuration: 1.5)
        Thread.sleep(forTimeInterval: 1)
        snap("17b-longpress-call-mom")
        print("REVIEW: long: \(buttonLabels())")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap(); Thread.sleep(forTimeInterval: 0.8)
        let row = app.staticTexts["Call mom"].firstMatch
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 1.5, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: -2.0, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end)
        Thread.sleep(forTimeInterval: 1)
        snap("17c-swipe-left-call-mom")
        print("REVIEW: swipe: \(buttonLabels())")
    }

    func any(_ label: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    func test18_moveCallMomTries() {
        app.launch()
        dismissTour()
        openCard("Work")
        snap("18a-work-open")
        let t = any("Call mom")
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no Call mom text; \(texts())"); return }
        t.press(forDuration: 1.5)
        Thread.sleep(forTimeInterval: 1)
        snap("18b-longpress-call-mom")
        print("REVIEW: long: \(buttonLabels())")
        print("REVIEW: long fields: \(fieldInfo())")
        // close keyboard if the long-press started editing
        if app.keyboards.count > 0 { app.buttons["Done"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let row = any("Call mom")
        guard row.waitForExistence(timeout: 3) else { print("REVIEW: Call mom text gone: \(texts())"); return }
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 2.5, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: -0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end)
        Thread.sleep(forTimeInterval: 1)
        snap("18c-swipe-left-call-mom")
        print("REVIEW: swipe: \(buttonLabels())")
    }

    // Goal 5, try 3: drag Call mom by its handle toward the Personal card.
    func test19_dragCallMom() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        let del = app.buttons["Delete Call mom"]
        guard del.waitForExistence(timeout: 3) else { return }
        let y = del.frame.midY
        let win = app.windows.firstMatch
        let start = win.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 320, dy: y))
        let end = win.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 100, dy: 760))
        start.press(forDuration: 0.8, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 2.5)
        Thread.sleep(forTimeInterval: 1.2)
        snap("19a-drag-call-mom-down")
        print("REVIEW: after drag texts: \(texts())")
        print("REVIEW: after drag buttons: \(buttonLabels())")
    }

    // Goal 5: three tries failed, so open Help (Help visit #1).
    func test20_helpMove() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("20a-settings")
        print("REVIEW: settings buttons: \(buttonLabels())")
        print("REVIEW: settings texts: \(texts())")
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'help' OR label CONTAINS[c] 'how'")).firstMatch
        if !help.exists { app.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        if help.waitForExistence(timeout: 2) {
            print("REVIEW: opening \(help.label)")
            help.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("20b-help")
            print("REVIEW: help texts: \(texts())")
            print("REVIEW: help buttons: \(buttonLabels())")
        }
    }

    func openHelp() {
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'How to Use'")).firstMatch
        if !help.exists { app.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        if help.waitForExistence(timeout: 2) { help.tap(); Thread.sleep(forTimeInterval: 1.2) }
    }

    func test21_helpTasksCards() {
        app.launch()
        dismissTour()
        openHelp()
        for tab in ["Tasks", "Cards"] {
            app.buttons[tab].firstMatch.tap(); Thread.sleep(forTimeInterval: 1)
            snap("21-help-\(tab)")
            print("REVIEW: help \(tab): \(texts())")
        }
    }

    func swipeDelete(_ title: String, shot: String) {
        let row = any(title)
        guard row.waitForExistence(timeout: 3) else { print("REVIEW: no row \(title)"); return }
        if !row.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 2.5, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: -0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end)
        Thread.sleep(forTimeInterval: 0.6)
        let del = app.buttons["Delete"].firstMatch
        if del.waitForExistence(timeout: 2) { del.tap() } else { print("REVIEW: no Delete after swipe on \(title)") }
        Thread.sleep(forTimeInterval: 0.5)
        snap(shot)
        print("REVIEW: after delete \(title): \(texts { $0.contains("Deleted") || $0.contains("Undo") || $0.contains(title) })")
        print("REVIEW: undo buttons: \(buttonLabels().components(separatedBy: " | ").filter { $0.contains("Undo") || $0.contains("Bring") })")
    }

    // Goal 5 workaround (re-add in Personal, delete from Work), then goal 6.
    func test22_reAddAndDelete() {
        app.launch()
        dismissTour()
        openCard("Personal")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        quickAdd("Call mom Sunday", shot: "22a-call-mom-in-personal")
        focused().typeText("\n") // empty line finishes
        Thread.sleep(forTimeInterval: 0.8)
        let c = app.buttons["Complete Call mom"].firstMatch
        if c.waitForExistence(timeout: 2) { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("22b-personal-call-mom-checked")
        tapButton("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        openCard("Work")
        swipeDelete("Call mom", shot: "22c-work-call-mom-deleted")
        // Goal 6: fast cleanup, one on purpose, one by mistake
        swipeDelete("Standup notes", shot: "22d-deleted-standup")
        swipeDelete("Read the config recap", shot: "22e-deleted-config-by-mistake")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Undo'")).firstMatch
        if undo.waitForExistence(timeout: 1) && undo.isHittable {
            print("REVIEW: tapping \(undo.label)")
            undo.tap(); Thread.sleep(forTimeInterval: 1)
        } else { print("REVIEW: no undo visible") }
        snap("22f-after-undo")
        print("REVIEW: work after undo: \(texts())")
    }

    // Goal 7: Thursday. What does it look like; open the roadmap's date.
    func test23_thursday() {
        launch(on: "2026-12-10")
        dismissTour()
        snap("23a-thursday-board")
        print("REVIEW: thu board: \(buttonLabels())")
        print("REVIEW: thu texts: \(texts())")
        let strip = app.buttons.matching(identifier: "Week days").firstMatch
        strip.tap(); Thread.sleep(forTimeInterval: 1.2)
        snap("23b-thursday-week-sheet")
        print("REVIEW: thu sheet: \(texts())")
        strip.tap(); Thread.sleep(forTimeInterval: 1)
        openCard("Work")
        snap("23c-thursday-work")
        tapButton("Change date of Draft Q1 roadmap")
        Thread.sleep(forTimeInterval: 1.2)
        snap("23d-roadmap-date-picker")
        print("REVIEW: picker buttons: \(buttonLabels())")
        print("REVIEW: picker texts: \(texts())")
    }

    // Goal 7 (cont.): roadmap slips to next Tuesday; log a gym session.
    func test24_slipAndGym() {
        launch(on: "2026-12-10")
        dismissTour()
        openCard("Work")
        tapButton("Change date of Draft Q1 roadmap")
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons["Tuesday, December 15"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("24a-picked-tue-15")
        print("REVIEW: picked: \(texts { $0.contains("Until") || $0.contains("Dec") })")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1.5)
        snap("24b-roadmap-set-tue")
        print("REVIEW: after set texts: \(texts())")
        print("REVIEW: after set buttons: \(buttonLabels())")
        // if a popover moved me to another week, note it and go back
        if app.buttons["Back to This Week"].exists { print("REVIEW: moved to another week; going back"); app.buttons["Back to This Week"].tap(); Thread.sleep(forTimeInterval: 1) }
        let add1 = app.buttons["Add 1"].firstMatch
        if add1.waitForExistence(timeout: 2) {
            if !add1.isHittable { app.swipeDown(); Thread.sleep(forTimeInterval: 0.5) }
            add1.tap(); Thread.sleep(forTimeInterval: 1)
        } else { print("REVIEW: no Add 1") }
        snap("24c-gym-logged")
        print("REVIEW: after gym: \(texts())")
        let strip = app.buttons.matching(identifier: "Week days").firstMatch
        strip.tap(); Thread.sleep(forTimeInterval: 1.2)
        snap("24d-week-sheet-after-slip")
        print("REVIEW: sheet after slip: \(texts())")
        app.buttons["Later"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("24e-later-after-slip")
        print("REVIEW: later after slip: \(texts())")
    }

    // Goal 8: Monday review. First look only.
    func test25_mondayFirstLook() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25a-monday-first-open")
        print("REVIEW: mon texts: \(texts())")
        print("REVIEW: mon buttons: \(buttonLabels())")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        snap("25b-monday-first-open-scrolled")
        print("REVIEW: mon scrolled texts: \(texts())")
    }

    func lastWeekTabs(_ prefix: String) {
        for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no tab \(tab)") }
            snap("\(prefix)-\(tab.replacingOccurrences(of: " ", with: ""))")
            print("REVIEW: lastweek \(tab): \(texts())")
            print("REVIEW: lastweek \(tab) buttons: \(buttonLabels())")
        }
    }

    // Goal 8 (cont.): does Last Week come back on a second open? Look at each tab.
    func test26_mondayTabs() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        snap("26a-monday-second-open")
        print("REVIEW: second open: \(texts())")
        if !app.staticTexts["Last Week"].exists {
            let strip = app.buttons.matching(identifier: "Week days").firstMatch
            strip.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("26b-strip-dropdown-monday")
            print("REVIEW: dropdown monday: \(texts())")
            print("REVIEW: dropdown monday buttons: \(buttonLabels())")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
            if lw.exists { lw.tap(); Thread.sleep(forTimeInterval: 1.2) }
        }
        lastWeekTabs("26c")
    }

    func openLastWeek() {
        let strip = app.buttons.matching(identifier: "Week days").firstMatch
        strip.tap(); Thread.sleep(forTimeInterval: 1.2)
        let lw = app.buttons.matching(NSPredicate(format: "label == 'Last Week'")).firstMatch
        if lw.waitForExistence(timeout: 2) { lw.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no Last Week button") }
    }

    func closeSheetCheck() {
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1); return }
        let dones = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex
        if let top = dones.filter({ $0.isHittable }).min(by: { $0.frame.minY < $1.frame.minY }) { top.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    // Goal 8 (cont.): decide on each unfinished thing.
    func test27_mondayDecide() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        openLastWeek()
        app.buttons["Carried Over"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Sheet Grabber"].firstMatch.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("27a-carried-over-full")
        print("REVIEW: carried full: \(texts())")
        print("REVIEW: carried full buttons: \(buttonLabels())")
        let dropPRD = app.buttons["Drop Review PRD with design p1"]
        if dropPRD.waitForExistence(timeout: 2) {
            if !dropPRD.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
            dropPRD.tap(); Thread.sleep(forTimeInterval: 1)
            snap("27b-dropped-prd")
            print("REVIEW: after drop PRD: \(texts())")
            print("REVIEW: after drop PRD buttons: \(buttonLabels())")
        } else { print("REVIEW: no Drop PRD") }
        let dropFl = app.buttons["Drop Book flights home #Personal"]
        if dropFl.waitForExistence(timeout: 2) {
            if !dropFl.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
            dropFl.tap(); Thread.sleep(forTimeInterval: 1)
            snap("27c-dropped-flights")
            print("REVIEW: after drop flights: \(texts())")
        }
        closeSheetCheck()
        snap("27d-board-after-review")
        print("REVIEW: board after review: \(buttonLabels())")
    }

    func dropFromReview(_ title: String, shot: String) {
        let d = app.buttons["Drop \(title)"]
        guard d.waitForExistence(timeout: 2) else { print("REVIEW: no Drop \(title)"); return }
        if !d.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
        d.tap(); Thread.sleep(forTimeInterval: 1)
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Drop'")).firstMatch
        if confirm.waitForExistence(timeout: 2) { confirm.tap(); Thread.sleep(forTimeInterval: 1) }
        snap(shot)
        print("REVIEW: after drop \(title): \(texts())")
        print("REVIEW: after drop \(title) buttons: \(buttonLabels())")
    }

    func test28_mondayDrop() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        openLastWeek()
        app.buttons["Carried Over"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Sheet Grabber"].firstMatch.swipeUp(); Thread.sleep(forTimeInterval: 1)
        dropFromReview("Review PRD with design p1", shot: "28a-dropped-prd")
        dropFromReview("Book flights home #Personal", shot: "28b-dropped-flights")
        closeSheetCheck()
        snap("28c-board-after-review")
        print("REVIEW: board after review: \(buttonLabels())")
        openCard("Work")
        snap("28d-work-monday")
        print("REVIEW: work monday: \(texts())")
        print("REVIEW: work monday buttons: \(buttonLabels())")
    }

    // Goal 8 (cont.): this week's Work card; Gym should start fresh each week.
    func test29_mondayWorkGym() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        closeSheetCheck()
        openCard("Work")
        snap("29a-work-monday")
        print("REVIEW: work monday: \(texts())")
        print("REVIEW: work monday buttons: \(buttonLabels())")
        guard let o = rowOptions("Gym 3x this week") else {
            // goal rows have no sub-task button; find by Goal label
            let g = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Goal'")).firstMatch
            if g.exists { g.tap(); Thread.sleep(forTimeInterval: 1); snap("29b-gym-options"); tapButton("Repeating"); Thread.sleep(forTimeInterval: 0.8); snap("29c-gym-repeating-picked"); print("REVIEW: rep texts: \(texts())"); tapButton("Done"); Thread.sleep(forTimeInterval: 1); snap("29d-gym-after-repeating"); print("REVIEW: gym after rep: \(texts())") }
            return
        }
        o.tap()
    }

    // Goal 8 wrap-up (reset gym, re-add flights in Personal) and goal 10 (tap count).
    func test30_mondayFixAndSpeed() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        closeSheetCheck()
        openCard("Work")
        let minus = app.buttons["Remove 1"].firstMatch
        if minus.waitForExistence(timeout: 2) { minus.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("30a-gym-reset-to-zero")
        print("REVIEW: gym after minus: \(texts { $0.contains("/3") || $0.contains("Gym") })")
        tapButton("Close all cards"); Thread.sleep(forTimeInterval: 1)
        openCard("Personal")
        tapButton("Add task"); Thread.sleep(forTimeInterval: 0.8)
        quickAdd("Book flights home by Friday", shot: "30b-flights-in-personal")
        focused().typeText("\n"); Thread.sleep(forTimeInterval: 0.8)
        tapButton("Close all cards"); Thread.sleep(forTimeInterval: 1)
        snap("30c-board-before-speed")
        // Goal 10: a task for a day, counting taps (1 open card, 1 Add Task, type, Return)
        let t0 = Date()
        openCard("Side Project")                       // tap 1
        tapButton("Add task")                          // tap 2
        Thread.sleep(forTimeInterval: 0.5)
        let f = focused()
        f.typeText("Write launch post Friday")        // typing
        f.typeText("\n")                              // Return (tap 3)
        Thread.sleep(forTimeInterval: 2.8)
        print("REVIEW: speed elapsed (incl. test waits) \(Date().timeIntervalSince(t0))")
        snap("30d-speed-task-added")
        print("REVIEW: speed notes: \(texts { $0.contains("Added") || $0.contains("Write") })")
        print("REVIEW: speed buttons: \(buttonLabels())")
    }

    // Goal 9: how did last week go? Karma / streak / completed count?
    func test31_lastWeekStats() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        closeSheetCheck()
        openLastWeek()
        let doneTab = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.max(by: { $0.frame.minY < $1.frame.minY })
        doneTab?.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("31a-last-week-done-tab")
        print("REVIEW: done tab: \(texts())")
        app.buttons["Goals"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("31b-last-week-goals-tab")
        closeSheetCheck()
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        snap("31c-previous-week-board")
        print("REVIEW: prev week: \(buttonLabels())")
        tapButton("Open all cards"); Thread.sleep(forTimeInterval: 1.2)
        snap("31d-previous-week-open")
        print("REVIEW: prev week open texts: \(texts())")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        snap("31e-previous-week-open-scrolled")
        print("REVIEW: prev week scrolled texts: \(texts())")
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.2)
        for i in 0..<4 {
            snap("31f-settings-\(i)")
            print("REVIEW: settings \(i): \(texts())")
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        }
        print("REVIEW: settings buttons: \(buttonLabels())")
    }

    // Collision check: did changing Gym to Repeating change last week's review? And the final look.
    func test32_reviewRecheckAndFinal() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        closeSheetCheck()
        openLastWeek()
        app.buttons["Carried Over"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Sheet Grabber"].firstMatch.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("32a-carried-over-after-gym-repeating")
        print("REVIEW: carried now: \(texts())")
        app.buttons["Goals"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("32b-goals-after-gym-repeating")
        print("REVIEW: goals now: \(texts())")
        app.buttons["Left Behind"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("32c-left-behind-now")
        print("REVIEW: left now: \(texts())")
        closeSheetCheck()
        tapButton("Open all cards"); Thread.sleep(forTimeInterval: 1.2)
        snap("32d-final-board-open")
        print("REVIEW: final texts: \(texts())")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        snap("32e-final-board-open-scrolled")
        tapButton("Close all cards"); Thread.sleep(forTimeInterval: 1.2)
        snap("32f-final-board-closed")
    }

    // Last look for a by-day view (Upcoming) via the bottom calendar button; Pay Amex's options.
    func test33_calendarAndAmex() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        closeSheetCheck()
        tapButton("Go to week"); Thread.sleep(forTimeInterval: 1.2)
        snap("33a-go-to-week")
        print("REVIEW: go to week texts: \(texts())")
        print("REVIEW: go to week buttons: \(buttonLabels())")
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() } else { closeSheetCheck() }
        Thread.sleep(forTimeInterval: 1)
        openCard("Work")
        let amex = app.buttons["Task options: Checkbox, One-Time, every month"].firstMatch
        if amex.waitForExistence(timeout: 2) {
            if !amex.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            amex.tap(); Thread.sleep(forTimeInterval: 1)
            snap("33b-amex-options")
            print("REVIEW: amex options: \(texts())")
        }
    }

    // Last day: Wednesday after. What became of the roadmap (date passed) and the unpaid Amex bill?
    func test34_lastDayWednesday() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 1.5)
        snap("34a-wed-16-board")
        print("REVIEW: wed16 texts: \(texts())")
        closeSheetCheck()
        openCard("Work")
        snap("34b-wed-16-work")
        print("REVIEW: wed16 work: \(texts())")
        print("REVIEW: wed16 work buttons: \(buttonLabels())")
        let strip = app.buttons.matching(identifier: "Week days").firstMatch
        strip.tap(); Thread.sleep(forTimeInterval: 1.2)
        snap("34c-wed-16-week-sheet")
        print("REVIEW: wed16 sheet: \(texts())")
    }

    // Is the late Amex bill still monthly? Later tab + its options + its date picker (look only, Cancel).
    func test35_amexStillMonthly() {
        launch(on: "2026-12-16")
        Thread.sleep(forTimeInterval: 1)
        closeSheetCheck()
        let strip = app.buttons.matching(identifier: "Week days").firstMatch
        strip.tap(); Thread.sleep(forTimeInterval: 1.2)
        app.buttons["Later"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("35a-wed16-later")
        print("REVIEW: wed16 later: \(texts())")
        strip.tap(); Thread.sleep(forTimeInterval: 1)
        openCard("Work")
        let opts = rowOptions("Pay Amex")
        if let o = opts {
            print("REVIEW: amex opts label: \(o.label)")
            if !o.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            o.tap(); Thread.sleep(forTimeInterval: 1)
            snap("35b-wed16-amex-options")
            print("REVIEW: wed16 amex options: \(texts())")
            tapButton("Done"); Thread.sleep(forTimeInterval: 0.8)
        }
        tapButton("Change date of Pay Amex"); Thread.sleep(forTimeInterval: 1.2)
        snap("35c-wed16-amex-date")
        print("REVIEW: wed16 amex date: \(texts())")
        tapButton("Cancel")
    }
}
