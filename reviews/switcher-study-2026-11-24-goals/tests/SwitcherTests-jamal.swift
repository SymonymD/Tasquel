import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-jamal-goals3"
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

    /// The hittable button with this label that sits lowest in the tree (the one in a sheet).
    func sheetButton(_ label: String) -> XCUIElement {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        return all.last(where: { $0.exists && $0.isHittable }) ?? app.buttons[label]
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap() }
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    func test01_lookAround() {
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        snap("01a-main-after-skip")
        app.swipeUp()
        snap("01b-main-scrolled")
        app.swipeDown()
        let edit = app.buttons["Edit"]
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        snap("01c-edit-tapped")
    }

    func test02_addNutrition() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        snap("02a-add-category-sheet")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Nutrition")
            snap("02b-typed-nutrition")
        }
        for name in ["Add", "Save", "Done", "Create"] {
            let b = app.buttons[name]
            if b.exists && b.isHittable { b.tap(); break }
        }
        snap("02c-after-save")
        let done = app.buttons["Done Editing"]
        if done.exists && done.isHittable { done.tap() }
        snap("02d-main-with-nutrition")
    }

    func test03_createNutrition() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        create.tap()
        snap("03a-create-new-category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Nutrition")
            snap("03b-typed-nutrition")
        }
        for name in ["Add", "Save", "Create", "Done"] {
            let b = app.buttons[name]
            if b.exists && b.isHittable { print("REVIEW: tapped \(name)"); b.tap(); break }
        }
        snap("03c-after-save")
        for name in ["Done", "Close"] {
            let b = app.buttons[name]
            if b.exists && b.isHittable { print("REVIEW: tapped \(name) 2"); b.tap(); break }
        }
        let done = app.buttons["Done Editing"]
        if done.waitForExistence(timeout: 2) && done.isHittable { done.tap() }
        snap("03d-main-with-nutrition")
    }

    func test04_createNutritionForReal() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        create.tap()
        let tf = app.textFields["Category name"]
        XCTAssertTrue(tf.waitForExistence(timeout: 3))
        dismissKeyboardTip()
        tf.tap()
        tf.typeText("Nutrition")
        dismissKeyboardTip()
        app.buttons["Icon: Folder"].tap()
        snap("04a-icon-picker")
        var picked = false
        for word in ["Food", "Fork", "Nutrition", "Meal", "Apple", "Carrot", "Leaf", "Cup"] {
            let b = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", word)).firstMatch
            if b.exists && b.isHittable { print("REVIEW: icon \(b.label)"); b.tap(); picked = true; break }
        }
        snap("04b-icon-picked-\(picked)")
        let add = sheetButton("Add Category")
        if add.exists && add.isHittable { add.tap() }
        snap("04c-after-add-category")
        let done = sheetButton("Done")
        if done.exists && done.isHittable { done.tap() }
        let de = app.buttons["Done Editing"]
        if de.waitForExistence(timeout: 2) && de.isHittable { de.tap() }
        snap("04d-main-with-nutrition")
    }

    func test05_createNutritionFood() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        create.tap()
        let tf = app.textFields["Category name"]
        XCTAssertTrue(tf.waitForExistence(timeout: 3))
        dismissKeyboardTip()
        tf.tap()
        tf.typeText("Nutrition")
        dismissKeyboardTip()
        app.buttons["Icon: Folder"].tap()
        let food = app.buttons["Food"]
        _ = food.waitForExistence(timeout: 3)
        var n = 0
        while !food.isHittable && n < 4 { app.buttons["Reading"].swipeUp(velocity: .slow); n += 1 }
        snap("05a-icon-menu-scrolled")
        if food.isHittable { food.tap() }
        snap("05b-food-icon-picked")
        let add = sheetButton("Add Category")
        if add.exists && add.isHittable { add.tap() }
        snap("05c-after-add-category")
        let done = sheetButton("Done")
        if done.exists && done.isHittable { done.tap() }
        let de = app.buttons["Done Editing"]
        if de.waitForExistence(timeout: 2) && de.isHittable { de.tap() }
        snap("05d-main-with-nutrition")
    }

    func test06_firstGoal() {
        app.launch()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Nutrition'")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        snap("06a-nutrition-opened")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        if field.waitForExistence(timeout: 3) {
            print("REVIEW: field \(field.placeholderValue ?? "-") \(field.identifier)")
            field.tap()
            dismissKeyboardTip()
            snap("06b-field-focused")
            field.typeText("Protein 150 g a day\n")
            Thread.sleep(forTimeInterval: 3)
            snap("06c-protein-added")
        }
    }

    func openNutrition() {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Nutrition'")).firstMatch
        if card.waitForExistence(timeout: 5) { card.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test07_addTaskTap() {
        app.launch()
        openNutrition()
        app.buttons["Add task"].tap()
        snap("07a-add-task-tapped")
        let tf = app.textFields.firstMatch
        let tv = app.textViews.firstMatch
        let field = tf.waitForExistence(timeout: 2) ? tf : tv
        if field.waitForExistence(timeout: 2) {
            print("REVIEW: field ph=\(field.placeholderValue ?? "-") id=\(field.identifier)")
            dismissKeyboardTip()
            field.typeText("Protein 150 g a day\n")
            Thread.sleep(forTimeInterval: 3)
            snap("07b-protein-added")
        }
    }

    func test08_restOfGoals() {
        app.launch()
        openNutrition()
        app.buttons["Add task"].tap()
        let field = app.textFields["Add task"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        dismissKeyboardTip()
        let phrases = ["Calories under 2,300 a day", "Water 3 liters a day", "5 servings of vegetables a day", "No soda this week", "Meal prep Sunday"]
        for (i, p) in phrases.enumerated() {
            if !field.exists { break }
            field.typeText(p + "\n")
            Thread.sleep(forTimeInterval: 3)
            snap("08\(["a","b","c","d","e"][i])-added-\(i+2)")
        }
        let kb = app.buttons["keyboard.chevron.compact.down"]
        if kb.exists && kb.isHittable { kb.tap() }
        snap("08f-all-six")
        let opts = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        let protOpts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if protOpts.exists { protOpts.tap(); snap("08g-task-options-protein") }
        _ = opts
    }

    func options(for task: String) -> XCUIElement {
        // the options button in the same row as the task's checkbox
        let cb = app.staticTexts[task].firstMatch
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        return all.min(by: { abs($0.frame.midY - cb.frame.midY) < abs($1.frame.midY - cb.frame.midY) }) ?? all[0]
    }

    func test09_proteinGoal() {
        app.launch()
        openNutrition()
        options(for: "Protein 150 g a day").tap()
        app.buttons["Goal"].tap()
        snap("09a-goal-picked")
    }

    func test10_proteinSet() {
        app.launch()
        openNutrition()
        snap("10a-protein-row-goal")
        let set = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Set'")).firstMatch
        print("REVIEW: set label=\(set.label)")
        if set.exists { set.tap() }
        snap("10b-set-tapped")
    }

    func test11_proteinUnitTarget() {
        app.launch()
        openNutrition()
        let unit = app.buttons["Goal unit: Quantity"]
        if unit.waitForExistence(timeout: 3) { unit.tap() }
        snap("11a-unit-menu")
    }

    func printFields(_ tag: String) {
        for f in app.textFields.allElementsBoundByIndex {
            print("REVIEW: \(tag) field ph=\(f.placeholderValue ?? "-") id=\(f.identifier) label=\(f.label) value=\(f.value as? String ?? "-") y=\(Int(f.frame.midY))")
        }
    }

    func test12_proteinCustomUnit() {
        app.launch()
        openNutrition()
        let unit = app.buttons["Goal unit: Quantity"]
        if unit.waitForExistence(timeout: 3) { unit.tap() }
        app.buttons["Custom"].tap()
        snap("12a-custom-picked")
        printFields("12a")
        let unitField = app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] 'unit' OR label CONTAINS[c] 'unit'")).firstMatch
        if unitField.exists {
            unitField.tap(); dismissKeyboardTip()
            unitField.typeText("g")
            snap("12b-unit-typed")
        }
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] 'target' OR label CONTAINS[c] 'target'")).firstMatch
        if target.exists {
            target.tap(); dismissKeyboardTip()
            target.typeText("150")
            snap("12c-target-typed")
        }
        printFields("12c")
        let set = app.buttons["Set"]
        if set.exists && set.isEnabled { set.tap() }
        snap("12d-after-set")
    }

    func test13_editGoal() {
        app.launch()
        openNutrition()
        let eg = app.buttons["Edit goal"]
        if eg.waitForExistence(timeout: 3) { eg.tap() }
        snap("13a-edit-goal")
        printFields("13a")
    }

    func test14_proteinRepeating() {
        app.launch()
        openNutrition()
        options(for: "Protein 150 g a day").tap()
        _ = app.buttons["Repeating"].waitForExistence(timeout: 3)
        app.buttons["Repeating"].tap()
        snap("14a-repeating-picked")
        app.buttons["Done"].firstMatch.tap()
        let eg = app.buttons["Edit goal"]
        if eg.waitForExistence(timeout: 3) { eg.tap() }
        snap("14b-edit-goal-repeating")
    }

    /// Nearest element in `query` to the row of `task`'s title.
    func inRow(_ task: String, _ query: XCUIElementQuery) -> XCUIElement? {
        let t = app.staticTexts[task].firstMatch
        guard t.exists else { return nil }
        let all = query.allElementsBoundByIndex.filter { $0.exists && $0.frame.midY >= t.frame.minY - 10 }
        return all.min(by: { abs($0.frame.midY - t.frame.midY) < abs($1.frame.midY - t.frame.midY) })
    }

    func scrollTo(_ el: XCUIElement) {
        var n = 0
        while (!el.isHittable || el.frame.maxY > 760) && n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        n = 0
        while (!el.isHittable || el.frame.minY < 150) && n < 6 { app.swipeDown(velocity: .slow); n += 1 }
    }

    /// Goal + Repeating, custom unit, target; snaps under `tag`.
    func makeGoal(_ task: String, unit: String?, target: String, tag: String) {
        scrollTo(app.staticTexts[task].firstMatch)
        options(for: task).tap()
        _ = app.buttons["Goal"].waitForExistence(timeout: 3)
        app.buttons["Goal"].tap()
        app.buttons["Repeating"].tap()
        snap("\(tag)a-options")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        if let u = unit {
            let picker = app.buttons["Goal unit: Quantity"].firstMatch
            if picker.exists { picker.tap(); app.buttons["Custom"].tap() }
            let uf = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Unit'")).firstMatch
            if uf.waitForExistence(timeout: 2) { uf.tap(); dismissKeyboardTip(); uf.typeText(u) }
        }
        let tf = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if tf.waitForExistence(timeout: 2) { tf.tap(); dismissKeyboardTip(); tf.typeText(target) }
        snap("\(tag)b-typed")
        let set = app.buttons["Set"]
        if set.exists && set.isEnabled { set.tap() }
        snap("\(tag)c-set")
    }

    func perDay(_ task: String, tag: String) {
        scrollTo(app.staticTexts[task].firstMatch)
        if let eg = inRow(task, app.buttons.matching(identifier: "slider.horizontal.3")) { eg.tap() }
        let day = app.buttons["Day"]
        if day.waitForExistence(timeout: 2) { day.tap() }
        snap("\(tag)d-per-day")
        app.buttons["Save Goal"].tap()
        snap("\(tag)e-saved")
    }

    func test15_proteinDayAndCalories() {
        app.launch()
        openNutrition()
        let eg = app.buttons["Edit goal"]
        if eg.waitForExistence(timeout: 3) { eg.tap() }
        app.buttons["Day"].tap()
        snap("15a-protein-per-day")
        app.buttons["Save Goal"].tap()
        snap("15b-protein-saved")
        makeGoal("Calories under 2,300 a day", unit: "cal", target: "2300", tag: "15c")
        perDay("Calories under 2,300 a day", tag: "15c")
    }

    func clearAndType(_ f: XCUIElement, _ text: String) {
        f.tap(); dismissKeyboardTip()
        let v = (f.value as? String) ?? ""
        let ph = f.placeholderValue ?? ""
        let n = (v == ph) ? 0 : v.count
        if n > 0 { f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: n + 2)) }
        f.typeText(text)
    }

    /// Opens the goal editor, sets Per Day, retypes the daily amount and the step.
    func fixDaily(_ task: String, value: String, step: String?, tag: String) {
        scrollTo(app.staticTexts[task].firstMatch)
        if let eg = inRow(task, app.buttons.matching(identifier: "slider.horizontal.3")) { eg.tap() }
        let day = app.buttons["Day"]
        if day.waitForExistence(timeout: 2) && !day.isSelected { day.tap() }
        snap("\(tag)-a-editor")
        let tf = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if tf.exists { clearAndType(tf, value) }
        if let st = step {
            let sf = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
            if sf.exists { clearAndType(sf, st) }
        }
        snap("\(tag)-b-retyped")
        app.buttons["Save Goal"].tap()
        snap("\(tag)-c-saved")
    }

    func test16_fixDailyAndWater() {
        app.launch()
        openNutrition()
        fixDaily("Protein 150 g a day", value: "150", step: nil, tag: "16a-protein")
        fixDaily("Calories under 2,300 a day", value: "2300", step: nil, tag: "16b-calories")
        makeGoal("Water 3 liters a day", unit: "L", target: "3", tag: "16c-water")
        fixDaily("Water 3 liters a day", value: "3", step: "0.5", tag: "16d-water")
        makeGoal("5 servings of vegetables a day", unit: "servings", target: "5", tag: "16e-veg")
        fixDaily("5 servings of vegetables a day", value: "5", step: "1", tag: "16f-veg")
        app.swipeDown(); app.swipeDown()
        snap("16g-all-goals")
    }

    func test17_typeAmountLook() {
        app.launch()
        openNutrition()
        // tidy: meal prep every Sunday, not one-time
        scrollTo(app.staticTexts["Meal prep"].firstMatch)
        options(for: "Meal prep").tap()
        _ = app.buttons["Repeating"].waitForExistence(timeout: 3)
        app.buttons["Repeating"].tap()
        snap("17a-mealprep-repeating")
        app.buttons["Done"].firstMatch.tap()
        // breakfast protein
        scrollTo(app.staticTexts["Protein 150 g a day"].firstMatch)
        if let t = inRow("Protein 150 g a day", app.buttons.matching(NSPredicate(format: "label == 'Type an amount'"))) { t.tap() }
        snap("17b-type-amount")
        printFields("17b")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 150 && b.frame.maxY < 700 {
            print("REVIEW: btn \(b.label) id=\(b.identifier) y=\(Int(b.frame.midY))")
        }
    }

    let P = "Protein 150 g a day", CAL = "Calories under 2,300 a day", W = "Water 3 liters a day", V = "5 servings of vegetables a day"

    func logAmount(_ task: String, _ amount: String, _ tag: String) {
        scrollTo(app.staticTexts[task].firstMatch)
        guard let t = inRow(task, app.buttons.matching(NSPredicate(format: "label == 'Type an amount'"))) else {
            print("REVIEW: no Type an amount for \(task)"); snap(tag); return }
        t.tap()
        let f = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Amount'")).firstMatch
        if f.waitForExistence(timeout: 2) { dismissKeyboardTip(); f.typeText(amount) }
        let add = app.buttons["Add amount"]
        if add.exists { add.tap() }
        snap(tag)
    }

    func tapStep(_ task: String, _ label: String, _ tag: String) {
        scrollTo(app.staticTexts[task].firstMatch)
        if let b = inRow(task, app.buttons.matching(NSPredicate(format: "label == %@", label))) { b.tap() }
        else { print("REVIEW: no \(label) for \(task)") }
        snap(tag)
    }

    func test18_tuesdayLog() {
        app.launch()
        openNutrition()
        logAmount(P, "35", "18a-breakfast-protein-35")
        logAmount(CAL, "550", "18b-breakfast-cal-550")
        tapStep(W, "Add 0.5", "18c-water-1")
        tapStep(W, "Add 0.5", "18d-water-2")
        logAmount(P, "45", "18e-lunch-protein-45")
        logAmount(CAL, "800", "18f-lunch-cal-800")
        tapStep(V, "Add 1", "18g-veg-1")
        tapStep(V, "Add 1", "18h-veg-2")
        tapStep(W, "Add 0.5", "18i-water-3")
        logAmount(P, "20", "18j-snack-protein-20")
        logAmount(CAL, "200", "18k-snack-cal-200")
        tapStep(W, "Add 0.5", "18l-water-4")
        logAmount(CAL, "600", "18m-dinner-cal-600")
        tapStep(V, "Add 1", "18n-veg-3")
        app.swipeDown(); app.swipeDown()
        snap("18o-end-of-tuesday-top")
        app.swipeUp()
        snap("18p-end-of-tuesday-scrolled")
    }

    func test19_wednesdayLog() {
        launch(on: "2026-12-02")
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 2) { skip.tap() }
        snap("19a-wednesday-open")
        openNutrition()
        snap("19b-wednesday-nutrition")
        logAmount(P, "40", "19c-breakfast-protein-40")
        logAmount(CAL, "600", "19d-breakfast-cal-600")
        tapStep(W, "Add 0.5", "19e-water-1")
        tapStep(V, "Add 1", "19f-veg-1")
        logAmount(P, "50", "19g-lunch-protein-50")
        logAmount(CAL, "900", "19h-lunch-cal-900")
        tapStep(W, "Add 0.5", "19i-water-2")
        tapStep(V, "Add 1", "19j-veg-2")
        // the soda at lunch
        scrollTo(app.staticTexts["No soda this week"].firstMatch)
        snap("19k-soda-row")
        app.staticTexts["No soda this week"].firstMatch.swipeLeft()
        snap("19l-soda-swipe-left")
        app.staticTexts["No soda this week"].firstMatch.swipeRight()
        Thread.sleep(forTimeInterval: 0.5)
        app.staticTexts["No soda this week"].firstMatch.press(forDuration: 1.0)
        snap("19m-soda-long-press")
        let cancel = app.buttons["Cancel"]
        if cancel.exists && cancel.isHittable { cancel.tap() }
        // back to logging
        logAmount(P, "30", "19n-snack-protein-30")
        logAmount(CAL, "300", "19o-snack-cal-300")
        tapStep(W, "Add 0.5", "19p-water-3")
        tapStep(W, "Add 0.5", "19q-water-4")
        tapStep(V, "Add 1", "19r-veg-3")
        logAmount(P, "40", "19s-dinner-protein-40")
        logAmount(CAL, "800", "19t-dinner-cal-800")
        tapStep(W, "Add 0.5", "19u-water-5")
        tapStep(V, "Add 1", "19v-veg-4")
        tapStep(V, "Add 1", "19w-veg-5")
        app.swipeDown(); app.swipeDown()
        snap("19x-end-of-wednesday-top")
        app.swipeUp()
        snap("19y-end-of-wednesday-scrolled")
    }

    func test20_wednesdayRest() {
        launch(on: "2026-12-02")
        openNutrition()
        snap("20a-wednesday-reopened")
        scrollTo(app.staticTexts["No soda this week"].firstMatch)
        app.staticTexts["No soda this week"].firstMatch.press(forDuration: 1.0)
        snap("20b-soda-long-press")
        for b in app.buttons.allElementsBoundByIndex where b.isHittable && b.frame.minY > 140 && b.frame.maxY < 780 {
            print("REVIEW: btn \(b.label)")
        }
        // a person backs out of whatever opened
        let cancel = app.buttons["Cancel"]
        if cancel.exists && cancel.isHittable { cancel.tap() } else {
            let kb = app.buttons["keyboard.chevron.compact.down"]; if kb.exists && kb.isHittable { kb.tap() }
        }
        snap("20c-after-backing-out")
        logAmount(P, "30", "20d-snack-protein-30")
        logAmount(CAL, "300", "20e-snack-cal-300")
        tapStep(W, "Add 0.5", "20f-water-3")
        tapStep(W, "Add 0.5", "20g-water-4")
        tapStep(V, "Add 1", "20h-veg-3")
        logAmount(P, "40", "20i-dinner-protein-40")
        logAmount(CAL, "800", "20j-dinner-cal-800")
        tapStep(W, "Add 0.5", "20k-water-5")
        tapStep(V, "Add 1", "20l-veg-4")
        tapStep(V, "Add 1", "20m-veg-5")
        app.swipeDown(); app.swipeDown()
        snap("20n-end-of-wednesday-top")
        app.swipeUp()
        snap("20o-end-of-wednesday-scrolled")
    }

    func listButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.isHittable {
            print("REVIEW: \(tag) btn '\(b.label)' id=\(b.identifier) y=\(Int(b.frame.midY))")
        }
    }

    func test21_overAndHelp() {
        launch(on: "2026-12-02")
        openNutrition()
        // tap Tuesday's dot on the calories row
        scrollTo(app.staticTexts[CAL].firstMatch)
        if let tue = inRow(CAL, app.buttons.matching(NSPredicate(format: "label == 'Tuesday'"))) { tue.tap() }
        snap("21a-calories-tuesday-dot")
        listButtons("21a")
        // a person taps away
        if let wed = inRow(CAL, app.buttons.matching(NSPredicate(format: "label == 'Wednesday'"))) { wed.tap() }
        snap("21b-calories-wednesday-dot")
        // the soda: tap its title
        scrollTo(app.staticTexts["No soda this week"].firstMatch)
        app.staticTexts["No soda this week"].firstMatch.tap()
        snap("21c-soda-title-tapped")
        let kb = app.buttons["keyboard.chevron.compact.down"]; if kb.exists && kb.isHittable { kb.tap() }
        snap("21d-soda-after")
    }

    func test22_findHelp() {
        launch(on: "2026-12-02")
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1)
        var found = false
        for i in 0..<6 {
            let h = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help' OR label CONTAINS[c] 'How' OR label CONTAINS[c] 'Guide'")).firstMatch
            if h.exists && h.isHittable { print("REVIEW: help btn '\(h.label)'"); snap("22a-settings-help-row"); h.tap(); found = true; break }
            snap("22-settings-\(i)")
            app.swipeUp(velocity: .slow)
        }
        if found {
            snap("22b-help-open")
            listButtons("22b")
        }
    }

    func openHelp() {
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1)
        for _ in 0..<6 {
            let h = app.buttons["How to Use Tasquel"]
            if h.exists && h.isHittable { h.tap(); break }
            app.swipeUp(velocity: .slow)
        }
        Thread.sleep(forTimeInterval: 1)
    }

    func test23_helpTabs() {
        launch(on: "2026-12-02")
        openHelp()
        snap("23a-help-qa")
        for tab in ["Types", "Tasks", "Modes"] {
            let b = app.buttons[tab]
            if b.exists {
                if !b.isHittable { app.buttons["Types"].swipeLeft() }
                if b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6); snap("23-help-\(tab)") }
            }
        }
    }

    func test24_smartAddTry() {
        launch(on: "2026-12-02")
        openNutrition()
        let addBtn = app.buttons["Add task"]
        scrollTo(addBtn)
        addBtn.tap()
        let field = app.textFields["Add task"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        dismissKeyboardTip()
        let tries = ProcessInfo.processInfo.environment["SMART_TRIES"].map { $0.components(separatedBy: "|") } ?? ["Calories under 2,300 a day", "Water 3 liters a day", "5 servings of vegetables a day", "No soda this week", "Drink 3 liters of water every day", "150 g protein daily"]
        for (i, t) in tries.enumerated() {
            field.typeText(t)
            snap("24\(i)a-typed")
            let sp = app.buttons.matching(NSPredicate(format: "identifier CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'Smart'")).firstMatch
            if sp.exists && sp.isHittable {
                print("REVIEW: sparkles '\(sp.label)'")
                sp.tap()
                Thread.sleep(forTimeInterval: 3.5)
                snap("24\(i)b-smart-added")
                // goal editor may open: look, then cancel
                let cancelGoal = app.buttons["Cancel editing goal"]
                if cancelGoal.exists && cancelGoal.isHittable { snap("24\(i)c-smart-goal-editor"); cancelGoal.tap() }
                let undo = app.buttons["Undo Smart Add"]
                if undo.exists && undo.isHittable { undo.tap(); Thread.sleep(forTimeInterval: 0.5) }
                snap("24\(i)d-undone")
                if !field.exists { break }
                if !field.hasFocus { field.tap() }
            } else {
                print("REVIEW: no sparkles for \(t)")
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: t.count + 1))
            }
        }
    }

    func test25_smartAddMore() {
        launch(on: "2026-12-02")
        openNutrition()
        let tries = ["Protein 150 g a day daily", "5 servings of vegetables a day", "No soda this week", "Max 2300 calories a day", "Log protein 150g every day"]
        for (i, t) in tries.enumerated() {
            let addBtn = app.buttons["Add task"]
            let field = app.textFields["Add task"]
            if field.exists { if !field.hasFocus { scrollTo(field); field.tap() } } else { scrollTo(addBtn); addBtn.tap() }
            _ = field.waitForExistence(timeout: 3)
            dismissKeyboardTip()
            field.typeText(t)
            let sp = app.buttons["Smart Add"]
            guard sp.waitForExistence(timeout: 2) else { print("REVIEW: no sparkles \(t)"); continue }
            sp.tap()
            Thread.sleep(forTimeInterval: 3.5)
            snap("25\(["a","b","c","d","e"][i])-smart-\(i)")
            let added = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
            print("REVIEW: [\(t)] -> \(added.exists ? added.label : "?")")
            let cancelGoal = app.buttons["Cancel editing goal"]
            if cancelGoal.exists && cancelGoal.isHittable { cancelGoal.tap() }
            let undo = app.buttons["Undo Smart Add"]
            if undo.exists && undo.isHittable { undo.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        let kb = app.buttons["keyboard.chevron.compact.down"]; if kb.exists && kb.isHittable { kb.tap() }
        snap("25f-after-tries")
    }

    func rowSummary(_ tag: String) {
        for t in [P, CAL, W, V] {
            let pr = app.otherElements["\(t) progress"].firstMatch
            let today = inRow(t, app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Today:'")))
            print("REVIEW: \(tag) [\(t)] \(pr.exists ? (pr.value as? String ?? "") : "-") | \(today?.label ?? "-")")
        }
    }

    func test26_thursday() {
        launch(on: "2026-12-03")
        openNutrition()
        snap("26a-thursday-open")
        logAmount(P, "50", "26b-protein-50")
        logAmount(CAL, "700", "26c-cal-700")
        tapStep(W, "Add 0.5", "26d-water")
        tapStep(W, "Add 0.5", "26e-water")
        logAmount(P, "50", "26f-protein-50")
        logAmount(CAL, "900", "26g-cal-900")
        tapStep(V, "Add 1", "26h-veg")
        tapStep(V, "Add 1", "26i-veg")
        tapStep(W, "Add 0.5", "26j-water")
        tapStep(W, "Add 0.5", "26k-water")
        logAmount(P, "55", "26l-protein-55")
        logAmount(CAL, "600", "26m-cal-600")
        tapStep(V, "Add 1", "26n-veg")
        tapStep(V, "Add 1", "26o-veg")
        tapStep(W, "Add 0.5", "26p-water")
        tapStep(W, "Add 0.5", "26q-water")
        app.swipeDown(); app.swipeDown()
        snap("26r-end-of-thursday")
        rowSummary("26r")
    }

    func test27_friday() {
        launch(on: "2026-12-04")
        openNutrition()
        logAmount(P, "40", "27a-protein-40")
        logAmount(CAL, "650", "27b-cal-650")
        tapStep(W, "Add 0.5", "27c-water-500")
        logAmount(P, "45", "27d-protein-45")
        logAmount(CAL, "800", "27e-cal-800")
        tapStep(V, "Add 1", "27f-veg")
        tapStep(W, "Add 0.5", "27g-water-500")
        // goal 7: the same glass logged again by mistake
        tapStep(W, "Add 0.5", "27h-water-500-twice-by-mistake")
        tapStep(W, "Remove 0.5", "27i-water-fixed-with-minus")
        app.swipeDown(); app.swipeDown()
        snap("27j-friday-midday-top")
        rowSummary("27j")
        app.swipeUp()
        snap("27k-friday-midday-scrolled")
        // goal 6 check: tap the protein row's day ring for the count
        let pr = app.otherElements["\(P) progress"].firstMatch
        if pr.exists && pr.isHittable { pr.tap(); snap("27l-protein-ring-tapped") }
    }

    func test28_protein160NextWeek() {
        launch(on: "2026-12-04")
        app.buttons["Next week"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("28a-next-week")
        openNutrition()
        snap("28b-next-week-nutrition")
        rowSummary("28b")
        scrollTo(app.staticTexts[P].firstMatch)
        if let eg = inRow(P, app.buttons.matching(identifier: "slider.horizontal.3")) { eg.tap() }
        snap("28c-next-week-protein-editor")
        let tf = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if tf.exists { clearAndType(tf, "160") }
        snap("28d-typed-160")
        app.buttons["Save Goal"].tap()
        snap("28e-saved-160")
        rowSummary("28e")
        // back to this week: is it still 150?
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1)
        openNutrition()
        snap("28f-this-week-after")
        rowSummary("28f")
    }

    func test29_sunday() {
        launch(on: "2026-12-06")
        let skip = app.buttons["Skip"]; if skip.waitForExistence(timeout: 2) { skip.tap() }
        snap("29a-sunday-launch")
        listButtons("29a")
        openNutrition()
        snap("29b-sunday-nutrition-top")
        rowSummary("29b")
        scrollTo(app.staticTexts["Meal prep"].firstMatch)
        snap("29c-sunday-nutrition-bottom")
        let mp = app.buttons["Complete Meal prep"]
        if mp.exists && mp.isHittable { mp.tap() }
        snap("29d-meal-prep-done")
        app.swipeDown(); app.swipeDown()
        // looking for a week summary: the strip's drop-down
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1); snap("29e-week-strip-tapped"); listButtons("29e") }
    }

    func test30_sundayGoalsThenMonday() {
        launch(on: "2026-12-06")
        app.buttons["Week days"].tap()
        let g = app.buttons["Goals"]
        if g.waitForExistence(timeout: 2) { g.tap() }
        snap("30a-sunday-dropdown-goals")
        app.buttons["Week days"].tap()
        app.terminate()
        // Monday morning
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("30b-monday-launch")
        listButtons("30b")
        app.swipeUp(velocity: .slow)
        snap("30c-monday-launch-scrolled")
    }

    func test31_mondayLook() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        let goals = app.buttons["Goals"]
        if goals.exists && goals.isHittable { goals.tap(); snap("31a-rollup-goals") }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); snap("31b-rollup-done-tab") }
        let close = app.buttons["Close"]
        if close.exists && close.isHittable { close.tap() }
        snap("31c-monday-main")
        // goal 10: log 30 g protein, counting taps from here
        openNutrition()                                    // tap 1
        snap("31d-monday-nutrition")
        rowSummary("31d")
        logAmount(P, "30", "31e-logged-30g")               // taps 2-5: +, 3, 0, check
        rowSummary("31e")
        // last week, as a look back
        app.swipeDown(); app.swipeDown()
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1)
        openNutrition()
        snap("31f-last-week")
        app.swipeUp()
        snap("31g-last-week-scrolled")
    }

}
