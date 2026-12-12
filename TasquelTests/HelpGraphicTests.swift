import Testing
@testable import Tasquel

/// One graphic at the top of each Help tab (the user, 2026-12-06: "It is currently a lot of
/// reading"; "One graphic at the top of each tab works"): the tour's animations where one
/// fits, and one of its own for Dates.
@MainActor
struct HelpGraphicTests {
    @Test func everyTabHasAGraphic() {
        for section in HelpSheet.sections {
            #expect(HelpSheet.graphic(forTab: section.tab, smartAdd: true) != nil, "\(section.tab)")
            #expect(HelpSheet.graphic(forTab: section.tab, smartAdd: false) != nil, "\(section.tab)")
        }
    }

    @Test func noTwoTabsShareOne() {
        for smartAdd in [true, false] {
            let graphics = HelpSheet.sections.compactMap { HelpSheet.graphic(forTab: $0.tab, smartAdd: smartAdd) }
            #expect(Set(graphics).count == HelpSheet.sections.count)
        }
    }

    /// Smart Add's animation only where Smart Add runs, as the tour does; elsewhere Tasks shows
    /// a delete taken back with Undo.
    @Test func tasksShowsSmartAddOnlyWhereItRuns() {
        #expect(HelpSheet.graphic(forTab: "Tasks", smartAdd: true) == .smartAdd)
        #expect(HelpSheet.graphic(forTab: "Tasks", smartAdd: false) == .tidyUp)
    }

    @Test func datesHasItsOwn() {
        #expect(HelpSheet.graphic(forTab: "Dates", smartAdd: true) == .dates)
        #expect(HelpSheet.graphic(forTab: "Modes", smartAdd: true) == .modes)
    }
}
