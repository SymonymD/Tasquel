import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-grace-goals3"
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


    /// Tour: read every page, then land on the main screen and look around.
    func test01_tour() {
        app.launch()
        snap("01a-tour-page1")
        for i in 2...6 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) && next.isHittable {
                next.tap()
                snap("01a-tour-page\(i)")
            } else {
                // last page: print buttons
                print("REVIEW: buttons on last page: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
                break
            }
        }
    }


    /// Finish the tour, look at the main screen, peek in Settings, then Edit.
    func test02_lookAround() {
        app.launch()
        for _ in 0..<5 {
            let go = app.buttons["Let's Go!"]
            if go.exists && go.isHittable { go.tap(); break }
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) { next.tap() } else { break }
        }
        snap("02a-main-first-look")
        app.buttons["Settings"].tap()
        snap("02b-settings")
        // scroll settings to read all of it
        app.swipeUp()
        snap("02b-settings-2")
        app.swipeUp()
        snap("02b-settings-3")
        let done = app.buttons["Done"]
        if done.exists { done.tap() } else { app.swipeDown(velocity: .fast) }
        snap("02c-after-settings")
        app.buttons["Edit"].tap()
        snap("02d-edit")
    }


    /// Read Help word for word, then start adding a category.
    func test03_helpAndAddCategory() {
        app.launch()
        app.buttons["Settings"].tap()
        app.swipeUp()
        app.buttons["How to Use Tasquel"].tap()
        snap("03a-help-1")
        for i in 2...9 {
            app.swipeUp()
            snap("03a-help-\(i)")
        }
        // back out
        let back = app.navigationBars.buttons.element(boundBy: 0)
        if back.exists { back.tap() }
        let done = app.buttons["Done"]
        if done.waitForExistence(timeout: 2) { done.tap() }
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        snap("03b-add-category-sheet")
    }


    func openHelp() {
        app.buttons["Settings"].tap()
        app.swipeUp()
        app.buttons["How to Use Tasquel"].tap()
    }

    func closeHelp() {
        let back = app.navigationBars.buttons.element(boundBy: 0)
        if back.exists { back.tap() }
        let done = app.buttons["Done"]
        if done.waitForExistence(timeout: 2) { done.tap() }
    }

    /// Read the other Help tabs, then create Ella's card.
    func test04_helpTabsAndElla() {
        app.launch()
        openHelp()
        for tab in ["Weeks", "Cards", "Tasks", "Types", "Modes", "Dates"] {
            let b = app.buttons[tab]
            if b.waitForExistence(timeout: 2) { b.tap() } else { print("REVIEW: no tab \(tab)"); continue }
            snap("04a-help-\(tab)-1")
            for i in 2...5 { app.swipeUp(); snap("04a-help-\(tab)-\(i)") }
            for _ in 0..<5 { app.swipeDown() }
        }
        closeHelp()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        snap("04b-create-new-category")
        print("REVIEW: fields \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? $0.label })")
        print("REVIEW: buttons \(app.buttons.allElementsBoundByIndex.map { $0.label })")
    }


    func tapLast(_ label: String) {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        if let b = all.last(where: { $0.isHittable }) { b.tap() } else { print("REVIEW: no hittable \(label)") }
    }

    /// Goal 1: a card for Ella and a card for Noah; take away the cards I don't need.
    func test05_goal1_kidsCards() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        for kid in ["Ella", "Noah"] {
            app.buttons["Create New Category"].tap()
            let cont = app.buttons["Continue"]
            if cont.waitForExistence(timeout: 1.5) { cont.tap() }
            let f = app.textFields["Category name"]
            _ = f.waitForExistence(timeout: 2)
            f.tap()
            f.typeText(kid)
            snap("05a-typed-\(kid)")
            tapLast("Add Category")
            snap("05b-added-\(kid)")
        }
        let done = app.buttons["Done"]
        if done.exists { done.tap() }
        snap("05c-two-kids-cards")
        // I don't need Work, Study and the rest: delete them
        app.buttons["Delete Errands"].tap()
        snap("05d-delete-errands-confirm")
        print("REVIEW: after delete tap buttons \(app.buttons.allElementsBoundByIndex.map { $0.label })")
    }


    /// Goal 1 (cont.): Noah's card, then delete the cards I don't need.
    func test06_goal1_noahAndTidy() {
        app.launch()
        snap("06a-after-relaunch")
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        if create.waitForExistence(timeout: 2) { create.tap() }
        let f = app.textFields["Category name"]
        _ = f.waitForExistence(timeout: 2)
        f.tap()
        f.typeText("Noah")
        tapLast("Add Category")
        snap("06b-added-Noah")
        let done = app.buttons["Done"]
        if done.exists { done.tap() }
        snap("06c-two-kids-cards")
        app.buttons["Delete Errands"].tap()
        snap("06d-delete-errands-confirm")
        print("REVIEW: after delete tap buttons \(app.buttons.allElementsBoundByIndex.map { $0.label })")
    }


    /// Goal 1 (cont.): delete Errands, Work, Fitness, Study, Appointments.
    func test07_goal1_deleteDefaults() {
        app.launch()
        snap("07a-start")
        if app.buttons["Edit"].exists { app.buttons["Edit"].tap() }
        for (i, name) in ["Errands", "Work", "Fitness", "Study", "Appointments"].enumerated() {
            let del = app.buttons["Delete \(name)"]
            guard del.waitForExistence(timeout: 2) else { print("REVIEW: no delete for \(name)"); continue }
            del.tap()
            if i == 0 {
                snap("07b-delete-confirm")
                print("REVIEW: alerts \(app.alerts.count) sheets \(app.sheets.count) buttons \(app.buttons.allElementsBoundByIndex.map { $0.label })")
            }
            // confirm: a button that says Delete in an alert or action sheet
            let candidates = app.alerts.buttons.allElementsBoundByIndex + app.sheets.buttons.allElementsBoundByIndex
                + app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete' AND NOT (label BEGINSWITH 'Delete ' AND identifier == 'minus.circle.fill')")).allElementsBoundByIndex
            if let c = candidates.first(where: { $0.label.hasPrefix("Delete") && $0.label != "Delete \(name)" && $0.isHittable }) {
                print("REVIEW: confirming with \(c.label)")
                c.tap()
            } else { print("REVIEW: no confirm for \(name)") }
            Thread.sleep(forTimeInterval: 1)
        }
        snap("07c-after-deletes")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists { doneEditing.tap() }
        snap("07d-kids-only")
    }


    func sparkles() -> XCUIElement? {
        let q = app.buttons.matching(NSPredicate(format: "identifier == 'sparkles' AND label == 'Smart Add'"))
        return q.allElementsBoundByIndex.first(where: { $0.isHittable })
    }

    /// Goal 2, first phrase: open Ella's card and type it as I would.
    func test08_goal2_firstPhrase() {
        app.launch()
        let ella = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Ella'")).firstMatch
        ella.tap()
        snap("08a-ella-open")
        print("REVIEW: buttons \(app.buttons.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)" })")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task' OR label CONTAINS[c] 'Add Carry'")).firstMatch
        if add.waitForExistence(timeout: 2) { add.tap() }
        snap("08b-add-task-tapped")
        print("REVIEW: fields \(app.textFields.allElementsBoundByIndex.map { "\($0.placeholderValue ?? "")|\($0.identifier)" }) tv \(app.textViews.count)")
        print("REVIEW: buttons2 \(app.buttons.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)" })")
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap() }
        app.typeText("Ella make bed evry day")
        snap("08c-typed-phrase1")
        if let sp = sparkles() { sp.tap(); Thread.sleep(forTimeInterval: 3); snap("08d-after-sparkles") }
        else { print("REVIEW: no sparkles button") }
    }


    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        guard card.waitForExistence(timeout: 2) else { print("REVIEW: no card \(name)"); return }
        var tries = 0
        while !card.isHittable && tries < 4 { app.swipeUp(velocity: .slow); tries += 1 }
        if card.isHittable { card.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: card \(name) not hittable") }
    }

    func closeCard(_ name: String) {
        let c = app.buttons["Close \(name)"]
        if c.exists && c.isHittable { c.tap() } else {
            // tap the card's name to close it
            let n = app.staticTexts[name]
            if n.exists && n.isHittable { n.tap() } else { print("REVIEW: could not close \(name)") }
        }
        Thread.sleep(forTimeInterval: 1)
    }

    func dumpButtons(_ tag: String) {
        print("REVIEW: \(tag) buttons \(app.buttons.allElementsBoundByIndex.filter { $0.exists }.map { $0.label })")
    }

    /// Add a phrase with Smart Add; snap the result. Returns true if a goal editor opened.
    @discardableResult
    func smartAdd(_ phrase: String, shot: String) -> Bool {
        let field = app.textFields["Add task"]
        if !(field.exists && ((field.value(forKey: "hasKeyboardFocus") as? Bool) ?? false)) {
            let add = app.buttons["Add task"]
            if add.exists && add.isHittable { add.tap() } else if field.exists { field.tap() }
        }
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap() }
        app.typeText(phrase)
        snap("\(shot)-typed")
        guard let sp = sparkles() else { print("REVIEW: no sparkles for \(phrase)"); return false }
        sp.tap()
        Thread.sleep(forTimeInterval: 3)
        snap("\(shot)-result")
        let save = app.buttons["Save Goal"]
        return save.exists
    }

    /// Goal 2: the typo task came out as "eery"; take it away and type the phrase carefully.
    func test09_goal2_retypeBed() {
        app.launch()
        openCard("Ella")
        snap("09a-ella")
        // Help said: tap a card's edit button to show a trash can on each task
        app.buttons["Edit Ella"].tap()
        snap("09b-card-edit-mode")
        dumpButtons("cardedit")
        let trash = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete' AND label CONTAINS 'eery'")).firstMatch
        if trash.waitForExistence(timeout: 2) { trash.tap() } else { print("REVIEW: no trash") }
        snap("09c-deleted")
        // leave the card's edit mode (green checkmark)
        let check = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Done' AND NOT (identifier CONTAINS 'keyboard')")).allElementsBoundByIndex.first(where: { $0.isHittable })
        check?.tap()
        snap("09c2-edit-closed")
        let editor = smartAdd("Ella make bed every day", shot: "09d-p1")
        print("REVIEW: p1 editor \(editor)")
        dumpButtons("p1")
    }


    func saveGoalIfOpen(_ shot: String) {
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable {
            save.tap()
            snap("\(shot)-saved")
        }
    }

    /// Goal 2: the rest of the phrases. Ella's in Ella's card, Noah's in Noah's.
    func test10_goal2_allPhrases() {
        app.launch()
        openCard("Ella")
        snap("10a-ella-start")
        saveGoalIfOpen("10a")
        smartAdd("Ella feed Luna evry day", shot: "10b-p2")
        saveGoalIfOpen("10b-p2")
        smartAdd("Ella piano 4 days a week 20 min", shot: "10c-p3")
        saveGoalIfOpen("10c-p3")
        smartAdd("Ella 10 stickers this week for allowance", shot: "10d-p6")
        saveGoalIfOpen("10d-p6")
        // close keyboard and look at Ella's card
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists && kb.isHittable { kb.tap() }
        snap("10e-ella-card")
        app.buttons["Close Ella"].tap()
        openCard("Noah")
        smartAdd("Noah make bed every day", shot: "10f-p4")
        saveGoalIfOpen("10f-p4")
        smartAdd("Noah read 20 minuts every day", shot: "10g-p5")
        saveGoalIfOpen("10g-p5")
        if kb.exists && kb.isHittable { kb.tap() }
        snap("10h-noah-card")
        let openAll = app.buttons["Open all cards"]
        if openAll.exists { openAll.tap() }
        snap("10i-both-open")
        app.swipeUp()
        snap("10i-both-open-2")
    }


    func deleteTaskInCardEdit(card: String, contains: String) {
        app.buttons["Edit \(card)"].tap()
        let trash = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete ' AND label CONTAINS %@", contains)).firstMatch
        if trash.waitForExistence(timeout: 2) { trash.tap() } else { print("REVIEW: no trash for \(contains)"); dumpButtons("trash") }
        let done = app.buttons["Done editing \(card)"]
        if done.waitForExistence(timeout: 2) { done.tap() }
    }

    /// Goal 2 (redo after my test slip): clean out the mixed-up tasks and add the phrases again.
    func test11_goal2_redoPhrases() {
        app.launch()
        openCard("Ella")
        deleteTaskInCardEdit(card: "Ella", contains: "minElla")
        snap("11a-ella-cleaned")
        smartAdd("Ella feed Luna every day", shot: "11b-p2")
        saveGoalIfOpen("11b-p2")
        smartAdd("Ella piano 4 days a week 20 min", shot: "11c-p3")
        saveGoalIfOpen("11c-p3")
        smartAdd("Ella 10 stickers this week for allowance", shot: "11d-p6")
        saveGoalIfOpen("11d-p6")
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists && kb.isHittable { kb.tap() }
        snap("11e-ella-card")
        app.buttons["Close Ella"].tap()
        openCard("Noah")
        deleteTaskInCardEdit(card: "Noah", contains: "minuts")
        snap("11f-noah-cleaned")
        smartAdd("Noah make bed every day", shot: "11g-p4")
        saveGoalIfOpen("11g-p4")
        smartAdd("Noah read 20 minuts every day", shot: "11h-p5")
        saveGoalIfOpen("11h-p5")
        if kb.exists && kb.isHittable { kb.tap() }
        snap("11i-noah-card")
    }


    /// The button with this label that sits just below the task's name.
    func button(_ label: String, under task: String) -> XCUIElement? {
        let name = app.staticTexts[task]
        guard name.exists else { print("REVIEW: no task text \(task)"); return nil }
        let y = name.frame.minY
        let cands = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
            .filter { $0.exists && $0.frame.minY >= y - 30 }
        return cands.min(by: { $0.frame.minY < $1.frame.minY })
    }

    /// Clean up my slip, then Goal 3 (Tuesday): bed + Luna for Ella; bed + 15 min reading for Noah.
    func test12_goal3_tuesday() {
        app.launch()
        openCard("Ella")
        let edit = app.buttons["Edit Ella"]
        _ = edit.waitForExistence(timeout: 3)
        Thread.sleep(forTimeInterval: 1.5)
        deleteTaskInCardEdit(card: "Ella", contains: "minElla")
        snap("12a-ella-clean")
        // Ella made her bed: tap today's T, like a sticker on the chart
        if let t = button("Tuesday", under: "Ella make bed") {
            t.tap()
            snap("12b-ella-bed-T-tapped")
            dumpButtons("afterT")
        }
    }


    func markDayDone(_ day: String, task: String, shot: String) {
        guard let d = button(day, under: task) else { print("REVIEW: no \(day) dot for \(task)"); return }
        d.tap()
        let mark = app.buttons["Mark \(day) Done"]
        if mark.waitForExistence(timeout: 2) {
            snap("\(shot)-popup")
            mark.tap()
        } else { snap("\(shot)-popup-other"); dumpButtons("dot \(task)") }
        snap(shot)
    }

    /// Goal 3 (Tuesday), continued.
    func test13_goal3_tuesdayMarks() {
        app.launch()
        openCard("Ella")
        Thread.sleep(forTimeInterval: 1.5)
        markDayDone("Tuesday", task: "Ella make bed", shot: "13a-ella-bed-marked")
        // Luna: try the big +1 this time
        button("Add 1", under: "Ella feed Luna")?.tap()
        snap("13b-ella-luna-plus1")
        // two stickers today
        button("Add 2", under: "Ella for allowance")?.tap()
        snap("13c-ella-stickers")
        app.swipeDown()
        snap("13d-ella-top")
        app.buttons["Close Ella"].tap()
        openCard("Noah")
        Thread.sleep(forTimeInterval: 1.5)
        markDayDone("Tuesday", task: "Noah make bed", shot: "13e-noah-bed-marked")
        // read 15 minutes, not 20: Help said tap the small + beside the step and type it
        if let typeIt = button("Type an amount", under: "Noah read") {
            typeIt.tap()
            snap("13f-noah-type-amount")
            dumpButtons("typeamount")
            print("REVIEW: fields \(app.textFields.allElementsBoundByIndex.map { "\($0.label)|\($0.placeholderValue ?? "")|\(String(describing: $0.value))" })")
        }
    }


    /// Goal 3 (Tuesday): Noah's bed and 15 minutes of reading.
    func test14_goal3_noah() {
        app.launch()
        snap("14a-start")
        closeCard("Ella")
        openCard("Noah")
        markDayDone("Tuesday", task: "Noah make bed", shot: "14b-noah-bed-marked")
        if let typeIt = button("Type an amount", under: "Noah read") {
            typeIt.tap()
            snap("14c-noah-type-amount")
            dumpButtons("typeamount")
            print("REVIEW: fields \(app.textFields.allElementsBoundByIndex.map { "\($0.label)|\($0.placeholderValue ?? "")|\(String(describing: $0.value))" })")
        }
    }


    func closeAll() {
        let c = app.buttons["Close all cards"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func hideKeyboard() {
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Types an exact amount for a goal (the small + beside the step), then the check.
    func typeAmount(_ digits: String, task: String, shot: String) {
        guard let t = button("Type an amount", under: task) else { print("REVIEW: no type-amount for \(task)"); return }
        t.tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.typeText(digits)
        snap("\(shot)-typed")
        let add = app.buttons["Add amount"]
        if add.exists && add.isHittable { add.tap() } else { print("REVIEW: no Add amount"); dumpButtons("amount") }
        snap(shot)
    }

    func tapPlus(_ label: String, task: String) {
        if let b = button(label, under: task) { b.tap(); Thread.sleep(forTimeInterval: 0.5) } else { print("REVIEW: no \(label) under \(task)") }
    }

    /// Goal 3 end (Noah read 15) and Goal 4: Wednesday and Thursday.
    func test15_goal3end_goal4_wedThu() {
        app.launch()
        openCard("Noah")
        typeAmount("15", task: "Noah read", shot: "15a-noah-read-15")
        hideKeyboard()
        snap("15b-tuesday-noah-done")
        closeAll()
        snap("15c-tuesday-end")

        // Wednesday
        app.terminate()
        launch(on: "2026-12-02")
        snap("15d-wed-open")
        openCard("Ella")
        tapPlus("Add 1", task: "Ella make bed")
        tapPlus("Add 1", task: "Ella feed Luna")
        tapPlus("Add 20 minutes", task: "Ella piano")
        snap("15e-wed-ella-chores")
        typeAmount("3", task: "Ella for allowance", shot: "15f-wed-ella-3-stickers")
        hideKeyboard()
        snap("15g-wed-ella")
        closeAll()
        openCard("Noah")
        tapPlus("Add 1", task: "Noah make bed")
        tapPlus("Add 20 minutes", task: "Noah read")
        snap("15h-wed-noah")
        closeAll()
        snap("15i-wed-end")

        // Thursday
        app.terminate()
        launch(on: "2026-12-03")
        snap("15j-thu-open")
        openCard("Ella")
        tapPlus("Add 1", task: "Ella make bed")
        tapPlus("Add 20 minutes", task: "Ella piano")
        tapPlus("Add 2", task: "Ella for allowance")
        snap("15k-thu-ella")
        closeAll()
        openCard("Noah")
        tapPlus("Add 1", task: "Noah make bed")
        typeAmount("25", task: "Noah read", shot: "15l-thu-noah-read-25")
        hideKeyboard()
        snap("15m-thu-noah")
        closeAll()
        snap("15n-thu-end")
    }


    /// Goal 5 (Friday): how many stickers? Then goal 6: Noah taps Ella's bed by mistake.
    func test16_goal5_goal6_friday() {
        launch(on: "2026-12-04")
        snap("16a-fri-open")
        app.buttons["Open all cards"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("16b-fri-all-open")
        app.swipeUp()
        snap("16b-fri-all-open-2")
        app.swipeUp()
        snap("16b-fri-all-open-3")
        closeAll()
        // the days under the week's name drop the week down
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("16c-week-dropdown")
        dumpButtons("dropdown")
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goals'")).firstMatch
        if goals.exists && goals.isHittable { goals.tap(); snap("16d-dropdown-goals"); app.swipeUp(); snap("16d-dropdown-goals-2") }
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("16e-dropdown-closed")
    }


    /// Goal 6 (Friday): Noah tapped Ella's bed instead of his own. Put it right.
    func test17_goal6_mistake() {
        launch(on: "2026-12-04")
        openCard("Ella")
        // Noah's mistake: his tap lands on Ella's bed
        tapPlus("Add 1", task: "Ella make bed")
        snap("17a-noah-tapped-ellas-bed")
        // Grace: tap Friday's dot on Ella's bed to see what it has
        if let f = button("Friday", under: "Ella make bed") {
            f.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("17b-ella-friday-dot")
            dumpButtons("fridot")
        } else { print("REVIEW: no Friday dot button") }
    }


    /// Goal 6 fix (Friday), then goal 7 (Saturday): did they earn their $5?
    func test18_goal6fix_goal7_saturday() {
        launch(on: "2026-12-04")
        openCard("Ella")
        if let f = button("Friday", under: "Ella make bed") {
            f.tap()
            let clear = app.buttons["Clear Friday"]
            if clear.waitForExistence(timeout: 2) { clear.tap() } else { print("REVIEW: no Clear Friday") }
        }
        snap("18a-ella-friday-cleared")
        closeAll()
        openCard("Noah")
        markDayDone("Friday", task: "Noah make bed", shot: "18b-noah-friday-bed")
        closeAll()
        snap("18c-friday-end")

        // Saturday: allowance day
        app.terminate()
        launch(on: "2026-12-05")
        snap("18d-sat-open")
        app.buttons["Open all cards"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("18e-sat-all-open")
        app.swipeUp()
        snap("18e-sat-all-open-2")
        app.swipeUp()
        snap("18e-sat-all-open-3")
        closeAll()
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        let goals = app.buttons["Goals"]
        if goals.exists && goals.isHittable { goals.tap() }
        snap("18f-sat-goals")
        app.buttons["Week days"].tap()
    }


    /// Goal 8 (Monday): what does the new week look like?
    func test19_goal8_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("19a-mon-open")
        dumpButtons("mon")
        for i in 2...4 { app.swipeUp(); snap("19a-mon-open-\(i)") }
    }


    /// Goal 8 (Monday), continued: read Last Week, look back at last week's chart, start a fresh sticker count.
    func test20_goal8_lastWeek() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("20-start")
        if !app.buttons["Left Behind"].exists {
            // Help: the drop-down's Last Week opens it again any time that week
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 1)
            snap("20-dropdown")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).allElementsBoundByIndex.first(where: { $0.isHittable })
            if let lw = lw { lw.tap(); Thread.sleep(forTimeInterval: 1) } else { dumpButtons("dropdown-mon") }
        }
        for tab in ["Goals", "Done", "Carried Over"] {
            let b = app.buttons[tab]
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6); snap("20a-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        // pull the sheet up to read all the goals
        let goals = app.buttons["Goals"]
        if goals.exists && goals.isHittable { goals.tap() }
        let grab = app.buttons["Sheet Grabber"]
        if grab.exists { grab.swipeUp() }
        snap("20b-lastweek-goals-full")
        let close = app.buttons["Close"]
        if close.exists && close.isHittable { close.tap() }
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Open all cards"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("20c-mon-all-open")
        app.swipeUp()
        snap("20c-mon-all-open-2")
        closeAll()
        // look back at last week, like the old chart
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("20d-last-week-view")
        app.buttons["Open all cards"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("20d-last-week-view-open")
        app.swipeUp()
        snap("20d-last-week-view-open-2")
        let thisWeek = app.buttons["This Week"]
        if thisWeek.exists && thisWeek.isHittable { thisWeek.tap() }
        Thread.sleep(forTimeInterval: 1)
        closeAll()
        snap("20e-back-this-week")
    }


    /// Goal 8 end: a fresh sticker count for the new week. Goal 9: Ella tries it herself.
    func test21_goal8_freshStickers_goal9_ella() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        let close = app.buttons["Close"]
        if close.exists && close.isHittable { close.tap() }
        openCard("Ella")
        // scroll to Add Task
        let add = app.buttons["Add task"]
        if !add.isHittable { app.swipeUp(velocity: .slow) }
        smartAdd("Ella 10 stickers evry week for allowance", shot: "21a-new-stickers")
        saveGoalIfOpen("21a-new-stickers")
        hideKeyboard()
        snap("21b-ella-monday")
        app.swipeDown()
        // Goal 9: Ella marks her own bed. She taps the round circle by her chore, like a checkbox.
        let circle = app.buttons["Complete Ella make bed"]
        if circle.exists && circle.isHittable {
            circle.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("21c-ella-tapped-circle")
            dumpButtons("aftercircle")
        } else { print("REVIEW: no circle"); dumpButtons("nocircle") }
    }


    /// Goal 8 end: fix the new sticker goal (name and mode). Goal 9: Ella taps the circle by her chore.
    func test22_fixStickers_ellaCircle() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        openCard("Ella")
        app.swipeUp(velocity: .slow)
        let opts = app.buttons["Task options: Goal, Carry Over"]
        if opts.exists && opts.isHittable {
            opts.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("22a-task-options")
            dumpButtons("opts")
            let rep = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Repeating'")).allElementsBoundByIndex.first(where: { $0.isHittable })
            if let rep = rep { rep.tap(); Thread.sleep(forTimeInterval: 0.8); snap("22b-picked-repeating") } else { print("REVIEW: no Repeating") }
            // close the options if still open
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done' OR label == 'Close'")).allElementsBoundByIndex.first(where: { $0.isHittable })
            if app.buttons["Repeating"].exists, let d = done { d.tap() }
        } else { print("REVIEW: no opts button"); dumpButtons("noopts") }
        // rename: tap the name, go to its end, clear it, type the new one
        let name = app.staticTexts["Ella eery week for allowance"]
        if name.exists && name.isHittable {
            name.tap()
            let tf = app.textFields["Task name"]
            if tf.waitForExistence(timeout: 2) {
                tf.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
                tf.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 35))
                tf.typeText("Ella stickers for allowance\n")
            }
            snap("22c-renamed")
        } else { print("REVIEW: no name to rename") }
        hideKeyboard()
        snap("22d-ella-after-fix")
        app.swipeDown(); app.swipeDown()
        // Goal 9: Ella taps the round circle by "Ella make bed"
        let ring = app.otherElements["Ella make bed progress"]
        let label = app.staticTexts["Ella make bed"]
        if label.exists {
            let p = label.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: -18, dy: 0))
            p.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("22e-ella-tapped-circle")
            print("REVIEW: ring \(ring.exists ? String(describing: ring.value) : "none")")
        }
    }


    /// Goal 9: Ella taps the round circle by her chore, the way she'd tick a box.
    func test23_goal9_circleTap() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        openCard("Ella")
        snap("23a-ella-open")
        let ring = app.otherElements["Ella make bed progress"]
        if ring.exists {
            print("REVIEW: ring frame \(ring.frame)")
            ring.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 1)
            snap("23b-ella-tapped-ring")
            print("REVIEW: ring after \(String(describing: ring.value)) keyboard \(app.keyboards.count)")
        } else { print("REVIEW: no ring") }
        hideKeyboard()
        snap("23c-after")
    }

}
