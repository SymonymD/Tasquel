import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-zoe-1201"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2027-01-13")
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

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Skim the tour: flick through a few pages quickly.
        for i in 1...6 {
            let next = app.buttons["Next"].firstMatch
            if next.exists && next.isHittable { next.tap() } else { app.swipeLeft() }
            Thread.sleep(forTimeInterval: 0.6)
            snap("00a-tour-\(i)")
        }
        dismissTour()
        snap("00b-after-first-look")
    }
    /// Taps the first element (button, cell, static text) whose label contains `text`.
    @discardableResult
    func tapContaining(_ text: String, timeout: TimeInterval = 3) -> Bool {
        let pred = NSPredicate(format: "label CONTAINS[c] %@", text)
        for q in [app.buttons, app.cells, app.staticTexts, app.otherElements] {
            let e = q.matching(pred).firstMatch
            if e.waitForExistence(timeout: timeout) && e.isHittable { e.tap(); return true }
        }
        print("REVIEW: nothing hittable containing '\(text)'")
        return false
    }

    func test01_lookLikeMine() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        snap("01a-settings")
        app.swipeUp()
        snap("01b-settings-scrolled")
        app.swipeUp()
        snap("01c-settings-scrolled-more")
        app.swipeDown(); app.swipeDown()
        if tapContaining("Appearance") {
            snap("01d-appearance")
            app.swipeUp()
            snap("01e-appearance-scrolled")
            app.swipeUp()
            snap("01f-appearance-scrolled-more")
        }
    }
    func closeSettings() {
        // The check mark at the top right of Settings.
        let done = app.buttons.matching(NSPredicate(format: "label IN %@", ["Done", "Close", "checkmark"])).firstMatch
        if done.waitForExistence(timeout: 2) && done.isHittable { done.tap() } else {
            let nb = app.navigationBars.buttons.element(boundBy: app.navigationBars.buttons.count - 1)
            if nb.exists { nb.tap() }
        }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test02_themes() {
        app.launch()
        dismissTour()
        for theme in ["Seasonal", "Retro", "Dark"] {
            tapButton("Settings")
            snap("02-settings-before-\(theme)")
            tapContaining(theme)
            allowSystemAlert("OK")
            Thread.sleep(forTimeInterval: 1)
            snap("02a-settings-\(theme)")
            closeSettings()
            allowSystemAlert("OK")
            snap("02b-main-\(theme)")
            XCUIDevice.shared.press(.home)
            Thread.sleep(forTimeInterval: 1.5)
            try? XCUIScreen.main.screenshot().pngRepresentation
                .write(to: URL(fileURLWithPath: "\(shotDir)/02c-home-\(theme).png"))
            app.activate()
            Thread.sleep(forTimeInterval: 1)
        }
        // Look at Edit mode for icons/colors on cards.
        tapButton("Edit")
        snap("02d-edit-mode")
    }
    func test03_categoriesLook() {
        app.launch()
        dismissTour()
        // Settle on Seasonal: the coziest, closest to my sage/earthy home screen.
        tapButton("Settings")
        tapContaining("Seasonal")
        allowSystemAlert("OK")
        closeSettings()
        allowSystemAlert("OK")
        // Try a long-press on a card, like a Notion page's ••• menu.
        let study = app.buttons["Open Study, no tasks yet"].firstMatch
        if study.waitForExistence(timeout: 3) {
            study.press(forDuration: 1.2)
            snap("03a-longpress-study")
            app.tap() // dismiss whatever came up
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Edit")
        // Tap the card's name in edit mode, like renaming a page.
        let studyText = app.staticTexts["Study"].firstMatch
        if studyText.waitForExistence(timeout: 2) { studyText.tap() }
        snap("03b-edit-tap-study")
        tapButton("Add Category")
        snap("03c-add-category")
    }
    /// Taps the middle of an element by coordinate (for when its frame is covered in the tree).
    func coordTap(_ e: XCUIElement) {
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func test04_addCategoryForm() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"].firstMatch
        _ = add.waitForExistence(timeout: 3)
        print("REVIEW: Add Category hittable=\(add.isHittable) frame=\(add.frame)")
        coordTap(add)
        snap("04a-add-category-form")
    }
    func test05_createCategoryForm() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        coordTap(app.buttons["Add Category"].firstMatch)
        Thread.sleep(forTimeInterval: 1)
        app.swipeUp()
        snap("05a-saved-categories-scrolled")
        app.swipeDown()
        tapContaining("Create New Category")
        snap("05b-create-form")
    }
    func keyboardTip() {
        let c = app.buttons["Continue"].firstMatch
        if c.waitForExistence(timeout: 1) && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func test06_iconPicker() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        coordTap(app.buttons["Add Category"].firstMatch)
        tapContaining("Create New Category")
        keyboardTip()
        tapButton("Icon: Folder")
        snap("06a-icon-picker")
        let labels = app.buttons.allElementsBoundByIndex.prefix(120).map { $0.label }
        print("REVIEW: picker buttons: \(labels)")
        app.swipeUp()
        snap("06b-icon-picker-scrolled")
    }
    /// The form's own "Add Category" button (not the bottom bar's).
    func formAddCategory() -> XCUIElement? {
        let all = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
        return all.first { $0.frame.minY < 700 && $0.isEnabled }
    }

    func test07_createCategories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        coordTap(app.buttons["Add Category"].firstMatch)
        tapContaining("Create New Category")
        keyboardTip()
        // BIO 340 with the leaf-ish Nature icon.
        tapButton("Icon: Folder")
        tapButton("Nature")
        let name = app.textFields["Category name"].firstMatch
        if name.waitForExistence(timeout: 2) { name.tap(); name.typeText("BIO 340") }
        snap("07a-bio-typed")
        if let b = formAddCategory() { b.tap() } else { print("REVIEW: no enabled form Add Category") }
        snap("07b-bio-added")
        // CHEM 310: try an emoji, the way my Notion pages have emoji icons.
        if !app.textFields["Category name"].exists { tapContaining("Create New Category") }
        keyboardTip()
        let iconBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if iconBtn.waitForExistence(timeout: 2) { iconBtn.tap() }
        tapContaining("Choose Emoji")
        snap("07c-emoji-picker")
    }
    func addCategoryWithEmoji(_ name: String, emoji: String, shot: String) {
        if !app.textFields["Category name"].exists { tapContaining("Create New Category") }
        keyboardTip()
        let iconBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if iconBtn.waitForExistence(timeout: 2) { iconBtn.tap() }
        tapContaining("Choose Emoji")
        Thread.sleep(forTimeInterval: 1)
        app.typeText(emoji)
        snap("\(shot)-emoji-typed")
        // If the emoji sheet is still up, look for a way to confirm it.
        if app.staticTexts["Emoji Icon"].exists {
            for l in ["Done", "Use", "Save", "checkmark"] {
                let b = app.buttons[l].firstMatch
                if b.exists && b.isHittable { b.tap(); break }
            }
        }
        snap("\(shot)-after-emoji")
        let field = app.textFields["Category name"].firstMatch
        if field.waitForExistence(timeout: 2) { field.tap(); field.typeText(name) }
        if let b = formAddCategory() { b.tap() } else { print("REVIEW: no enabled form Add Category for \(name)") }
        snap("\(shot)-added")
    }

    func test08_moreCategories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        coordTap(app.buttons["Add Category"].firstMatch)
        addCategoryWithEmoji("CHEM 310", emoji: "🧪", shot: "08a-chem")
        addCategoryWithEmoji("Lab", emoji: "🔬", shot: "08b-lab")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("08c-main-after-adding")
    }
    func test09_tidyCategories() {
        app.launch()
        dismissTour()
        snap("09a-main-start")
        tapButton("Edit")
        tapButton("Delete Fitness")
        snap("09b-after-delete-fitness")
        // Confirm if asked.
        for l in ["Delete", "Delete Category", "Remove"] {
            let b = app.buttons[l].firstMatch
            if b.waitForExistence(timeout: 1) && b.isHittable { b.tap(); break }
        }
        for c in ["Appointments", "Study", "Errands"] {
            if tapButton("Delete \(c)") {
                for l in ["Delete", "Delete Category", "Remove"] {
                    let b = app.buttons[l].firstMatch
                    if b.waitForExistence(timeout: 1) && b.isHittable { b.tap(); break }
                }
            }
        }
        snap("09c-after-deletes")
        // Fix BIO 340's plain folder icon: try the saved-categories editor.
        coordTap(app.buttons["Add Category"].firstMatch)
        Thread.sleep(forTimeInterval: 1)
        tapButton("Edit Saved Categories")
        snap("09d-edit-saved")
        tapContaining("BIO 340")
        snap("09e-tap-bio-in-saved")
    }
    func test10_bioIconAndOpenCard() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        coordTap(app.buttons["Add Category"].firstMatch)
        Thread.sleep(forTimeInterval: 1)
        tapButton("Edit Saved Categories")
        app.swipeUp()
        snap("10a-saved-scrolled")
        let bioIcon = app.buttons["Icon: Folder"].firstMatch
        if bioIcon.waitForExistence(timeout: 2) && bioIcon.isHittable {
            bioIcon.tap()
            tapContaining("Choose Emoji")
            Thread.sleep(forTimeInterval: 1)
            app.typeText("🧬")
            snap("10b-bio-emoji")
        } else { print("REVIEW: BIO icon button not hittable") }
        tapButton("Done Editing Saved Categories")
        app.buttons.matching(identifier: "checkmark").firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Done Editing")
        snap("10c-main")
        // Open CHEM 310 to see how adding works.
        let chem = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open CHEM 310'")).firstMatch
        if chem.waitForExistence(timeout: 2) { chem.tap() }
        snap("10d-chem-open")
    }
    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no card \(name)") }
    }

    func test11_firstAssignment() {
        app.launch()
        dismissTour()
        openCard("CHEM 310")
        tapContaining("Add Task")
        keyboardTip()
        snap("11a-add-task-field")
        app.typeText("CHEM problem set every Tuesday")
        Thread.sleep(forTimeInterval: 1)
        snap("11b-typed")
        let btns = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        print("REVIEW: buttons while typing: \(btns)")
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("11c-after-return")
    }
    /// Adds a task the way I'd type it: open the card, Add Task, type, return.
    func addTask(_ text: String, to card: String, shot: String) {
        if !app.buttons["Close \(card)"].exists { openCard(card) }
        if !tapContaining("Add Task") { print("REVIEW: no Add Task in \(card)") }
        keyboardTip()
        app.typeText(text)
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(shot)-typed")
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("\(shot)-result")
        let back = app.buttons["Moved Back to This Week"].firstMatch
        if back.exists && back.isHittable { back.tap(); Thread.sleep(forTimeInterval: 1) }
        let ok = app.buttons["OK"].firstMatch
        if ok.exists && ok.isHittable { ok.tap(); Thread.sleep(forTimeInterval: 1) }
        let close = app.buttons["Close \(card)"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func test12_assignments() {
        app.launch()
        dismissTour()
        snap("12a-start")
        addTask("Read ch. 7-8 by Monday", to: "CHEM 310", shot: "12b-read")
        addTask("Lab report 3 due Fri", to: "Lab", shot: "12c-labreport")
        addTask("BIO 340 exam Jan 29", to: "BIO 340", shot: "12d-exam")
        addTask("Work Sat and Sun 7-1", to: "Work", shot: "12e-work")
        snap("12f-main-after")
        tapButton("Open all cards")
        snap("12g-all-open")
        app.swipeUp()
        snap("12h-all-open-scrolled")
    }
    func closeAllOpenCards() {
        let c = app.buttons["Close all cards"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func test13_fixExamAndWork() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        snap("13a-start")
        openCard("BIO 340")
        snap("13b-bio-open")
        if tapButton("Set Date", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("13c-bio-set-date") }
        let closeBio = app.buttons["Close BIO 340"].firstMatch
        if closeBio.exists && closeBio.isHittable { closeBio.tap() }
        openCard("Work")
        snap("13d-work-open")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("13e-work-task-options")
    }
    func test14_examDateWorkDays() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        openCard("BIO 340")
        let sd = app.buttons["Set date to Friday, January 29"].firstMatch
        if sd.waitForExistence(timeout: 2) { coordTap(sd); Thread.sleep(forTimeInterval: 1) }
        snap("14a-exam-date-set")
        let closeBio = app.buttons["Close BIO 340"].firstMatch
        if closeBio.exists && closeBio.isHittable { closeBio.tap() }
        openCard("Work")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Repeating")
        tapButton("Saturday")
        tapButton("Sunday")
        snap("14b-work-repeating-sat-sun")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("14c-work-after")
        // Tap the title to edit it, like clicking into a Notion block.
        let t = app.staticTexts["Work Sat and Sun 7-1"].firstMatch
        if t.exists && t.isHittable { t.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("14d-work-title-tap")
    }
    /// The options button on the same row as a task's title.
    func optionsButton(forTask title: String) -> XCUIElement? {
        let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        guard t.waitForExistence(timeout: 2) else { print("REVIEW: no task titled \(title)"); return nil }
        let y = t.frame.midY
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        return all.min { abs($0.frame.midY - y) < abs($1.frame.midY - y) }
    }

    func goHomeWeek() {
        let h = app.buttons["Bar Back to This Week"].firstMatch
        if h.exists && h.isHittable { h.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test15_fixExamAndWork() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        snap("15a-this-week-after-exam-move")
        tapButton("Next week"); tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("BIO 340")
        if let o = optionsButton(forTask: "BIO 340 exam") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("15b-exam-options-before")
        tapButton("One-Time")
        snap("15c-exam-one-time")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("15d-exam-fixed")
        goHomeWeek()
        closeAllOpenCards()
        openCard("Work")
        if let o = optionsButton(forTask: "Work Sat and Sun") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Repeating")
        tapButton("Saturday")
        snap("15e-work-sat")
        tapButton("Sunday")
        snap("15f-work-sat-then-sun")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("15g-work-after")
    }
    func clearAndType(_ field: XCUIElement, _ text: String) {
        let cur = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: cur.count + 5))
        field.typeText(text)
    }

    func test16_workShiftsAndExamDay() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        openCard("Work")
        tapContaining("Add Task")
        keyboardTip()
        app.typeText("Barista shift 7-1 every Saturday")
        snap("16a-sat-typed")
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("16b-sat-result")
        let back = app.buttons["Moved Back to This Week"].firstMatch
        if back.exists && back.isHittable { back.tap(); Thread.sleep(forTimeInterval: 1) }
        // Rename the first one.
        let t = app.staticTexts["Work Sat and Sun 7-1"].firstMatch
        if t.waitForExistence(timeout: 2) && t.isHittable {
            t.tap(); Thread.sleep(forTimeInterval: 0.8)
            let f = app.textFields.matching(NSPredicate(format: "value BEGINSWITH 'Work Sat'")).firstMatch
            let tv = app.textViews.matching(NSPredicate(format: "value BEGINSWITH 'Work Sat'")).firstMatch
            let field = f.exists ? f : tv
            if field.exists { clearAndType(field, "Barista shift 7-1"); app.typeText("\n") } else { print("REVIEW: no edit field for the Work title") }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("16c-work-renamed")
        // The exam's stray "Sun": try clearing the day.
        tapButton("Next week"); tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("BIO 340")
        if let o = optionsButton(forTask: "BIO 340 exam") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Any day")
        snap("16d-exam-any-day")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("16e-exam-after-any")
    }
    func test17_renameAndExamDay() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        openCard("Work")
        let t = app.staticTexts["Work Sat and Sun 7-1"].firstMatch
        if t.waitForExistence(timeout: 2) && t.isHittable {
            t.tap(); Thread.sleep(forTimeInterval: 1)
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 25))
            app.typeText("Barista shift 7-1\n")
        }
        Thread.sleep(forTimeInterval: 1)
        snap("17a-work-renamed")
        // The exam's stray "Sun": try clearing the day.
        tapButton("Next week"); tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("BIO 340")
        if let o = optionsButton(forTask: "BIO 340 exam") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Any day")
        snap("17b-exam-any-day")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("17c-exam-after-any")
    }
    func test18_examFriAndSundayReset() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        tapButton("Next week"); tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("BIO 340")
        if let o = optionsButton(forTask: "BIO 340 exam") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Friday")
        snap("18a-exam-friday")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("18b-exam-friday-set")
        goHomeWeek()
        closeAllOpenCards()
        // A home for my Sunday Reset.
        tapButton("Edit")
        coordTap(app.buttons["Add Category"].firstMatch)
        addCategoryWithEmoji("Life", emoji: "🌿", shot: "18c-life")
        app.buttons.matching(identifier: "checkmark").firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Done Editing")
        openCard("Life")
        tapContaining("Add Task")
        keyboardTip()
        app.typeText("Sunday Reset every Sunday")
        snap("18d-reset-typed")
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("18e-reset-result")
        let back = app.buttons["Moved Back to This Week"].firstMatch
        if back.exists && back.isHittable { back.tap(); Thread.sleep(forTimeInterval: 1) }
        if let o = optionsButton(forTask: "Sunday Reset") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("List")
        snap("18f-reset-as-list")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("18g-reset-list-row")
    }
    func test19_resetItemsAndMoveMenu() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        openCard("Life")
        snap("19a-life-open")
        if tapContaining("Add Item") {
            keyboardTip()
            Thread.sleep(forTimeInterval: 0.5)
            for line in ["laundry", "meal prep", "clean desk", "water plants", "plan the week", "skincare restock"] {
                app.typeText(line + "\n")
                Thread.sleep(forTimeInterval: 0.6)
            }
        }
        snap("19b-reset-items")
        let kb = app.buttons["Done"].firstMatch
        if kb.exists && kb.isHittable { kb.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("19c-reset-done")
        closeAllOpenCards()
        // Goal 5: move "Read ch. 7-8" from CHEM to BIO 340. Try a long-press first.
        openCard("CHEM 310")
        let r = app.staticTexts["Read ch. 7-8"].firstMatch
        if r.waitForExistence(timeout: 2) { r.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 0.8) }
        snap("19d-longpress-read")
    }
    func test20_moveTask() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        openCard("CHEM 310")
        // Try 2: the card's pencil.
        tapButton("Edit CHEM 310")
        Thread.sleep(forTimeInterval: 0.8)
        snap("20a-chem-edit-mode")
        let labels = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        print("REVIEW: card edit buttons: \(labels)")
        // Look for a Move option on the task.
        if tapContaining("Move", timeout: 1) { Thread.sleep(forTimeInterval: 0.8); snap("20b-move-option") }
    }
    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    func test21_dragTask() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        openCard("CHEM 310")
        tapButton("Edit CHEM 310")
        Thread.sleep(forTimeInterval: 0.8)
        // Try 3: drag the ≡ handle of "Read ch. 7-8" onto the BIO 340 card.
        let r = app.staticTexts.matching(NSPredicate(format: "label == 'Read ch. 7-8' OR value == 'Read ch. 7-8'")).firstMatch
        let y = r.exists ? r.frame.midY : 389
        print("REVIEW: read row y=\(y)")
        pt(349, y).press(forDuration: 1.0, thenDragTo: pt(295, 200), withVelocity: .slow, thenHoldForDuration: 1.0)
        Thread.sleep(forTimeInterval: 1)
        snap("21a-after-handle-drag")
        let bio = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open BIO 340'")).firstMatch
        print("REVIEW: BIO card after handle drag: \(bio.exists ? bio.label : "none")")
        if bio.exists && bio.label.contains("no tasks") {
            tapButton("Done editing CHEM 310")
            Thread.sleep(forTimeInterval: 0.8)
            let t = app.staticTexts["Read ch. 7-8"].firstMatch
            if t.exists {
                t.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1.0, thenDragTo: pt(295, 200), withVelocity: .slow, thenHoldForDuration: 1.0)
                Thread.sleep(forTimeInterval: 1)
            }
            snap("21b-after-title-drag")
            print("REVIEW: BIO card after title drag: \(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open BIO 340'")).firstMatch.label)")
        }
    }
    func test22_helpMove() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        tapButton("Settings")
        app.swipeUp()
        tapContaining("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
        snap("22a-help")
        for i in 1...6 {
            app.swipeUp()
            snap("22b-help-\(i)")
        }
    }
    func test23_helpTabs() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        tapButton("Settings")
        app.swipeUp()
        tapContaining("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
        for tab in ["Tasks", "Cards"] {
            tapButton(tab)
            Thread.sleep(forTimeInterval: 0.8)
            snap("23-help-\(tab)-0")
            for i in 1...3 { app.swipeUp(); snap("23-help-\(tab)-\(i)") }
            for _ in 1...3 { app.swipeDown() }
        }
    }
    func confirmDelete() {
        for l in ["Delete", "Delete Task", "Delete Category", "Remove"] {
            let b = app.buttons[l].firstMatch
            if b.waitForExistence(timeout: 1) && b.isHittable { b.tap(); return }
        }
    }

    func test24_retypeAndSearch() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        // Goal 5 workaround: delete from CHEM, retype under BIO 340 / Lab.
        openCard("CHEM 310")
        tapButton("Edit CHEM 310")
        tapButton("Delete Read ch. 7-8")
        snap("24a-delete-read")
        confirmDelete()
        tapButton("Delete Lab report 3")
        confirmDelete()
        tapButton("Done editing CHEM 310")
        snap("24b-chem-after-deletes")
        closeAllOpenCards()
        addTask("Read ch. 7-8 by Monday", to: "BIO 340", shot: "24c-read-bio")
        closeAllOpenCards()
        addTask("Lab report 3 due Fri", to: "Lab", shot: "24d-lab")
        closeAllOpenCards()
        snap("24e-main")
        // Goal 6: search for "lab report". Try 1: pull down, like iOS search.
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.8)
        snap("24f-pull-down")
        // Try 2: the logo button top-left.
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 0.8)
        snap("24g-logo")
        // Try 3: the day strip's drop-down.
        let dd = app.images["Go Down"].firstMatch
        if dd.exists { dd.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("24h-dropdown")
    }
    func test25_makeItMine() {
        app.launch()
        dismissTour()
        closeAllOpenCards()
        // Card order: drag Work from first to after Lab.
        pt(106, 205).press(forDuration: 1.0, thenDragTo: pt(300, 350), withVelocity: .slow, thenHoldForDuration: 0.8)
        Thread.sleep(forTimeInterval: 1)
        snap("25a-after-drag-work")
        // The Later tab, to see the exam.
        let dd = app.images["Go Down"].firstMatch
        if dd.exists { dd.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Later")
        Thread.sleep(forTimeInterval: 0.8)
        snap("25b-later-tab")
        let up = app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'chevron.up'")).firstMatch
        if up.exists { up.tap() } else { pt(200, 700).tap() }
        Thread.sleep(forTimeInterval: 0.8)
        // Make the exam stand out: emoji in its title, and pin it.
        tapButton("Next week"); tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("BIO 340")
        let t = app.staticTexts["BIO 340 exam"].firstMatch
        if t.waitForExistence(timeout: 2) && t.isHittable {
            t.tap(); Thread.sleep(forTimeInterval: 1)
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20))
            app.typeText("🚨 BIO 340 EXAM\n")
            Thread.sleep(forTimeInterval: 1)
        }
        tapButton("Edit BIO 340")
        snap("25c-bio-edit")
        tapContaining("Pin 🚨")
        Thread.sleep(forTimeInterval: 0.6)
        let de = app.buttons["Done editing BIO 340"].firstMatch
        if de.exists { coordTap(de) }
        Thread.sleep(forTimeInterval: 0.8)
        snap("25d-exam-standout")
        closeAllOpenCards()
        snap("25e-exam-week-closed")
        goHomeWeek()
        snap("25f-home")
    }
    func complete(_ title: String) {
        let b = app.buttons["Complete \(title)"].firstMatch
        if b.waitForExistence(timeout: 2) {
            if !b.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            if b.isHittable { b.tap() } else { coordTap(b) }
            Thread.sleep(forTimeInterval: 0.6)
        } else { print("REVIEW: no Complete \(title)") }
    }

    func test26_sundayJan17() {
        launch(on: "2027-01-17")
        dismissTour()
        snap("26a-sunday-open")
        closeAllOpenCards()
        openCard("Lab")
        complete("Lab report 3")
        closeAllOpenCards()
        openCard("Work")
        let shifts = app.buttons.matching(identifier: "Complete Barista shift 7-1").allElementsBoundByIndex
        print("REVIEW: shifts \(shifts.count)")
        complete("Barista shift 7-1"); complete("Barista shift 7-1")
        snap("26b-work-done")
        closeAllOpenCards()
        openCard("Life")
        let fold = app.buttons["Fold Sunday Reset"].firstMatch
        if fold.exists && (fold.label != "Collapse list") { fold.tap(); Thread.sleep(forTimeInterval: 0.6) }
        for item in ["laundry", "meal prep", "clean desk", "water plants"] { complete(item) }
        snap("26c-reset-4-of-6")
        closeAllOpenCards()
        snap("26d-sunday-end")
    }

    func test27_mondayJan18() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        snap("27a-monday-open")
        dismissTour()
        snap("27b-monday-main")
        closeAllOpenCards()
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("27c-all-open")
        app.swipeUp()
        snap("27d-all-open-scrolled")
        app.swipeUp()
        snap("27e-all-open-scrolled2")
    }
    func test28_mondayLook() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        for tab in ["Left", "Done", "Goals"] {
            if tapButton(tab, timeout: 2) { Thread.sleep(forTimeInterval: 0.6); snap("28a-lastweek-\(tab)") }
        }
        let ck = app.buttons.matching(identifier: "checkmark").firstMatch
        if ck.exists { ck.tap(); Thread.sleep(forTimeInterval: 1) }
        closeAllOpenCards()
        snap("28b-monday-main")
        openCard("Life")
        let fold = app.buttons["Fold Sunday Reset"].firstMatch
        if fold.exists && fold.label != "Collapse list" { fold.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("28c-life-reset")
        closeAllOpenCards()
        openCard("CHEM 310")
        snap("28d-chem")
        closeAllOpenCards()
        let dd = app.images["Go Down"].firstMatch
        if dd.exists { dd.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("28e-dates-tab")
        tapButton("Later")
        snap("28f-later-tab")
        tapButton("Carry Over")
        snap("28g-carry-tab")
    }
    func test29_freshReset() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("Life")
        // Try 1: the task's options, for an "uncheck"/"fresh" choice.
        if let o = optionsButton(forTask: "Sunday Reset") { o.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("29a-reset-options")
        let labels = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.lowercased().contains("check") || $0.lowercased().contains("reset") || $0.lowercased().contains("fresh") }
        print("REVIEW: reset-ish buttons: \(labels)")
        tapButton("Done")
        // Try 2: long-press the list's title.
        let t = app.staticTexts["Sunday Reset"].firstMatch
        if t.exists { t.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 0.8) }
        snap("29b-reset-longpress")
        // Try 3: tapping the list's own circle (complete all?) then again.
        complete("Sunday Reset")
        snap("29c-reset-complete-tap")
        complete("Sunday Reset")
        snap("29d-reset-complete-tap-again")
    }
    func test30_uncheckAndPlan() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1)
        closeAllOpenCards()
        openCard("Life")
        let m = app.buttons["Mark Sunday Reset incomplete"].firstMatch
        if m.waitForExistence(timeout: 2) { m.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("30a-reset-marked-incomplete")
        closeAllOpenCards()
        // Plan the week: one more study task.
        addTask("Office hours Thu", to: "BIO 340", shot: "30b-officehours")
        closeAllOpenCards()
        snap("30c-week-planned")
    }

    func test31_examDay() {
        launch(on: "2027-01-29")
        Thread.sleep(forTimeInterval: 1.5)
        snap("31a-jan29-open")
        for tab in ["Done", "Carried", "Left", "Goals"] {
            if tapButton(tab, timeout: 1) { Thread.sleep(forTimeInterval: 0.6); snap("31b-lastweek-\(tab)") }
        }
        let ck = app.buttons.matching(identifier: "checkmark").firstMatch
        if ck.exists && ck.isHittable { ck.tap(); Thread.sleep(forTimeInterval: 1) }
        closeAllOpenCards()
        snap("31c-jan29-main")
        openCard("BIO 340")
        snap("31d-bio-exam-day")
        closeAllOpenCards()
        let dd = app.images["Go Down"].firstMatch
        if dd.exists { dd.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("31e-dropdown-dates")
        if tapButton("Last Week", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("31f-last-week-again") }
    }
}
