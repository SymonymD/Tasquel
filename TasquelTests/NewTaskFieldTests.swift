import Testing
import Foundation
@testable import Tasquel

/// The new task field (JB's redesign, 2026-12-14, the "Prototype" on the design canvas):
/// a Smart Add preview read by the plain rules as the words are typed, the options button
/// lit by anything read, and Return running Smart Add whenever the rules read something,
/// unless Checkbox was picked (`SmartAddReading`).
@MainActor
struct NewTaskFieldTests {
    /// Monday morning, Dec 14 2026.
    private let phone = LogicPhone(clock: TestClock(2026, 12, 14, hour: 9))

    private func read(_ typed: String) -> SmartAddReading {
        let s = phone.store
        return SmartAddReading.read(typed, today: s.currentDay, firstWeekday: s.firstWeekday, calendar: s.calendar)
    }

    @Test("Words that say more than a name get a preview, in the style of the Added note", arguments: [
        ("Swim 3 times a week", "Swim · repeating goal of 3"),
        ("Groceries: eggs, milk, bread", "Groceries · carry over list of 3"),
        ("Run 2x this week", "Run · one-time goal of 2"),
    ])
    func preview(_ typed: String, _ summary: String) {
        let reading = read(typed)
        #expect(reading.kind == .preview, "\(typed)")
        #expect(reading.summary == summary, "\(typed): \(reading.summary)")
        #expect(reading.readsAnything)
    }

    @Test("An amount with no verb and no time frame reads nothing: no preview, the button unlit, Return adds it as typed (JB, 2026-12-14)", arguments: [
        "Chen 2 pies", "Diaz 40 cupcakes", "Buy 3 lemons", "Bake 40 cupcakes",
    ])
    func amountAloneReadsNothing(_ typed: String) {
        let reading = read(typed)
        #expect(reading.kind == .none, "\(typed): \(reading.kind) \(reading.summary)")
        #expect(!reading.readsAnything)
        #expect(!SmartAddReading.returnRunsSmartAdd(reading, typed: typed, pickedType: nil))
    }

    @Test("An amount with a time frame, or a verb, is still a goal's preview", arguments: [
        "Run 20 miles this week", "Read 90 pages by Saturday", "Read 90 pages", "Practice piano 2 hours",
    ])
    func amountWithATimeFrameIsAGoal(_ typed: String) {
        let reading = read(typed)
        #expect(reading.kind == .preview, "\(typed): \(reading.kind)")
        #expect(reading.task.type == .goal, "\(typed)")
    }

    @Test("A goal a day, and a weekday that repeats, are previews", arguments: [
        "Read 20 pages daily", "Take out trash every tue", "Gym 3 days a week",
    ])
    func previewOfSchedules(_ typed: String) {
        let reading = read(typed)
        #expect(reading.kind == .preview, "\(typed): \(reading.kind)")
        #expect(reading.task.mode == .repeating, "\(typed)")
    }

    @Test("A day alone lights the button and gets the Smart Add card, saying the day (JB, 2026-12-15: \"Bring garbage out Thursday\" had only a line)")
    func dayAlone() {
        let reading = read("Dentist thu")
        #expect(reading.kind == .whenOnly)
        #expect(reading.readsAnything, "\"Dentist thu\" must light the options button")
        #expect(reading.task.day == 5)
        #expect(reading.task.title == "Dentist")
        #expect(reading.cardText(dayHasGoneBy: { _ in false }, calendar: phone.store.calendar) == "Dentist · one-time · on Thu")
        let thursday = read("Bring garbage out Thursday")
        #expect(thursday.readsAnything)
        #expect(thursday.cardText(dayHasGoneBy: { _ in false }, calendar: phone.store.calendar).hasSuffix("· on Thu"))
    }

    @Test("A short day's name is read at its third letter, as it's typed (JB, 2026-12-15: nothing until \"thur\")")
    func shortDayAtItsThirdLetter() {
        let thu = read("Take garbage out every thu")
        #expect(thu.kind == .preview, "\(thu.kind)")
        #expect(thu.task.mode == .repeating)
        #expect(thu.task.day == 5)
        #expect(thu.task.title == "Take garbage out")
        #expect(thu.cardText(dayHasGoneBy: { _ in false }, calendar: phone.store.calendar) == "Take garbage out · repeating · every Thu")
        // Every letter on the way: the same reading at "thu", "thur", "thurs" and "thursday".
        for typed in ["Take garbage out every thur", "Take garbage out every thurs", "Take garbage out every thursday"] {
            #expect(read(typed).task.day == 5, "\(typed)")
            #expect(read(typed).kind == .preview, "\(typed)")
        }
        // Two letters are no day yet.
        #expect(read("Take garbage out every th").kind == .none)
        #expect(read("Take garbage out every").kind == .none)
        #expect(read("Dentist th").kind == .none)
    }

