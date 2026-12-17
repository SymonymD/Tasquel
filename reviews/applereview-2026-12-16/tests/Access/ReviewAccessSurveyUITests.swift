import XCTest

/// Accessibility reviewer (applereview 2026-12-16): survey of every new-task-field state,
/// at the default and the largest text size. Collects audit issues (doesn't fail on them),
/// writes the tree and a screenshot per state to SHOT_DIR.
final class ReviewAccessSurveyUITests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    static var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    static func snap(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        try? app.debugDescription.write(toFile: "\(shotDir)/\(name).tree.txt", atomically: true, encoding: .utf8)
    }

    static func audit(_ app: XCUIApplication, _ name: String) {
        var lines: [String] = []
        try? app.performAccessibilityAudit(for: .all) { issue in
            let el = issue.element
            lines.append("\(issue.auditType) | \(issue.compactDescription) | label=\(el?.label ?? "") id=\(el?.identifier ?? "") frame=\(el.map { NSCoder.string(for: $0.frame) } ?? "")")
            return true
        }
        for l in lines { print("REVIEW: audit[\(name)] \(l)") }
        print("REVIEW: audit[\(name)] count=\(lines.count)")
    }

    static func launch(_ extra: [String], size: String? = nil) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        var args = ["-demoData", "-demoToday", "2026-12-16", "-smartAddRules", "-smartAddDelay", "0"] + extra
        if let size { args += ["-UIPreferredContentSizeCategoryName", size] }
        app.launchArguments = args
        app.launch()
        _ = app.buttons["Week days"].waitForExistence(timeout: 30)
        return app
    }

    func survey(_ state: String?, _ name: String, size: String? = nil, extra: [String] = []) {
        var args = extra
        if let state { args += ["-uiState", state, "-demoFirstCard", "Errands"] }
        let app = Self.launch(args, size: size)
        Thread.sleep(forTimeInterval: 2.5)
        Self.snap(app, name)
        Self.audit(app, name)
        app.terminate()
    }

    let big = "UICTContentSizeCategoryAccessibilityXXXL"

    func testSurveyGrid() { survey(nil, "s-grid"); survey(nil, "s-grid-ax", size: big) }
    func testSurveyRest() { survey("rest", "s-rest"); survey("rest", "s-rest-ax", size: big) }
    func testSurveyFocused() { survey("focused", "s-focused"); survey("focused", "s-focused-ax", size: big) }
    func testSurveyTyping() {
        survey("typing:run 5 miles a week", "s-typing-goal")
        survey("typing:Dentist on Thursday", "s-typing-dentist")
        survey("typing:Dentist on Thursday", "s-typing-dentist-ax", size: big)
    }
    func testSurveyOptions() {
        survey("optionsOpen:study every weeknight at 9pm", "s-options")
        survey("optionsOpen:study every weeknight at 9pm", "s-options-ax", size: big)
        survey("optionsOpen:study every weeknight at 9pm", "s-options-xxxl", size: "UICTContentSizeCategoryXXXL")
    }
    func testSurveyOptionsReminderTime() {
        survey("optionsReminder:Dentist on Thursday", "s-optreminder")
        survey("optionsTime:Dentist on Thursday at 3pm", "s-opttime")
        survey("optionsReminder:Dentist on Thursday", "s-optreminder-ax", size: big)
        survey("optionsReminder:run 5 miles a week", "s-optreminder-goal")
    }
    func testSurveyTaskOptions() {
        survey("taskOptions", "s-taskoptions")
        survey("taskReminder", "s-taskreminder")
        survey("taskOptions", "s-taskoptions-ax", size: big)
        survey("taskReminder", "s-taskreminder-ax", size: big)
    }
    func testSurveyLooks() {
        for look in ["dark", "retro", "seasonal", "light"] {
            survey("typing:Dentist on Thursday", "s-typing-\(look)", extra: ["-demoAppearance", look])
        }
    }
}
