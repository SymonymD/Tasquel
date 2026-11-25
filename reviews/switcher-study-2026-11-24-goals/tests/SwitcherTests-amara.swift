import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-amara-goals3"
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

    /// Skim the tour, then look at the main screen and one card.
    func test01_lookAround() {
        app.launch()
        for i in 1...6 {
            snap("01a-tour-\(i)")
            let next = app.buttons["Next"]
            if next.exists { next.tap(); continue }
            // last page: tap whatever the big bottom button is
            let buttons = app.buttons.allElementsBoundByIndex.filter { $0.frame.minY > 700 && $0.frame.width > 200 }
            if let b = buttons.first { b.tap() }
            break
        }
        snap("01b-main")
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        snap("01c-work-open")
    }

    /// Goal 1, look first: the card's edit sheet, the Add task row, the bottom Edit.
    func test02_setupLook() {
        app.launch()
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        let editWork = app.buttons["Edit Work"]
        if editWork.waitForExistence(timeout: 3) { editWork.tap() }
        snap("02a-edit-work-sheet")
        for name in ["Cancel", "Done", "Close"] where app.buttons[name].exists { app.buttons[name].firstMatch.tap(); break }
        snap("02b-after-closing-sheet")
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 3) { add.tap() }
        snap("02c-add-task")
        app.buttons["Edit"].firstMatch.tap()
        snap("02d-bottom-edit")
    }

    /// Goal 1: rename Work to Clients, then look at Add task.
    func test03_renameAndAdd() {
        app.launch()
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        let editWork = app.buttons["Edit Work"]
        if editWork.waitForExistence(timeout: 3) { editWork.tap() }
        let name = app.textFields["Category name"]
        if name.waitForExistence(timeout: 3) {
            name.tap()
            if let v = name.value as? String, !v.isEmpty {
                name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2))
            }
            name.typeText("Clients")
            snap("03a-renamed-typing")
        }
        let done = app.buttons["Done editing Clients"].exists ? app.buttons["Done editing Clients"] : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Done editing'")).firstMatch
        if done.exists { done.tap() }
        snap("03b-renamed")
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 3) { add.tap() }
        snap("03c-add-task")
    }

    func openClients() {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Clients'")).firstMatch
        if card.waitForExistence(timeout: 4) { card.tap() }
        _ = app.buttons["Close Clients"].waitForExistence(timeout: 3)
    }

    /// Goal 2, phrase 1: type it and look for the sparkles.
    func test04_phrase1() {
        app.launch()
        openClients()
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 3) { add.tap() }
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        Thread.sleep(forTimeInterval: 1)
        field.tap()
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText("Northwind 15 hours a week")
        Thread.sleep(forTimeInterval: 1)
        snap("04a-phrase1-typed")
        let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'spark' OR identifier CONTAINS[c] 'spark' OR label CONTAINS[c] 'Smart'")).firstMatch
        print("REVIEW: sparkle exists \(sparkle.exists) label=\(sparkle.exists ? sparkle.label : "-")")
        if sparkle.exists {
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3)
            snap("04b-phrase1-sparkled")
        }
    }

    /// Types a phrase into Add Task and taps the sparkles. Snaps the result.
    func smartAdd(_ phrase: String, _ shot: String) {
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 3) { add.tap() }
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        Thread.sleep(forTimeInterval: 1)
        field.tap()
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText(phrase)
        Thread.sleep(forTimeInterval: 0.8)
        let sparkle = app.buttons["Smart Add"]
        if sparkle.waitForExistence(timeout: 3) { sparkle.tap() } else { print("REVIEW: no Smart Add for \(phrase)") }
        Thread.sleep(forTimeInterval: 3.5)
        snap(shot)
    }

    func saveGoalIfOpen() {
        let save = app.buttons["Save Goal"]
        if save.exists { save.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Goal 2, phrases 2 to 5.
    func test05_phrases2to5() {
        app.launch()
        openClients()
        snap("05a-clients-after-relaunch")
        saveGoalIfOpen()
        smartAdd("Lumen 10 hours a week", "05b-phrase2-lumen")
        saveGoalIfOpen()
        smartAdd("Admin no more than 4 hours this week", "05c-phrase3-admin")
        saveGoalIfOpen()
        smartAdd("Deep work 3 hours a day on weekdays", "05d-phrase4-deepwork")
        saveGoalIfOpen()
        smartAdd("Portfolio update 6 hours by Dec 18", "05e-phrase5-portfolio")
        saveGoalIfOpen()
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        snap("05f-all-five")
    }

    /// Goal 2, tidy up: set the portfolio date, look for a "no more than" option, rename Admin.
    func test06_tidyGoals() {
        app.launch()
        openClients()
        snap("06a-clients")
        let setDate = app.buttons["Set date to Friday, December 18"]
        print("REVIEW: set date button exists after relaunch: \(setDate.exists)")
        // Admin's goal editor: look at the unit menu
        let adminEdit = app.buttons.matching(identifier: "slider.horizontal.3").element(boundBy: 2)
        if adminEdit.exists { adminEdit.tap() }
        snap("06b-admin-editor")
        let unit = app.buttons["Goal unit: Time"].firstMatch
        if unit.exists { unit.tap() }
        snap("06c-unit-menu")
        // close the menu
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        Thread.sleep(forTimeInterval: 0.5)
        let cancel = app.buttons["Cancel editing goal"]
        if cancel.exists { cancel.tap() }
        // task options on Admin
        let opts = app.buttons["Task options: Goal, One-Time"]
        if opts.exists { opts.tap() }
        snap("06d-admin-task-options")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        Thread.sleep(forTimeInterval: 0.5)
        // tap the title to rename
        let title = app.staticTexts["Admin no more than"]
        if title.exists { title.tap() }
        snap("06e-admin-title-tapped")
    }

    func rename(_ old: String, to new: String) {
        let title = app.staticTexts[old]
        guard title.waitForExistence(timeout: 3) else { print("REVIEW: no title \(old)"); return }
        title.tap()
        let field = app.textFields["Task name"]
        guard field.waitForExistence(timeout: 3) else { return }
        Thread.sleep(forTimeInterval: 0.5)
        let v = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2))
        field.typeText(new + "\n")
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 2, tidy up: rename Admin and Portfolio, look for the date and at Type an amount.
    func test07_tidyAndLook() {
        app.launch()
        openClients()
        rename("Admin no more than", to: "Admin (max 4h)")
        rename("Portfolio update Dec 18", to: "Portfolio update")
        snap("07a-renamed")
        let opts = app.buttons["Task options: Goal, Carry Over"]
        if opts.exists { opts.tap() }
        let addDate = app.buttons["Add a date"]
        if addDate.waitForExistence(timeout: 3) { addDate.tap() }
        snap("07b-portfolio-add-date")
    }

    /// Goal 2: set the portfolio's last day. Goal 3: look at Type an amount.
    func test08_dateAndAmount() {
        app.launch()
        openClients()
        let opts = app.buttons["Task options: Goal, Carry Over"]
        if opts.exists { opts.tap() }
        let addDate = app.buttons["Add a date"]
        if addDate.waitForExistence(timeout: 3) { addDate.tap() }
        let d18 = app.buttons["Friday, December 18"]
        if d18.waitForExistence(timeout: 3) { d18.tap() }
        snap("08a-dec18-picked")
        let set = app.buttons["Set"]
        if set.exists { set.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("08b-after-set")
        let done = app.buttons["Done"]
        if done.exists { done.firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("08c-portfolio-dated")
        let plus = app.buttons.matching(identifier: "plus").matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: 0)
        if plus.exists { plus.tap() }
        snap("08d-type-amount-northwind")
    }

    /// Taps the n-th "Type an amount" (0 = first goal in the card), types hours and minutes, confirms.
    func typeAmount(_ index: Int, hours: Int, minutes: Int, _ shot: String) {
        let plus = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: index)
        guard plus.waitForExistence(timeout: 3) else { print("REVIEW: no plus \(index)"); return }
        if !plus.isHittable { app.swipeUp(velocity: .slow) }
        plus.tap()
        let h = app.textFields["Amount hours"]
        let m = app.textFields["Amount minutes"]
        _ = h.waitForExistence(timeout: 3)
        Thread.sleep(forTimeInterval: 0.5)
        if hours > 0 { h.tap(); Thread.sleep(forTimeInterval: 0.3); h.typeText("\(hours)") }
        if minutes > 0 { m.tap(); Thread.sleep(forTimeInterval: 0.3); m.typeText("\(minutes)") }
        Thread.sleep(forTimeInterval: 0.4)
        snap(shot + "-typed")
        let ok = app.buttons["Add amount"]
        if ok.exists { ok.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot)
    }

    /// Goal 3: today's numbers.
    func test09_logTuesday() {
        app.launch()
        openClients()
        if app.buttons["Cancel amount"].exists { app.buttons["Cancel amount"].tap() }
        typeAmount(0, hours: 2, minutes: 45, "09a-northwind-2h45")
        let lumenStep = app.buttons["Add 90 minutes"].firstMatch
        if lumenStep.exists { lumenStep.tap() }
        snap("09b-lumen-1h30-one-tap")
        typeAmount(2, hours: 0, minutes: 50, "09c-admin-50m")
        typeAmount(3, hours: 2, minutes: 15, "09d-deepwork-2h15")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        app.swipeDown(velocity: .slow)
        snap("09e-tuesday-done")
    }

    /// Goal 4: look for a timer. Long-press, the + button's long press, Settings, Help.
    func test10_timer() {
        app.launch()
        openClients()
        let nw = app.staticTexts["Northwind"]
        if nw.waitForExistence(timeout: 3) { nw.press(forDuration: 1.2) }
        snap("10a-longpress-northwind")
        if app.textFields["Task name"].exists { app.buttons["Done"].firstMatch.tap() }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        let step = app.buttons["Add 180 minutes"].firstMatch
        if step.exists { step.press(forDuration: 1.2) }
        snap("10b-longpress-step")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        let settings = app.buttons["Settings"]
        if settings.waitForExistence(timeout: 3) { settings.tap() }
        snap("10c-settings")
        app.swipeUp()
        snap("10d-settings-scrolled")
    }

    /// Fix the accidental +3h on Northwind, then Help: look for a timer.
    func test11_helpTimer() {
        app.launch()
        openClients()
        let minus = app.buttons["Remove 180 minutes"].firstMatch
        if minus.exists && minus.isEnabled { minus.tap() }
        snap("11a-northwind-fixed")
        app.buttons["Settings"].tap()
        let help = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("11b-help-top")
        let search = app.searchFields.firstMatch
        if search.waitForExistence(timeout: 2) {
            search.tap(); search.typeText("timer")
            snap("11c-help-search-timer")
            let clear = search.buttons.firstMatch
            if clear.exists { clear.tap() }
            search.typeText("time")
            snap("11d-help-search-time")
        } else {
            app.swipeUp(); snap("11c-help-2"); app.swipeUp(); snap("11d-help-3"); app.swipeUp(); snap("11e-help-4")
        }
    }

    /// Goal 4, last try: Help's Types tab (goals, time), and Feature Ideas (read only, never Send).
    func test12_helpTypesAndIdeas() {
        app.launch()
        app.buttons["Settings"].tap()
        let help = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        let types = app.buttons["Types"]
        if types.waitForExistence(timeout: 3) { types.tap() }
        snap("12a-help-types-1"); app.swipeUp(); snap("12b-help-types-2"); app.swipeUp(); snap("12c-help-types-3"); app.swipeUp(); snap("12d-help-types-4")
        let modes = app.buttons["Modes"]
        if modes.exists { modes.tap() }
        snap("12e-help-modes-1"); app.swipeUp(); snap("12f-help-modes-2")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        for _ in 0..<3 { app.swipeUp() }
        snap("12g-feature-ideas")
    }

    /// Goal 5: Wednesday and Thursday.
    func test13_wedThu() {
        launch(on: "2026-12-02")
        openClients()
        snap("13a-wed-open")
        typeAmount(0, hours: 4, minutes: 0, "13b-wed-northwind-4h")
        typeAmount(2, hours: 1, minutes: 0, "13c-wed-admin-1h")
        let deepStep = app.buttons.matching(NSPredicate(format: "label == 'Add 180 minutes'")).element(boundBy: 1)
        if deepStep.exists { if !deepStep.isHittable { app.swipeUp(velocity: .slow) }; deepStep.tap() }
        snap("13d-wed-deepwork-3h-one-tap")
        app.terminate()
        launch(on: "2026-12-03")
        openClients()
        snap("13e-thu-open")
        typeAmount(0, hours: 4, minutes: 0, "13f-thu-northwind-4h")
        typeAmount(1, hours: 2, minutes: 30, "13g-thu-lumen-2h30")
        typeAmount(2, hours: 0, minutes: 40, "13h-thu-admin-40m")
        typeAmount(3, hours: 1, minutes: 0, "13i-thu-deepwork-1h")
        typeAmount(4, hours: 1, minutes: 30, "13j-thu-portfolio-1h30")
        app.swipeDown(velocity: .slow)
        snap("13k-thu-done")
    }

    /// Goal 6: Friday 5 PM, my weekly report.
    func test14_fridayReport() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1)
        snap("14a-fri-open")
        let closeAll = app.buttons["Close all cards"]
        if closeAll.exists { closeAll.tap() }
        snap("14b-fri-cards-closed")
        let days = app.buttons["Week days"]
        if days.waitForExistence(timeout: 3) { days.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("14c-fri-week-dropdown")
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goals'")).firstMatch
        if goals.exists { goals.tap(); snap("14d-fri-dropdown-goals") }
        days.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let thisWeek = app.buttons["This Week"]
        if thisWeek.exists { thisWeek.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("14e-fri-this-week-button")
    }

    /// Goal 6, deep work hours: tap the day dots. Goal 7: Lumen 12h next week only.
    func test15_dotsAndNextWeek() {
        launch(on: "2026-12-04")
        openClients()
        let tue = app.buttons["Tuesday"].firstMatch
        if tue.waitForExistence(timeout: 3) { tue.tap() }
        snap("15a-deepwork-tuesday-dot")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        Thread.sleep(forTimeInterval: 0.5)
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("15b-next-week")
        openClients()
        snap("15c-next-week-clients")
        // Lumen's goal settings: second "Edit goal"
        let lumenEdit = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).element(boundBy: 1)
        if lumenEdit.exists { lumenEdit.tap() }
        snap("15d-next-week-lumen-editor")
        let target = app.textFields["Target hours"]
        if target.waitForExistence(timeout: 3) {
            target.tap()
            Thread.sleep(forTimeInterval: 0.3)
            let v = (target.value as? String) ?? ""
            target.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 1))
            target.typeText("12")
            snap("15e-next-week-lumen-12-typed")
            let save = app.buttons["Save Goal"]
            if save.exists { save.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        snap("15f-next-week-lumen-saved")
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        openClients()
        snap("15g-week-after-clients")
        app.buttons["This Week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        openClients()
        snap("15h-back-this-week")
    }

    func setLumenTarget(_ hours: Int) {
        let lumenEdit = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).element(boundBy: 1)
        if lumenEdit.exists { lumenEdit.tap() }
        let target = app.textFields["Target hours"]
        if target.waitForExistence(timeout: 3) {
            target.tap()
            Thread.sleep(forTimeInterval: 0.3)
            let v = (target.value as? String) ?? ""
            target.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 1))
            target.typeText("\(hours)")
            let save = app.buttons["Save Goal"]
            if save.exists { save.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
    }

    /// Goal 7, stuck: Help's Weeks tab; then set the week after back to 10 and check the weeks.
    func test16_lumenWeekAfter() {
        launch(on: "2026-12-04")
        app.buttons["Settings"].tap()
        let help = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        let weeks = app.buttons["Weeks"]
        if weeks.waitForExistence(timeout: 3) { weeks.tap() }
        snap("16a-help-weeks-1"); app.swipeUp(); snap("16b-help-weeks-2"); app.swipeUp(); snap("16c-help-weeks-3")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 1)
        app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 1)
        openClients()
        setLumenTarget(10)
        snap("16d-dec14-lumen-10")
        app.buttons["Next week"].tap(); Thread.sleep(forTimeInterval: 1)
        openClients()
        snap("16e-dec21")
        app.buttons["Previous week"].tap(); Thread.sleep(forTimeInterval: 1)
        app.buttons["Previous week"].tap(); Thread.sleep(forTimeInterval: 1)
        openClients()
        snap("16f-dec7")
        app.buttons["Previous week"].tap(); Thread.sleep(forTimeInterval: 1)
        openClients()
        snap("16g-nov30")
    }

    /// Goal 8: an hour logged to Lumen was really Northwind. Look for a way to take an exact amount off.
    func test17_moveHourLook() {
        launch(on: "2026-12-04")
        openClients()
        let amount = app.staticTexts["4h / 10h"]
        if amount.waitForExistence(timeout: 3) { amount.tap() }
        snap("17a-tap-lumen-amount")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        let plus = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: 1)
        if plus.exists { plus.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("17b-lumen-type-amount")
        let h = app.textFields["Amount hours"]
        if h.exists { h.tap(); Thread.sleep(forTimeInterval: 0.3); h.typeText("-1") }
        Thread.sleep(forTimeInterval: 0.4)
        snap("17c-lumen-type-minus1")
        if app.buttons["Cancel amount"].exists { app.buttons["Cancel amount"].tap() }
        Thread.sleep(forTimeInterval: 0.5)
        let minus = app.buttons["Remove 90 minutes"].firstMatch
        if minus.exists { minus.press(forDuration: 1.2) }
        snap("17d-longpress-minus")
    }

    /// Goal 8, the workaround: Lumen − one step (1h 30m), + 30m back, Northwind + 1h.
    func test18_moveHour() {
        launch(on: "2026-12-04")
        openClients()
        while app.buttons["Cancel amount"].firstMatch.exists { app.buttons["Cancel amount"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.4) }
        snap("18a-before")
        let minus = app.buttons["Remove 90 minutes"].firstMatch
        if minus.exists { minus.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("18b-lumen-minus-step")
        typeAmount(1, hours: 0, minutes: 30, "18c-lumen-plus-30m")
        typeAmount(0, hours: 1, minutes: 0, "18d-northwind-plus-1h")
    }

    /// Goal 9: Monday. What happened to each goal?
    func test19_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        snap("19a-monday-first-open")
        app.swipeUp(velocity: .slow)
        snap("19b-monday-first-open-scrolled")
    }

    /// Goal 9: the Last Week review's parts, this week's card, then last week.
    func test20_mondayReview() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.staticTexts["Last Week"].exists {
            let days = app.buttons["Week days"]; days.tap(); Thread.sleep(forTimeInterval: 1)
            snap("20z-dropdown")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
            if lw.exists { lw.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        for part in ["Goals", "Carried Over", "Done"] {
            let b = app.buttons[part].firstMatch
            if b.exists { b.tap() }
            Thread.sleep(forTimeInterval: 0.6)
            snap("20a-review-\(part.replacingOccurrences(of: " ", with: "-"))")
        }
        let close = app.buttons["Close"]
        if close.exists { close.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        openClients()
        snap("20b-monday-clients")
        app.swipeUp(velocity: .slow)
        snap("20c-monday-clients-scrolled")
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        openClients()
        snap("20d-last-week-clients")
        app.swipeUp(velocity: .slow)
        snap("20e-last-week-clients-scrolled")
    }

    /// Goal 10: count the taps to log a 1h 15m Northwind session, from the closed card. Then try typing it.
    func test21_speed() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        snap("21a-start-closed")
        var taps = 0
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Clients'")).firstMatch
        card.tap(); taps += 1
        let plus = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: 0)
        _ = plus.waitForExistence(timeout: 3)
        plus.tap(); taps += 1
        let h = app.textFields["Amount hours"], m = app.textFields["Amount minutes"]
        _ = h.waitForExistence(timeout: 3)
        Thread.sleep(forTimeInterval: 0.5)
        snap("21b-amount-open")
        let focusIsMinutes = (m.value(forKey: "hasKeyboardFocus") as? Bool) ?? false
        print("REVIEW: focus starts in minutes: \(focusIsMinutes)")
        m.typeText("15"); taps += 2
        h.tap(); taps += 1
        h.typeText("1"); taps += 1
        snap("21c-amount-typed")
        app.buttons["Add amount"].tap(); taps += 1
        Thread.sleep(forTimeInterval: 0.8)
        snap("21d-logged")
        print("REVIEW: taps from closed card = \(taps)")
        // Can I just type it? Smart Add "Northwind 1h 15m"
        smartAdd("Northwind 1h 15m", "21e-smartadd-northwind-1h15")
        let undo = app.buttons["Undo Smart Add"]
        print("REVIEW: Smart Add undo shown: \(undo.exists)")
    }

    /// Remove the duplicate Northwind from the Smart Add try, then the final look.
    func test22_cleanupAndFinalLook() {
        launch(on: "2026-12-07")
        openClients()
        snap("22a-with-duplicate")
        let undo = app.buttons["Undo Smart Add"]
        if undo.exists { undo.tap() } else {
            let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))
            let last = edits.element(boundBy: edits.count - 1)
            if last.exists { if !last.isHittable { app.swipeUp(velocity: .slow) }; last.tap() }
            let del = app.buttons["Delete task"]
            if del.waitForExistence(timeout: 3) { del.tap() }
            Thread.sleep(forTimeInterval: 0.6)
            snap("22b-delete-tapped")
            for name in ["Delete", "Delete Task"] where app.buttons[name].exists && app.alerts.count > 0 { app.alerts.buttons[name].firstMatch.tap() }
        }
        Thread.sleep(forTimeInterval: 0.8)
        snap("22c-duplicate-gone")
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        snap("22d-final-overview")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goals'")).firstMatch
        if goals.exists { goals.tap() }
        snap("22e-final-goals-dropdown")
    }

}