    @Test("A day gone by this week is next week's in the card")
    func dayGoneBy() {
        let reading = read("Dentist sun")
        // Monday-first week (`firstWeekday` 2): Sunday is still ahead on Monday the 14th;
        // say Monday had gone by, as `store.dayHasGoneBy` would on a later day.
        let card = read("Dentist mon").cardText(dayHasGoneBy: { $0 == 2 }, calendar: phone.store.calendar)
        #expect(card.hasSuffix("· on Next Mon"), "\(card)")
        #expect(reading.kind == .whenOnly)
    }

    @Test("A time alone, and a written date, are when-only too, in the card")
    func timeAndDate() {
        let time = read("Call Mom 7pm")
        #expect(time.kind == .whenOnly)
        #expect(time.task.timeOfDay == 19 * 60)
        #expect(time.cardText(dayHasGoneBy: { _ in false }, calendar: phone.store.calendar).contains("· at 7"))
        let date = read("Dentist Dec 22")
        #expect(date.kind == .whenOnly)
        // The date once, as the summary says it.
        let card = date.cardText(dayHasGoneBy: { _ in false }, calendar: phone.store.calendar)
        #expect(card.contains("Dec 22"), "\(card)")
        #expect(card.components(separatedBy: "Dec 22").count == 2, "\(card)")
    }

    @Test("Plain words read nothing", arguments: ["Call Mom", "Buy daily planner", "Gym bag", "", "   "])
    func plain(_ typed: String) {
        let reading = read(typed)
        #expect(reading.kind == .none, "\(typed): \(reading.summary)")
        #expect(!reading.readsAnything)
    }

    @Test("Pasted lines and links alone read nothing")
    func pastedAndLinks() {
        #expect(read("Gym 3x a week\nCall Mom").kind == .none)
        #expect(read("https://example.com/page").kind == .none)
    }

    @Test("What Return read before is still read: a list's name")
    func listName() {
        #expect(read("Packing checklist").readsAnything)
    }

    /// JB, 2026-12-15: "Dog list" showed the card "Dog list · carry over" and Checkbox in the
    /// options ("'List' still not qualifying as a list"): Return read the list's name, the
    /// rules kept a checkbox. A list's name is a List, its name as typed.
    @Test("A list's name is a List, its name as typed", arguments: [
        "Dog list", "grocery list", "Packing list for Maine", "To-do list", "christmas gift list", "Packing checklist",
    ])
    func listNameIsAList(_ typed: String) throws {
        let reading = read(typed)
        #expect(reading.readsAnything)
        #expect(reading.task.type == .list, "\(typed): \(reading.task.type)")
        #expect(reading.task.title == typed, "\(reading.task.title)")
        #expect(reading.summary.contains("carry over list"), "\(reading.summary)")
        let smart = LogicPhone(clock: TestClock(2026, 12, 14, hour: 9))
        let placed = try #require(smart.smartAdd(typed, in: "Errands"))
        let made = try #require(smart.tasks("Errands").first { $0.id == placed.id })
        #expect(made.taskType == .list && made.title == typed, "\(made.title) \(made.taskType)")
    }

    /// JB, 2026-12-15: the card's second line is a playful one, another for each task.
    @Test("The Smart Add card's playful line is never the same twice running")
    func quips() {
        #expect(SmartAddReading.quips.count >= 6)
        #expect(SmartAddReading.quips.allSatisfy { !$0.isEmpty })
        var last: Int?
        for _ in 0..<200 {
            let next = SmartAddReading.nextQuip(after: last)
            #expect(SmartAddReading.quips.indices.contains(next))
            #expect(next != last)
            last = next
        }
        #expect(SmartAddReading.nextQuip(after: 0, count: 1) == 0)
    }

