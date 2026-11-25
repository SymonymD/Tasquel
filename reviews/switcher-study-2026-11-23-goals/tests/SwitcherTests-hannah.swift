import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-hannah-goals2"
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
        // Read the tour page by page, tapping whatever moves it forward.
        for i in 1...12 {
            let candidates = ["Next", "Continue", "Get Started", "Start", "Done", "Let's Go", "OK"]
            var tapped = false
            for c in candidates {
                let b = app.buttons[c]
                if b.exists && b.isHittable { b.tap(); tapped = true; break }
            }
            if !tapped { break }
            snap("00-tour-\(String(format: "%02d", i))")
        }
        snap("00-after-tour")
    }

    /// Finishes the tour if it is showing.
    func finishTour() {
        for _ in 0..<6 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap(); Thread.sleep(forTimeInterval: 0.5) } else { break }
        }
        let go = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Let'")).firstMatch
        if go.waitForExistence(timeout: 2) { go.tap() }
    }

    func test01_lookAround() {
        app.launch()
        finishTour()
        snap("01a-main")
        app.buttons["Settings"].tap()
        snap("01b-settings")
        app.swipeUp()
        snap("01c-settings-scrolled")
        let done = app.buttons["Done"]
        if done.exists { done.tap() } else { app.swipeDown() }
        snap("01d-back")
        app.buttons["Edit"].tap()
        snap("01e-edit")
    }


    func test02_goal1_addNovel() {
        app.launch()
        finishTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        let tf = app.textFields.firstMatch
        XCTAssertTrue(tf.waitForExistence(timeout: 3))
        tf.tap()
        tf.typeText("Novel")
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap() }
        snap("02b-typed-novel")
        let adds = app.buttons.matching(NSPredicate(format: "label == 'Add Category'"))
        for k in 0..<adds.count {
            let b = adds.element(boundBy: k)
            if b.frame.minY < 500 && b.isHittable { b.tap(); break }
        }
        snap("02c-after-add")
        app.buttons["Done"].firstMatch.tap()
        snap("02d-main-with-novel")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.exists { work.tap() }
        snap("02e-tap-work-in-edit")
    }

    func test03_goal1_renameWork() {
        app.launch()
        finishTour()
        snap("03a-main")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        work.tap()
        snap("03b-work-open")
        let title = app.staticTexts["Work"].firstMatch
        if title.exists { title.tap() }
        snap("03c-tap-title")
        if title.exists { title.press(forDuration: 1.0) }
        snap("03d-longpress-title")
    }

    func test04_goal1_editWork() {
        app.launch()
        finishTour()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch.tap()
        app.buttons["Edit Work"].tap()
        snap("04a-edit-work")
        let tf = app.textFields.matching(NSPredicate(format: "value == 'Work'")).firstMatch
        if tf.waitForExistence(timeout: 2) {
            tf.tap()
            tf.press(forDuration: 1.2)
            snap("04b-field-pressed")
            let selAll = app.menuItems["Select All"]
            if selAll.waitForExistence(timeout: 2) { selAll.tap() }
            tf.typeText("Clients")
            snap("04c-typed-clients")
            tf.typeText("\n")
            snap("04d-after-return")
        }
    }

    func test05_goal1check_goal2start() {
        app.launch()
        finishTour()
        snap("05a-main-after-rename")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.exists {
            print("REVIEW: rename did not stick")
            work.tap()
            app.buttons["Edit Work"].tap()
            let tf = app.textFields["Category name"]
            tf.tap(); tf.press(forDuration: 1.2)
            let selAll = app.menuItems["Select All"]
            if selAll.waitForExistence(timeout: 2) { selAll.tap() }
            tf.typeText("Clients")
            app.buttons["Done editing Work"].tap()
            snap("05a2-renamed-with-check")
            app.buttons["Close Work"].firstMatch.tap()
        }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Novel'")).firstMatch.tap()
        snap("05b-novel-open")
        app.buttons["Add task"].firstMatch.tap()
        snap("05c-add-task")
    }

    func test06_goal2_addTaskUI() {
        app.launch()
        finishTour()
        snap("06a-main")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Novel'")).firstMatch.tap()
        snap("06b-novel-open")
        app.buttons["Add task"].firstMatch.tap()
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 1) && cont.isHittable { cont.tap() }
        snap("06c-add-task")
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func dismissKeyboardTip() {
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 1) && cont.isHittable { cont.tap() }
    }

    func test07_goal2_novelInWords() {
        app.launch()
        finishTour()
        openCard("Novel")
        app.buttons["Add task"].firstMatch.tap()
        dismissKeyboardTip()
        let field = app.textFields["Add task"]
        field.typeText("Novel draft 20,000 words by Dec 31, 500 words per session")
        snap("07a-typed-novel-phrase")
        let sparkles = app.buttons.matching(NSPredicate(format: "identifier CONTAINS 'sparkles' OR label CONTAINS 'Smart' OR label CONTAINS 'sparkles'")).firstMatch
        if sparkles.exists {
            print("REVIEW: sparkles label = \(sparkles.label)")
            sparkles.tap()
            Thread.sleep(forTimeInterval: 3.5)
            snap("07b-after-sparkles")
        } else {
            print("REVIEW: no sparkles button found")
        }
    }

    /// Clears a field the way a person would (tap, delete what's there) and types the new text.
    func replaceText(_ field: XCUIElement, with text: String) {
        field.tap()
        Thread.sleep(forTimeInterval: 0.4)
        let current = (field.value as? String) ?? ""
        let ph = field.placeholderValue ?? ""
        if !current.isEmpty && current != ph {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2))
        }
        field.typeText(text)
    }

    func test08_goal2_fixNovelGoal() {
        app.launch()
        finishTour()
        openCard("Novel")
        snap("08a-novel-after-relaunch")
        let editGoal = app.buttons["Edit goal"].firstMatch
        if editGoal.exists && !app.buttons["Save Goal"].exists { editGoal.tap() }
        snap("08b-goal-editor")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.exists { replaceText(target, with: "20000") }
        snap("08c-target-20000")
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.exists { replaceText(step, with: "500") }
        snap("08d-step-500")
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap() } else { print("REVIEW: Save Goal not hittable") }
        snap("08e-saved")
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date'")).firstMatch
        if setDate.exists { print("REVIEW: set date chip still there"); setDate.tap(); snap("08f-date-set") }
        print(app.debugDescription)
    }

    /// Opens Settings ▸ How to Use Tasquel.
    func openHelp() {
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 { if how.isHittable { break }; app.swipeUp() }
        how.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// Closes every sheet with its ✓ (topmost first).
    func closeSheets() {
        for _ in 0..<3 {
            if app.buttons["Edit"].isHittable { break }
            let dones = app.buttons.matching(identifier: "checkmark")
            if dones.count == 0 { break }
            dones.element(boundBy: dones.count - 1).tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
    }

    func test09_help_and_options() {
        app.launch()
        finishTour()
        openHelp()
        for tab in ["Types", "Modes", "Dates", "Tasks"] {
            let t = app.buttons[tab]
            if t.exists { t.tap() }
            Thread.sleep(forTimeInterval: 0.6)
            snap("09e-help-\(tab)-0")
            for k in 1...4 { app.swipeUp(); snap("09e-help-\(tab)-\(k)") }
        }
        closeSheets()
        snap("09c-back-main")
        openCard("Novel")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.exists { opts.tap() }
        snap("09d-task-options")
    }

    func test10_goal2_renameAndDate() {
        app.launch()
        finishTour()
        openCard("Novel")
        let name = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Novel draft'")).firstMatch
        name.tap()
        Thread.sleep(forTimeInterval: 0.6)
        dismissKeyboardTip()
        snap("10a-tap-task-name")
        let f = app.textFields["Task name"]
        if f.exists {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 60))
            f.typeText("Novel draft")
            snap("10b-renamed-typed")
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 0.6)
            snap("10c-renamed-return")
        } else { print("REVIEW: no editable name field") }
        let kb = app.buttons["Done"].firstMatch
        if app.keyboards.count > 0 && kb.exists { kb.tap() }
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        opts.tap()
        app.buttons["Add a date"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("10d-date-picker")
    }

    /// Types a phrase into the open card's Add Task field and taps the sparkles.
    func smartAdd(_ phrase: String, shot: String) {
        let addField = app.textFields["Add task"]
        if !addField.exists || !(addField.value(forKey: "hasKeyboardFocus") as? Bool ?? false) {
            let addBtn = app.buttons["Add task"].firstMatch
            if addBtn.exists && addBtn.isHittable { addBtn.tap() } else if addField.exists { addField.tap() }
        }
        dismissKeyboardTip()
        let f = app.textFields["Add task"]
        f.typeText(phrase)
        snap("\(shot)-typed")
        app.buttons["Smart Add"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 3.5)
        snap("\(shot)-result")
    }

    func test11_goal2date_goal3words() {
        app.launch()
        finishTour()
        openCard("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        app.buttons["Add a date"].tap()
        app.buttons["Thursday, December 31"].tap()
        snap("11a-dec31-picked")
        app.buttons["Set"].tap()
        snap("11b-date-set")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        snap("11c-novel-with-date")
        app.buttons["Close Novel"].firstMatch.tap()
        openCard("Clients")
        smartAdd("Billable hours 25 this week", shot: "11d-billable")
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable { save.tap(); snap("11d-billable-saved") }
        smartAdd("Acme rebrand: 8 deliverables", shot: "11e-acme")
        if save.exists && save.isHittable { save.tap(); snap("11e-acme-saved") }
        smartAdd("Send Acme invoice Friday", shot: "11f-invoice")
        if save.exists && save.isHittable { save.tap(); snap("11f-invoice-saved") }
        let kb = app.buttons["Done"].firstMatch
        if app.keyboards.count > 0 && kb.exists { kb.tap() }
        snap("11g-clients-card")
    }

    /// The n-th (0-based, top to bottom) element matching the query.
    func nth(_ q: XCUIElementQuery, _ n: Int) -> XCUIElement {
        let all = (0..<q.count).map { q.element(boundBy: $0) }.sorted { $0.frame.minY < $1.frame.minY }
        return all[n]
    }

    func test12_goal3_fixBillableAndAcme() {
        app.launch()
        finishTour()
        openCard("Clients")
        // Billable: look at Per Day first
        nth(app.buttons.matching(identifier: "slider.horizontal.3"), 0).tap()
        snap("12a-billable-editor")
        app.buttons["Day"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("12b-billable-per-day")
        app.buttons.matching(NSPredicate(format: "label == 'Days'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("12c-days-menu")
        app.buttons["5 Days"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("12d-after-5-days")
        let stepH = app.textFields["Auto hours"]
        if stepH.exists { stepH.tap(); stepH.typeText("1") }
        snap("12e-step-1h")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("12f-billable-saved")
        // Acme: this week only, one deliverable a tap
        let acmeOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Goal, Carry Over'")).firstMatch
        acmeOpts.tap()
        app.buttons["One-Time"].tap()
        snap("12g-acme-one-time")
        app.buttons["Done"].firstMatch.tap()
        nth(app.buttons.matching(identifier: "slider.horizontal.3"), 1).tap()
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.exists { step.tap(); step.typeText("1") }
        snap("12h-acme-step-1")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("12i-clients-after-fixes")
    }

    func test13_goal3billableWeek_goal4list() {
        app.launch()
        finishTour()
        openCard("Clients")
        nth(app.buttons.matching(identifier: "slider.horizontal.3"), 0).tap()
        app.buttons["Week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("13a-billable-back-to-week")
        let th = app.textFields["Target hours"]
        let tm = app.textFields["Target minutes"]
        print("REVIEW: after Week target = \(th.value ?? "") h \(tm.value ?? "") m")
        if (th.value as? String) != "25" { replaceText(th, with: "25") }
        if let m = tm.value as? String, m != "0", m != "" { replaceText(tm, with: "0") }
        let sh = app.textFields.matching(NSPredicate(format: "label ENDSWITH 'hours' AND NOT (label BEGINSWITH 'Target')")).firstMatch
        print("REVIEW: step hours field = \(sh.label) value \(sh.value ?? "")")
        if (sh.value as? String) != "1" { replaceText(sh, with: "1") }
        snap("13b-billable-25h-step1")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("13c-billable-saved")
        // Goal 4: turn Acme rebrand into a list of its 8 deliverables
        let acmeOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Goal, One-Time'")).element(boundBy: 1)
        acmeOpts.tap()
        snap("13d-acme-options")
        app.buttons["List"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("13e-acme-list-picked")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("13f-acme-as-list")
        print(app.debugDescription)
    }

    func test14_goal4_acmeList() {
        app.launch()
        finishTour()
        openCard("Clients")
        let acmeOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Goal, One-Time'")).element(boundBy: 1)
        acmeOpts.tap()
        app.buttons["List"].tap()
        let change = app.buttons["Change Type"]
        if change.waitForExistence(timeout: 2) { change.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("14a-after-change-type")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("14b-acme-list")
        let addItem = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add item'")).firstMatch
        let addItemField = app.textFields.matching(NSPredicate(format: "label CONTAINS[c] 'Add item' OR placeholderValue CONTAINS[c] 'Add Item'")).firstMatch
        if addItem.exists && addItem.isHittable { addItem.tap() } else if addItemField.exists { addItemField.tap() }
        dismissKeyboardTip()
        snap("14c-add-item-focused")
        let f = app.textFields.matching(NSPredicate(format: "label CONTAINS[c] 'Add item' OR placeholderValue CONTAINS[c] 'Add Item'")).firstMatch
        typeLines(["Homepage copy", "Tagline", "About page", "Product pages", "Email welcome series", "Social bios", "Brand voice guide", "Press release"], into: f)
        snap("14d-items-typed")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 0.6)
        snap("14e-items-done")
        print(app.debugDescription)
    }

    func focusedField() -> XCUIElement {
        app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
    }

    func test15_goal5_logWednesday() {
        app.launch()
        finishTour()
        openCard("Novel")
        nth(app.buttons.matching(identifier: "plus").matching(NSPredicate(format: "label == 'Type an amount'")), 0).tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("15a-novel-type-amount")
        let f = focusedField()
        print("REVIEW: focused field label=\(f.label) ph=\(f.placeholderValue ?? "")")
        f.typeText("1250")
        snap("15b-novel-1250-typed")
        let ok = app.buttons.matching(NSPredicate(format: "identifier == 'checkmark' OR label CONTAINS 'Add 1250' OR label CONTAINS 'Add 1,250'")).firstMatch
        print("REVIEW: ok button = \(ok.exists ? ok.label : "none")")
        if ok.exists && ok.isHittable { ok.tap() } else { app.buttons["keyboard.chevron.compact.down"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15c-novel-logged")
        app.buttons["Close Novel"].firstMatch.tap()
        openCard("Clients")
        nth(app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")), 0).tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("15d-billable-type-amount")
        print(app.debugDescription)
    }

    /// Types digits one at a time, at a person's pace.
    func typeSlowly(_ text: String, into f: XCUIElement) {
        for ch in text { f.typeText(String(ch)); Thread.sleep(forTimeInterval: 0.25) }
    }

    func test16_goal5_logWednesdayAgain() {
        app.launch()
        finishTour()
        openCard("Novel")
        app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        let amt = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Amount'")).firstMatch
        amt.tap()
        Thread.sleep(forTimeInterval: 0.5)
        typeSlowly("1250", into: amt)
        snap("16a-novel-1250-typed")
        app.buttons["Add amount"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16b-novel-logged")
        app.buttons["Close Novel"].firstMatch.tap()
        openCard("Clients")
        app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        let h = app.textFields["Amount hours"]
        h.tap(); Thread.sleep(forTimeInterval: 0.4)
        typeSlowly("3", into: h)
        let m = app.textFields["Amount minutes"]
        m.tap(); Thread.sleep(forTimeInterval: 0.4)
        typeSlowly("30", into: m)
        snap("16c-billable-3h30-typed")
        app.buttons["Add amount"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16d-billable-logged")
        app.buttons["Complete Homepage copy"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Complete Tagline"].tap()
        Thread.sleep(forTimeInterval: 2.0)
        snap("16e-acme-2-checked")
        app.buttons["Fold Acme rebrand"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16f-acme-folded")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16g-main-closed")
    }

    func test17_goal6_shortWeek() {
        app.launch()
        finishTour()
        openCard("Clients")
        snap("17a-clients-before")
        nth(app.buttons.matching(identifier: "slider.horizontal.3"), 0).tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("17b-billable-editor")
        let th = app.textFields["Target hours"]
        replaceText(th, with: "20")
        snap("17c-billable-20-typed")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("17d-billable-20-saved")
        app.buttons["Close Clients"].firstMatch.tap()
        openCard("Novel")
        snap("17e-novel-before")
        app.buttons.matching(identifier: "slider.horizontal.3").firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("17f-novel-editor")
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        replaceText(step, with: "750")
        snap("17g-novel-step-750-typed")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("17h-novel-750-saved")
        app.buttons["Close all cards"].firstMatch.tap()
        snap("17i-main")
    }

    func test18_goal7_mistake() {
        app.launch()
        finishTour()
        openCard("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        app.buttons["Checkbox"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("18a-change-to-checkbox-prompt")
        let change = app.buttons["Change Type"]
        if change.waitForExistence(timeout: 2) { change.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("18b-after-change")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("18c-novel-as-checkbox")
        let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).firstMatch
        if undo.exists && undo.isHittable {
            print("REVIEW: undo = \(undo.label)")
            undo.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("18d-after-undo")
        } else {
            print("REVIEW: no Undo visible")
        }
        print(app.debugDescription)
    }

    func test19_goal7_getItBack() {
        app.launch()
        finishTour()
        openCard("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        app.buttons["Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("19a-goal-picked-again")
        let change = app.buttons["Change Type"]
        if change.waitForExistence(timeout: 1.5) { print("REVIEW: prompt again"); change.tap() }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("19b-novel-back-to-goal")
        print(app.debugDescription)
    }

    func test20_goal7_rebuild() {
        app.launch()
        finishTour()
        openCard("Novel")
        snap("20a-novel-empty-goal-after-relaunch")
        app.buttons["Goal unit: Quantity"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20b-unit-menu")
        let custom = app.buttons["Custom"]
        if custom.exists && custom.isHittable { custom.tap() } else { print("REVIEW: no Custom in unit menu") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("20c-custom-picked")
        let unit = app.textFields["Unit name, for example pages"]
        unit.tap(); Thread.sleep(forTimeInterval: 0.4)
        dismissKeyboardTip()
        unit.typeText("words")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        target.tap(); Thread.sleep(forTimeInterval: 0.4)
        typeSlowly("20000", into: target)
        snap("20d-words-20000-typed")
        app.buttons["Set"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20e-goal-set")
        let editGoal = app.buttons.matching(identifier: "slider.horizontal.3").firstMatch
        if !app.buttons["Save Goal"].exists { editGoal.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("20f-editor")
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.exists { replaceText(step, with: "750") }
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20g-step-750")
        app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        let amt = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Amount'")).firstMatch
        amt.tap(); Thread.sleep(forTimeInterval: 0.5)
        typeSlowly("1250", into: amt)
        app.buttons["Add amount"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20h-novel-rebuilt")
    }

    func logDay(_ tag: String, hours: Int, items: [String], invoice: Bool) {
        snap("\(tag)-main-open")
        openCard("Novel")
        app.buttons["Add 750"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(tag)-novel-750")
        app.buttons["Close Novel"].firstMatch.tap()
        openCard("Clients")
        for _ in 0..<hours { app.buttons["Add 60 minutes"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.5) }
        let expand = app.buttons.matching(NSPredicate(format: "identifier == 'Fold Acme rebrand' AND label == 'Expand list'")).firstMatch
        if expand.exists { expand.tap(); Thread.sleep(forTimeInterval: 0.6) }
        for it in items { app.buttons["Complete \(it)"].tap(); Thread.sleep(forTimeInterval: 1.5) }
        if invoice { app.buttons["Complete Send Acme invoice"].tap(); Thread.sleep(forTimeInterval: 1.0) }
        Thread.sleep(forTimeInterval: 1.0)
        snap("\(tag)-clients-logged")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("\(tag)-main-closed")
    }

    func test21_goal8_thuFri() {
        launch(on: "2026-12-03")
        finishTour()
        logDay("21a-thu", hours: 4, items: ["About page", "Product pages"], invoice: false)
        app.terminate()
        launch(on: "2026-12-04")
        finishTour()
        logDay("21b-fri", hours: 3, items: ["Email welcome series", "Social bios"], invoice: true)
        // Where's the week's total? Try the days drop-down.
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("21c-fri-week-dropdown")
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goals'")).firstMatch
        if goals.exists { goals.tap(); Thread.sleep(forTimeInterval: 0.8); snap("21d-fri-dropdown-goals") }
        print(app.debugDescription)
    }

    func test22_goal9_monday() {
        launch(on: "2026-12-07")
        finishTour()
        Thread.sleep(forTimeInterval: 1.5)
        snap("22a-mon-first-open")
        app.swipeUp()
        snap("22b-mon-first-open-scrolled")
    }

    func test23_goal9_bring_and_goal10() {
        launch(on: "2026-12-07")
        finishTour()
        Thread.sleep(forTimeInterval: 1.5)
        let review = app.staticTexts["Last Week"]
        if review.exists {
            app.buttons["Carried Over"].tap(); Thread.sleep(forTimeInterval: 0.6); snap("23a-review-carried")
            app.buttons.matching(NSPredicate(format: "label == 'Done'")).element(boundBy: 1).tap(); Thread.sleep(forTimeInterval: 0.6); snap("23b-review-done")
            app.buttons["Left Behind"].tap(); Thread.sleep(forTimeInterval: 0.6)
            app.buttons["Bring Acme rebrand to this week"].tap(); Thread.sleep(forTimeInterval: 1.0)
            snap("23c-review-acme-brought")
            app.buttons.matching(identifier: "checkmark").firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.8)
        } else { print("REVIEW: no Last Week sheet on relaunch") }
        openCard("Clients"); snap("23d-mon-clients")
        app.buttons["Close Clients"].firstMatch.tap()
        openCard("Novel"); snap("23e-mon-novel")
        app.buttons["Close all cards"].firstMatch.tap()
        // Billable: go back to last week and make it Repeating
        app.buttons["Previous week"].tap(); Thread.sleep(forTimeInterval: 1.0)
        openCard("Clients"); snap("23f-lastweek-clients")
        let bOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Goal'")).firstMatch
        bOpts.tap(); Thread.sleep(forTimeInterval: 0.6)
        snap("23g-lastweek-billable-options")
        app.buttons["Repeating"].tap(); Thread.sleep(forTimeInterval: 1.0)
        snap("23h-repeating-picked")
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("23i-after-repeating")
        let tw = app.buttons["This Week"]
        if tw.exists && tw.isHittable { tw.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        openCard("Clients"); snap("23j-thisweek-clients")
        // Goal 10: count taps from opening the app to logging a session
        app.terminate()
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("23k-open-app")
        openCard("Novel")           // tap 1
        snap("23l-tap1-novel-open")
        app.buttons["Add 750"].firstMatch.tap()  // tap 2
        Thread.sleep(forTimeInterval: 0.6)
        snap("23m-tap2-logged")
    }

    func test24_goal9_bringAcme() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("24a-dropdown")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
        if lw.exists { lw.tap(); Thread.sleep(forTimeInterval: 1.0) } else { print("REVIEW: no Last Week button in dropdown") }
        snap("24b-last-week-review")
        let bring = app.buttons["Bring Acme rebrand to this week"]
        if bring.exists { bring.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("24c-acme-brought")
        for _ in 0..<2 {
            let ok = app.buttons["OK"]; if ok.exists && ok.isHittable { ok.tap() }
            let c = app.buttons.matching(identifier: "checkmark").firstMatch; if c.exists && c.isHittable { c.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        if app.buttons["Week days"].exists && app.otherElements["Week drop-down"].exists { app.buttons["Week days"].tap() }
        openCard("Clients")
        let expand = app.buttons.matching(NSPredicate(format: "identifier == 'Fold Acme rebrand' AND label == 'Expand list'")).firstMatch
        if expand.exists { expand.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("24d-mon-clients-with-acme")
    }
}
