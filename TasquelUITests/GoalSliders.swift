import XCTest

extension XCUIApplication {
    /// The sliders ("Edit goal") of the goal whose name starts with `name`, once its row is
    /// there and has stopped moving: the sliders nearest its name. A card can hold other goals:
    /// right after Smart Add, `buttons["Edit goal"].firstMatch` was the demo's goal further
    /// down, under the keyboard, and its tap, scrolled under the header, opened nothing
    /// (2026-12-11, once Smart Add no longer opened a goal's settings).
    @MainActor
    func goalSliders(for name: String, timeout: TimeInterval = 10) -> XCUIElement {
        let title = staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] %@", name)).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: timeout), "\(name)'s row")
        title.waitUntilStill()
        let sliders = buttons.matching(identifier: "Edit goal").allElementsBoundByIndex
        let nearest = sliders.min { abs($0.frame.midY - title.frame.midY) < abs($1.frame.midY - title.frame.midY) }
        let found = nearest ?? buttons["Edit goal"].firstMatch
        found.waitUntilStill()
        return found
    }
}