    @Test("Not a list's name: “List” alone, “Make a list of gifts”, “Update the list”", arguments: [
        "List", "Make a list of gifts", "Update the list", "Blacklist", "Listen to podcast",
    ])
    func notAListName(_ typed: String) {
        #expect(read(typed).task.type != .list, "\(typed)")
        #expect(!TaskTextHints.namesAList(typed), "\(typed)")
    }

    @Test("Return runs Smart Add when anything is read, unless Checkbox was picked")
    func returnRule() {
        #expect(SmartAddReading.returnRunsSmartAdd(read("Swim 3 times a week"), typed: "Swim 3 times a week", pickedType: nil))
        #expect(SmartAddReading.returnRunsSmartAdd(read("Dentist thu"), typed: "Dentist thu", pickedType: nil))
        #expect(SmartAddReading.returnRunsSmartAdd(read("Swim 3 times a week"), typed: "Swim 3 times a week", pickedType: .goal))
        #expect(!SmartAddReading.returnRunsSmartAdd(read("Swim 3 times a week"), typed: "Swim 3 times a week", pickedType: .checkbox))
        #expect(!SmartAddReading.returnRunsSmartAdd(read("Dentist thu"), typed: "Dentist thu", pickedType: .checkbox))
        #expect(!SmartAddReading.returnRunsSmartAdd(read("Call Mom"), typed: "Call Mom", pickedType: nil))
        // List picked: words in parts are its name and items, by Smart Add.
        let zoo = "Go to the zoo and harass penguins"
        #expect(SmartAddReading.returnRunsSmartAdd(read(zoo), typed: zoo, pickedType: .list))
    }

    @Test("Return on words that say a goal makes the goal (it added them as typed before)")
    func returnAddsWhatThePreviewSaid() throws {
        let placed = try #require(phone.pressReturn("Swim 3 times a week", in: "Errands"))
        let task = try #require(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        #expect(task.title == "Swim")
        #expect(task.taskType == .goal && task.goalTarget == 3)
        #expect(task.mode == .repeating)
    }

    @Test("Return with Checkbox picked adds the words exactly as typed")
    func returnAsTyped() throws {
        let placed = try #require(phone.pressReturn("Dentist thu", in: "Errands", pickedType: .checkbox))
        let task = try #require(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        #expect(task.title == "Dentist thu")
        #expect(task.taskType == .checkbox)
    }

    /// JB, 2026-12-14: keep the verb rule as it is ("Buy 3 lemons" reads as a goal); the preview
    /// shows the type and mode before anything is added, so a reading that's wrong for the user is
    /// put right in the options. Whatever the rules read, the preview says it, and Checkbox picked
    /// adds the words exactly as typed.
    @Test("Any reading can be put right: the preview says the type, and Checkbox adds the words as typed", arguments: [
        "Run 5 miles", "Read 90 pages", "Drink 8 glasses of water", "Swim 3 times a week", "Buy 3 lemons this week",
    ])
    func anyReadingCanBePutRight(_ typed: String) throws {
        let reading = read(typed)
        #expect(reading.kind == .preview, "\(typed): \(reading.kind)")
        #expect(reading.summary.contains("goal"), "\(typed): the preview says what it makes, \(reading.summary)")
        let placed = try #require(phone.pressReturn(typed, in: "Errands", pickedType: .checkbox))
        let task = try #require(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        #expect(task.title == typed)
        #expect(task.taskType == .checkbox && task.goalTarget == nil)
    }

    @Test("Return on plain words adds them as typed")
    func returnPlain() throws {
        let placed = try #require(phone.pressReturn("Call Mom", in: "Errands"))
        let task = try #require(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        #expect(task.title == "Call Mom")
        #expect(task.mode == .carryOver)
    }

    @Test("In a Just this week card the preview keeps the card's One-Time")
    func thisWeekOnly() {
        let s = phone.store
        let reading = SmartAddReading.read("Meditate 10 min daily", today: s.currentDay, firstWeekday: s.firstWeekday,
                                           calendar: s.calendar, defaultMode: .oneTime, inThisWeekOnlyCard: true)
        #expect(reading.kind == .preview)
        #expect(reading.task.mode == .oneTime)
    }

