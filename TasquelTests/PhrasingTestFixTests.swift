//
//  PhrasingTestFixTests.swift
//  TasquelTests
//
//  The phrasing test of 2026-12-06 (`reviews/phrasing-test-2026-12-06-cancel-links/`): 110
//  things people type about subscriptions, trials, deliveries and bills, through Smart Add.
//  The user chose findings 1–6 (7, more services, with their pages checked; 8 left). The
//  phrases are the personas' own. Today is Sunday, Dec 6 2026, as in the study.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct PhrasingTestFixTests {
    /// The study's afternoon, a fresh phone with a card to add to.
    private func phone() -> LogicPhone {
        let phone = LogicPhone(clock: TestClock(2026, 12, 6, hour: 17))
        phone.store.addCategory(name: "Inbox", symbol: "tray")
        return phone
    }

    private func added(_ typed: String) throws -> ChecklistTask {
        let p = phone()
        let placed = try #require(p.smartAdd(typed, in: "Inbox"))
        return try #require(p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed.id })
    }

    /// The spell checker's guesses come once it has loaded (see `SmartAddDatePhraseTests.typoDays`):
    /// without them nothing is corrected, and a test that nothing is would pass for nothing.
    private func spellCheckerReady() async -> Bool {
        for _ in 0..<30 {
            if AppleIntelligenceTaskParser.correctingTypos("wensday") != "wensday" { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return false
    }

    // MARK: 1. Names stay as typed

    @Test("1: words Smart Add doesn't read stay as typed, brands and names too (hulu was hull, jake jade)", arguments: [
        "cancel hulu before the 12th", "move hulu into the disney bundle so im not paying twice", "ipsy bag shipped should be here",
        "noom cancel - before jan 3 renewal!!", "spotfy charges the 18th", "venmo jake $5 for netflix",
        "dewalt order ready for pickup @ home depot", "max out roth for 2026 b4 tax day", "try factor w sarahs referral code",
        "cancle classpass!! dont get charged again",
    ])
    func namesAsTyped(typed: String) async throws {
        try #require(await spellCheckerReady(), "the spell checker hadn't loaded")
        #expect(AppleIntelligenceTaskParser.correctingTypos(typed) == typed)
        #expect(AppleIntelligenceTaskParser.fixingTypos(ParsedTask(title: typed), typed: typed).title == typed)
    }

    @Test("1: what Smart Add reads is still corrected: a day, a date word, a goal's unit")
    func readWordsStillCorrected() async throws {
        try #require(await spellCheckerReady(), "the spell checker hadn't loaded")
        #expect(AppleIntelligenceTaskParser.correctingTypos("Call the plumber on wensday").lowercased() == "call the plumber on wednesday")
        #expect(AppleIntelligenceTaskParser.correctingTypos("Buy stamps tomorow") == "Buy stamps tomorrow")
        let pushups = AppleIntelligenceTaskParser.fixingTypos(
            ParsedTask(title: "Do pishups", type: .goal, goalTarget: 50, goalKind: .custom, goalUnit: "pishups"), typed: "Do 50 pishups")
        #expect(pushups.goalUnit != "pishups", "the unit")
        #expect(pushups.title != "Do pishups", "and the name's word that is the unit")
    }

    @Test("1: the added task keeps the brand's name")
    func addedKeepsBrand() async throws {
        try #require(await spellCheckerReady(), "the spell checker hadn't loaded")
        let task = try added("cancel hulu before the 12th")
        // (The date leaves the name as it's set, since 2026-12-10.)
        #expect(task.title == "cancel hulu")
        #expect(task.link == CancelLink.page(for: "cancel hulu"))
    }

    // MARK: 2. Prices and lengths of time aren't goals

    @Test("2: a price beside deal or tier words, or a length of time, isn't a goal", arguments: [
        "nyt $1/wk deal ends jan 5", "peacock $20/yr deal renews nov", "patreon - drop to the $3 tier",
        "ps plus 12 mo runs out in june i think", "chewy autoship - push dog food back 2 wks",
    ])
    func notGoals(typed: String) throws {
        let task = try added(typed)
        #expect(task.taskType == .checkbox, "\(typed): \(task.taskType) \(task.goalTarget ?? 0) \(task.goalUnit ?? "")")
        #expect(task.mode != .repeating)
    }

    @Test("2: the price's own \"/wk\" isn't how often; the rest of the words still are")
    func priceKeepsWordsMode() throws {
        let weekly = try added("pay $20 weekly fee to the gym")
        #expect(weekly.taskType == .checkbox)
        #expect(weekly.mode == .repeating)
    }

    @Test("2: amounts to reach are still goals", arguments: [
        "Run 20 km a week", "Save $150 for the trip", "Read 90 pages this week", "No-spend days: 3 this week",
        "Save $500 for the deal on a couch",
    ])
    func stillGoals(typed: String) throws {
        #expect(try added(typed).taskType == .goal, "\(typed)")
    }

    // MARK: 3. Not every month

    @Test("3: words about checking, changing, ending or getting a service back aren't a bill", arguments: [
        "check netflix subscription nov 12", "reverify spotify student b4 jan 9 or it goes full price",
        "kill disney+ before it renews feb 2", "get disney+ back for winter break (dec 19)",
        "switch hulu plan dec 20", "review spotify family plan jan 3",
    ])
    func notBills(typed: String) {
        #expect(!TypedDate.isBill(typed), "\(typed)")
        #expect(TypedDate.repeatIn(typed) == nil, "\(typed)")
    }

    @Test("3: bills still are", arguments: ["Netflix Dec 3", "pay electric bill dec 29th", "xfinity bill due 17th",
                                            "State Farm premium due Dec. 28th", "car wash membership bills on the 3rd"])
    func stillBills(typed: String) {
        #expect(TypedDate.repeatIn(typed) == .monthly, "\(typed)")
    }

    @Test("3: \"Of the Month\" in a name isn't every month; \"of the month\" still is")
    func ofTheMonthName() {
        #expect(TypedDate.repeatIn("Fruit of the Month box to Lindas by the 22nd") == nil)
        #expect(TypedDate.repeatIn("pay the gardener the 15th of the month") == .monthly)
    }

    @Test("3: the user's example is dated once, not every month")
    func netflixCheckOnce() throws {
        let task = try added("check netflix subscription nov 12")
        #expect(task.expiresOn != nil && task.dateRepeat == nil)
    }

    // MARK: 4. A monthly date gone by is next month's

    @Test("4: a date that repeats every month, gone by this year, is its next one, not next year's")
    func monthlyGoneByIsNextMonth() throws {
        let netflix = try added("Netflix nov 12")
        #expect(netflix.expiresOn == DayKey(year: 2026, month: 12, day: 12))
        #expect(netflix.dateRepeat == .monthly)
        let rent = try added("pay rent nov 1st")
        #expect(rent.expiresOn == DayKey(year: 2027, month: 1, day: 1), "Dec 1 has gone by too")
        let ahead = try added("pay rent jan 1st")
        #expect(ahead.expiresOn == DayKey(year: 2027, month: 1, day: 1), "a date ahead stays")
        let yearly = try added("Mom's birthday nov 12")
        #expect(yearly.expiresOn == DayKey(year: 2027, month: 11, day: 12), "every year: next year's")
    }

    // MARK: 5. Ways of ending a subscription the rules missed

    @Test("5: downgrade, stop or kill before a service, the name before cancel, a misspelled cancel", arguments: [
        ("downgrade peloton to app only b4 it charges the 15th", "Peloton"),
        ("downgrade dropbox to basic - moved everything to google drive", "Dropbox"),
        ("Ask Ryan how to stop Audible but keep my books", "Audible"),
        ("kill disney+ before it renews feb 2", "Disney+"),
        ("peacock - cancel by friday", "Peacock"),
        ("cancle netflix", "Netflix"),
    ])
    func moreWaysOfEnding(typed: String, service: String) {
        #expect(CancelLink.service(in: typed)?.name == service, "\(typed)")
    }

    @Test("5: renewing is a plan word for an offer after a cancel word")
    func renewingOffers() {
        #expect(CancelLink.offersLink(for: "cancel mubi today its renewing"))
        #expect(!CancelLink.offersLink(for: "renew passport for spring break"))
        #expect(!CancelLink.offersLink(for: "drop off dry cleaning, car registration renews"))
    }

    @Test("5: still not a subscription", arguments: [
        "downgrade the hotel room", "Stop at Walmart for milk", "cancel the plumber, fixed it myself",
        "Cancel Dr Patel appt fri, reschedule after holidays", "Prime rib for Christmas dinner - order from Bobs butcher",
        "stop netflix binge before finals", "stop spotify from autoplaying",
    ])
    func stillNotSubscriptions(typed: String) {
        #expect(CancelLink.service(in: typed) == nil, "\(typed)")
        #expect(!CancelLink.offersLink(for: typed), "\(typed)")
    }

    // MARK: 6. A trial alone isn't one ending

    @Test("6: a trial is ending with an ending word or a cancel word, not alone", arguments: [
        "small claims trial vs henderson jan 12", "paramont+ trial b4 sunday game", "Paramount+ trial b4 sunday game",
        "jury trial monday",
    ])
    func trialAlone(typed: String) {
        #expect(CancelLink.service(in: typed) == nil, "\(typed)")
        #expect(!CancelLink.offersLink(for: typed), "\(typed)")
    }

    @Test("6: trials ending still are", arguments: [
        ("Hulu trial ends Friday", "Hulu"), ("Paramount+ free trial is over on the 9th", "Paramount+"),
        ("duolingo super trial ends 12/13", "Duolingo"), ("walmart+ trial ends 12/28", "Walmart+"),
        ("uber one trial ends 12-23 cancel", "Uber One"), ("Netflix trial expires friday", "Netflix"),
    ])
    func trialsEnding(typed: String, service: String) {
        #expect(CancelLink.service(in: typed)?.name == service, "\(typed)")
    }

    // MARK: 7. More services (pages checked 2026-12-06, the 1.3 plan's table)

    @Test("7: the services the personas named have their pages", arguments: [
        ("game pass trial ends thurs cancel", "Xbox Game Pass"), ("Cancel Xbox Game Pass Ultimate", "Xbox Game Pass"),
        ("turn off ps plus auto renew", "PlayStation Plus"), ("cancel playstation plus", "PlayStation Plus"),
        ("cancle classpass!! dont get charged again", "ClassPass"), ("noom cancel - before jan 3 renewal!!", "Noom"),
        ("cancle hims", "Hims & Hers"), ("patreon - drop to the $3 tier", "Patreon"),
        ("unsub from the paid substacks i never read", "Substack"), ("ipsy - cancel b4 the 1st or i get another bag", "IPSY"),
        ("cancel blue apron b4 next box ships wed", "Blue Apron"), ("Cancel Factor subscription", "Factor"),
        ("cancel factor75", "Factor"), ("cancel barkbox before it renews", "BarkBox"),
        ("Cancel ButcherBox membership", "ButcherBox"), ("stop stitch fix", "Stitch Fix"),
        ("Stop Chewy autoship", "Chewy Autoship"),
    ])
    func moreServices(typed: String, service: String) {
        #expect(CancelLink.service(in: typed)?.name == service, "\(typed)")
    }

    @Test("7: everyday words among their names aren't them", arguments: [
        "factor in shipping costs", "Cancel hers too", "Stop chewy treats for the dog", "Cancel NFL plans",
        "Cancel the class at the studio", "Bark collar order",
    ])
    func moreServicesNotEveryday(typed: String) {
        #expect(CancelLink.service(in: typed) == nil, "\(typed)")
    }

    @Test("7: an autoship is a plan: cancelling another shop's is offered a link")
    func autoshipIsAPlan() {
        #expect(CancelLink.offersLink(for: "cancel petsmart autoship"))
        #expect(CancelLink.offersLink(for: "cancel the auto-ship from petco"))
    }

    @Test("6: an unknown service's trial ending is offered a link")
    func unknownTrialEnding() {
        #expect(CancelLink.offersLink(for: "mail back whoop band b4 30 day trial is up 12/18"))
        #expect(CancelLink.offersLink(for: "Free trial ends Friday"))
        #expect(CancelLink.offersLink(for: "mubi trial runs out sat"))
    }
}
