import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-elena-release"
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
    }

    /// Watch the tour page by page, then look at the main screen.
    func test01_tour() {
        app.launch()
        snap("01a-tour-p1")
        for i in 2...12 {
            if app.buttons["Let's Go!"].exists && app.buttons["Let's Go!"].isHittable {
                app.buttons["Let's Go!"].tap()
                break
            }
            var tapped = false
            for label in ["Next", "Continue", "Next Page"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); tapped = true; break }
            }
            if !tapped { app.swipeLeft() }
            snap("01a-tour-p\(i)")
        }
        snap("01b-main")
    }

    /// Goal 1, try 1: Edit at the bottom, then whatever says Add.
    func test02_areasEdit() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        snap("02a-edit")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'add'")).firstMatch
        if add.waitForExistence(timeout: 2) && add.isHittable {
            print("REVIEW: tapping '\(add.label)'")
            add.tap()
            snap("02b-add")
        }
    }

    /// Goal 1, try 2: look at the whole saved list, then Create New Category.
    func test03_createCategory() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Sheet Grabber"].firstMatch.swipeUp()
        snap("03a-add-sheet-full")
        app.swipeUp()
        snap("03b-add-sheet-scrolled")
        tapButton("Create New Category")
        snap("03c-create-new")
    }

    func keyboardTipAway() {
        let c = app.buttons["Continue"]
        if c.waitForExistence(timeout: 1.5) && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Goal 1, try 3: name "Clients", then the icon button.
    func test04_clientsIcon() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Create New Category")
        keyboardTipAway()
        let name = app.textFields["Category name"].firstMatch
        if name.waitForExistence(timeout: 3) { name.tap(); name.typeText("Clients") }
        snap("04a-clients-typed")
        tapButton("Icon: Folder")
        snap("04b-icon-picker")
    }

    /// Creates one category from the Add Category sheet: name, icon, then the form's Add Category.
    func createCategory(_ title: String, icon: String, shot: String) {
        let name = app.textFields["Category name"].firstMatch
        if !name.exists { tapButton("Create New Category"); keyboardTipAway() }
        if name.waitForExistence(timeout: 3) { name.tap(); name.typeText(title) }
        let iconButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if iconButton.waitForExistence(timeout: 2) { iconButton.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap(shot + "-menu")
        let ib = app.buttons[icon].firstMatch
        for _ in 0..<4 where !(ib.exists && ib.isHittable) {
            let art = app.buttons["Art"].firstMatch
            if art.exists { art.swipeUp(); Thread.sleep(forTimeInterval: 0.4) }
        }
        tapButton(icon)
        Thread.sleep(forTimeInterval: 0.5)
        snap(shot)
        let adds = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex
        if let formAdd = adds.last(where: { $0.isHittable && $0.frame.minY < 500 }) { formAdd.tap() }
        else { print("REVIEW: no form Add Category button") }
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Goal 1: Clients, Home, Health; then remove the starter categories I don't use.
    func test05_myAreas() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        createCategory("Clients", icon: "Art", shot: "05a-clients-art")
        snap("05b-after-clients")
        createCategory("Home", icon: "Home", shot: "05c-home-icon")
        createCategory("Health", icon: "Heart", shot: "05d-health-heart")
        snap("05e-sheet-after-three")
        tapButton("Done")
        snap("05f-edit-mode-with-mine")
        var first = true
        for old in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            let del = app.buttons["Delete \(old)"].firstMatch
            if del.waitForExistence(timeout: 2) {
                if !del.isHittable { app.swipeUp() }
                del.tap()
                Thread.sleep(forTimeInterval: 0.6)
                if first { snap("05g-delete-errands"); first = false }
                for confirm in ["Delete", "Delete Category", "Remove"] {
                    let c = app.buttons[confirm].firstMatch
                    if c.exists && c.isHittable { c.tap(); break }
                }
            } else { print("REVIEW: no delete button for \(old)") }
        }
        snap("05h-after-deletes")
        tapButton("Done Editing")
        snap("05i-main-my-areas")
    }

    /// Goal 1, finish: remove the starter categories I don't use.
    func test06_removeStarters() {
        app.launch()
        dismissTour()
        snap("06a-main-before")
        tapButton("Edit")
        var first = true
        for old in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            let del = app.buttons["Delete \(old)"].firstMatch
            if del.waitForExistence(timeout: 2) {
                if !del.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
                del.tap()
                Thread.sleep(forTimeInterval: 0.6)
                if first { snap("06b-delete-errands"); first = false }
                for confirm in ["Delete", "Delete Category", "Remove"] {
                    let c = app.buttons[confirm].firstMatch
                    if c.exists && c.isHittable { print("REVIEW: confirm '\(confirm)'"); c.tap(); break }
                }
            } else { print("REVIEW: no delete button for \(old)") }
        }
        snap("06c-after-deletes")
        tapButton("Done Editing")
        snap("06d-main-my-areas")
    }

    /// Goal 2, try 1: open Clients, Add Task, type the project name, look.
    func test07_projectExplore() {
        app.launch()
        dismissTour()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Clients'")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("07a-clients-open")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() } else { print("REVIEW: no Add Task") }
        keyboardTipAway()
        snap("07b-add-task")
        app.typeText("Acme website redesign")
        snap("07c-typed")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open \(name)'")).firstMatch
        if card.waitForExistence(timeout: 3) {
            for _ in 0..<3 where !card.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            card.tap()
        } else { print("REVIEW: no card \(name)") }
        Thread.sleep(forTimeInterval: 1)
    }

    func startAddTask() {
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() } else { print("REVIEW: no Add Task") }
        keyboardTipAway()
    }

    /// Goal 2, try 2: the task options button next to the field.
    func test08_projectOptions() {
        app.launch()
        dismissTour()
        openCard("Clients")
        startAddTask()
        app.typeText("Acme website redesign")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        snap("08a-task-options")
    }

    func printFields() {
        for f in app.textFields.allElementsBoundByIndex + app.textViews.allElementsBoundByIndex {
            print("REVIEW: field id='\(f.identifier)' label='\(f.label)' ph='\(f.placeholderValue ?? "")' value='\(f.value ?? "")' focus=\(f.hasFocus) frame=\(f.frame)")
        }
    }

    /// Goal 2: the project as a List task that carries over, then its three steps.
    func test09_project() {
        app.launch()
        dismissTour()
        openCard("Clients")
        startAddTask()
        app.typeText("Acme website redesign")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        tapButton("List")
        snap("09a-list-chosen")
        let adds = app.buttons.matching(NSPredicate(format: "label == 'Add Task'")).allElementsBoundByIndex
        if let a = adds.last(where: { $0.isHittable }) { a.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("09b-after-add")
        printFields()
    }

    /// Goal 2: the three steps.
    func test10_projectSteps() {
        app.launch()
        dismissTour()
        openCard("Clients")
        snap("10a-clients-reopened")
        printFields()
        let item = app.textFields["Add item"].firstMatch
        if !item.exists { app.staticTexts["Acme website redesign"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        if item.waitForExistence(timeout: 2) {
            item.tap()
            keyboardTipAway()
            typeLines(["Wireframes", "Visual design", "Handoff"], into: item)
        } else { print("REVIEW: no Add item field") }
        snap("10b-steps-typed")
        // put the keyboard away the way a person would: tap empty space
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("10c-project-done")
        printFields()
    }

    func hideKeyboard() {
        let k = app.buttons["keyboard.chevron.compact.down"].firstMatch
        if k.exists && k.isHittable { k.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Goal 2: fix my stray "g" (my own slip), then the three steps.
    func test11_projectSteps() {
        app.launch()
        dismissTour()
        openCard("Clients")
        snap("11a-clients")
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Acme website redesig'")).firstMatch
        if title.exists && title.label != "Acme website redesign" {
            title.tap()
            Thread.sleep(forTimeInterval: 0.6)
            let f = app.textFields["Task name"].firstMatch
            if f.waitForExistence(timeout: 2) {
                f.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.75)).tap()
                f.typeText(XCUIKeyboardKey.delete.rawValue)
                print("REVIEW: title now '\(f.value ?? "")'")
                f.typeText("\n")
            }
            Thread.sleep(forTimeInterval: 0.6)
            snap("11b-title-fixed")
        }
        let addItem = app.buttons["Add item to Acme website redesign"].firstMatch
        if addItem.waitForExistence(timeout: 2) {
            addItem.tap()
            Thread.sleep(forTimeInterval: 0.6)
            keyboardTipAway()
            printFields()
            let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            let target = f.exists ? f : app.textFields["Add item"].firstMatch
            typeLines(["Wireframes", "Visual design", "Handoff"], into: target)
        } else { print("REVIEW: no Add item button") }
        snap("11c-steps-typed")
        hideKeyboard()
        snap("11d-project-done")
    }

    /// Goal 3, try 1: the project's options, then the calendar "Add a date".
    func test12_deadlineExplore() {
        app.launch()
        dismissTour()
        openCard("Clients")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("12a-project-options")
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 0.6)
        snap("12b-date-picker")
    }

    /// Goal 3: the project's last day is Friday the 18th; the invoice by the 31st with Smart Add.
    func test13_deadlines() {
        app.launch()
        dismissTour()
        openCard("Clients")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Friday, December 18")
        snap("13a-picked-18")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 0.6)
        snap("13b-options-after-set")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.6)
        snap("13c-project-with-date")
        // the invoice, typed the way I'd say it, then the sparkles
        startAddTask()
        app.typeText("Send Acme invoice by the 31st")
        snap("13d-invoice-typed")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3)
        snap("13e-smart-add-result")
        printFields()
    }

    /// Goal 3 finish (accept the 31st), then goal 4 try 1: the day strip under the week title.
    func test14_invoiceDateAndToday() {
        app.launch()
        dismissTour()
        openCard("Clients")
        snap("14a-clients-relaunch")
        let set = app.buttons["Set date to Thursday, December 31"].firstMatch
        if set.waitForExistence(timeout: 2) && set.isHittable { set.tap(); Thread.sleep(forTimeInterval: 0.6) }
        else { print("REVIEW: no Set Date chip after relaunch") }
        snap("14b-invoice-dated")
        // Goal 4: what is "today"?
        let strip = app.buttons["Week days"].firstMatch
        if strip.waitForExistence(timeout: 2) { strip.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("14c-day-strip-tapped")
    }

    /// Goal 4, try 2: the drop-down's other tabs, then tapping today's number in the strip.
    func test15_todayExplore() {
        app.launch()
        dismissTour()
        let strip = app.buttons["Week days"].firstMatch
        if strip.waitForExistence(timeout: 2) { strip.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        for tab in ["Carry Over", "Later"] {
            tapButton(tab)
            snap("15a-dropdown-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
        strip.tap()   // close it again
        Thread.sleep(forTimeInterval: 0.8)
        snap("15b-dropdown-closed")
        // tap on the "9th" itself
        let ninth = app.staticTexts["9th"].firstMatch
        if ninth.exists { ninth.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15c-tapped-9th")
        // long-press it too
        if ninth.exists { ninth.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1.2) }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15d-held-9th")
    }

    /// Goal 4 stuck: look for Help (Settings).
    func test16_settingsHelp() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("16a-settings")
        app.swipeUp()
        snap("16b-settings-scrolled")
        app.swipeUp()
        snap("16c-settings-scrolled2")
    }

    /// Help #1 (goal 4: is there a Today?): How to Use Tasquel, read it all.
    func test17_help() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<4 where !(h.exists && h.isHittable) { app.swipeUp() }
        h.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("17a-help")
        var all = ""
        for i in 0..<10 {
            all += app.staticTexts.allElementsBoundByIndex.map { $0.label }.joined(separator: "\n") + "\n"
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
            if i == 2 { snap("17b-help-scrolled") }
        }
        try? all.write(toFile: "\(shotDir)/17-help-text.txt", atomically: true, encoding: .utf8)
    }

    func closeCard(_ name: String) {
        hideKeyboard()
        let c = app.buttons["Close \(name)"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        else if app.buttons["Close all cards"].firstMatch.isHittable { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        else { print("REVIEW: couldn't close \(name)") }
    }

    /// Goal 4: plan today. Give the project today's day (W), and add two things for today.
    func test18_planToday() {
        app.launch()
        dismissTour()
        openCard("Clients")
        let opts = app.buttons["Task options: List, Carry Over"].firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Wednesday")
        Thread.sleep(forTimeInterval: 0.4)
        snap("18a-project-day-W")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.6)
        snap("18b-project-after-W")
        closeCard("Clients")
        openCard("Health")
        startAddTask()
        app.typeText("Yoga class today\n")
        Thread.sleep(forTimeInterval: 1)
        snap("18c-yoga-today")
        closeCard("Health")
        openCard("Home")
        startAddTask()
        app.typeText("Buy printer ink wed\n")
        Thread.sleep(forTimeInterval: 1)
        snap("18d-ink-wed")
        closeCard("Home")
        snap("18e-main")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("18f-dates-today")
    }

    /// Goal 4 fallout: put the 18th back. Then goal 5 (a Someday card, as Help says) and goal 6.
    func test19_restoreSomedayTomorrow() {
        app.launch()
        dismissTour()
        openCard("Clients")
        let opts = app.buttons["Task options: List, Carry Over"].firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("19a-options-today")
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Friday, December 18")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 0.6)
        snap("19b-options-18-again")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.6)
        snap("19c-project-18-again")
        closeCard("Clients")
        // Goal 5: a Someday card
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        createCategory("Someday", icon: "Ideas", shot: "19d-someday-new")
        hideKeyboard()
        let done = app.buttons["checkmark"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Done Editing")
        snap("19e-main-with-someday")
        openCard("Someday")
        startAddTask()
        app.typeText("Learn ceramics\n")
        Thread.sleep(forTimeInterval: 2)
        snap("19f-ceramics")
        closeCard("Someday")
        // Goal 6
        openCard("Clients")
        startAddTask()
        app.typeText("Email Acme feedback tomorrow\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("19g-email-tomorrow")
        app.typeText("Portfolio refresh next week\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("19h-portfolio-next-week")
        hideKeyboard()
        snap("19i-clients-after-6")
        closeCard("Clients")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        snap("19j-next-week")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Goal 5 (a Someday card, as Help says) and goal 6, again.
    func test20_somedayTomorrow() {
        app.launch()
        dismissTour()
        snap("20a-main")
        tapButton("Edit")
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        createCategory("Someday", icon: "Ideas", shot: "20b-someday-new")
        hideKeyboard()
        let done = app.buttons["checkmark"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        if app.buttons["checkmark"].firstMatch.exists && app.buttons["checkmark"].firstMatch.isHittable { app.buttons["checkmark"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Done Editing")
        snap("20c-main-with-someday")
        openCard("Someday")
        startAddTask()
        app.typeText("Learn ceramics\n")
        Thread.sleep(forTimeInterval: 2)
        snap("20d-ceramics")
        closeCard("Someday")
        // Goal 6
        openCard("Clients")
        startAddTask()
        app.typeText("Email Acme feedback tomorrow\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("20e-email-tomorrow")
        app.typeText("Portfolio refresh next week\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("20f-portfolio-next-week")
        hideKeyboard()
        snap("20g-clients-after-6")
        closeCard("Clients")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("20h-next-week")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Goal 7: links, typed as I'd paste them.
    func test21_links() {
        app.launch()
        dismissTour()
        openCard("Clients")
        startAddTask()
        app.typeText("Acme moodboard https://www.figma.com/file/AbC123/acme-moodboard\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("21a-moodboard")
        app.typeText("Type refs https://www.example.com/type-one https://www.example.com/type-two\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("21b-type-refs")
        hideKeyboard()
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        snap("21c-clients-links")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 100 && b.frame.minY < 780 {
            print("REVIEW: button '\(b.label)' id='\(b.identifier)' \(b.frame)")
        }
    }

    func pickAppearance(_ label: String, shot: String) {
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        if b.waitForExistence(timeout: 2) { b.tap() } else { print("REVIEW: no appearance \(label)") }
        Thread.sleep(forTimeInterval: 1)
        allowSystemAlert("OK")
        snap(shot + "-settings")
        let nd = app.navigationBars.buttons["Done"].firstMatch
        if nd.exists && nd.isHittable { nd.tap() } else { app.buttons["checkmark"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        openCard("Clients")
        snap(shot + "-main")
        closeCard("Clients")
    }

    /// Goal 7 (hold a link for its menu), then goal 8: the Someday icon, and the looks.
    func test22_linkMenuAndLooks() {
        app.launch()
        dismissTour()
        openCard("Clients")
        let link = app.buttons["Open link Acme moodboard"].firstMatch
        if link.waitForExistence(timeout: 2) {
            if !link.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            link.press(forDuration: 1.3)
            Thread.sleep(forTimeInterval: 0.8)
            snap("22a-link-menu")
            for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 100 && b.frame.minY < 780 && !b.label.hasPrefix("Open") {
                print("REVIEW: menu button '\(b.label)'")
            }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        closeCard("Clients")
        // Someday's icon: the pencil
        openCard("Someday")
        tapButton("Edit Someday")
        Thread.sleep(forTimeInterval: 0.8)
        snap("22b-someday-edit")
        printFields()
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 100 && b.frame.minY < 780 {
            print("REVIEW: edit-mode button '\(b.label)' id='\(b.identifier)'")
        }
    }

    /// Goal 8: Someday's icon to Ideas, then each look.
    func test24_looks() {
        app.launch()
        dismissTour()
        openCard("Someday")
        tapButton("Edit Someday")
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Icon: Art")
        Thread.sleep(forTimeInterval: 0.6)
        let ideas = app.buttons["Ideas"].firstMatch
        for _ in 0..<4 where !(ideas.exists && ideas.isHittable) {
            let art = app.buttons["Art"].firstMatch
            if art.exists { art.swipeUp(); Thread.sleep(forTimeInterval: 0.4) }
        }
        snap("24a-icon-menu-scrolled")
        tapButton("Ideas")
        Thread.sleep(forTimeInterval: 0.5)
        tapButton("Done editing Someday")
        Thread.sleep(forTimeInterval: 0.5)
        closeCard("Someday")
        snap("24b-someday-ideas")
        pickAppearance("Dark", shot: "24c-dark")
        pickAppearance("Seasonal", shot: "24d-seasonal")
        pickAppearance("Retro", shot: "24e-retro")
        pickAppearance("Light", shot: "24f-light")
    }

    /// Goal 8: the rest of the looks, and Someday's icon tried again (snap right after the tap).
    func test25_looksRest() {
        app.launch()
        dismissTour()
        snap("25a-retro-launch")
        let nd = app.navigationBars.buttons["Done"].firstMatch
        if nd.exists && nd.isHittable { nd.tap() }
        closeCard("Clients")
        snap("25b-retro-main")
        openCard("Clients")
        snap("25c-retro-clients")
        closeCard("Clients")
        pickAppearance("Light", shot: "25d-light")
        openCard("Someday")
        tapButton("Edit Someday")
        Thread.sleep(forTimeInterval: 0.8)
        let ib = app.buttons["Icon: Art"].firstMatch
        if ib.exists { ib.tap() }
        Thread.sleep(forTimeInterval: 0.3)
        snap("25e-icon-tap")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 100 && b.frame.minY < 780 {
            print("REVIEW: after icon tap '\(b.label)' id='\(b.identifier)'")
        }
    }

    /// Goal 8: Someday's icon to Ideas (scroll the menu slowly), then System look, phone in dark.
    func test26_ideasIconSystem() {
        app.launch()
        dismissTour()
        openCard("Someday")
        tapButton("Edit Someday")
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Icon: Art"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        let ideas = app.buttons["Ideas"].firstMatch
        for _ in 0..<3 where !(ideas.exists && ideas.isHittable) {
            let food = app.buttons["Food"].firstMatch, star = app.buttons["Star"].firstMatch
            if food.exists && star.exists { food.press(forDuration: 0.2, thenDragTo: star, withVelocity: .slow, thenHoldForDuration: 0.3) }
            Thread.sleep(forTimeInterval: 0.5)
        }
        snap("26a-menu-scrolled")
        if ideas.exists && ideas.isHittable { ideas.tap() } else { print("REVIEW: Ideas still not reachable") }
        Thread.sleep(forTimeInterval: 0.5)
        tapButton("Done editing Someday")
        Thread.sleep(forTimeInterval: 0.5)
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("26b-someday-icon")
        pickAppearance("System", shot: "26c-system")
    }

    func addTasks(_ card: String, _ lines: [String]) {
        openCard(card)
        startAddTask()
        for l in lines { app.typeText(l + "\n"); Thread.sleep(forTimeInterval: 1.8) }
        hideKeyboard()
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 8 (phone in dark, look on System), then goal 9: a lot on, keep what matters in view.
    func test27_darkAndFocus() {
        app.launch()
        dismissTour()
        snap("27a-system-dark-main")
        openCard("Clients")
        snap("27b-system-dark-clients")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        addTasks("Clients", ["Beta Co logo revisions", "Call Gamma Studio about the brochure"])
        addTasks("Home", ["Call plumber", "Groceries", "Return library books"])
        addTasks("Health", ["Book dentist", "Refill prescription"])
        snap("27c-a-lot-on")
        // Try 1: pin the Clients card to the top
        tapButton("Edit")
        tapButton("Pin Clients to the top")
        Thread.sleep(forTimeInterval: 0.5)
        snap("27d-pin-clients")
        tapButton("Done Editing")
        // Try 2: Sort Cards in Settings
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let sort = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sort Cards'")).firstMatch
        for _ in 0..<3 where !(sort.exists && sort.isHittable) { app.swipeUp() }
        sort.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("27e-sort-cards-options")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable {
            print("REVIEW: sort option '\(b.label)'")
        }
    }

    /// Goal 8 (phone in dark) and goal 9 continued: pin the deadlines, fold lists, hold a card.
    func test28_focus() {
        app.launch()
        dismissTour()
        snap("28a-dark-main")
        openCard("Clients")
        snap("28b-dark-clients")
        tapButton("Edit Clients")
        Thread.sleep(forTimeInterval: 0.8)
        snap("28c-clients-edit-mode")
        tapButton("Pin Acme website redesign to the top")
        Thread.sleep(forTimeInterval: 0.5)
        tapButton("Pin Send Acme invoice to the top")
        Thread.sleep(forTimeInterval: 0.5)
        snap("28d-pinned-two")
        tapButton("Done editing Clients")
        Thread.sleep(forTimeInterval: 0.6)
        for id in ["Fold Type refs", "Fold Acme website redesign"] {
            let f = app.buttons[id].firstMatch
            if f.exists { if !f.isHittable { app.swipeUp() }; if f.isHittable { f.tap(); Thread.sleep(forTimeInterval: 0.4) } }
        }
        snap("28e-folded")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("28f-closed-overview")
        let someday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Someday'")).firstMatch
        someday.press(forDuration: 1.3)
        Thread.sleep(forTimeInterval: 0.6)
        snap("28g-hold-someday")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("28h-dates-focus")
    }

    func complete(_ title: String) {
        let b = app.buttons["Complete \(title)"].firstMatch
        if b.waitForExistence(timeout: 2) {
            if !b.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.4) }
            b.tap(); Thread.sleep(forTimeInterval: 0.8)
        } else { print("REVIEW: no Complete \(title)") }
    }

    /// Wednesday: do what I planned (a step of the project, yoga, ink, groceries).
    func test29_wednesdayDone() {
        app.launch()
        dismissTour()
        openCard("Clients")
        let unfold = app.buttons["Fold Acme website redesign"].firstMatch
        if unfold.exists && unfold.isHittable { unfold.tap(); Thread.sleep(forTimeInterval: 0.5) }
        complete("Wireframes")
        snap("29a-wireframes-done")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Health")
        complete("Yoga class")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Home")
        complete("Buy printer ink")
        complete("Groceries")
        snap("29b-home-two-done")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("29c-wednesday-end")
    }

    /// Goal 10: Monday the 14th. What did I finish last week, and what's open?
    func test30_monday() {
        launch(on: "2026-12-14")
        snap("30a-monday-first-open")
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 100 && t.frame.minY < 800 {
            print("REVIEW: text '\(t.label)'")
        }
        for b in app.buttons.allElementsBoundByIndex where b.isHittable {
            print("REVIEW: btn '\(b.label)'")
        }
    }

    /// Goal 10, Monday: read the Last Week tabs, bring back the feedback email, look back at last week.
    func test31_mondayLogbook() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        snap("31a-monday-open-again")
        for tab in ["Done", "Carried Over"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last
            if let b = b, b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6) }
            snap("31b-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))")
            var texts: [String] = []
            for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 420 { texts.append(t.label) }
            print("REVIEW: \(tab): \(texts.joined(separator: " | "))")
        }
        let leftTab = app.buttons["Left Behind"].firstMatch
        if leftTab.exists { leftTab.tap(); Thread.sleep(forTimeInterval: 0.5) }
        tapButton("Bring Email Acme feedback to this week")
        Thread.sleep(forTimeInterval: 0.8)
        snap("31c-brought")
        let close = app.buttons["checkmark"].firstMatch
        if close.exists && close.isHittable { close.tap() } else { tapButton("Close") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("31d-monday-main")
        openCard("Clients")
        snap("31e-monday-clients")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1)
        snap("31f-last-week-view")
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 0.8)
        snap("31g-last-week-open")
        app.swipeUp()
        snap("31h-last-week-open-scrolled")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Goal 10, Monday: the feedback email was left behind. Find Last Week again (Help: bottom of the drop-down).
    func test32_mondayBring() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("32a-monday-dropdown")
        var lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        if !(lw.exists && lw.isHittable) {
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'due this week'")).firstMatch.swipeUp()
            Thread.sleep(forTimeInterval: 0.5)
        }
        lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        print("REVIEW: last week button exists=\(lw.exists) hittable=\(lw.isHittable) label='\(lw.label)'")
        if lw.exists && lw.isHittable { lw.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("32b-last-week-again")
        let leftTab = app.buttons["Left Behind"].firstMatch
        if leftTab.exists && leftTab.isHittable { leftTab.tap(); Thread.sleep(forTimeInterval: 0.5) }
        tapButton("Bring Email Acme feedback to this week")
        Thread.sleep(forTimeInterval: 0.8)
        snap("32c-brought")
        let close = app.buttons["checkmark"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
        if app.buttons["Week days"].firstMatch.value as? String == "Open" { app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        openCard("Clients")
        snap("32d-monday-clients")
    }

    /// Goal 10, Saturday the 19th: the Acme deadline passed unfinished. Where is it? Is the invoice still coming?
    func test33_saturday() {
        launch(on: "2026-12-19")
        Thread.sleep(forTimeInterval: 1)
        snap("33a-saturday-open")
        openCard("Clients")
        snap("33b-saturday-clients")
        if let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Acme website redesign'")).allElementsBoundByIndex.first {
            print("REVIEW: project button label='\(b.label)' value='\(b.value ?? "")'")
        }
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 150 && t.frame.minY < 420 { print("REVIEW: text '\(t.label)'") }
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("33c-sat-dates")
        tapButton("Later")
        snap("33d-sat-later")
        tapButton("Carry Over")
        snap("33e-sat-carryover")
        tapButton("Dates")
        let lw = app.buttons.matching(NSPredicate(format: "label == 'Last Week'")).firstMatch
        if lw.exists && lw.isHittable { lw.tap(); Thread.sleep(forTimeInterval: 1) }
        let doneTab = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first(where: { $0.frame.minY > 400 && $0.isHittable })
        doneTab?.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("33f-lastweek-done-tab")
        let close = app.buttons["checkmark"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
        if app.buttons["Week days"].firstMatch.value as? String == "Open" { app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        snap("33g-week-of-21")
        openCard("Clients")
        snap("33h-week-of-21-clients")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Saturday: push the ran-out deadline to Wednesday the 23rd so it stays; then my last-day look.
    func test34_saturdayPushAndLastLook() {
        launch(on: "2026-12-19")
        Thread.sleep(forTimeInterval: 1)
        openCard("Clients")
        let ch = app.buttons["Change date of Acme website redesign"].firstMatch
        if ch.waitForExistence(timeout: 2) && ch.isHittable { ch.tap() } else { print("REVIEW: no change-date button") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("34a-change-date")
        tapButton("Wednesday, December 23")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 0.8)
        snap("34b-pushed-23")
        if app.buttons["Done"].firstMatch.exists && app.buttons["Done"].firstMatch.isHittable && app.otherElements.count > 0 {
            for b in app.buttons.allElementsBoundByIndex where b.label == "Done" && b.isHittable && b.frame.minY < 500 { b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 0.6)
        snap("34c-clients-after-push")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        openCard("Clients")
        snap("34d-week-21-clients")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        snap("34e-last-day-main")
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("34f-last-day-all-open")
        app.swipeUp()
        snap("34g-last-day-all-open-2")
    }

    /// Saturday: a note on the moodboard task? Hold the row, then swipe it.
    func test35_notesTry() {
        launch(on: "2026-12-19")
        Thread.sleep(forTimeInterval: 1)
        openCard("Clients")
        let t = app.staticTexts["Acme moodboard"].firstMatch
        if t.waitForExistence(timeout: 2) {
            t.press(forDuration: 1.3)
            Thread.sleep(forTimeInterval: 0.8)
            snap("35a-hold-moodboard")
            for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 100 && b.frame.minY < 780 && !b.label.hasPrefix("Open") && !b.label.hasPrefix("Complete") {
                print("REVIEW: after hold '\(b.label)'")
            }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
            Thread.sleep(forTimeInterval: 0.8)
            t.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("35b-swipe-moodboard")
        }
    }

    /// Goal 8, try 1: Someday's pencil.
    func test23_somedayPencil() {
        app.launch()
        dismissTour()
        openCard("Someday")
        tapButton("Edit Someday")
        Thread.sleep(forTimeInterval: 0.8)
        snap("23a-someday-edit")
        printFields()
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 100 && b.frame.minY < 780 {
            print("REVIEW: edit-mode button '\(b.label)' id='\(b.identifier)'")
        }
    }
}
