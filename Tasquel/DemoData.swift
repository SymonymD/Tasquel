#if DEBUG
import Foundation

// MARK: - Demo Data (App Store screenshots)

/// `-demoData` (debug builds only): throwaway storage, no onboarding, and a current week
/// filled with sample tasks across the starter categories, for App Store screenshots.
/// `-demoAppearance <system|light|dark|retro>` picks the theme and `-demoFirstCard <name>`
/// puts one card first. Calendar events come from `-fakeCalendar`.
extension ChecklistStore {
    static var launchesWithDemoData: Bool {
        ProcessInfo.processInfo.arguments.contains("-demoData")
    }

    /// `-demoToday yyyy-MM-dd`: that day is today (at the real time of day), so screenshots
    /// taken on any day can show a midweek day strip. Without it, the real date.
    static func demoClock() -> () -> Date {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-demoToday"), arguments.indices.contains(index + 1) else { return { Date() } }
        let parts = arguments[index + 1].split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return { Date() } }
        let calendar = Calendar.current
        let day = DayKey(year: parts[0], month: parts[1], day: parts[2])
        let offset = day.date(in: calendar).timeIntervalSince(DayKey(Date(), in: calendar).date(in: calendar))
        return { Date().addingTimeInterval(offset) }
    }

    /// `-demoAppearance <mode>`, if given.
    func applyDemoAppearance() {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-demoAppearance"), arguments.indices.contains(index + 1),
           let mode = AppearanceMode(rawValue: arguments[index + 1]) {
            setAppearance(mode)
        }
    }

    func fillWithDemoData() {
        dismissWelcome()
        let arguments = ProcessInfo.processInfo.arguments
        applyDemoAppearance()
        setCalendarEventsEnabled(true)

        let current = ensureWeekExists(for: selectedDate)  // today, at launch
        guard let wi = weeks.firstIndex(where: { $0.id == current.id }) else { return }
        for ci in weeks[wi].categories.indices {
            weeks[wi].categories[ci].tasks = Self.demoTasks(for: weeks[wi].categories[ci].name)
            // Mom's birthday is in four days, set two days ago.
            for ti in weeks[wi].categories[ci].tasks.indices where weeks[wi].categories[ci].tasks[ti].title == "Plan Mom's birthday" {
                weeks[wi].categories[ci].tasks[ti].expiresOn = currentDay.adding(days: 4)
                weeks[wi].categories[ci].tasks[ti].expirySetOn = currentDay.adding(days: -2)
            }
        }
        // `-demoDaysAndPins` (the Seasonal screenshots): 1.1's days, a late task and pins.
        if arguments.contains("-demoDaysAndPins") { addDemoDaysAndPins(in: wi) }
        // `-demoCalendarDates` (the Weeks calendar's chips): Work, Appointments and Study get a
        // task dated 1, 2 and 3 days on, beside Errands' birthday in 4.
        if arguments.contains("-demoCalendarDates") {
            let dated = ["Q4 planning deck": 1, "Car service": 2, "Finish module 3": 3]
            for ci in weeks[wi].categories.indices {
                for ti in weeks[wi].categories[ci].tasks.indices {
                    guard let days = dated[weeks[wi].categories[ci].tasks[ti].title] else { continue }
                    weeks[wi].categories[ci].tasks[ti].expiresOn = currentDay.adding(days: days)
                    weeks[wi].categories[ci].tasks[ti].expirySetOn = currentDay
                }
            }
        }
        // `-demoPromo` (the Thanksgiving promo, 2026-11-16): the cards with no tasks, so the
        // one being added is all there is to see.
        if arguments.contains("-demoPromo") {
            for ci in weeks[wi].categories.indices { weeks[wi].categories[ci].tasks = [] }
        }
        // `-demoGoalsAndLinks` (1.2's screenshots): a Day goal shown as dots, and links.
        if arguments.contains("-demoGoalsAndLinks") { addDemoGoalsAndLinks(in: wi) }
        // `-demoFirstCard <name>` puts that card first, so it opens at the top.
        if let index = arguments.firstIndex(of: "-demoFirstCard"), arguments.indices.contains(index + 1),
           let ci = weeks[wi].categories.firstIndex(where: { $0.name == arguments[index + 1] }) {
            weeks[wi].categories.insert(weeks[wi].categories.remove(at: ci), at: 0)
        }
        // `-demoLastWeek` (1.2's screenshots, with `-demoRollUp`): a week before this one, for
        // Last Week. Added last, so the week above stays as built.
        if arguments.contains("-demoLastWeek") { addDemoLastWeek(before: wi) }
        save()
    }

    /// Fitness gets "Water", 8 glasses a day: the days before today met, today 5. Study gets a
    /// playlist and a lecture as links, Errands a recipe.
    private func addDemoGoalsAndLinks(in wi: Int) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let start = weeks[wi].startDay
        var days = [Double](repeating: 0, count: 7)
        var day = start
        while day <= currentDay {
            let weekday = gregorian.component(.weekday, from: day.date(in: gregorian))
            days[weekday - 1] = day == currentDay ? 5 : 8
            day = day.adding(days: 1)
        }
        var water = ChecklistTask(title: "Water", mode: .repeating, taskType: .goal,
                                  goalTarget: 8, goalUnit: "glasses", goalUnitKind: .custom)
        water.goalPeriod = .day
        water.goalDayProgress = days
        water.goalProgress = days.reduce(0, +)
        let links: [String: (title: String, url: String)] = [
            "Study": ("Focus playlist", "https://open.spotify.com/playlist/37i9dQZF1DWZeKCadgRdKQ"),
            "Errands": ("Banana bread recipe", "https://www.allrecipes.com/recipe/20144/banana-banana-bread/"),
        ]
        for ci in weeks[wi].categories.indices {
            let name = weeks[wi].categories[ci].name
            if name == "Fitness" { weeks[wi].categories[ci].tasks.insert(water, at: 1) }
            if name == "Study" {
                var lecture = ChecklistTask(title: "Lecture 4: Cell biology", mode: .carryOver)
                lecture.link = URL(string: "https://www.youtube.com/watch?v=URUJD5NEXC8")
                weeks[wi].categories[ci].tasks.insert(lecture, at: 1)
            }
            if let link = links[name], let url = URL(string: link.url) {
                var task = ChecklistTask(title: link.title, mode: .carryOver)
                task.link = url
                weeks[wi].categories[ci].tasks.insert(task, at: min(2, weeks[wi].categories[ci].tasks.count))
            }
        }
    }

    /// Last week, from this week's cards: most of it done, two goals partway, two tasks carried
    /// into this week (linked, as a new week's copies are) and two One-Time tasks left behind.
    private func addDemoLastWeek(before wi: Int) {
        let done: Set<String> = ["Pick up dry cleaning", "Expense report", "Weekly 1:1 notes", "Meal prep",
                                 "Spanish lessons", "Book a dentist cleaning", "Groceries"]
        let partway: [String: Double] = ["Yoga": 75, "Read": 85, "Run": 3, "Drop off donations": 1]
        let carried: Set<String> = ["Plan Mom's birthday", "Q4 planning deck"]
        let leftBehind: [String: String] = ["Errands": "Return library books", "Appointments": "Renew passport"]
        var last = Week(startDay: weeks[wi].startDay.adding(days: -7))
        last.didFinalSync = true
        for ci in weeks[wi].categories.indices {
            var card = weeks[wi].categories[ci]
            card.id = UUID()
            card.tasks = card.tasks.compactMap { task in
                guard task.link == nil, task.goalPeriod != .day else { return nil }
                var old = task
                old.id = UUID()
                old.goalDayProgress = nil
                old.isCompleted = done.contains(task.title)
                old.subtasks = old.subtasks.map { var item = $0; item.isCompleted = old.isCompleted || item.isCompleted; return item }
                if old.taskType == .goal {
                    old.goalProgress = done.contains(task.title) ? old.goalTarget : partway[task.title] ?? 0
                    old.isCompleted = (old.goalProgress ?? 0) >= (old.goalTarget ?? 1)
                }
                if carried.contains(task.title), let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == task.id }) {
                    old.isCompleted = false
                    weeks[wi].categories[ci].tasks[ti].carriedFrom = old.id
                }
                return old
            }
            if let title = leftBehind[card.name] { card.tasks.append(ChecklistTask(title: title, mode: .oneTime)) }
            last.categories.append(card)
        }
        weeks.insert(last, at: wi)
    }

    /// Days on a few tasks (one today, one late, one ahead, one done), Errands and Fitness
    /// pinned, and Groceries pinned in Errands.
    private func addDemoDaysAndPins(in wi: Int) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        func weekday(_ day: DayKey) -> Int { gregorian.component(.weekday, from: day.date(in: gregorian)) }
        let yesterday = currentDay.adding(days: -1)
        let days: [String: Int?] = [
            "Call the vet": weekday(currentDay),
            "Car service": yesterday >= weeks[wi].startDay ? weekday(yesterday) : nil,
            "Drop off donations": 7,  // Saturday
            "Weekly 1:1 notes": 2,    // Monday
        ]
        for ci in weeks[wi].categories.indices {
            weeks[wi].categories[ci].isPinned = ["Errands", "Fitness"].contains(weeks[wi].categories[ci].name)
            for ti in weeks[wi].categories[ci].tasks.indices {
                let title = weeks[wi].categories[ci].tasks[ti].title
                if let day = days[title] { weeks[wi].categories[ci].tasks[ti].dayOfWeek = day }
                if title == "Groceries" { weeks[wi].categories[ci].tasks[ti].isPinned = true }
            }
        }
    }

    private static func demoTasks(for category: String) -> [ChecklistTask] {
        switch category {
        case "Errands":
            [
                ChecklistTask(title: "Groceries", mode: .repeating, subtasks: [
                    SubTask(title: "Eggs", isCompleted: true),
                    SubTask(title: "Spinach", isCompleted: true),
                    SubTask(title: "Coffee beans"),
                    SubTask(title: "Oat milk"),
                    SubTask(title: "Lemons"),
                ], taskType: .list),
                ChecklistTask(title: "Plan Mom's birthday", mode: .carryOver, subtasks: [
                    SubTask(title: "Order the cake", isCompleted: true),
                    SubTask(title: "Book dinner"),
                    SubTask(title: "Wrap the gift"),
                ]),
                ChecklistTask(title: "Drop off donations", mode: .oneTime, taskType: .goal,
                              goalTarget: 3, goalProgress: 2, goalUnit: "bags", goalUnitKind: .custom),
                ChecklistTask(title: "Pick up dry cleaning", isCompleted: true, mode: .oneTime),
            ]
        case "Work":
            [
                ChecklistTask(title: "Q4 planning deck", mode: .carryOver, subtasks: [
                    SubTask(title: "Outline", isCompleted: true),
                    SubTask(title: "Draft slides", isCompleted: true),
                    SubTask(title: "Review with team"),
                ]),
                ChecklistTask(title: "Expense report", isCompleted: true, mode: .oneTime),
                ChecklistTask(title: "Weekly 1:1 notes", isCompleted: true, mode: .repeating),
                ChecklistTask(title: "Inbox zero", mode: .repeating),
            ]
        case "Fitness":
            [
                ChecklistTask(title: "Run", mode: .repeating, taskType: .goal,
                              goalTarget: 3, goalProgress: 2, goalUnitKind: .quantity),
                ChecklistTask(title: "Yoga", mode: .repeating, taskType: .goal,
                              goalTarget: 90, goalProgress: 60, goalUnitKind: .time),
                ChecklistTask(title: "Meal prep", isCompleted: true, mode: .repeating),
            ]
        case "Study":
            [
                ChecklistTask(title: "Read", mode: .repeating, taskType: .goal,
                              goalTarget: 100, goalProgress: 70, goalUnit: "pages", goalUnitKind: .custom),
                ChecklistTask(title: "Spanish lessons", isCompleted: true, mode: .repeating, taskType: .goal,
                              goalTarget: 5, goalProgress: 5, goalUnitKind: .quantity),
                ChecklistTask(title: "Finish module 3", mode: .carryOver, subtasks: [
                    SubTask(title: "Watch lectures", isCompleted: true),
                    SubTask(title: "Take the quiz"),
                ]),
            ]
        case "Appointments":
            [
                ChecklistTask(title: "Book a dentist cleaning", isCompleted: true, mode: .oneTime),
                ChecklistTask(title: "Car service", mode: .carryOver),
                ChecklistTask(title: "Call the vet", mode: .oneTime),
            ]
        default:
            []
        }
    }
}
#endif
