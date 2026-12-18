import XCTest

/// Scratch (2026-12-03): every screen and state, screenshotted for a design-consistency audit.
/// The look comes from TEST_RUNNER_TOUR_LOOK (light, dark, retro, seasonal); throwaway demo data.
final class DesignTourUITests: XCTestCase {
    private var look: String { ProcessInfo.processInfo.environment["TOUR_LOOK"] ?? "light" }

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func launch(_ extra: [String] = [], first: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        let appearance = look == "seasonal" ? ["-demoAppearance", "seasonal", "-demoSeason", "winter"] : ["-demoAppearance", look]
        app.launchArguments = ["-demoData", "-demoGoalsAndLinks", "-fakeCalendar", "-smartAddRules", "-demoToday", "2026-12-02"]
            + appearance + (first.map { ["-demoFirstCard", $0] } ?? []) + extra
        app.launch()
        _ = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.waitForExistence(timeout: 10)
        sleep(1)
        return app
    }

    @MainActor
    private func snap(_ name: String) {
        sleep(1)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "\(look)-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func open(_ category: String, in app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(category),")).firstMatch
        if card.waitForExistence(timeout: 5) { card.tap() }
        _ = app.buttons["Edit \(category)"].waitForExistence(timeout: 3)
    }

    @MainActor
    private func tapIfThere(_ element: XCUIElement, timeout: TimeInterval = 3) -> Bool {
        guard element.waitForExistence(timeout: timeout) else { return false }
        element.tap()
        return true
    }

    @MainActor
    private func firstOptions(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).firstMatch
    }

    @MainActor func test01Week() {
        let app = launch(["-demoDaysAndPins"])
        snap("01-week")
        if tapIfThere(app.buttons["Week days"]) {
            snap("02-week-panel")
            // Skipped took Later's place in cad118d.
            if tapIfThere(app.buttons["Skipped"].firstMatch, timeout: 2) { snap("03-week-panel-skipped") }
            if tapIfThere(app.buttons["Search"]) {
                app.textFields["Search field"].typeText("milk")
                snap("04-search")
            }
        }
    }

    @MainActor func test02Cards() {
        var app = launch(first: "Errands")
        open("Errands", in: app)
        snap("05-open-errands")
        app = launch(first: "Fitness")
        open("Fitness", in: app)
        snap("06-open-fitness-goals")
        app = launch(first: "Study")
        open("Study", in: app)
        snap("07-open-study-links")
        app.swipeUp()
        snap("08-open-study-scrolled")
    }

    @MainActor func test03Options() {
        let app = launch(first: "Errands")
        open("Errands", in: app)
        if tapIfThere(firstOptions(app)) {
            snap("09-options")
            let time = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label == %@", "Time:", "Add a time")).firstMatch
            if tapIfThere(time, timeout: 2) {
                snap("10-options-time")
                _ = tapIfThere(app.buttons["Cancel"].firstMatch, timeout: 1)
            }
            let date = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label == %@", "Date:", "Add a date")).firstMatch
            if tapIfThere(date, timeout: 2) { snap("11-options-date") }
        }
        let app2 = launch(first: "Errands")
        open("Errands", in: app2)
        if tapIfThere(firstOptions(app2)), tapIfThere(app2.buttons["Move to another card"], timeout: 2) { snap("12-move") }
        let app3 = launch(["-demoDaysAndPins"], first: "Errands")
        open("Errands", in: app3)
        let mark = app3.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@", "Change day of", "Change date of")).firstMatch
        if tapIfThere(mark) { snap("13-day-mark") }
    }

    @MainActor func test04AddRow() {
        let app = launch(first: "Fitness")
        open("Fitness", in: app)
        let field = app.addTaskField
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Call Mom Friday 7pm")
            snap("14-add-typing")
            if tapIfThere(app.buttons["Smart Add"]) {
                _ = app.buttons["Undo Smart Add"].waitForExistence(timeout: 10)
                snap("15-smart-add-note")
            }
            if app.keyboards.firstMatch.exists { field.typeText("Groceries") }  // the options wait for words
            if tapIfThere(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch) {
                snap("16-new-task-options")
            }
        }
    }

    @MainActor func test05Goal() {
        let app = launch(first: "Fitness")
        open("Fitness", in: app)
        if tapIfThere(app.buttons["Edit goal"].firstMatch) { snap("17-goal-editor") }
    }

    @MainActor func test06Swipes() {
        let app = launch(first: "Errands")
        open("Errands", in: app)
        let list = app.staticTexts["Groceries"].firstMatch
        if list.waitForExistence(timeout: 3) {
            list.swipeRight()
            snap("18-swipe-right-list")
            list.swipeLeft()
            sleep(1)
            list.swipeLeft()
            snap("19-swipe-left")
        }
    }

    @MainActor func test07Sheets() {
        var app = launch(["-demoLastWeek", "-demoRollUp"])
        if app.navigationBars.firstMatch.waitForExistence(timeout: 8) { snap("20-last-week") }
        app = launch()
        if tapIfThere(app.buttons["Calendar and events"]) {
            snap("21-calendar")
            if tapIfThere(app.buttons["Weeks"].firstMatch) { snap("22-calendar-weeks") }
        }
        app = launch()
        if tapIfThere(app.buttons["Go to week"]) { snap("22-go-to-week") }
        app = launch(["-demoWhatsNew"])
        snap("23-whats-new-pill")
        if tapIfThere(app.buttons["What's New"]) { snap("24-whats-new") }
    }

    @MainActor func test08Settings() {
        let app = launch()
        guard tapIfThere(app.buttons["Settings"]) else { return }
        snap("25-settings-1")
        for i in 2...5 {
            app.swipeUp()
            snap("26-settings-\(i)")
        }
        let app2 = launch()
        if tapIfThere(app2.buttons["Settings"]) {
            let help = app2.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "How to Use")).firstMatch
            for _ in 0..<6 where !(help.exists && help.isHittable) { app2.swipeUp() }
            if tapIfThere(help) {
                snap("27-help-1")
                app2.swipeUp()
                snap("28-help-2")
            }
        }
    }

    @MainActor func test09Edit() {
        let app = launch()
        if tapIfThere(app.buttons["Edit"].firstMatch) {
            snap("29-edit-mode")
            if tapIfThere(app.buttons["Add Category"].firstMatch) {
                snap("30-add-category")
            }
        }
    }

    @MainActor func test10Weeks() {
        let app = launch()
        if tapIfThere(app.buttons["Previous week"]) { snap("31-past-week") }
        let app2 = launch()
        if tapIfThere(app2.buttons["Next week"]) { snap("32-next-week") }
    }

    @MainActor func test11Onboarding() {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launch()
        guard app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) else { return }
        snap("33-onboarding-1")
        for i in 2...6 {
            guard tapIfThere(app.buttons["Next"].firstMatch, timeout: 2) else { break }
            snap("34-onboarding-\(i)")
        }
    }

    /// The tour again from Settings, in the look (the first run's is always the system's).
    @MainActor func test12TourReplay() {
        let app = launch()
        guard tapIfThere(app.buttons["Settings"]) else { return }
        let tour = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Welcome Tour")).firstMatch
        for _ in 0..<6 where !(tour.exists && tour.isHittable) { app.swipeUp() }
        guard tapIfThere(tour) else { return }
        snap("35-tour-1")
        for i in 2...8 {
            guard tapIfThere(app.buttons["Next"].firstMatch, timeout: 2) else { break }
            snap("36-tour-\(i)")
        }
    }

    /// Help ▸ Tasks, whose graphic is the tour's Smart Add drawing where Smart Add runs.
    @MainActor func test13HelpTasks() {
        let app = launch()
        guard tapIfThere(app.buttons["Settings"]) else { return }
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "How to Use Tasquel")).firstMatch
        for _ in 0..<6 where !(help.exists && help.isHittable) { app.swipeUp() }
        guard tapIfThere(help) else { return }
        guard tapIfThere(app.buttons["Tasks"].firstMatch) else { return }
        snap("37-help-tasks")
    }
}
