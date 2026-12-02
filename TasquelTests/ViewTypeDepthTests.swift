//
//  ViewTypeDepthTests.swift
//  TasquelTests
//
//  A phone gives the main thread 1 MB of stack; a simulator, 8 MB. Working out a view's type
//  takes a frame or two of stack for each level it's nested, on top of the layout already under
//  way, so a deep enough view type crashes a phone while every simulator test passes: a card
//  with a goal crashed as it opened on 2026-11-27 and again on 2026-12-01. These tests keep the
//  task row's view type under a depth a phone has room for, so a simulator run catches it.
//

import Testing
import Foundation
import SwiftUI
@testable import Tasquel

/// The deepest generic nesting in a type's name: "A<B<C>, D>" is 2.
func genericDepth(of type: Any.Type) -> Int {
    var depth = 0, deepest = 0
    for character in String(reflecting: type) {
        if character == "<" { depth += 1; deepest = max(deepest, depth) }
        if character == ">" { depth -= 1 }
    }
    return deepest
}

@MainActor
struct ViewTypeDepthTests {
    /// The most a part of the row worked out on its own may nest. On 2026-12-01 the parts that
    /// crashed a phone measured 24 (the steps row) and 38 (the goal editor; the set-goal form,
    /// 38 too, hadn't crashed yet); fixed, they measured 8 to 14.
    static let budget = 20
    /// The most the row's own type may nest, its parts apart: what it measured once they were
    /// (2026-12-01), so it doesn't grow without a look. Raise it only after a check on a phone.
    static let rowBudget = 64

    @Test("A task row with a goal: its view type stays shallow enough for a phone")
    func goalRowDepth() throws {
        let clock = TestClock(2099, 3, 4)
        let directory = FileManager.default.temporaryDirectory.appending(path: "ViewTypeDepthTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                                   now: { clock.now }, calendar: { clock.calendar })
        let card = try #require(store.selectedWeek?.categories.first?.id)
        let id = try #require(store.addTask(categoryID: card, title: "Water", mode: .repeating, type: .goal))
        let task = try #require(store.viewedTask(card, id))
        let row = TaskRowCard(task: task, categoryID: card, store: store, isEditing: false)
        let depth = genericDepth(of: type(of: row.body))
        print("VIEW-TYPE-DEPTH TaskRowCard.body: \(depth)")
        for (name, part) in TaskRowCard.typeBoundaries(task: task, categoryID: card, store: store) {
            print("VIEW-TYPE-DEPTH \(name): \(genericDepth(of: part))")
            #expect(genericDepth(of: part) <= Self.budget, "\(name) nests \(genericDepth(of: part)) deep")
        }
        #expect(depth <= Self.rowBudget, "TaskRowCard nests \(depth) deep")
    }
}
