import XCTest

/// /applereview 2026-12-16, regression reviewer: around fix 1 (a typed date asks for
/// notification permission). These run WITHOUT throwaway data (it never asks), so each needs
/// a fresh install first: `xcrun simctl uninstall <UDID> com.symonym.Tasquel`.
/// Dates are "dec 29" (ahead of 2026-12-16; real data can't pin the clock).
final class ReviewRegressionPromptUITests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    static let shots = "/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots"

    private func launchReal() -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-smartAddRules"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 20) {
            for _ in 0..<4 { app.buttons["Next"].tap() }
            app.buttons["Let's Go!"].tap()
        }
        return app
    }

    private var prompt: XCUIElement {
        XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts
            .matching(NSPredicate(format: "label CONTAINS %@", "Notifications")).firstMatch
    }

    private func add(_ app: XCUIApplication, _ words: String) {
        let field = app.openAddTaskField(timeout: 5)
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        if !app.keyboards.firstMatch.exists { field.tap() }
        field.typeText(words)
        sleep(1)
        field.typeText("\n")
        sleep(3)
    }

    /// No ask for a plain task, a goal, a list or a days task without a time; then one ask
    /// for a date with a time, not two.
    func testNoAskWithoutDateThenOneAskForDateAndTime() {
        let app = launchReal()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open ")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        sleep(1)
        for words in ["Buy milk", "Read 90 pages", "Packing list", "run 5 miles a week"] {
            add(app, words)
            let asked = prompt.exists
            print("REVIEW prompt after '\(words)': \(asked)")
            XCTAssertFalse(asked, "no permission ask for '\(words)'")
        }
        add(app, "dentist dec 29 3pm")
        XCTAssertTrue(prompt.waitForExistence(timeout: 5), "a date with a time asks")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.shots)/reg-prompt-date-time.png"))
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        if allow.exists { allow.tap() }
        sleep(2)
        print("REVIEW second prompt: \(prompt.exists)")
        XCTAssertFalse(prompt.exists, "asked once")
    }

    /// Settings ▸ Reminders' Date Reminders off: a typed date doesn't ask.
    func testNoAskForDateWithDateRemindersOff() {
        let app = launchReal()
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        settings.tap()
        let reminders = app.settingsButton("Reminders")
        XCTAssertTrue(reminders.waitForExistence(timeout: 5))
        reminders.tap()
        sleep(1)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.shots)/reg-prompt-settings-reminders.png"))
        let toggles = app.switches.allElementsBoundByIndex
        print("REVIEW reminder switches: \(toggles.map { "\($0.label)=\($0.value ?? "")" })")
        let dateSwitch = app.switches.matching(NSPredicate(format: "label CONTAINS[c] %@", "Date")).firstMatch
        XCTAssertTrue(dateSwitch.exists, "Date Reminders switch")
        if (dateSwitch.value as? String) == "1" { dateSwitch.switches.firstMatch.exists ? dateSwitch.switches.firstMatch.tap() : dateSwitch.tap() }
        sleep(1)
        print("REVIEW date switch now: \(dateSwitch.value ?? "")")
        // Close Settings.
        for label in ["Done", "Close", "Back"] where app.buttons[label].firstMatch.exists { app.buttons[label].firstMatch.tap(); sleep(1) }
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open ")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        sleep(1)
        add(app, "dentist dec 29")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.shots)/reg-prompt-off.png"))
        let asked = prompt.waitForExistence(timeout: 4)
        print("REVIEW prompt with Date Reminders off: \(asked)")
        XCTAssertFalse(asked, "Date Reminders off: no ask for a date")
    }
}
