import XCTest

/// Settings ▸ App Icon (the user, 2026-12-06): Match Theme, Tasquel, Retro, Notepad, Goal and
/// Light under Appearance, in place of the Match App Icon to Theme switch, as a carousel (the
/// user, 2026-12-07: "a dropdown or a carousel"; a list of six rows was most of a screen). Picking one changes
/// the home-screen icon, which iOS confirms with its own alert, on a phone. The simulator can't
/// show that alert ("couldn't load upcall bundle principal class" in lsd's log) and, with it
/// still owed, refuses every later change until it's restarted ("Resource temporarily
/// unavailable"): these tests check what the picker shows and keeps, not the home screen. (Each
/// icon was checked on the home screen, Default, Dark and Tinted, one simulator boot each, on
/// 2026-12-06.) The choice is kept in the simulator's UserDefaults, so they end on Match Theme.
final class AppIconUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
    }

    private func openSettings() {
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        app.buttons["Settings"].tap()
    }

    private var carousel: XCUIElement { app.scrollViews["App Icon Carousel"] }

    /// An icon of the picker, its carousel scrolled wholly into view (a row half under the
    /// navigation bar counts as hittable, and a tap on its middle went to the bar), then slid
    /// sideways until the icon is all on screen. Short drags, never a flick, which could pull
    /// the sheet down at the top. ("Retro" and "Light" are themes' names too: the icons'
    /// identifiers say they're icons.)
    private func row(_ name: String) -> XCUIElement {
        let button = app.buttons["App Icon \(name)"]
        let top = app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame.maxY + 4 : 140
        let bottom = app.frame.maxY - 110
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        for _ in 0..<10 {
            if carousel.exists, carousel.frame.minY >= top, carousel.frame.maxY <= bottom { break }
            let down = carousel.exists && carousel.frame.minY < top
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: down ? 160 : -220)))
        }
        for _ in 0..<6 {
            guard carousel.exists, button.exists else { break }
            if button.frame.minX >= 0, button.frame.maxX <= app.frame.maxX, button.isHittable { break }
            let left = button.frame.maxX > app.frame.maxX
            let middle = carousel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            middle.press(forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: left ? -150 : 150, dy: 0)))
        }
        return button
    }

    /// Taps OK on iOS's "You have changed the icon for “Tasquel”." where it shows (a phone,
    /// not the simulator).
    private func confirmIconChange() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deadline = Date().addingTimeInterval(2)
        while Date() < deadline {
            for alerts in [app.alerts, springboard.alerts] where alerts.buttons["OK"].exists {
                alerts.buttons["OK"].tap()
                return
            }
            Thread.sleep(forTimeInterval: 0.3)
        }
    }

    /// In the carousel's order (the user, 2026-12-12: Light beside Tasquel, then Retro, Notepad, Goal).
    private let names = ["Match Theme", "Tasquel", "Light", "Retro", "Notepad", "Goal"]

    /// One row, in order, that slides sideways: on an iPhone the last ones start off the
    /// screen's edge and come into view.
    @MainActor
    func testIconsAreOneRowThatSlides() {
        openSettings()
        _ = row("Match Theme")
        XCTAssertTrue(carousel.waitForExistence(timeout: 3), "the icons are a carousel")
        let frames = names.map { app.buttons["App Icon \($0)"].frame }
        for (name, frame) in zip(names, frames) {
            // Tops, not middles: "Match Theme" may take two lines.
            XCTAssertEqual(frame.minY, frames[0].minY, accuracy: 1, "\(name) is in the row")
        }
        XCTAssertEqual(frames.map(\.minX), frames.map(\.minX).sorted(), "in order, left to right")
        XCTAssertLessThan(carousel.frame.height, 200, "one row, not a list")
        let last = row("Goal")
        XCTAssertTrue(last.isHittable, "the last icon slides into view")
        XCTAssertLessThanOrEqual(last.frame.maxX, app.frame.maxX)
    }

    @MainActor
    func testPickingAnIconChangesIt() {
        openSettings()
        for name in names {
            XCTAssertTrue(row(name).waitForExistence(timeout: 3), "\(name) is a choice")
        }
        if !row("Match Theme").isSelected {  // left by a run that stopped partway
            row("Match Theme").tap()
            confirmIconChange()
        }
        XCTAssertEqual(names.filter { row($0).isSelected }, ["Match Theme"], "Match Theme is the default")

        row("Notepad").tap()
        confirmIconChange()
        XCTAssertTrue(row("Notepad").isSelected)
        XCTAssertFalse(row("Match Theme").isSelected)

        row("Goal").tap()
        confirmIconChange()
        row("Light").tap()
        confirmIconChange()
        XCTAssertEqual(names.filter { row($0).isSelected }, ["Light"])

        // Kept: closed and opened again, Light is still the one picked.
        app.terminate()
        openSettings()
        XCTAssertTrue(row("Light").waitForExistence(timeout: 3))
        XCTAssertTrue(row("Light").isSelected, "the choice is kept")

        // Back to Match Theme: with the System theme, the app's own icon.
        row("Match Theme").tap()
        confirmIconChange()
        XCTAssertTrue(row("Match Theme").isSelected)
    }

    /// Retro's Settings is its own layout (a scroll view): the icons are there too, one picked,
    /// and a tap picks another.
    @MainActor
    func testRetroSettingsHasTheIcons() {
        app.launchArguments = ["-demoData", "-demoAppearance", "retro"]
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        for name in names {
            XCTAssertTrue(row(name).exists, "\(name) is a choice in Retro")
        }
        XCTAssertEqual(names.filter { row($0).isSelected }.count, 1, "one is picked")
        row("Goal").tap()
        confirmIconChange()
        XCTAssertEqual(names.filter { row($0).isSelected }, ["Goal"])
        row("Match Theme").tap()
        confirmIconChange()
        XCTAssertTrue(row("Match Theme").isSelected)
    }
}
