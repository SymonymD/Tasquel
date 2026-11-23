import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-marcus"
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

    func test01_lookAround() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        snap("01a-home-after-skip")
        // just looking: open one card to see what's inside
        let errands = app.buttons["Open Errands, no tasks yet"]
        if errands.waitForExistence(timeout: 3) { errands.tap() }
        snap("01b-errands-open")
    }

    func test02_hobbiesTry1() {
        app.launch()
        let edit = app.buttons["Edit"]
        XCTAssert(edit.waitForExistence(timeout: 5))
        edit.tap()
        snap("02a-edit-tapped")
    }

    func test03_hobbiesAddCategory() {
        app.launch()
        let edit = app.buttons["Edit"]
        XCTAssert(edit.waitForExistence(timeout: 5))
        edit.tap()
        app.buttons["Add Category"].tap()
        snap("03a-add-category-sheet")
    }

    func test04_hobbiesScrollSaved() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let grabber = app.buttons["Sheet Grabber"]
        _ = grabber.waitForExistence(timeout: 3)
        // drag the sheet up, then scroll the list
        app.staticTexts["Saved Categories"].swipeUp()
        snap("04a-saved-scrolled")
        let all = app.buttons.allElementsBoundByIndex.map { $0.label }
        print("REVIEW: buttons \(all)")
    }

    func test05_hobbiesCreateNew() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 3))
        create.tap()
        snap("05a-create-new-category")
    }

    func test06_hobbiesNameAndIcon() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 3))
        create.tap()
        let name = app.textFields["Category name"]
        XCTAssert(name.waitForExistence(timeout: 3))
        name.typeText("Hobbies")
        snap("06a-hobbies-typed")
        app.buttons["Icon: Folder"].tap()
        snap("06b-icon-picker")
        let labels = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        print("REVIEW: icon buttons \(labels)")
    }

    func test07_hobbiesCreate() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssert(create.waitForExistence(timeout: 3))
        create.tap()
        let name = app.textFields["Category name"]
        XCTAssert(name.waitForExistence(timeout: 3))
        name.typeText("Hobbies")
        app.buttons["Icon: Folder"].tap()
        let music = app.buttons["Music"]
        if music.waitForExistence(timeout: 2) { music.tap() }
        snap("07a-music-picked")
        // the Add Category button inside the sheet (not the toolbar +)
        let sheetAdd = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.last!
        sheetAdd.tap()
        snap("07b-after-add")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { done.tap() }
        snap("07c-sheet-closed")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.waitForExistence(timeout: 2) { doneEditing.tap() }
        snap("07d-home-with-hobbies")
    }

    func test08_hobbiesHome() {
        app.launch()
        snap("08a-home")
        let hob = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Hobbies'")).firstMatch
        if hob.waitForExistence(timeout: 3) { hob.tap() }
        snap("08b-hobbies-open")
    }

    func openHobbies() {
        let hob = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Hobbies'")).firstMatch
        if hob.waitForExistence(timeout: 4) { hob.tap() }
    }

    func test09_quickAddLook() {
        app.launch()
        openHobbies()
        let add = app.buttons["Add task"]
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        snap("09a-add-task-tapped")
    }

    func addField() -> XCUIElement {
        let f = app.textFields["Add task"]
        if f.waitForExistence(timeout: 2) { return f }
        app.buttons["Add task"].tap()
        _ = f.waitForExistence(timeout: 2)
        return f
    }

    func test10_quickAddGuitar() {
        app.launch()
        openHobbies()
        let f = addField()
        if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
        f.typeText("Practice guitar 1 hour 30 minutes this week")
        snap("10a-guitar-typed")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("10b-guitar-after-return")
    }

    func smartAdd(_ text: String, _ shot: String) {
        let f = addField()
        if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
        f.typeText(text)
        let sp = app.buttons["Smart Add"]
        if sp.waitForExistence(timeout: 2) { sp.tap() } else { print("REVIEW: no Smart Add button for \(text)") }
        Thread.sleep(forTimeInterval: 3.5)
        snap(shot)
    }

    func test11_smartAddGuitar() {
        app.launch()
        openHobbies()
        smartAdd("Practice guitar 1 hour 30 minutes this week", "11a-guitar-smart-add")
    }

    func test12_smartAddRest() {
        app.launch()
        openHobbies()
        smartAdd("Spanish on Duolingo 15 min every day", "12a-spanish")
        print("REVIEW: after spanish \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Added") })")
        smartAdd("Learn 2 new songs", "12b-songs")
        print("REVIEW: after songs \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Added") })")
        smartAdd("Scales 10 min every weekday", "12c-scales")
        print("REVIEW: after scales \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Added") })")
        smartAdd("Book a guitar lesson by Friday", "12d-lesson")
        print("REVIEW: after lesson \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Added") })")
        app.buttons["keyboard.chevron.compact.down"].tap()
        snap("12e-hobbies-all")
    }

    func test13_deleteLiteral() {
        app.launch()
        openHobbies()
        let row = app.staticTexts["Practice guitar 1 hour 30 minutes this week"]
        XCTAssert(row.waitForExistence(timeout: 3))
        row.swipeLeft()
        snap("13a-swipe-left-literal")
        let btns = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        print("REVIEW: buttons after swipe \(btns)")
    }

    func test14_deleteLiteralLongPress() {
        app.launch()
        snap("14a-relaunch-week")
        openHobbies()
        let row = app.staticTexts["Practice guitar 1 hour 30 minutes this week"]
        XCTAssert(row.waitForExistence(timeout: 3))
        row.press(forDuration: 1.2)
        snap("14b-long-press-literal")
        let btns = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        print("REVIEW: buttons after long press \(btns)")
    }

    func test15_deleteLiteralEditCard() {
        app.launch()
        openHobbies()
        let e = app.buttons["Edit Hobbies"]
        XCTAssert(e.waitForExistence(timeout: 3))
        e.tap()
        snap("15a-edit-hobbies")
    }

    func test16_deleteLiteralAndLook() {
        app.launch()
        openHobbies()
        app.buttons["Edit Hobbies"].tap()
        let del = app.buttons["Delete Practice guitar 1 hour 30 minutes this week"]
        XCTAssert(del.waitForExistence(timeout: 3))
        del.tap()
        snap("16a-after-trash")
        let alertBtns = app.alerts.buttons.allElementsBoundByIndex.map { $0.label }
        print("REVIEW: alert buttons \(alertBtns)")
        let done = app.buttons["Done editing Hobbies"]
        if done.waitForExistence(timeout: 2) { done.tap() }
        snap("16b-hobbies-clean")
        // goal 3: what does the guitar goal's slider icon do?
        let eg = app.buttons.matching(identifier: "slider.horizontal.3").firstMatch
        print("REVIEW: first Edit goal frame \(eg.frame)")
    }

    func test17_logGuitarLook() {
        app.launch()
        openHobbies()
        let eg = app.buttons.matching(identifier: "slider.horizontal.3").firstMatch
        XCTAssert(eg.waitForExistence(timeout: 3))
        eg.tap()
        snap("17a-guitar-edit-goal")
    }

    func test18_logGuitarTries() {
        app.launch()
        openHobbies()
        let lbl = app.staticTexts["0m / 1h 30m"]
        XCTAssert(lbl.waitForExistence(timeout: 3))
        lbl.tap()
        snap("18a-tap-total-label")
        print("REVIEW: after label tap textFields \(app.textFields.allElementsBoundByIndex.map { $0.label + "|" + ($0.placeholderValue ?? "") })")
        // try 2: long-press the +13m button
        let plus = app.buttons["Add 13 minutes"]
        if plus.waitForExistence(timeout: 2) {
            plus.press(forDuration: 1.2)
            snap("18b-longpress-plus")
            print("REVIEW: after long press buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }.suffix(40))")
        }
    }

    func guitarValue() -> String {
        let o = app.otherElements["Practice guitar this week progress"]
        return (o.value as? String) ?? "?"
    }

    func test19_logGuitarDragBar() {
        app.launch()
        openHobbies()
        let minus = app.buttons["Remove 13 minutes"]
        if minus.waitForExistence(timeout: 3) && minus.isEnabled { minus.tap() }
        print("REVIEW: after minus \(guitarValue())")
        let lbl = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '/ 1h 30m'")).firstMatch
        let y = lbl.frame.midY
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 95, dy: y))
        let end = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 140, dy: y))
        start.press(forDuration: 0.3, thenDragTo: end)
        snap("19a-drag-bar")
        print("REVIEW: after drag \(guitarValue())")
        start.tap()
        print("REVIEW: after tap on bar \(guitarValue())")
        snap("19b-tap-bar")
    }

    func test20_openSettings() {
        app.launch()
        app.buttons["Settings"].tap()
        snap("20a-settings")
        print("REVIEW: settings buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty })")
        print("REVIEW: settings texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty })")
    }

    func test21_settingsScroll() {
        app.launch()
        app.buttons["Settings"].tap()
        let t = app.staticTexts["Appearance"]
        _ = t.waitForExistence(timeout: 3)
        app.swipeUp()
        snap("21a-settings-2")
        app.swipeUp()
        snap("21b-settings-3")
        app.swipeUp()
        snap("21c-settings-4")
    }

    func test22_helpLogging() {
        app.launch()
        app.buttons["Settings"].tap()
        _ = app.staticTexts["Appearance"].waitForExistence(timeout: 3)
        app.swipeUp()
        let h = app.buttons["How to Use Tasquel"]
        XCTAssert(h.waitForExistence(timeout: 3))
        h.tap()
        snap("22a-help-top")
        print("REVIEW: help texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        print("REVIEW: help buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty })")
    }

    func openHelp() {
        app.buttons["Settings"].tap()
        _ = app.staticTexts["Appearance"].waitForExistence(timeout: 3)
        app.swipeUp()
        let h = app.buttons["How to Use Tasquel"]
        _ = h.waitForExistence(timeout: 3)
        h.tap()
        _ = app.buttons["Q&A"].waitForExistence(timeout: 3)
    }

    func helpTexts() -> [String] {
        // texts inside the help sheet only: skip the settings list behind it
        let all = app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 }
        if let i = all.lastIndex(of: "Show Welcome Tour") { return Array(all[(i+1)...]) }
        return all
    }

    func test23_helpTypes() {
        app.launch()
        openHelp()
        app.buttons["Types"].tap()
        snap("23a-help-types")
        print("REVIEW: TYPES \(helpTexts())")
        app.buttons["Tasks"].tap()
        snap("23b-help-tasks")
        print("REVIEW: TASKS \(helpTexts())")
    }

    func val(_ name: String) -> String {
        let o = app.otherElements["\(name) progress"]
        return (o.value as? String) ?? "?"
    }

    func test24_logWednesday() {
        app.launch()
        openHobbies()
        // guitar: set a 5-minute step so 25 and 15 can be logged
        let eg = app.buttons.matching(identifier: "slider.horizontal.3").firstMatch
        XCTAssert(eg.waitForExistence(timeout: 3))
        eg.tap()
        let stepM = app.textFields["Auto minutes"]
        XCTAssert(stepM.waitForExistence(timeout: 3))
        stepM.tap()
        stepM.typeText("5")
        snap("24a-step-5-typed")
        app.buttons["Save Goal"].tap()
        snap("24b-step-saved")
        print("REVIEW: guitar after save \(val("Practice guitar this week"))")
        print("REVIEW: buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("minutes") })")
        let plus5 = app.buttons["Add 5 minutes"]
        if plus5.waitForExistence(timeout: 2) {
            for _ in 0..<5 { plus5.tap(); Thread.sleep(forTimeInterval: 0.4) }
            snap("24c-guitar-25")
            print("REVIEW: guitar after 5 taps \(val("Practice guitar this week"))")
            for _ in 0..<3 { plus5.tap(); Thread.sleep(forTimeInterval: 0.4) }
            print("REVIEW: guitar after 3 more \(val("Practice guitar this week"))")
        }
        app.buttons["Add 15 minutes"].tap()
        Thread.sleep(forTimeInterval: 0.4)
        print("REVIEW: spanish \(val("Spanish on Duolingo"))")
        let s10 = app.buttons["Add 10 minutes"]
        if !s10.isHittable { app.swipeUp() }
        s10.tap()
        Thread.sleep(forTimeInterval: 0.4)
        print("REVIEW: scales \(val("Scales"))")
        snap("24d-wednesday-logged")
    }

    func replace(_ field: XCUIElement, with text: String) {
        field.tap()
        let cur = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(cur.count, 3)) + text)
    }

    func editGoal(of name: String) {
        // the sliders button just under the task's row
        let row = app.otherElements["\(name) progress"]
        let eg = app.buttons.matching(identifier: "slider.horizontal.3").allElementsBoundByIndex
            .filter { $0.frame.minY > row.frame.minY }.min { $0.frame.minY < $1.frame.minY }
        eg?.tap()
    }

    func test25_teacherChanges() {
        app.launch()
        openHobbies()
        let g = "Practice guitar this week"
        print("REVIEW: before guitar \(val(g)) spanish \(val("Spanish on Duolingo")) scales \(val("Scales"))")
        editGoal(of: g)
        let th = app.textFields["Target hours"]
        XCTAssert(th.waitForExistence(timeout: 3))
        snap("25a-guitar-editor-before")
        print("REVIEW: guitar editor fields \(app.textFields.allElementsBoundByIndex.map { "\($0.label)=\(($0.value as? String) ?? "")" })")
        replace(th, with: "2")
        replace(app.textFields["Target minutes"], with: "0")
        let stepM = app.textFields.matching(NSPredicate(format: "label ENDSWITH 'minutes' AND NOT (label BEGINSWITH 'Target')")).firstMatch
        replace(stepM, with: "20")
        snap("25b-guitar-editor-typed")
        print("REVIEW: guitar hint \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("step") || $0.contains("÷") || $0.contains("×") })")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("25c-guitar-saved")
        print("REVIEW: guitar after \(val(g)) buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("minutes") })")
        // scales: every day
        editGoal(of: "Scales")
        _ = app.textFields["Target hours"].waitForExistence(timeout: 3)
        if !app.buttons["Save Goal"].isHittable { app.swipeUp() }
        snap("25d-scales-editor-before")
        print("REVIEW: scales editor fields \(app.textFields.allElementsBoundByIndex.map { "\($0.label)=\(($0.value as? String) ?? "")" })")
        app.buttons["7 days"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        snap("25e-scales-7-days")
        print("REVIEW: scales editor after 7 \(app.textFields.allElementsBoundByIndex.map { "\($0.label)=\(($0.value as? String) ?? "")" }) hint \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("step") || $0.contains("÷") || $0.contains("×") })")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("25f-scales-saved")
        print("REVIEW: after all guitar \(val(g)) spanish \(val("Spanish on Duolingo")) scales \(val("Scales")) step buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("minutes") })")
    }

    func test26_guitarMode() {
        app.launch()
        openHobbies()
        let opt = app.buttons["Task options: Goal, One-Time"]
        XCTAssert(opt.waitForExistence(timeout: 3))
        opt.tap()
        snap("26a-guitar-options")
        print("REVIEW: options buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }.suffix(25))")
        print("REVIEW: options texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 }.suffix(25))")
    }

    func test27_guitarRepeatSongsGoal() {
        app.launch()
        openHobbies()
        app.buttons["Task options: Goal, One-Time"].tap()
        app.buttons["Repeating"].tap()
        snap("27a-guitar-repeating-picked")
        app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.last { $0.isHittable }?.tap()
        Thread.sleep(forTimeInterval: 0.5)
        print("REVIEW: guitar now \(val("Practice guitar this week")) opts \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Task options") })")
        // songs -> goal
        let songsOpt = app.buttons.matching(NSPredicate(format: "label == 'Task options: Checkbox, One-Time'")).allElementsBoundByIndex
        let songsRow = app.staticTexts["Learn 2 new songs"]
        let so = songsOpt.min { abs($0.frame.midY - songsRow.frame.midY) < abs($1.frame.midY - songsRow.frame.midY) }
        so?.tap()
        app.buttons["Goal"].tap()
        snap("27b-songs-goal-picked")
        app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.last { $0.isHittable }?.tap()
        Thread.sleep(forTimeInterval: 0.5)
        snap("27c-songs-as-goal")
        print("REVIEW: songs now \(val("Learn 2 new songs")) texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("/") })")
    }

    func test28_songsTargetRenameGuitar() {
        app.launch()
        openHobbies()
        print("REVIEW: songs at launch \(val("Learn 2 new songs"))")
        let t = app.textFields["Target"]
        if !t.waitForExistence(timeout: 2) {
            editGoal(of: "Learn 2 new songs")
        }
        if t.waitForExistence(timeout: 3) {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
            a.press(forDuration: 0.1, thenDragTo: b)
            Thread.sleep(forTimeInterval: 0.6)
            t.tap(); t.typeText("2")
            snap("28a-songs-target-2")
            app.buttons["Set"].tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        print("REVIEW: songs after \(val("Learn 2 new songs")) buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Add ") || $0.hasPrefix("Remove ") })")
        snap("28b-songs-saved")
        // rename guitar: tap its name
        let name = app.staticTexts["Practice guitar this week"]
        if !name.isHittable { app.swipeDown() }
        name.tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("28c-tap-guitar-name")
        print("REVIEW: after name tap fields \(app.textFields.allElementsBoundByIndex.map { "\($0.label)=\(($0.value as? String) ?? "")" }) views \(app.textViews.count)")
    }

    func test29_renameAndToday() {
        app.launch()
        openHobbies()
        let name = app.staticTexts["Practice guitar this week"]
        XCTAssert(name.waitForExistence(timeout: 3))
        name.tap()
        let f = app.textFields["Task name"]
        XCTAssert(f.waitForExistence(timeout: 3))
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "\n")
        Thread.sleep(forTimeInterval: 0.6)
        print("REVIEW: renamed texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("guitar") })")
        snap("29a-renamed")
        // goal 5: today view? try 1: tap today's chip in the day strip
        let close = app.buttons["Close all cards"]
        if close.exists { close.tap() }
        let strip = app.otherElements["Week days"]
        strip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("29b-tap-day-strip")
        print("REVIEW: after strip tap buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty })")
        print("REVIEW: after strip tap texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
    }

    func test30_todayTries() {
        app.launch()
        app.buttons["This Week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("30a-tap-this-week-logo")
        print("REVIEW: after logo texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 }.suffix(30))")
        print("REVIEW: after logo buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }.suffix(30))")
    }

    func test31_todayCalendar() {
        app.launch()
        app.buttons["Go to week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("31a-tap-calendar")
        print("REVIEW: after calendar texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 }.suffix(30))")
        print("REVIEW: after calendar buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }.suffix(30))")
    }

    func test32_helpToday() {
        app.launch()
        openHelp()
        app.buttons["Weeks"].tap()
        snap("32a-help-weeks")
        print("REVIEW: WEEKS \(helpTexts())")
        app.buttons["Cards"].tap()
        snap("32b-help-cards")
        print("REVIEW: CARDS \(helpTexts())")
        app.buttons["Modes"].tap()
        print("REVIEW: MODES \(helpTexts())")
        app.buttons["Dates"].tap()
        print("REVIEW: DATES \(helpTexts())")
    }

    func test33_openAllCards() {
        app.launch()
        app.buttons["Open all cards"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("33a-open-all-cards")
    }

    func test34_typo() {
        app.launch()
        openHobbies()
        smartAdd("Learn 20 new songs", "34a-typo-added")
        print("REVIEW: typo note \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Added") })")
        print("REVIEW: typo songs values \(app.otherElements.allElementsBoundByIndex.filter { $0.label.contains("songs") }.map { "\($0.label)=\(($0.value as? String) ?? "")" }) texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") })")
        let undo = app.buttons["Undo Smart Add"]
        if undo.waitForExistence(timeout: 2) { undo.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists { kb.tap() }
        snap("34b-after-undo")
        print("REVIEW: after undo texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") || $0.contains("complete") })")
    }

    func test35_typoCheck() {
        app.launch()
        openHobbies()
        snap("35a-relaunch-after-undo")
        print("REVIEW: relaunch texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") || $0.contains("complete") })")
    }

    func test36_undoRepro() {
        app.launch()
        openHobbies()
        let f = addField()
        if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
        f.typeText("Restring the guitar")
        app.buttons["Smart Add"].tap()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssert(undo.waitForExistence(timeout: 6))
        let t0 = Date()
        while !undo.isEnabled && Date().timeIntervalSince(t0) < 5 { Thread.sleep(forTimeInterval: 0.2) }
        print("REVIEW: undo visible, enabled=\(undo.isEnabled) hittable=\(undo.isHittable) frame=\(undo.frame)")
        snap("36a-undo-visible")
        Thread.sleep(forTimeInterval: 1.0)
        print("REVIEW: before tap enabled=\(undo.isEnabled)")
        undo.tap()
        Thread.sleep(forTimeInterval: 2.0)
        snap("36b-after-undo-tap")
        print("REVIEW: after undo texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Restring") || $0.contains("complete") })")
    }

    func test37_fixTypo() {
        app.launch()
        openHobbies()
        print("REVIEW: start texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") || $0.contains("Restring") || $0.contains("complete") })")
        app.buttons["Edit Hobbies"].tap()
        for n in ["Learn 20 new songs", "Restring the guitar"] {
            let d = app.buttons["Delete \(n)"]
            if d.waitForExistence(timeout: 2) {
                if !d.isHittable { app.swipeUp() }
                d.tap(); Thread.sleep(forTimeInterval: 0.8)
            }
        }
        snap("37a-typo-deleted")
        let done = app.buttons["Done editing Hobbies"]
        if !done.isHittable { app.swipeDown() }
        if done.exists { done.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        print("REVIEW: end texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") || $0.contains("Restring") || $0.contains("complete") })")
        snap("37b-hobbies-after-fix")
    }

    func allVals() -> String {
        ["Practice guitar", "Spanish on Duolingo", "Scales", "Learn 2 new songs"].map { "\($0)=\(val($0))" }.joined(separator: "; ")
    }

    func tapStep(_ label: String) {
        let b = app.buttons[label]
        if !b.isHittable {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            let c = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
            a.press(forDuration: 0.1, thenDragTo: c)
            Thread.sleep(forTimeInterval: 0.5)
        }
        b.tap(); Thread.sleep(forTimeInterval: 0.5)
    }

    func test38_thursday() {
        launch(on: "2026-12-03")
        snap("38a-thursday-home")
        openHobbies()
        snap("38b-thursday-hobbies")
        print("REVIEW: thu start \(allVals())")
        tapStep("Add 20 minutes")
        tapStep("Add 15 minutes")
        tapStep("Add 10 minutes")
        print("REVIEW: thu end \(allVals())")
        snap("38c-thursday-logged")
    }

    func test39_friday() {
        launch(on: "2026-12-04")
        openHobbies()
        snap("39a-friday-hobbies")
        print("REVIEW: fri start \(allVals())")
        tapStep("Add 20 minutes")
        tapStep("Add 15 minutes")
        tapStep("Add 10 minutes")
        tapStep("Add 1")
        let lesson = app.buttons["Complete Book a guitar lesson"]
        if !lesson.isHittable { app.swipeDown() }
        lesson.tap(); Thread.sleep(forTimeInterval: 0.8)
        print("REVIEW: fri end \(allVals()) complete-count \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("complete") })")
        snap("39b-friday-logged")
        let close = app.buttons["Close all cards"]
        if close.exists { close.tap() }
        snap("39c-friday-home")
    }

    func test40_sunday() {
        launch(on: "2026-12-06")
        snap("40a-sunday-home")
        print("REVIEW: sun strip \(app.otherElements["Week days"].label) hobbies \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Hobbies") })")
        openHobbies()
        snap("40b-sunday-hobbies")
        print("REVIEW: sun vals \(allVals())")
        print("REVIEW: sun texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        // streak/karma? long-press the card ring and the logo
        let logo = app.buttons["This Week"]
        logo.press(forDuration: 1.0)
        snap("40c-sunday-logo-longpress")
    }

    func test41_monday() {
        launch(on: "2026-12-07")
        snap("41a-monday-home")
        print("REVIEW: mon buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Hobbies") })")
        openHobbies()
        snap("41b-monday-hobbies")
        print("REVIEW: mon vals \(allVals())")
        print("REVIEW: mon texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("41c-last-week")
        print("REVIEW: last week texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        print("REVIEW: last week vals \(allVals())")
        print("REVIEW: last week buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") || $0.contains("Task options") })")
    }

    func test42_speed() {
        launch(on: "2026-12-07")
        var taps = 0
        let hob = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Hobbies'")).firstMatch
        if hob.waitForExistence(timeout: 4) { hob.tap(); taps += 1 }
        let b = app.buttons["Add 15 minutes"]
        _ = b.waitForExistence(timeout: 3)
        print("REVIEW: speed +15 hittable without scroll: \(b.isHittable) frame \(b.frame)")
        if !b.isHittable { app.swipeUp(); print("REVIEW: needed a scroll") }
        b.tap(); taps += 1
        print("REVIEW: speed taps=\(taps) spanish=\(val("Spanish on Duolingo"))")
        snap("42a-speed-spanish-logged")
    }

    func test43_lastWeekBringBack() {
        launch(on: "2026-12-07")
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        openHobbies()
        snap("43a-last-week-hobbies")
        print("REVIEW: last week texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        print("REVIEW: last week buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("songs") || $0.contains("Task options") || $0.contains("Back") })")
        let songsRow = app.staticTexts["Learn 2 new songs"]
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        let so = opts.min { abs($0.frame.midY - songsRow.frame.midY) < abs($1.frame.midY - songsRow.frame.midY) }
        so?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("43b-last-week-songs-options")
        print("REVIEW: options texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 }.suffix(15)) buttons \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }.suffix(15))")
    }

    func test44_bringSongsForward() {
        launch(on: "2026-12-07")
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        openHobbies()
        let songsRow = app.staticTexts["Learn 2 new songs"]
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        let so = opts.min { abs($0.frame.midY - songsRow.frame.midY) < abs($1.frame.midY - songsRow.frame.midY) }
        so?.tap()
        app.buttons["Carry Over"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("44a-carry-over-picked")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.last { $0.isHittable }
        done?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("44b-last-week-after")
        print("REVIEW: last week after \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        let back = app.buttons["Back to This Week"]
        if back.exists { back.tap() } else { app.buttons["Next week"].tap() }
        Thread.sleep(forTimeInterval: 1.0)
        openHobbies()
        snap("44c-this-week-songs")
        print("REVIEW: this week \(app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.count > 2 })")
        let close = app.buttons["Close all cards"]
        if close.exists { close.tap() }
        snap("44d-final-home")
    }
}
