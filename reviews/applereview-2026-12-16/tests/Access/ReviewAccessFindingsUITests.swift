import XCTest
import UIKit

/// Accessibility reviewer (applereview 2026-12-16): one test per finding, asserting what
/// should happen (they fail while the bug is there), plus checks of what worked.
final class ReviewAccessFindingsUITests: XCTestCase {
    override func setUp() { continueAfterFailure = true; XCUIDevice.shared.orientation = .portrait }

    static var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }
    static let axXXXL = "UICTContentSizeCategoryAccessibilityXXXL"

    func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.shotDir)/\(name).png"))
    }

    func launch(_ extra: [String], size: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        var args = ["-demoData", "-demoToday", "2026-12-16", "-smartAddRules", "-smartAddDelay", "0"] + extra
        if let size { args += ["-UIPreferredContentSizeCategoryName", size] }
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(app.buttons["Week days"].waitForExistence(timeout: 30))
        return app
    }

    /// Opens Errands and types into its Add Task field, as a person would.
    func typeNewTask(_ app: XCUIApplication, _ words: String) -> XCUIElement {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
        for word in words.split(separator: " ", omittingEmptySubsequences: false) {
            field.typeText(String(word) + (word == words.split(separator: " ").last! ? "" : " "))
            Thread.sleep(forTimeInterval: 0.3)
        }
        return field
    }

    // MARK: - Pixel contrast

    struct RGB { var r, g, b: Double }
    static func luminance(_ c: RGB) -> Double {
        func ch(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b)
    }
    static func ratio(_ a: RGB, _ b: RGB) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
    /// The most common color in the element's frame (its background) against the color
    /// farthest from it in luminance that covers at least 3 pixels (the text's core).
    static func textContrast(of element: XCUIElement) -> Double {
        let shot = XCUIScreen.main.screenshot()
        guard let cg = shot.image.cgImage else { return 0 }
        let scale = Double(cg.width) / Double(shot.image.size.width)
        let f = element.frame
        let rect = CGRect(x: f.minX * scale, y: f.minY * scale, width: f.width * scale, height: f.height * scale).integral
        guard let crop = cg.cropping(to: rect) else { return 0 }
        let w = crop.width, h = crop.height
        var data = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(crop, in: CGRect(x: 0, y: 0, width: w, height: h))
        var counts: [UInt32: Int] = [:]
        for i in stride(from: 0, to: data.count, by: 4) {
            let key = UInt32(data[i]) << 16 | UInt32(data[i + 1]) << 8 | UInt32(data[i + 2])
            counts[key, default: 0] += 1
        }
        func rgb(_ k: UInt32) -> RGB { RGB(r: Double(k >> 16 & 255) / 255, g: Double(k >> 8 & 255) / 255, b: Double(k & 255) / 255) }
        let bg = rgb(counts.max { $0.value < $1.value }!.key)
        let fg = counts.filter { $0.value >= 3 }.map { rgb($0.key) }.max { abs(luminance($0) - luminance(bg)) < abs(luminance($1) - luminance(bg)) }!
        return ratio(fg, bg)
    }

    /// "Other" elements with no label or identifier, 200pt+ wide and 4–14pt tall, from the
    /// tree's text.
    static func blankOthers(in tree: String) -> [CGRect] {
        let re = try! NSRegularExpression(pattern: #"^\s*Other, 0x[0-9a-f]+, \{\{([-0-9.]+), ([-0-9.]+)\}, \{([-0-9.]+), ([-0-9.]+)\}\}\s*$"#, options: [.anchorsMatchLines])
        let ns = tree as NSString
        return re.matches(in: tree, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            let v = (1...4).map { Double(ns.substring(with: m.range(at: $0)))! }
            let r = CGRect(x: v[0], y: v[1], width: v[2], height: v[3])
            return r.width > 200 && r.height >= 4 && r.height <= 14 ? r : nil
        }
    }

    // MARK: - Findings

    /// Finding: two blank, unlabeled accessibility elements sit just above and below the Add
    /// Task field (the 8pt and 12pt scroll markers), so VoiceOver stops on nothing twice.
    func testAddTaskFieldHasNoBlankVoiceOverStops() {
        let app = launch(["-uiState", "focused", "-demoFirstCard", "Errands"])
        let field = app.textFields["Add task"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        // One snapshot of the tree (walking every element one query at a time took minutes).
        let fieldY = field.frame.midY
        let blanks = Self.blankOthers(in: app.debugDescription).filter { abs($0.midY - fieldY) < 80 }
        for b in blanks { print("REVIEW: blank element \(b)") }
        shot("f-blank-stops")
        XCTAssertEqual(blanks.count, 0, "no blank elements beside the Add Task field for VoiceOver to stop on")
    }

    /// Finding: at accessibility text sizes the new task's options open as a full-height sheet
    /// (by design, `optionsArePopover`) with no Cancel or Close: the bar's Cancel is gone with
    /// the keyboard, so the only control is Add Task (which adds the task). A swipe down or
    /// VoiceOver's escape works, but "tap Cancel" in Voice Control has nothing to tap.
    func testOptionsSheetHasCancelAtLargestText() {
        let app = launch([], size: Self.axXXXL)
        _ = typeNewTask(app, "Dentist on Thursday")
        let options = app.buttons["New task options"]
        XCTAssertTrue(options.waitForExistence(timeout: 10))
        options.tap()
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 10), "the options are up")
        Thread.sleep(forTimeInterval: 1)
        shot("f-ax-options-sheet")
        let dismiss = app.buttons.matching(NSPredicate(format: "label IN %@", ["Cancel", "Close", "Done"])).allElementsBoundByIndex
            .filter { $0.isHittable }
        print("REVIEW: ax options sheet dismiss buttons=\(dismiss.map { $0.label })")
        XCTAssertFalse(dismiss.isEmpty, "the options sheet has a Cancel (or Close) to tap, as the panel's bar does")
        // And a swipe down does put it away, the words kept.
        app.buttons["Add Task"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: 0, dy: -600))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        Thread.sleep(forTimeInterval: 1.5)
        shot("f-ax-options-sheet-swiped")
        print("REVIEW: after swipe AddTask-in-sheet exists=\(app.buttons["Add Task"].exists) field=\(app.textFields["Add task"].value as? String ?? "")")
    }

    /// Finding: in System (light) the bar's Done and the lit ✨ Smart Add are system blue on
    /// the keyboard's gray, well under 4.5:1 (measured about 2.6:1 and 2.1:1).
    func testBarTextContrastInLightLook() {
        let app = launch(["-uiState", "typing:Dentist on Thursday", "-demoFirstCard", "Errands", "-demoAppearance", "light"])
        let done = app.buttons["keyboard.chevron.compact.down"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.5)
        shot("f-bar-contrast-light")
        let doneRatio = Self.textContrast(of: done)
        let smart = app.buttons["Smart Add"]
        let smartRatio = Self.textContrast(of: smart)
        print(String(format: "REVIEW: light bar contrast Done %.2f  SmartAdd(lit) %.2f", doneRatio, smartRatio))
        XCTAssertGreaterThanOrEqual(doneRatio, 4.5, "Done's text keeps 4.5:1 on the bar")
        XCTAssertGreaterThanOrEqual(smartRatio, 4.5, "lit Smart Add's words keep 4.5:1")
    }

    // MARK: - Checked and fine

    /// The bar's controls say what they are: the type and mode button names the reading,
    /// Smart Add says when the words are read, Done has a hint.
    func testBarLabelsSayWhatTheyAre() {
        let app = launch(["-uiState", "typing:run 5 miles a week", "-demoFirstCard", "Errands"])
        let options = app.buttons["New task options"]
        XCTAssertTrue(options.waitForExistence(timeout: 10))
        XCTAssertTrue(options.label.hasPrefix("New task options: Goal"), options.label)
        XCTAssertEqual(app.buttons["Smart Add"].value as? String, "Words read")
        XCTAssertTrue(app.buttons["keyboard.chevron.compact.down"].label == "Done")
        let preview = app.otherElements["Smart Add preview"].exists ? app.otherElements["Smart Add preview"] : app.staticTexts["Smart Add preview"]
        XCTAssertTrue(preview.exists)
        XCTAssertTrue(preview.label.hasPrefix("Smart Add preview: "), preview.label)
        XCTAssertFalse(preview.label.contains("bends"), "the quip isn't read, its meaning is")
    }

    /// The options panel at the default size: Selected only on the picked type, mode and days;
    /// headers marked; Reminder and Time say their state.
    func testOptionsPanelTraits() {
        let app = launch(["-uiState", "optionsOpen:study every weeknight at 9pm", "-demoFirstCard", "Errands"])
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Goal"].isSelected)
        XCTAssertFalse(app.buttons["Checkbox"].isSelected)
        XCTAssertTrue(app.buttons["Repeating"].isSelected)
        XCTAssertTrue(app.buttons["Monday"].isSelected)
        XCTAssertFalse(app.buttons["Saturday"].isSelected)
        XCTAssertEqual(app.buttons["Reminder"].value as? String, "At the time")
        // The time is formatted with a narrow no-break space before PM.
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@", "Time: 9:00", "At the time")).firstMatch.waitForExistence(timeout: 5))
    }

    /// The bar's buttons under the options panel can be found by touch (VoiceOver's touch
    /// exploration and XCUITest use the same hit test).
    func testOptionsPanelBarButtonsAreHittable() {
        let app = launch(["-uiState", "optionsOpen:study every weeknight at 9pm", "-demoFirstCard", "Errands"])
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 2)
        let cancel = app.buttons["New task options cancel"], smart = app.buttons["Smart Add"], options = app.buttons["New task options"]
        print("REVIEW: panel bar hittable cancel=\(cancel.isHittable) smart=\(smart.isHittable) options=\(options.isHittable) addTask=\(app.buttons["Add Task"].isHittable)")
        shot("f-panel-bar")
        XCTAssertTrue(cancel.isHittable, "Cancel")
        XCTAssertTrue(smart.isHittable, "Smart Add")
        XCTAssertTrue(options.isHittable, "the type and mode button")
        // And Cancel does what it says: the keyboard back, the words kept.
        cancel.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "Cancel brings the keyboard back")
        XCTAssertEqual(app.textFields["Add task"].value as? String, "study every weeknight at 9pm")
    }

    /// A weekly goal takes no time: neither Time nor Reminder is offered (by design).
    func testWeeklyGoalOptionsHaveNoTimeOrReminder() {
        let app = launch(["-uiState", "optionsOpen:run 5 miles a week", "-demoFirstCard", "Errands"])
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        shot("f-goal-options")
        XCTAssertTrue(app.buttons["Goal"].isSelected)
        XCTAssertFalse(app.buttons["Reminder"].exists)
        XCTAssertFalse(app.buttons["Add a time"].exists)
    }

    /// A plain task with no day: Reminder is dimmed and VoiceOver hears why.
    func testDimmedReminderSaysWhy() {
        let app = launch(["-uiState", "optionsOpen:Call the bank", "-demoFirstCard", "Errands"])
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 10))
        let reminder = app.buttons["Reminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 5))
        XCTAssertEqual(reminder.value as? String, "Needs a day, a date or a time")
    }
}
