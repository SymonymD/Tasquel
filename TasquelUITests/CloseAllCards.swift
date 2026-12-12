import XCTest

extension XCUIApplication {
    /// Closes every open card by pulling the cards down from their top and letting go (the
    /// header's Open/Close All made way for search, 2026-12-08). A long, slow pull: from a card
    /// scrolled down it first comes back to the top, then past it by more than the 90pt the
    /// pull needs (`PullToCloseAll.distance`).
    func closeAllCards() {
        let window = windows.firstMatch
        let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28))
        let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        for _ in 0..<3 {
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
            if !buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Close ")).firstMatch.exists { return }
        }
    }
}
