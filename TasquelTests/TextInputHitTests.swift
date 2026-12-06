//
//  TextInputHitTests.swift
//  TasquelTests
//
//  A button that belongs to the field being typed in keeps the typing going for the tap that
//  pressed it (ContentView's `endTyping`). It keeps it only for a moment: pressed by VoiceOver
//  or a hardware keyboard, no tap clears it, and the next real tap outside must still end the
//  typing (the final review, 2026-12-04).
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct TextInputHitTests {
    @Test("Keeping the typing lasts a moment, then lapses on its own")
    func keepTypingLapses() async throws {
        TextInputHit.keepTyping()
        #expect(TextInputHit.keepsTyping, "for the tap that pressed the button")
        try await Task.sleep(for: .milliseconds(700))
        #expect(!TextInputHit.keepsTyping, "not for a later tap")
    }
}
