import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-jordan-days"
    /// The app's "today" on day one (Wednesday). See `launch(on:)` to come back later.
    static let dayOne = "2026-12-02"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: Self.dayOne)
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
        app.launchArguments = Self.arguments(on: day)
        app.launch()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    func test01_tour() {
        app.launch()
        for i in 1...6 {
            snap("01-tour-page\(i)")
            let next = app.buttons["Next"]
            if next.exists && next.isHittable { next.tap(); continue }
            // last page: find whatever button finishes the tour
            let buttons = app.buttons.allElementsBoundByIndex.map { $0.label }
            print("REVIEW: tour buttons \(buttons)")
            break
        }
    }

    func labels(_ q: XCUIElementQuery) -> [String] { q.allElementsBoundByIndex.map { $0.label } }

    func test02_finishTourAndLook() {
        app.launch()
        var n = 0
        while app.buttons["Next"].exists && n < 6 { app.buttons["Next"].tap(); n += 1 }
        if app.buttons["Turn On Calendar Events"].exists {
            app.buttons["Turn On Calendar Events"].tap()
            allowSystemAlert()
            allowSystemAlert("Allow Full Access")
            snap("02a-calendar-turned-on")
        }
        if app.buttons["Let's Go!"].exists { app.buttons["Let's Go!"].tap() }
        snap("02b-main-screen")
        print("REVIEW: main buttons \(labels(app.buttons))")
        app.buttons["Edit"].tap()
        snap("02c-edit-mode")
        print("REVIEW: edit buttons \(labels(app.buttons))")
    }

    func tapFirst(_ names: [String]) -> String? {
        for n in names {
            let b = app.buttons[n]
            if b.exists && b.isHittable { b.tap(); return n }
        }
        return nil
    }

    func test03_goal1_familyList() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        snap("03a-add-category-sheet")
        print("REVIEW: sheet buttons \(labels(app.buttons))")
        print("REVIEW: sheet fields \(labels(app.textFields)) ph \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? "" })")
        let field = app.textFields.firstMatch
        if field.exists {
            field.tap()
            field.typeText("Family")
            snap("03b-typed-family")
            print("REVIEW: after typing buttons \(labels(app.buttons))")
            let tapped = tapFirst(["Add", "Save", "Done", "Create"])
            print("REVIEW: tapped \(tapped ?? "nothing")")
        }
        snap("03c-after-add")
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        snap("03d-main-with-family")
        print("REVIEW: main buttons \(labels(app.buttons))")
    }

    func test04_goal1_createFamily() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        _ = app.buttons["Create New Category"].waitForExistence(timeout: 3)
        app.buttons["Sheet Grabber"].swipeUp()
        snap("04a-saved-categories-full")
        print("REVIEW: saved \(labels(app.buttons))")
        app.buttons["Create New Category"].tap()
        snap("04b-create-new-category")
        print("REVIEW: new-cat buttons \(labels(app.buttons))")
        print("REVIEW: new-cat fields \(labels(app.textFields)) ph \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? "" })")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.tap()
            field.typeText("Family")
            snap("04c-typed-family")
            print("REVIEW: after typing buttons \(labels(app.buttons))")
        }
    }

    func lastHittable(_ label: String) -> XCUIElement? {
        let all = app.buttons.matching(identifier: label).allElementsBoundByIndex.filter { $0.isHittable }
        if let l = all.last { return l }
        return app.buttons.allElementsBoundByIndex.filter { $0.label == label && $0.isHittable }.last
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap() }
    }

    func test05_goal1_saveFamily() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        _ = app.buttons["Create New Category"].waitForExistence(timeout: 3)
        app.buttons["Create New Category"].tap()
        dismissKeyboardTip()
        let field = app.textFields["Category name"]
        _ = field.waitForExistence(timeout: 2)
        field.tap()
        field.typeText("Family")
        app.buttons["Icon: Folder"].tap()
        snap("05a-icon-picker")
        print("REVIEW: icon buttons \(labels(app.buttons))")
    }

    func test06_goal1_saveFamilyAndOpen() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        _ = app.buttons["Create New Category"].waitForExistence(timeout: 3)
        app.buttons["Create New Category"].tap()
        dismissKeyboardTip()
        let field = app.textFields["Category name"]
        _ = field.waitForExistence(timeout: 2)
        field.tap()
        field.typeText("Family")
        app.buttons["Icon: Folder"].tap()
        app.buttons["Home"].tap()
        snap("06a-family-home-icon")
        if let add = lastHittable("Add Category") { add.tap() }
        snap("06b-after-add-category")
        print("REVIEW: after add \(labels(app.buttons))")
        if let d = lastHittable("Done") { d.tap() }
        if app.buttons["Done Editing"].waitForExistence(timeout: 2) { app.buttons["Done Editing"].tap() }
        snap("06c-main-with-family")
        print("REVIEW: main \(labels(app.buttons))")
        let fam = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Family'")).firstMatch
        if fam.exists { fam.tap() }
        snap("06d-family-open")
        print("REVIEW: family open buttons \(labels(app.buttons))")
        print("REVIEW: family open fields \(labels(app.textFields)) ph \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? "" }) views \(app.textViews.count)")
    }

    func openFamily() {
        let fam = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Family'")).firstMatch
        if fam.waitForExistence(timeout: 3) { fam.tap() }
    }

    func dumpFields(_ tag: String) {
        print("REVIEW: \(tag) fields \(labels(app.textFields)) ph \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? "" }) views \(app.textViews.allElementsBoundByIndex.map { ($0.placeholderValue ?? "") + "|" + (($0.value as? String) ?? "") })")
    }

    func test07_goal2_explore() {
        app.launch()
        openFamily()
        app.buttons["Add task"].tap()
        dismissKeyboardTip()
        snap("07a-add-task")
        print("REVIEW: add task buttons \(labels(app.buttons))")
        dumpFields("add task")
    }

    func test08_goal2_options() {
        app.launch()
        openFamily()
        app.buttons["Add task"].tap()
        dismissKeyboardTip()
        let f = app.textFields["Add task"]
        f.typeText("Library books back")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        opts.tap()
        snap("08a-new-task-options")
        print("REVIEW: options buttons \(labels(app.buttons))")
        print("REVIEW: options texts \(labels(app.staticTexts))")
        print("REVIEW: options switches \(labels(app.switches))")
    }

    var optionsButton: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
    }

    func test09_goal2_libraryAndExploreRepeat() {
        app.launch()
        openFamily()
        app.buttons["Add task"].tap()
        dismissKeyboardTip()
        let f = app.textFields["Add task"]
        f.typeText("Library books back")
        optionsButton.tap()
        app.buttons["One-Time"].tap()
        app.buttons["Thursday"].tap()
        snap("09a-library-onetime-thursday")
        print("REVIEW: opts label now \(optionsButton.label)")
        app.buttons["Add Task"].tap()
        snap("09b-library-added")
        print("REVIEW: after add buttons \(labels(app.buttons))")
        print("REVIEW: after add texts \(labels(app.staticTexts))")
        dumpFields("after add")
        // next: Trash night, look at Repeating
        let f2 = app.textFields["Add task"]
        if f2.exists {
            if !f2.hasFocus { f2.tap() }
            f2.typeText("Trash night")
            optionsButton.tap()
            app.buttons["Repeating"].tap()
            snap("09c-trash-repeating")
            print("REVIEW: repeating buttons \(labels(app.buttons))")
            print("REVIEW: repeating texts \(labels(app.staticTexts))")
            app.buttons["Add a date"].tap()
            snap("09d-add-a-date")
            print("REVIEW: date buttons \(labels(app.buttons))")
            print("REVIEW: date texts \(labels(app.staticTexts))")
        }
    }

    var newTaskField: XCUIElement {
        app.textFields.matching(NSPredicate(format: "label BEGINSWITH 'Add'")).firstMatch
    }

    func startTask(_ name: String) {
        let f = newTaskField
        if !f.exists { app.buttons["Add task"].tap() }
        dismissKeyboardTip()
        if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
        f.typeText(name)
    }

    func test10_goal2_trashAvaWater() {
        app.launch()
        openFamily()
        app.buttons["Add task"].tap()
        dismissKeyboardTip()
        // Trash night: Repeating, Monday
        startTask("Trash night")
        optionsButton.tap()
        app.buttons["Repeating"].tap()
        app.buttons["Monday"].tap()
        snap("10a-trash-repeating-monday")
        app.buttons["Add Task"].tap()
        snap("10b-trash-added")
        // Pick up Ava early: today (Wednesday), one time
        startTask("Pick up Ava early")
        optionsButton.tap()
        snap("10c-ava-options-before")
        app.buttons["One-Time"].tap()
        app.buttons["Wednesday"].tap()
        snap("10d-ava-onetime-wednesday")
        app.buttons["Add Task"].tap()
        snap("10e-ava-added")
        // Water bill: on the 15th, every month
        startTask("Pay the water bill")
        optionsButton.tap()
        app.buttons["Repeating"].tap()
        app.buttons["Add a date"].tap()
        let rep = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Repeat'")).firstMatch
        rep.tap()
        snap("10f-water-repeat-menu")
        print("REVIEW: repeat menu buttons \(labels(app.buttons))")
    }

    func texts() -> [String] { labels(app.staticTexts).filter { !$0.isEmpty } }

    func handleMovedDialog(_ tag: String) {
        let ok = app.buttons["Moved OK"]
        if ok.waitForExistence(timeout: 1.5) {
            snap("\(tag)-moved-dialog")
            print("REVIEW: \(tag) moved dialog: \(texts())")
            ok.tap()
        }
    }

    func repeatMenu() -> XCUIElement { app.buttons["Repeat"] }

    func test11_goal2_waterAndBirthday() {
        app.launch()
        snap("11a-relaunch")
        print("REVIEW: relaunch header \(texts().prefix(3))")
        openFamily()
        snap("11b-family-on-relaunch")
        app.buttons["Add task"].tap()
        dismissKeyboardTip()
        // Water bill: the 15th, every month
        startTask("Pay the water bill")
        optionsButton.tap()
        app.buttons["Repeating"].tap()
        app.buttons["Add a date"].tap()
        repeatMenu().tap()
        app.buttons["Every Month"].tap()
        snap("11c-water-every-month")
        print("REVIEW: every month texts \(texts())")
        app.buttons["Tuesday, December 15"].tap()
        snap("11d-water-15th-picked")
        print("REVIEW: 15th texts \(texts())")
        app.buttons["Set"].tap()
        snap("11e-water-set")
        print("REVIEW: after set texts \(texts()) opts \(optionsButton.label)")
        app.buttons["Add Task"].tap()
        handleMovedDialog("11f")
        snap("11g-water-added")
        print("REVIEW: after water add \(texts())")
        // Ava's birthday: February 3, every year
        startTask("Ava's birthday")
        optionsButton.tap()
        snap("11h-bday-options")
        app.buttons["Add a date"].tap()
        repeatMenu().tap()
        app.buttons["Every Year"].tap()
        app.buttons["Next month"].tap()
        app.buttons["Next month"].tap()
        snap("11i-bday-february")
        let feb3 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Wednesday, February 3'")).firstMatch
        if feb3.exists { feb3.tap() } else { print("REVIEW: no Feb 3 \(labels(app.buttons).suffix(50))") }
        snap("11j-bday-feb3")
        print("REVIEW: bday texts \(texts())")
        app.buttons["Set"].tap()
        snap("11k-bday-set")
        print("REVIEW: bday opts \(optionsButton.label)")
        app.buttons["Add Task"].tap()
        handleMovedDialog("11l")
        snap("11m-bday-added")
        print("REVIEW: after bday add \(texts())")
        print("REVIEW: buttons \(labels(app.buttons))")
    }

    func test12_goal2_giftList() {
        app.launch()
        openFamily()
        print("REVIEW: add task btns \(app.buttons.matching(identifier: "Add task").count)")
        app.buttons.matching(identifier: "Add task").firstMatch.tap()
        dismissKeyboardTip()
        startTask("Holiday gifts")
        optionsButton.tap()
        app.buttons["List"].tap()
        snap("12a-gifts-list-type")
        print("REVIEW: list type texts \(texts())")
        app.buttons["Carry Over"].tap()
        app.buttons["Add a date"].tap()
        snap("12b-gifts-carryover-date")
        print("REVIEW: carry over date texts \(texts())")
        app.buttons["Friday, December 25"].tap()
        snap("12c-gifts-dec25")
        print("REVIEW: dec25 texts \(texts())")
        app.buttons["Set"].tap()
        snap("12d-gifts-set")
        print("REVIEW: gifts opts \(optionsButton.label) texts \(texts())")
        dumpFields("gifts before add")
    }

    func beginAdding() {
        let b = app.buttons.matching(identifier: "Add task").firstMatch
        var n = 0
        snap("zz-before-add")
        while b.frame.maxY > 770 && n < 4 {
            app.swipeUp(velocity: .slow); n += 1
            print("REVIEW: add task frame after swipe \(b.frame)")
        }
        print("REVIEW: add task frame \(b.frame) hittable \(b.isHittable)")
        b.tap()
        dismissKeyboardTip()
    }

    func test13_goal2_giftListAdd() {
        app.launch()
        openFamily()
        beginAdding()
        startTask("Holiday gifts")
        optionsButton.tap()
        app.buttons["List"].tap()
        app.buttons["Carry Over"].tap()
        app.buttons["Add a date"].tap()
        app.buttons["Friday, December 25"].tap()
        app.buttons["Set"].tap()
        app.buttons["Add Task"].tap()
        handleMovedDialog("13a")
        snap("13b-gifts-added")
        print("REVIEW: gifts added buttons \(labels(app.buttons))")
        print("REVIEW: gifts added texts \(texts())")
        dumpFields("gifts added")
    }

    func test14_goal2_giftItemsAndReview() {
        app.launch()
        openFamily()
        var item = app.textFields["Add item"]
        if !item.waitForExistence(timeout: 2) {
            print("REVIEW: no Add item field; buttons \(labels(app.buttons))")
            let ex = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Expand'")).firstMatch
            if ex.exists { ex.tap() }
            item = app.textFields["Add item"]
        }
        snap("14a-gifts-before-items")
        if item.waitForExistence(timeout: 2) {
            item.tap()
            dismissKeyboardTip()
            typeLines(["Ava: art set", "Leo: Lego", "Grandma: scarf"], into: item)
        }
        snap("14b-gifts-items-typed")
        print("REVIEW: items texts \(texts())")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("14c-family-this-week")
        print("REVIEW: this week family \(texts())")
        // where did the trash and Ava's pickup go?
        app.buttons["Next week"].tap()
        snap("14d-next-week")
        openFamily()
        snap("14e-next-week-family")
        print("REVIEW: next week family \(texts())")
        print("REVIEW: next week buttons \(labels(app.buttons))")
    }

    func test15_goal2_giftItems() {
        app.launch()
        openFamily()
        app.buttons["Add item to Holiday gifts"].tap()
        dismissKeyboardTip()
        let item = app.textFields["Add item"]
        if item.waitForExistence(timeout: 2) {
            typeLines(["Ava: art set", "Leo: Lego", "Grandma: scarf"], into: item)
        } else { print("REVIEW: no item field \(labels(app.textFields))") }
        snap("15a-gifts-items-typed")
        print("REVIEW: items texts \(texts())")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("15b-family-this-week-done")
        print("REVIEW: buttons \(labels(app.buttons))")
    }

    func test16_goal2_fixAvaDay() {
        app.launch()
        app.buttons["Next week"].tap()
        openFamily()
        app.buttons["Change day of Pick up Ava early"].tap()
        snap("16a-change-day-ava")
        print("REVIEW: change day buttons \(labels(app.buttons))")
        print("REVIEW: change day texts \(texts())")
    }

    func avaRowOptions() -> XCUIElement {
        // the "Task options" button that sits on the same row as the given task
        let row = app.buttons["Complete Pick up Ava early"]
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        return all.min(by: { abs($0.frame.midY - row.frame.midY) < abs($1.frame.midY - row.frame.midY) })!
    }

    func test17_goal2_fixAvaDayAgain() {
        app.launch()
        app.buttons["Next week"].tap()
        openFamily()
        let chip = app.buttons["Change day of Pick up Ava early"]
        chip.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("17a-change-day-tap2")
        print("REVIEW: after chip texts \(texts())")
        print("REVIEW: after chip other buttons \(labels(app.buttons).filter { !$0.hasPrefix("Complete") && !$0.hasPrefix("Open") })")
        // try the options button on the row
        avaRowOptions().tap()
        snap("17b-ava-task-options")
        print("REVIEW: task options texts \(texts())")
        print("REVIEW: task options buttons \(labels(app.buttons).suffix(30))")
    }

    func test18_goal2_moveAvaToToday() {
        app.launch()
        app.buttons["Next week"].tap()
        openFamily()
        let chip = app.buttons["Change day of Pick up Ava early"]
        chip.press(forDuration: 1.0)
        snap("18a-chip-long-press")
        print("REVIEW: long press texts \(texts().suffix(12)) buttons \(labels(app.buttons).suffix(12))")
        if !app.buttons["Add a date"].exists { avaRowOptions().tap() }
        app.buttons["Add a date"].tap()
        snap("18b-ava-date-picker")
        print("REVIEW: ava date texts \(texts().suffix(8))")
        app.buttons["Wednesday, December 2"].tap()
        snap("18c-ava-dec2")
        print("REVIEW: ava dec2 texts \(texts().suffix(8))")
        app.buttons["Set"].tap()
        snap("18d-ava-set")
        print("REVIEW: ava set texts \(texts().suffix(8))")
        if let d = lastHittable("Done") { d.tap() }
        handleMovedDialog("18e")
        snap("18f-after-done")
        print("REVIEW: after done texts \(texts())")
        if app.buttons["Back to This Week"].exists { app.buttons["Back to This Week"].firstMatch.tap() }
        openFamily()
        snap("18g-this-week-family")
        print("REVIEW: this week texts \(texts())")
    }

    func test19_goal2_readdAvaThisWeek() {
        app.launch()
        openFamily()
        beginAdding()
        startTask("Pick up Ava early")
        optionsButton.tap()
        app.buttons["One-Time"].tap()
        app.buttons["Wednesday"].tap()
        snap("19a-ava-again-options")
        print("REVIEW: ava again hint \(texts().suffix(10))")
        app.buttons["Add Task"].tap()
        handleMovedDialog("19b")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("19c-this-week-with-ava")
        print("REVIEW: this week \(texts())")
        // remove the copy in next week
        app.buttons["Next week"].tap()
        openFamily()
        let row = app.staticTexts["Pick up Ava early"]
        row.swipeLeft()
        snap("19d-swipe-left-ava")
        print("REVIEW: swipe buttons \(labels(app.buttons).suffix(15))")
        let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).allElementsBoundByIndex.filter { $0.isHittable }
        print("REVIEW: delete candidates \(del.map { $0.label })")
        if let d = del.first(where: { !$0.label.contains("Family") }) { d.tap() }
        snap("19e-after-delete")
        print("REVIEW: after delete \(texts())")
    }

    func test20_goal2_deleteNextWeekCopy() {
        app.launch()
        app.buttons["Next week"].tap()
        openFamily()
        app.buttons["Edit Family"].tap()
        snap("20a-edit-family")
        print("REVIEW: edit family buttons \(labels(app.buttons))")
        print("REVIEW: edit family texts \(texts())")
        app.buttons["Delete Pick up Ava early"].tap()
        snap("20b-deleted-next-week-ava")
        print("REVIEW: after delete texts \(texts()) buttons \(labels(app.buttons).filter { $0.contains("Undo") || $0.contains("Delete") && $0.contains("Ava early") })")
        app.buttons["Done editing Family"].tap()
        snap("20c-next-week-family-after")
        print("REVIEW: next week after \(texts())")
    }

    func test21_goal3_weekAtAGlance() {
        app.launch()
        snap("21a-home")
        app.buttons["Week days"].tap()
        snap("21b-week-days-dropdown")
        print("REVIEW: dropdown texts \(texts())")
        print("REVIEW: dropdown buttons \(labels(app.buttons))")
    }

    func test22_goal3_calendarButton() {
        app.launch()
        app.buttons["Calendar and events"].tap()
        snap("22a-calendar-sheet")
        print("REVIEW: calendar texts \(texts())")
        print("REVIEW: calendar buttons \(labels(app.buttons))")
        if app.buttons["Weeks"].exists { app.buttons["Weeks"].tap(); snap("22b-calendar-weeks"); print("REVIEW: weeks texts \(texts())") }
    }

    func test23_goal4_checkOffFromWeekView() {
        app.launch()
        app.buttons["Week days"].tap()
        let lib = app.buttons.matching(identifier: "Library books back").allElementsBoundByIndex
        print("REVIEW: lib frames \(lib.map { "\($0.frame) \($0.value ?? "")" })")
        let box = app.buttons.allElementsBoundByIndex.filter { $0.label == "Library books back" }.min(by: { $0.frame.minX < $1.frame.minX })
        box?.tap()
        snap("23a-library-checked-in-dropdown")
        print("REVIEW: after check texts \(texts())")
        // find the gift list from here
        app.buttons["Carry Over"].tap()
        snap("23b-dropdown-carry-over-tab")
        print("REVIEW: carry over tab texts \(texts())")
        let giftRow = app.buttons.allElementsBoundByIndex.filter { $0.label.hasPrefix("Holiday gifts") }.max(by: { $0.frame.width < $1.frame.width })
        print("REVIEW: gift rows \(app.buttons.allElementsBoundByIndex.filter { $0.label.hasPrefix("Holiday gifts") }.map { "\($0.label) \($0.frame)" })")
        giftRow?.tap()
        snap("23c-after-tap-gift-row")
        print("REVIEW: after gift tap texts \(texts())")
        // confirm library books in the Family card
        let fam = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Family'")).firstMatch
        if fam.exists { fam.tap() }
        snap("23d-family-card-check")
        print("REVIEW: family complete buttons \(app.buttons.allElementsBoundByIndex.filter { $0.label.contains("Library") }.map { "\($0.label) v=\($0.value ?? "")" })")
        print("REVIEW: family texts \(texts())")
    }

    func test24_goal3_nextWeekDropdown() {
        app.launch()
        app.buttons["Next week"].tap()
        app.buttons.matching(identifier: "Week days").firstMatch.tap()
        snap("24a-next-week-dropdown")
        print("REVIEW: next week dropdown texts \(texts())")
        app.buttons["Goals"].tap()
        snap("24b-dropdown-goals-tab")
        app.buttons["One-Time"].tap()
        snap("24c-dropdown-onetime-tab")
        print("REVIEW: one-time tab texts \(texts())")
    }

    func rowOptions(_ name: String) -> XCUIElement {
        let row = app.buttons.allElementsBoundByIndex.first { $0.label == "Complete \(name)" || $0.label == "Mark \(name) incomplete" }!
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        return all.min(by: { abs($0.frame.midY - row.frame.midY) < abs($1.frame.midY - row.frame.midY) })!
    }

    func test25_goal5_trashToTuesday() {
        app.launch()
        app.buttons["Next week"].tap()
        openFamily()
        rowOptions("Trash night").tap()
        snap("25a-trash-options")
        print("REVIEW: trash opts texts \(texts().suffix(12))")
        app.buttons["Tuesday"].tap()
        snap("25b-trash-tuesday")
        print("REVIEW: trash tue texts \(texts().suffix(12))")
        if let d = lastHittable("Done") { d.tap() }
        handleMovedDialog("25c")
        snap("25d-trash-after")
        print("REVIEW: trash after \(app.staticTexts.allElementsBoundByIndex.filter { $0.label == "Trash night" }.map { "\($0.value ?? "")" }) texts \(texts())")
        app.buttons["Next week"].tap()
        snap("25e-week-after-next")
        print("REVIEW: week after next \(app.staticTexts.allElementsBoundByIndex.filter { $0.label == "Trash night" }.map { "\($0.value ?? "")" }) texts \(texts().prefix(14))")
    }

    func test26_goal6_addMorningTasks() {
        app.launch()
        openFamily()
        beginAdding()
        startTask("Pack lunches")
        optionsButton.tap()
        snap("26a-pack-lunches-options")
        print("REVIEW: pack opts \(optionsButton.label) \(texts().suffix(10))")
        if app.buttons["Any day"].exists { app.buttons["Any day"].tap() }
        app.buttons["Add Task"].tap()
        handleMovedDialog("26b")
        startTask("Sign reading log")
        newTaskField.typeText("\n")
        Thread.sleep(forTimeInterval: 0.5)
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        snap("26c-family-with-morning")
        print("REVIEW: family texts \(texts())")
        app.buttons["Edit Family"].tap()
        snap("26d-edit-family-handles")
        print("REVIEW: edit buttons \(labels(app.buttons).filter { !$0.hasPrefix("Open ") })")
        print("REVIEW: edit others \(app.otherElements.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty })")
    }

    func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    func dragRow(_ name: String, toAbove target: String, nudge: CGFloat = -12) {
        let del = app.buttons.allElementsBoundByIndex.first { $0.label == "Delete \(name)" }!
        let tgt = app.buttons.allElementsBoundByIndex.first { $0.label == "Delete \(target)" }!
        let hx = del.frame.maxX + 34
        print("REVIEW: drag \(name) from y \(del.frame.midY) to above \(target) y \(tgt.frame.midY)")
        point(hx, del.frame.midY).press(forDuration: 0.8, thenDragTo: point(hx, tgt.frame.midY + nudge), withVelocity: .slow, thenHoldForDuration: 0.5)
    }

    func familyOrder() -> [String] {
        let names = ["Pack lunches", "Library books back", "Pay the water bill", "Sign reading log", "Ava's birthday", "Holiday gifts", "Pick up Ava early", "Trash night"]
        return app.staticTexts.allElementsBoundByIndex.filter { names.contains($0.label) }.sorted { $0.frame.minY < $1.frame.minY }.map { $0.label }
    }

    func test27_goal6_reorderAndGiveDay() {
        app.launch()
        openFamily()
        app.buttons["Edit Family"].tap()
        snap("27-edit-start")
        var n = 0
        while !app.buttons.allElementsBoundByIndex.contains(where: { $0.label == "Delete Sign reading log" && $0.frame.maxY < 760 }) && n < 3 {
            app.swipeUp(velocity: .slow); n += 1
        }
        print("REVIEW: order at start \(familyOrder())")
        dragRow("Pack lunches", toAbove: "Library books back")
        snap("27a-dragged-pack-lunches")
        print("REVIEW: order after drag 1 \(familyOrder())")
        dragRow("Sign reading log", toAbove: "Ava's birthday")
        snap("27b-dragged-reading-log")
        print("REVIEW: order after drag 2 \(familyOrder())")
        app.buttons["Done editing Family"].tap()
        snap("27c-order-I-like")
        let before = familyOrder()
        print("REVIEW: order I like \(before)")
        // give the middle task a day this week
        let middle = before[before.count / 2]
        print("REVIEW: middle task \(middle)")
        rowOptions(middle).tap()
        app.buttons["Friday"].tap()
        snap("27d-middle-friday-options")
        print("REVIEW: middle opts \(texts().suffix(10))")
        if let d = lastHittable("Done") { d.tap() }
        handleMovedDialog("27e")
        snap("27f-after-day")
        print("REVIEW: order after day \(familyOrder())")
        print("REVIEW: middle value \(app.staticTexts[middle].value ?? "")")
    }

    func bringIntoView(_ name: String) {
        var n = 0
        func visible() -> Bool {
            app.buttons.allElementsBoundByIndex.contains { ($0.label == "Complete \(name)" || $0.label == "Mark \(name) incomplete") && $0.frame.minY > 140 && $0.frame.maxY < 760 }
        }
        while !visible() && n < 4 { app.swipeUp(velocity: .slow); n += 1 }
    }

    func test28_goal6_giveMiddleADay() {
        app.launch()
        openFamily()
        snap("28a-order-on-open")
        let before = familyOrder()
        print("REVIEW: order before \(before)")
        bringIntoView("Sign reading log")
        rowOptions("Sign reading log").tap()
        app.buttons["Friday"].tap()
        snap("28b-reading-log-friday")
        print("REVIEW: middle opts \(texts().suffix(10))")
        if let d = lastHittable("Done") { d.tap() }
        handleMovedDialog("28c")
        snap("28d-after-day")
        print("REVIEW: order after day \(familyOrder())")
        print("REVIEW: value \(app.staticTexts["Sign reading log"].value ?? "")")
        app.terminate()
        app.launch()
        openFamily()
        snap("28e-after-relaunch")
        print("REVIEW: order after relaunch \(familyOrder())")
        app.buttons["Week days"].tap()
        snap("28f-dropdown-with-friday")
        print("REVIEW: dropdown \(texts())")
    }

    func popoverDateButton() -> XCUIElement? {
        let c = app.buttons.allElementsBoundByIndex.filter { ($0.label == "Add a date" || $0.label.hasPrefix("Change date") || $0.label.hasPrefix("Date")) && $0.isHittable }
        print("REVIEW: date buttons \(c.map { "\($0.label) \($0.frame)" })")
        return c.max(by: { $0.frame.minY < $1.frame.minY })
    }

    func test29_goal7_giftsEveryYear() {
        app.launch()
        openFamily()
        bringIntoView("Holiday gifts")
        rowOptions("Holiday gifts").tap()
        snap("29a-gift-options")
        print("REVIEW: gift opts texts \(texts().suffix(10)) buttons \(labels(app.buttons).suffix(14))")
        app.buttons["Repeating"].tap()
        snap("29b-gift-repeating")
        print("REVIEW: gift repeating hint \(texts().suffix(4))")
        let cal = app.buttons.allElementsBoundByIndex.filter { $0.isHittable && ($0.label.contains("date") || $0.label.contains("Date") || $0.label.contains("Dec")) }
        print("REVIEW: cal candidates \(cal.map { "\($0.label) \($0.frame)" })")
    }

    func dateButtonInPopover() -> XCUIElement? {
        app.buttons.allElementsBoundByIndex.first { $0.isHittable && ($0.label == "Add a date" || $0.label.hasPrefix("Date:")) }
    }

    func test30_goal7_giftsYearlyAndChecks() {
        app.launch()
        openFamily()
        bringIntoView("Holiday gifts")
        rowOptions("Holiday gifts").tap()
        print("REVIEW: gift hint now \(texts().suffix(1))")
        if app.buttons["Repeating"].exists { app.buttons["Repeating"].tap() }
        dateButtonInPopover()?.tap()
        snap("30a-gift-date-picker")
        print("REVIEW: gift picker texts \(texts().suffix(6))")
        repeatMenu().tap()
        app.buttons["Every Year"].tap()
        snap("30b-gift-every-year")
        print("REVIEW: gift every year texts \(texts().suffix(6))")
        app.buttons["Set"].tap()
        snap("30c-gift-set")
        print("REVIEW: gift hint after set \(texts().suffix(2))")
        if let d = lastHittable("Done") { d.tap() }
        handleMovedDialog("30d")
        snap("30e-gift-row")
        print("REVIEW: gift row value \(app.staticTexts["Holiday gifts"].value ?? "")")
        for name in ["Pay the water bill", "Ava's birthday"] {
            bringIntoView(name)
            rowOptions(name).tap()
            let tag = name.hasPrefix("Pay") ? "30f-water" : "30h-bday"
            snap("\(tag)-options")
            print("REVIEW: \(name) hint \(texts().suffix(1))")
            dateButtonInPopover()?.tap()
            snap("\(tag)-date")
            print("REVIEW: \(name) picker \(texts().suffix(6))")
            if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
            if let d = lastHittable("Done") { d.tap() }
        }
    }

    func test31_goal8_mistakes() {
        app.launch()
        openFamily()
        bringIntoView("Holiday gifts")
        app.buttons["Complete Ava: art set"].tap()   // bought it, for real
        snap("31a-art-set-checked")
        // the wrong one
        let wrong = app.buttons.allElementsBoundByIndex.first { $0.label == "Complete Pay the water bill" && $0.isHittable }
        wrong?.tap()
        snap("31b-wrong-checked")
        print("REVIEW: after wrong check \(texts().prefix(12)) btns \(labels(app.buttons).filter { $0.contains("water") || $0.contains("Undo") })")
        let undoCheck = app.buttons.allElementsBoundByIndex.first { $0.label == "Mark Pay the water bill incomplete" && $0.isHittable }
        undoCheck?.tap()
        snap("31c-wrong-unchecked")
        print("REVIEW: after uncheck btns \(labels(app.buttons).filter { $0.contains("water") })")
        // delete one I needed
        app.buttons["Edit Family"].tap()
        let del = app.buttons.allElementsBoundByIndex.first { $0.label == "Delete Sign reading log" }
        del?.tap()
        snap("31d-deleted-reading-log")
        print("REVIEW: after delete texts \(texts().prefix(4)) undo \(labels(app.buttons).filter { $0.contains("Undo") })")
        Thread.sleep(forTimeInterval: 1.5)
        let undo = app.buttons["Undo delete"]
        if undo.exists { undo.tap() } else { print("REVIEW: no undo visible") }
        snap("31e-after-undo")
        print("REVIEW: after undo order \(familyOrder())")
        app.buttons["Done editing Family"].tap()
        snap("31f-family-after-mistakes")
        print("REVIEW: final order \(familyOrder())")
    }

    func test32_goal8_findDeleted() {
        app.launch()
        // try 1: main Edit mode
        app.buttons["Edit"].tap()
        snap("32a-edit-mode-look-for-undo")
        print("REVIEW: edit mode buttons \(labels(app.buttons).filter { !$0.hasPrefix("Delete") && !$0.hasPrefix("Pin") })")
        app.buttons["Done Editing"].tap()
        // try 2: Settings
        app.buttons["Settings"].tap()
        snap("32b-settings-top")
        print("REVIEW: settings texts \(texts())")
        print("REVIEW: settings buttons \(labels(app.buttons))")
        app.swipeUp()
        snap("32c-settings-more")
        print("REVIEW: settings more texts \(texts())")
        app.swipeUp()
        snap("32d-settings-bottom")
        print("REVIEW: settings bottom texts \(texts())")
    }

    func test33_goal8_help() {
        app.launch()
        app.buttons["Settings"].tap()
        app.swipeUp()
        let help = app.buttons["How to Use Tasquel"]
        help.tap()
        snap("33a-help-top")
        var seen: [String] = []
        for i in 0..<8 {
            for t in texts() where !seen.contains(t) { seen.append(t) }
            print("REVIEW: help buttons p\(i) \(labels(app.buttons).filter { !$0.hasPrefix("Open ") })")
            app.swipeUp()
        }
        snap("33b-help-bottom")
        print("REVIEW: HELP TEXT START")
        for t in seen { print("REVIEW: H| \(t)") }
    }

    func test34_goal8_helpTabsAndRedo() {
        app.launch()
        app.buttons["Settings"].tap()
        app.swipeUp()
        app.buttons["How to Use Tasquel"].tap()
        for tab in ["Tasks", "Dates", "Modes"] {
            app.buttons[tab].tap()
            Thread.sleep(forTimeInterval: 0.6)
            var seen: [String] = []
            for _ in 0..<3 { for t in texts() where !seen.contains(t) { seen.append(t) }; app.swipeUp() }
            snap("34-help-\(tab)")
            for t in seen where t.count > 30 { print("REVIEW: \(tab)| \(t)") }
            for _ in 0..<3 { app.swipeDown() }
        }
        let done = app.buttons.allElementsBoundByIndex.filter { $0.label == "Done" && $0.isHittable }
        done.forEach { if $0.exists && $0.isHittable { $0.tap() } }
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        // re-add the deleted task, then try a delete + Undo at a human pace
        openFamily()
        beginAdding()
        startTask("Sign reading log")
        optionsButton.tap()
        app.buttons["Carry Over"].tap()
        app.buttons["Friday"].tap()
        app.buttons["Add Task"].tap()
        handleMovedDialog("34r")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        app.buttons["Edit Family"].tap()
        app.buttons.allElementsBoundByIndex.first { $0.label == "Delete Sign reading log" }?.tap()
        let undo = app.buttons["Undo delete"]
        if undo.waitForExistence(timeout: 1) { undo.tap(); print("REVIEW: undo tapped quickly") } else { print("REVIEW: undo missing even at once") }
        snap("34s-after-quick-undo")
        print("REVIEW: order after quick undo \(familyOrder())")
        app.buttons["Done editing Family"].tap()
    }

    func test35_goal8_readdAndQuickUndo() {
        app.launch()
        openFamily()
        beginAdding()
        startTask("Sign reading log")
        optionsButton.tap()
        app.buttons["Carry Over"].tap()
        app.buttons["Friday"].tap()
        app.buttons["Add Task"].tap()
        handleMovedDialog("35r")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        app.buttons["Edit Family"].tap()
        var n = 0
        while !app.buttons.allElementsBoundByIndex.contains(where: { $0.label == "Delete Sign reading log" && $0.frame.maxY < 760 }) && n < 3 { app.swipeUp(velocity: .slow); n += 1 }
        dragRow("Sign reading log", toAbove: "Ava's birthday")
        print("REVIEW: order after re-add + drag \(familyOrder())")
        app.buttons.allElementsBoundByIndex.first { $0.label == "Delete Sign reading log" }?.tap()
        let undo = app.buttons["Undo delete"]
        if undo.waitForExistence(timeout: 1) { undo.tap(); print("REVIEW: undo tapped quickly") } else { print("REVIEW: undo missing even at once") }
        snap("35a-after-quick-undo")
        print("REVIEW: order after quick undo \(familyOrder())")
        app.buttons["Done editing Family"].tap()
        snap("35b-family-end-day1")
        print("REVIEW: values \(app.staticTexts.allElementsBoundByIndex.filter { $0.value != nil && !($0.value as? String ?? "").isEmpty }.map { "\($0.label)=\($0.value!)" })")
    }

    func test36_goal9_mondayDec7() {
        launch(on: "2026-12-07")
        snap("36a-dec7-first-screen")
        print("REVIEW: dec7 first texts \(texts())")
        print("REVIEW: dec7 first buttons \(labels(app.buttons))")
    }

    func test37_goal9_dec7LookAround() {
        launch(on: "2026-12-07")
        snap("37-dec7-relaunch")
        openFamily()
        snap("37c-dec7-family")
        print("REVIEW: dec7 family texts \(texts())")
        print("REVIEW: dec7 values \(app.staticTexts.allElementsBoundByIndex.filter { !($0.value as? String ?? "").isEmpty }.map { "\($0.label)=\($0.value!)" })")
        print("REVIEW: dec7 check buttons \(labels(app.buttons).filter { $0.hasPrefix("Complete") || $0.hasPrefix("Mark") })")
        bringIntoView("Holiday gifts")
        snap("37d-dec7-family-gifts")
        app.buttons.matching(identifier: "Week days").firstMatch.tap()
        snap("37e-dec7-dropdown")
        print("REVIEW: dec7 dropdown \(texts())")
        app.buttons["Carry Over"].tap()
        snap("37f-dec7-dropdown-carry")
        print("REVIEW: dec7 dropdown carry \(texts())")
        app.buttons.matching(identifier: "Week days").firstMatch.tap()
        app.buttons["Previous week"].tap()
        openFamily()
        snap("37g-last-week-family")
        print("REVIEW: last week texts \(texts())")
        print("REVIEW: last week buttons \(labels(app.buttons).filter { !$0.hasPrefix("Open ") })")
    }

    func test37x_unused() {
        launch(on: "2026-12-07")
        app.buttons["Sheet Grabber"].swipeUp()
        snap("37a-last-week-full")
        print("REVIEW: full sheet texts \(texts())")
        print("REVIEW: full sheet buttons \(labels(app.buttons).filter { !$0.hasPrefix("Open ") })")
        app.swipeUp()
        snap("37b-last-week-bottom")
        print("REVIEW: sheet bottom texts \(texts())")
        print("REVIEW: sheet bottom buttons \(labels(app.buttons).filter { !$0.hasPrefix("Open ") })")
    }

    func lookOnDay(_ day: String, _ tag: String) {
        launch(on: day)
        snap("\(tag)a-first-screen")
        print("REVIEW: \(tag) first texts \(texts())")
        if app.buttons["Sheet Grabber"].exists {
            app.buttons["Sheet Grabber"].swipeUp()
            snap("\(tag)b-rollup-full")
            print("REVIEW: \(tag) rollup texts \(texts())")
            print("REVIEW: \(tag) rollup buttons \(labels(app.buttons).filter { !$0.hasPrefix("Open ") })")
            app.swipeUp()
            snap("\(tag)c-rollup-bottom")
            print("REVIEW: \(tag) rollup bottom texts \(texts())")
            if let d = lastHittable("Done") { d.tap() }
        }
        openFamily()
        snap("\(tag)d-family")
        print("REVIEW: \(tag) family texts \(texts())")
        print("REVIEW: \(tag) values \(app.staticTexts.allElementsBoundByIndex.filter { !($0.value as? String ?? "").isEmpty }.map { "\($0.label)=\($0.value!)" })")
        print("REVIEW: \(tag) checks \(labels(app.buttons).filter { $0.hasPrefix("Complete") || $0.hasPrefix("Mark") })")
        if app.staticTexts["Holiday gifts"].exists {
            bringIntoView("Holiday gifts")
            snap("\(tag)e-family-gifts")
            rowOptions("Holiday gifts").tap()
            snap("\(tag)f-gift-options")
            print("REVIEW: \(tag) gift hint \(texts().suffix(2))")
            if let d = lastHittable("Done") { d.tap() }
        }
        app.buttons.matching(identifier: "Week days").firstMatch.tap()
        snap("\(tag)g-dropdown")
        print("REVIEW: \(tag) dropdown \(texts().suffix(8))")
    }

    func test38_goal9_dec21() { lookOnDay("2026-12-21", "38") }
    func test39_goal9_dec28() { lookOnDay("2026-12-28", "39") }

    func test40_goal9_whenBack() {
        launch(on: "2026-12-28")
        if let d = lastHittable("Done"), app.buttons["Sheet Grabber"].exists { d.tap() }
        for (i, wk) in ["Jan 4", "Jan 11"].enumerated() {
            app.buttons["Next week"].tap()
            openFamily()
            snap("40\(i)-family-\(wk.replacingOccurrences(of: " ", with: ""))")
            print("REVIEW: \(wk) texts \(texts())")
            print("REVIEW: \(wk) values \(app.staticTexts.allElementsBoundByIndex.filter { !($0.value as? String ?? "").isEmpty }.map { "\($0.label)=\($0.value!)" })")
        }
        app.buttons["Calendar and events"].tap()
        app.buttons["Weeks"].tap()
        var n = 0
        while !(app.staticTexts["December 2027"].exists && app.staticTexts["December 2027"].isHittable) && n < 30 {
            app.swipeUp(velocity: .fast); n += 1
        }
        snap("40w-weeks-dec-2027")
        print("REVIEW: weeks scrolled \(n) texts \(texts().suffix(20))")
        print("REVIEW: weeks buttons \(labels(app.buttons).suffix(50))")
    }

    func jumpToWeek(_ label: String) {
        app.buttons["Calendar and events"].tap()
        app.buttons["Weeks"].tap()
        let target = app.buttons[label].firstMatch
        var n = 0
        while !(target.exists && target.isHittable) && n < 30 { app.swipeUp(velocity: .fast); n += 1 }
        target.tap()
        app.buttons["Go"].tap()
    }

    func test41_goal10_speedAndNextYear() {
        launch(on: "2026-12-28")
        if app.buttons["Sheet Grabber"].exists, let d = lastHittable("Done") { d.tap() }
        snap("41a-home-dec28")
        // Goal 10: one weekly Tuesday task, counting taps
        openFamily()                       // tap 1
        beginAdding()                      // tap 2
        startTask("Swim lesson")           // typing
        optionsButton.tap()                // tap 3
        app.buttons["Repeating"].tap()     // tap 4
        app.buttons["Tuesday"].tap()       // tap 5
        snap("41b-swim-options")
        print("REVIEW: swim hint \(texts().suffix(1))")
        app.buttons["Add Task"].tap()      // tap 6
        handleMovedDialog("41c")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }   // tap 7 (keyboard away)
        snap("41d-swim-added")
        print("REVIEW: swim value \(app.staticTexts["Swim lesson"].value ?? "") texts \(texts())")
        // when is the gift list back? look in next year's weeks
        for (wk, tag) in [("Week of November 22, 2027", "41e"), ("Week of December 20, 2027", "41f")] {
            jumpToWeek(wk)
            openFamily()
            snap("\(tag)-family-\(wk.suffix(16).replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ",", with: ""))")
            print("REVIEW: \(wk) texts \(texts())")
            print("REVIEW: \(wk) values \(app.staticTexts.allElementsBoundByIndex.filter { !($0.value as? String ?? "").isEmpty }.map { "\($0.label)=\($0.value!)" })")
        }
        app.buttons["Back to This Week"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close all'")).firstMatch.tap()
        snap("41g-end-of-first-day-home")
        print("REVIEW: end home \(labels(app.buttons).filter { $0.hasPrefix("Open ") })")
    }
}