    /// Whatever Smart Add's rules would make differently from the words as typed (a type, a
    /// mode, a goal, items, a day, a date, a repeat, a time), the reading sees, so Return does
    /// it too and the options button lights. Only the name may differ (words such as "Remind
    /// me to" are tidied by Smart Add alone). Not "Buy daily planner": the rules' days task
    /// from "daily" describing a thing is left to the ✨ button (JB, 2026-12-13).
    @Test("The reading sees everything Smart Add's rules would set", arguments: [
        "Admin no more than 4 hours this week", "Dentist December 18", "Drink 8 glasses of water a day",
        "Gear: shoes, socks", "Go to doctor today", "Groceries: milk, eggs", "Pills 2 a day",
        "Podcast episode Mon, Wed, Fri", "Practice 90 min", "Read 300 pages this week", "Stretch",
        "Swim 3 times a week", "Thanksgiving groceries", "water plants every week", "asldkjlkd",
        "cut hair first saturday of every month", "jog 3hrs this week", "run 3x per week",
        "test 2 next thursday", "read a book every week", "Call Mom 7pm",
        "Pay rent on the 1st", "Remind me to call the bank", "Meditate 10 min daily", "Gym bag",
        "pushups 100", "Learn 2 new songs", "Packing checklist", "soccer practice tues thurs 4:30pm",
    ])
    func readingSeesWhatSmartAddSets(_ typed: String) throws {
        let smart = LogicPhone(clock: TestClock(2026, 12, 14, hour: 9))
        let placed = try #require(smart.smartAdd(typed, in: "Errands"))
        let made = try #require(smart.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        let setsMore = made.taskType != .checkbox || made.mode != .carryOver || made.goalTarget != nil
            || !made.subtasks.isEmpty || made.dayOfWeek != nil || made.expiresOn != nil || made.dateRepeat != nil
            || made.timeOfDay != nil
        if setsMore {
            #expect(read(typed).readsAnything, "\(typed): Smart Add made \(made.taskType) \(made.mode)")
        }
    }

    @Test("The Smart Add card's words break only before a \"·\" (JB's review, 2026-12-15)")
    func cardBreaksBeforeDots() {
        let nbsp = "\u{00A0}"
        #expect(AddTaskRowCard.breakingBeforeDots("Bring garbage out · one-time · on Thu")
                == "Bring garbage out ·\(nbsp)one-time ·\(nbsp)on\(nbsp)Thu")
        #expect(AddTaskRowCard.breakingBeforeDots("Call Mom") == "Call Mom")
    }

    /// The options' Add Task adds the rules' task at once, what the card says (JB, 2026-12-15):
    /// "Take garbage out on Thursday" is "Take garbage out" on Thursday, the day leaving the name,
    /// so a day picked in the options replaces it rather than sitting beside "on Thursday".
    @Test("The rules' task is the card's: the day read leaves the name")
    func rulesTaskIsTheCards() {
        let typed = "Take garbage out on Thursday"
        let task = SmartAddReading.rulesTask(typed)
        #expect(task.title == "Take garbage out")
        #expect(task.day == 5)
        #expect(read(typed).task.title == task.title, "the card shows the same name")
        // Read, and no Checkbox picked: the options add it Smart Add's way; Checkbox: as typed.
        #expect(SmartAddReading.returnRunsSmartAdd(read(typed), typed: typed, pickedType: nil))
        #expect(!SmartAddReading.returnRunsSmartAdd(read(typed), typed: typed, pickedType: .checkbox))
    }

    /// A new task's day off Repeating becomes its date as it's added, so Settings' Date
    /// Reminders apply (why the options' Reminder is lit for it), unless its reminders were
    /// switched off on Reminder's page (JB, 2026-12-15).
    @Test("A new task's day is its date, and its reminders' switch is kept")
    func newTaskDayIsADateAndKeepsItsSwitch() throws {
        var parsed = SmartAddReading.rulesTask("Take garbage out on Thursday")
        parsed.day = 6  // Friday, picked in the options
        let on = try #require(phone.store.placeParsedTask(parsed, categoryID: phone.cardID("Errands")))
        let onTask = try #require(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == on.id })
        #expect(onTask.title == "Take garbage out")
        #expect(onTask.expiresOn == DayKey(year: 2026, month: 12, day: 18), "Friday's date")
        #expect(onTask.dateIsDay == true)
        #expect(onTask.remindersOff != true)
        parsed.title = "Recycling"
        parsed.remindersOff = true
        let off = try #require(phone.store.placeParsedTask(parsed, categoryID: phone.cardID("Errands")))
        let offTask = try #require(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == off.id })
        #expect(offTask.remindersOff == true, "switched off for that task")
    }
}
