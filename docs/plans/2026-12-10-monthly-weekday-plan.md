# Every Month on a Weekday, and Hide Until: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A date can repeat every month on its weekday ("the 2nd Saturday"); Smart Add reads that and "first week of the month"; every Every Month and Every Year task gets a Hide Until choice, asked on its line, that decides when its dates appear.

**Architecture:** A new `DateRepeat.monthlyWeekday` case with the week kept on the task (`dateRepeatWeek`), every next date worked out through `ChecklistTask.nextRepeatDate(after:)`. A new `RepeatShows` choice on the task (`dateRepeatShows`) replaces the fixed `DateRepeat.comesBack` lead wherever a next date is placed or previewed. A saved flag (`asksHideUntil`) puts the question on the task's line, like `offeredDate`; answering it may move the task into a later week with a quick slide instead of the pop-up.

**Tech Stack:** Swift 5 mode, SwiftUI, iOS 26.0, Swift Testing (unit), XCTest (UI). No dependencies.

**Spec:** `docs/plans/2026-12-09-monthly-weekday-design.md` (approved 2026-12-10). Read it before starting; this plan argues from it.

## Global Constraints

- iOS 26.0 minimum; Xcode 27.2; main-actor by default; plain values used off the main actor are `nonisolated` (CLAUDE.md).
- **No commits.** The user commits only when they ask; every "commit" step in this plan is "leave it uncommitted". Nothing is pushed.
- A saved file from this build must still load in 1.2: `dateRepeat` raw values 1.2 doesn't know read as none there; new fields are optional and ignored by 1.2.
- Tests use an isolated store (temp directory, throwaway defaults suite, `TestClock`); they never go online.
- Run tests with `caffeinate -i nice -n 10`, `-parallel-testing-enabled NO`, one simulator at a time; result bundles in `/Volumes/T7/Scratch/test-results/`, deleted once read. A Swift Testing name needs its `()`; check the log shows the test ran.
- Unit tests: `caffeinate -i nice -n 10 xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination 'id=CD09B513-9A34-4128-8273-FE816407817C' -parallel-testing-enabled NO "-only-testing:TasquelTests/<Suite>/<test>()" -resultBundlePath /Volumes/T7/Scratch/test-results/<name>.xcresult test`
- UI tests: the same on `id=6F2B8302-A590-42F6-BEF4-462B6C409CC0` (iOS 26.3; the 27.2 simulator's keyboard stalls), the SE check on `id=3A45500E-8F5B-4C73-AFA8-B336F5D362CD`.
- `TasquelTests/LogicTestHarness.swift`'s `LogicPhone.smartAdd` mirrors `AddTaskRowCard.smartAdd`/`finishSmartAdd`: any change to how a read date reaches `ParsedTask` is made in both.
- Copy: "Hide until:", "1 Week Before", "1 Month Before", "Show Always"; menu items "Every Month (on the 12th)", "Every Month (on the 2nd Saturday)", "Every Month (on the last Saturday)"; summary "Sat, Dec 12, then the 2nd Saturday of every month"; mark "Dec 12 · every 2nd Sat"; VoiceOver "date repeats every month on the second Saturday".
- Install on the phone only after BUILD SUCCEEDED, with the `-demoData -demoGoalsAndLinks -demoOpenCards` stack check (CLAUDE.md).

## Review Focus

1. **A 5th weekday date picked in the calendar** (Dec 29, 2026, the 5th Tuesday): the menu offers "last" only when it is the last, and the default is "last" for days 29–31; next month must never come back nil. Task 1 pins it.
2. **Hide Until answered on a task already in its come-back week, or with the week gone by**: it stays and only the line goes; nothing moves into the past. Task 4 pins it.
3. **The question on a task in a Just this week card, or a past week**: hidden in a past week, and in a Just this week card the hide option keeps it there (no card of its name later). Task 4 pins it.
4. **A week-start change with a weekday repeat saved**: the date keeps its weekday and week in the month; the next one is unchanged. Task 2 pins it.
5. **"every 2nd friday" and "2nd friday of the month" in the same breath as a bill** ("pay rent every 2nd friday"): stays Every 2 Weeks; the bill rule never turns it monthly. Task 5 pins it.

---

### Task 1: The weekday repeat in the model

**Files:**
- Modify: `Tasquel/Models.swift:44-140` (`DateRepeat`), `:440-450` (fields), `:875-910` (decode, `nextRepeatDate`), `:960-970` (`takeExpiry`)
- Test: `TasquelTests/MonthlyWeekdayTests.swift` (new)

**Interfaces:**
- Produces:
  - `case monthlyWeekday` on `DateRepeat` (raw `"monthlyWeekday"`); `label` "Every Month", `markWord` "monthly", `words` "every month", `lead` "a week" (the task-level words below replace these where a week is known).
  - `nonisolated static func weekOfMonth(_ date: DayKey) -> Int` on `DateRepeat`: days 1–7 → 1, 8–14 → 2, 15–21 → 3, 22–28 → 4, 29–31 → -1.
  - `nonisolated static func isLastOfItsWeekday(_ date: DayKey, calendar: Calendar) -> Bool`.
  - `func next(after date: DayKey, day: Int, week: Int?) -> DayKey` and `func next(after date: DayKey, day: Int, week: Int?, onOrAfter earliest: DayKey) -> DayKey` (the old two-argument forms stay, calling these with `week: nil`). For `.monthlyWeekday`: the next month's `RelativeDate.weekdayOfMonth(week ?? weekOfMonth(date), weekday: <date's weekday>, …)`, which can't be nil for 1–4 and -1.
  - `var dateRepeatWeek: Int?` on `ChecklistTask` (1…4 or -1; decoded leniently, anything else nil).
  - `func nextRepeatDate(after date: DayKey) -> DayKey?` on `ChecklistTask`; `nextRepeatDate(onOrAfter:)` passes `dateRepeatWeek` too.
  - `var repeatWords: String?` (VoiceOver and hints: "every month on the second Saturday", else `dateRepeat?.words`) and `var repeatMark: String?` ("every 2nd Sat", "every last Fri", else `dateRepeat?.markWord`) on `ChecklistTask`.

- [ ] **Step 1: Write the failing tests**

```swift
@Test func weekOfMonthByDay() {
    #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 5)) == 1)
    #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 14)) == 2)
    #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 28)) == 4)
    #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 29)) == -1)
}
@Test func lastOfItsWeekday() {
    #expect(DateRepeat.isLastOfItsWeekday(DayKey(year: 2026, month: 12, day: 26), calendar: cal))   // 4th and last Sat
    #expect(!DateRepeat.isLastOfItsWeekday(DayKey(year: 2026, month: 12, day: 24), calendar: cal))  // Dec 31 is the last Thu
}
@Test func nextWeekdayOfMonth() {
    let r = DateRepeat.monthlyWeekday
    #expect(r.next(after: DayKey(year: 2026, month: 12, day: 12), day: 12, week: 2) == DayKey(year: 2027, month: 1, day: 9))
    #expect(r.next(after: DayKey(year: 2026, month: 12, day: 26), day: 26, week: -1) == DayKey(year: 2027, month: 1, day: 30))
    #expect(r.next(after: DayKey(year: 2026, month: 12, day: 24), day: 24, week: 4) == DayKey(year: 2027, month: 1, day: 28))
    #expect(r.next(after: DayKey(year: 2028, month: 1, day: 25), day: 25, week: -1) == DayKey(year: 2028, month: 2, day: 29)) // leap
    #expect(r.next(after: DayKey(year: 2027, month: 1, day: 26), day: 26, week: -1) == DayKey(year: 2027, month: 2, day: 23))
    #expect(r.next(after: DayKey(year: 2026, month: 12, day: 29), day: 29, week: -1) == DayKey(year: 2027, month: 1, day: 26)) // a 5th Tue
}
@Test func weekKeptThroughSaveAndLoad() throws   // a task with .monthlyWeekday, week 2, encoded and decoded keeps both;
                                                  // JSON with "dateRepeatWeek": 7 decodes as nil; without the key, nil
@Test func copiesKeepTheWeek()                    // `takeExpiry(from:)` copies dateRepeatWeek
@Test func wordsAndMark() {
    // a task dated Sat Dec 12, 2026, .monthlyWeekday, week 2
    #expect(task.repeatWords == "every month on the second Saturday")
    #expect(task.repeatMark == "every 2nd Sat")
    // week -1 on Fri Dec 25: "every month on the last Friday", "every last Fri"
}
```

- [ ] **Step 2: Run them; they fail to compile (no `monthlyWeekday`, `weekOfMonth`, `dateRepeatWeek`).**

- [ ] **Step 3: Implement the Interfaces above in `Tasquel/Models.swift`.** Weekdays and `weekdayOfMonth` use the UTC `Calendar.weekDates` calendar `clamped` already uses. Add `dateRepeatWeek` to `CodingKeys`, the lenient decode beside `dateRepeatDay`'s (Models.swift:880), and `takeExpiry`. `comesBack(before:)` for `.monthlyWeekday` is `.monthly`'s (Task 3 adds the choice). Until Task 6 builds the menu, keep the new case out of the calendar's Picker (`ExpiryPicker.swift:322` lists `DateRepeat.allCases`: filter it out), or it shows a second "Every Month".

- [ ] **Step 4: Run them; they pass.**

- [ ] **Step 5: Leave uncommitted.**

### Task 2: One way to a next date, everywhere

**Files:**
- Modify: `Tasquel/ChecklistStore.swift` (every write of `dateRepeatDay`: lines ~1765, 1870, 1881, 1945, 1967, 2008, 2042, 2104-2107, 2140, 2228, 3561), `Tasquel/WeekOverview.swift:249-251`, `Tasquel/ParsedTask.swift:167-170, 225`, `Tasquel/Models.swift:483` (`staysUntilPaid` checks `dateRepeat == .monthly`: either monthly kind)
- Test: `TasquelTests/MonthlyWeekdayTests.swift`

**Interfaces:**
- Consumes: Task 1's `dateRepeatWeek`, `nextRepeatDate(after:)`.
- Produces: `setDateRepeat(categoryID:taskID:_:day:week:)` (private; the new `week: Int?`), and `setTaskDate(…, repeats:, repeatWeek: Int? = nil, …)`, which passes it on. Every place that sets, copies or clears `dateRepeatDay` does the same to `dateRepeatWeek`; `ChecklistStore.swift:2104-2107` and `WeekOverview.swift:249-251` call `head.task.nextRepeatDate(after: date)` instead of `repeats.next(after: date, day: day)`.

- [ ] **Step 1: Write the failing tests** (a `Scenario` like `DateRepeatScenarioTests`, today Thu Dec 10, 2026, weeks from Monday):

```swift
@Test func nextOnePlacedOnItsWeekday()   // carry-over "Book club" dated Thu Dec 10, .monthlyWeekday week 2:
                                         // open Dec 11 → next one dated Jan 14, 2027, in the week of Jan 4 (a week before),
                                         // dateRepeatWeek 2; one-time → in Jan 14's week
@Test func laterWeekShowsItAhead()       // withNextDates: the week of Jan 4 shows the faded Jan 14 one
@Test func comingUpListsIt()             // the drop-down's Later after this week lists Jan 14, not Jan 10
@Test func weekStartChangeKeepsIt()      // switch to Sunday weeks: still Jan 14, week 2
@Test func unpaidBillStaysLate()         // "Pay rent" bill, .monthlyWeekday week 1, Fri Jan 1 unchecked, open Jan 2:
                                         // isPastDue, carried; the next one Fri Feb 5
@Test func reminderForTheNextOne()       // expiryReminders holds Jan 13 9 AM for "Book club" Jan 14
@Test func calendarRingsTheNextOne()     // calendarMarks(weekStartingOn: Jan 11 week) rings Jan 14
@Test func lastWeekSaysBackOnItsWeekday() // a one-time goal "Run 20 km", .monthlyWeekday week 2, dated Dec 10, not met;
                                          // open Dec 14: weekRollUp's Left Behind row has backOn Jan 14
@Test func filesStillLoad()              // a 1.2 file (the three new keys stripped, as `relaunchAsUpdatedFrom111` does)
                                         // relaunches with its dates and repeats; and an unknown raw value
                                         // ("monthlyFortnight") reads as no repeat, as 1.2 reads "monthlyWeekday"
```

- [ ] **Step 2: Run them; they fail** (the next one lands on Jan 10, the day of the month).

- [ ] **Step 3: Route every next date through `nextRepeatDate(after:)` and mirror every `dateRepeatDay` write for `dateRepeatWeek`** (`grep -n dateRepeatDay Tasquel/*.swift` lists them; `placeParsedTask` sets `task.dateRepeatWeek = parsed.dateRepeatWeek` beside `dateRepeatDay`, so `ParsedTask` gains `var dateRepeatWeek: Int?`).

- [ ] **Step 4: Run them, then `DateRepeatScenarioTests` and `DateRepeatTests` whole; all pass.**

- [ ] **Step 5: Leave uncommitted.**

### Task 3: Hide Until decides when next dates appear

**Files:**
- Modify: `Tasquel/Models.swift` (new enum, fields, `comesBack`), `Tasquel/ChecklistStore.swift:1971, 2109`, `Tasquel/WeekOverview.swift:256`
- Test: `TasquelTests/HideUntilTests.swift` (new)

**Interfaces:**
- Produces:
  - `enum RepeatShows: String, Codable, CaseIterable { case weekBefore, monthBefore, always }` (nonisolated), with `label` ("1 Week Before", "1 Month Before", "Show Always").
  - `static func choices(for repeats: DateRepeat) -> [RepeatShows]`: monthly kinds `[.weekBefore, .always]`, yearly `[.weekBefore, .monthBefore, .always]`, every 2 weeks `[]`.
  - `func comesBack(before date: DayKey, shows: RepeatShows?) -> DayKey?` on `DateRepeat`: `nil` shows → today's rule; `.weekBefore` → date − 7; `.monthBefore` → a month before (clamped); `.always` → `nil` (at once); `.everyTwoWeeks` ignores `shows`.
  - `var dateRepeatShows: RepeatShows?` on `ChecklistTask` (saved, lenient, copied wherever `dateRepeatWeek` is, cleared with the repeat).
  - `func comesBack(before next: DayKey) -> DayKey?` on `ChecklistTask`.
  - The three placements (the only callers of `comesBack(before:)`) become `max(task.comesBack(before: next).map(weekOfDate) ?? floor, floor)`, `floor` being `thisWeek` in `placeNextDates` and `placed` in `withNextDates` and `WeekOverview`. One-Time keeps its date's week. Last Week's "back …" is the next one's date, not when it shows, so it doesn't read the choice.

- [ ] **Step 1: Write the failing tests** (today Thu Dec 10, 2026):

```swift
@Test func noneSavedIsTodaysRule()       // monthly carry-over dated Dec 15, nil shows: open Dec 16 → next one (Jan 15) in the week of Jan 4
@Test func showAlwaysComesAtOnce()       // same with .always → next one in this week (Dec 14), carrying over until Jan 15
@Test func weekBeforeOnAYearly()         // yearly dated Dec 15, .weekBefore → Dec 15, 2027's in the week holding Dec 8, 2027
@Test func monthBeforeOnAYearlyIsTheDefault()  // .monthBefore and nil both → the week holding Nov 15, 2027
@Test func everyTwoWeeksIgnoresIt()      // .everyTwoWeeks with .always still comes back in its own week
@Test func copiesKeepTheChoice()         // carried copy and the next one keep .always
@Test func previewsFollowIt()            // .always: withNextDates shows Jan 15's in next week's preview; WeekOverview's Later from next week
@Test func choicesByKind() {
    #expect(RepeatShows.choices(for: .monthly) == [.weekBefore, .always])
    #expect(RepeatShows.choices(for: .monthlyWeekday) == [.weekBefore, .always])
    #expect(RepeatShows.choices(for: .yearly) == [.weekBefore, .monthBefore, .always])
    #expect(RepeatShows.choices(for: .everyTwoWeeks).isEmpty)
}
```

- [ ] **Step 2: Run them; they fail to compile.**

- [ ] **Step 3: Implement the Interfaces above.** Keep `comesBack(before:)` (no `shows`) as `comesBack(before:shows: nil)!` for `lead` and Help.

- [ ] **Step 4: Run them, then Task 2's tests, `DateRepeatScenarioTests`, `ConflictsStudyTests`, `WeekOverviewTests`; all pass.**

- [ ] **Step 5: Leave uncommitted.**

### Task 4: The question on the line, and the move

**Files:**
- Modify: `Tasquel/Models.swift` (`asksHideUntil`), `Tasquel/ChecklistStore.swift` (`setDateRepeat`, new `setHideUntil`, the move), `Tasquel/ParsedTask.swift:160-175` (`placeParsedTask`)
- Test: `TasquelTests/HideUntilTests.swift`

**Interfaces:**
- Consumes: Task 3's `RepeatShows`, `ChecklistTask.comesBack(before:)`.
- Produces:
  - `var asksHideUntil: Bool?` on `ChecklistTask` (saved; not copied, so not in `takeExpiry`: copies start without it; cleared by any answer or by the repeat ending).
  - Set when a task newly gets `.monthly`, `.monthlyWeekday` or `.yearly` in a mode other than One-Time: in `placeParsedTask` (Smart Add, Return, the add row's calendar) and in `setDateRepeat` when the repeat changes to one of those (the task's calendar, and `setOfferedDate`, which goes through `setTaskDate`). Not when the old repeat was already one of them.
  - `@discardableResult func setHideUntil(categoryID: UUID, taskID: UUID, _ shows: RepeatShows) -> Bool` on `ChecklistStore`: saves `dateRepeatShows` on the task and its later copies (as `setDateRepeat` does), clears `asksHideUntil`; then, if `task.comesBack(before: expiresOn)`'s week is after the task's week and that week has a card of its name, moves it there as the user's own (`moveToItsDatesWeek`'s steps, without `noteLeaving` or `addedElsewhere`), records the id in `slidingAway: Set<UUID>` (observed, since the row reads it; not saved), and returns true. An edit (`markEdited`, card edit time). Does nothing in a past week.
  - `func endSlide(_ id: UUID)` removes it from `slidingAway`.

- [ ] **Step 1: Write the failing tests** (today Thu Dec 10, 2026, weeks from Monday):

```swift
@Test func smartAddAsks()                // LogicPhone.smartAdd("cut hair first saturday of every month", in: "Errands"):
                                         // in this week, carry over, Jan 2, asksHideUntil true
@Test func oneTimeDoesntAsk()            // the add row's One-Time picked: in Jan 2's week, asksHideUntil nil
@Test func everyTwoWeeksDoesntAsk()      // "pay crew every other friday": nil
@Test func returnAsks()                  // LogicPhone.addTyped (Return) of the same words: asksHideUntil true
@Test func calendarAsksOnce()            // setTaskDate(… repeats: .monthly) on a carry-over dated task → true;
                                         // answered, then setTaskDate(… repeats: .yearly) → stays answered, not re-asked
@Test func offeredRepeatAsksOnSetDate()  // a typed "Sat, May 14, every year?" offer: no question until setOfferedDate, then true
@Test func weekBeforeMovesIt()           // setHideUntil(.weekBefore) on the Jan 2 task → true; gone from this week,
                                         // in the week of Dec 21's Errands, dateRepeatShows .weekBefore, not a copy; slidingAway holds it;
                                         // addedElsewhere nil, leaving empty
@Test func showAlwaysKeepsIt()           // setHideUntil(.always) → false; still here, asksHideUntil nil
@Test func alreadyInItsWeekStays()       // typed Dec 28 for Jan 2: setHideUntil(.weekBefore) → false, stays, line goes
@Test func justThisWeekCardKeepsIt()     // added with the question, then setCategoryThisWeekOnly(true):
                                         // setHideUntil(.weekBefore) → false, stays (no card of its name later)
@Test func answerSurvivesRelaunch()      // asksHideUntil and dateRepeatShows decode after a relaunch
@Test func copiesDontAsk()               // unanswered, the copy carried into next week has asksHideUntil nil
```

- [ ] **Step 2: Run them; they fail.**

- [ ] **Step 3: Implement the Interfaces above.** Share the move with `moveToItsDatesWeek` through one private function that takes the target week and whether to note the leaving.

- [ ] **Step 4: Run them, then `NewTaskDatesStayTests`, `MoveTaskTests`, `LogicTest13FixTests`; all pass.**

- [ ] **Step 5: Leave uncommitted.**

### Task 5: Smart Add reads the month's weekdays and weeks

**Files:**
- Modify: `Tasquel/TypedDate.swift:385-530` (`RelativeDate`), `Tasquel/TaskRowCard.swift:4640-4652` (`finishSmartAdd`), `TasquelTests/LogicTestHarness.swift` (`LogicPhone.smartAdd`, the same lines)
- Test: `TasquelTests/MonthlyWeekdayPhraseTests.swift` (new; the `smartAdd` helper of `SmartAddDatePhraseTests`, today Thu Dec 10, 2026)

**Interfaces:**
- Consumes: Task 1's `.monthlyWeekday`; `TypedDate.isBill(_:)`.
- Produces: `var repeatWeek: Int?` and `var repeatDay: Int?` on `RelativeDate`; `finishSmartAdd` and `LogicPhone.smartAdd` copy them to `parsed.dateRepeatWeek` and (`repeatDay`) the day `placeParsedTask` saves as `dateRepeatDay` (add `var dateRepeatDay: Int?` to `ParsedTask`, nil meaning the date's own day, as now).
- Two new rules, checked **before** `everyOther` in `RelativeDate.find`:
  - weekday of the month: `<ordinal> <weekday> of every|each|the month`, `every <ordinal> <weekday> of the month`, `<ordinal> <weekday> monthly|every month|each month`, `monthly on the <ordinal> <weekday>`, and `every first|third|fourth|last|1st|3rd|4th <weekday>` with no month words. Ordinals 1–4 and last (not fifth). The date is the next such day on or after today; `repeats: .monthlyWeekday`, `repeatWeek`.
  - week of the month: `first|second|third|fourth|last week of every|each|the month` and `the first week monthly`: `repeats: .monthly`; the day is the 1st for a bill with "first week" (`TypedDate.isBill(text)`), else 7, 14, 21, 28 or the month's last day (`repeatDay` 31 for "last"); a day of the month in the words ("on the 5th") wins. The date is the next such day on or after today.

- [ ] **Step 1: Write the failing tests**

```swift
@Test func firstSaturdayOfEveryMonth()   // "cut hair first saturday of every month" → Jan 2, 2027, .monthlyWeekday, week 1, title "cut hair"
@Test func secondThursdayIsToday()       // "book club 2nd thursday of the month" → Dec 10 (today's own), week 2, "book club"
@Test func lastFridayOfEachMonth()       // "team drinks last friday of each month" → Dec 25, week -1
@Test func everyFirstSaturday()          // "cut hair every first saturday" → Jan 2, week 1
@Test func everyLastFriday()             // "pay crew every last friday" → Dec 25, week -1
@Test func everySecondFridayStaysBiweekly()  // "every 2nd friday" → .everyTwoWeeks (unchanged)
@Test func billEverySecondFridayStaysBiweekly() // "pay rent every 2nd friday" → .everyTwoWeeks
@Test func rentFirstWeek()               // "pay rent first week of the month" → Jan 1, 2027, .monthly, day 1, "pay rent"
@Test func haircutFirstWeek()            // "cut hair first week of the month" → Jan 7, 2027, .monthly, day 7
@Test func lastWeekIsTheMonthsEnd()      // "review budget last week of the month" → Dec 31, .monthly, repeatDay 31
@Test func dayNamedWins()                // "pay rent on the 5th first week of the month" → Jan 5, .monthly, day 5
@Test func notRead() {
    // "Fruit of the Month box", "on the first thursday", "every first and third monday",
    // "fifth friday of the month": no .monthlyWeekday
}
@Test func returnReadsIt()               // TaskTextHints.holdsDayOrDate("cut hair first saturday of every month") is true
@Test func ordinalNeverAnAmount()        // the rules' parse of "book club 2nd thursday of the month" has no goal
```

- [ ] **Step 2: Run them; they fail.**

- [ ] **Step 3: Implement the two rules and the copies.** Regex pieces reuse `RelativeDate.day`, `ordinals` (without "fifth" for these rules), `lead`, `end`; the title is the words without the phrase, as the other rules make it.

- [ ] **Step 4: Run them, then `SmartAddDatePhraseTests`, `PhrasingTestFixTests`, `SmartAddGoalPhraseTests`, `ConflictsStudyTests`; all pass.**

- [ ] **Step 5: Run the design's eight phrases through `PhrasingCorpusTests`** (`TEST_RUNNER_PHRASINGS_IN` a JSON array of them, `TEST_RUNNER_PHRASINGS_TODAY=2026-12-10`, `_OUT` in the scratchpad). Expected: each line's title, date and repeat as Step 1's tests say, which also proves `LogicPhone.smartAdd` keeps up with `finishSmartAdd`.

- [ ] **Step 6: Leave uncommitted.**

### Task 6: The line, the slide, the calendar's menu, and Help

**Files:**
- Modify: `Tasquel/TaskRowCard.swift` (a `hideUntilLine` beside `offeredDateLine` at ~1488 and where it's placed at ~570; the date mark's repeat word; VoiceOver value), `Tasquel/CategoryCard.swift` (the row's removal transition for `slidingAway`), `Tasquel/ExpiryPicker.swift:312-330` (`repeatAndReminderRow`; the summary), `Tasquel/TaskOptionsPicker.swift` (hint and Date cell label), `Tasquel/HelpSheet.swift` (Dates)
- Test: `TasquelUITests/MonthlyWeekdayUITests.swift` (new), `TasquelTests/HelpSearchTests.swift`

**Interfaces:**
- Consumes: Tasks 1–5 (`repeatMark`, `repeatWords`, `RepeatShows.choices(for:)`, `setHideUntil`, `slidingAway`, `endSlide`, `setTaskDate(…repeatWeek:)`).
- Produces:
  - The line under the name while `asksHideUntil == true`, hidden where `offeredDateLine` is hidden: "Hide until:" then one button per `RepeatShows.choices(for:)` (identifiers `Hide Until 1 Week Before`, `Hide Until 1 Month Before`, `Hide Until Show Always`). Each calls `setHideUntil`.
  - The slide: the row of a task in `slidingAway` leaves with `.move(edge: .trailing).combined(with: .opacity)` in `.easeIn(duration: 0.3)` (`.opacity` with Reduce Motion), then `endSlide`. No pop-up (`addedElsewhere` stays nil).
  - The Repeat menu for a date: Never, Every 2 Weeks, "Every Month (on the 12th)", "Every Month (on the 2nd Saturday)", "Every Month (on the last Saturday)" only when `isLastOfItsWeekday`, Every Year; then a "Hide Until" section with `RepeatShows.choices(for:)` when the repeat has any (checked: the task's choice, else the kind's default). The closed label: "Every 2nd Sat", "Every last Fri", "Every Month", "Every Year". A weekday repeat keeps its kind when the date changes (week follows the date; "last" stays only where the new date is the last). Set passes the week and the choice (`setTaskDate`, then `setHideUntil` when it changed).
  - Summary "Sat, Dec 12, then the 2nd Saturday of every month"; the row's mark "Dec 12 · every 2nd Sat"; VoiceOver "date repeats every month on the second Saturday".
  - Help ▸ Dates gains an entry, "Repeat on a Weekday" (how to type it, the menu item) and one for Hide Until; `HelpSearchTests` finds "weekday" and "hide".

- [ ] **Step 1: Write the failing UI tests** (`-demoData -smartAddRules -demoToday 2026-12-10`, iOS 26.3):

```swift
func testHideUntilLineAfterSmartAdd()    // type "cut hair first saturday of every month" in Errands, ✨:
                                         // "Hide Until 1 Week Before" and "Hide Until Show Always" exist, no "1 Month Before"
func testWeekBeforeSlidesItAway()        // tap 1 Week Before: the row is gone within 1 s, no "Moved OK" pop-up;
                                         // page to the week of Dec 21: "cut hair" there
func testShowAlwaysKeepsIt()             // tap Show Always: the row stays, the line is gone
func testRepeatMenuOffersTheWeekday()    // a task's calendar on Sat Dec 12: menu has "Every Month (on the 2nd Saturday)";
                                         // pick it, Set: the row's mark reads "Dec 12 · every 2nd Sat"
func testRepeatRowFitsOnSE()             // on the SE: the closed menu and Reminder's frames are on one line, inside the popover
```
and in `HelpSearchTests`: `#expect(HelpSearch.entries(matching: "weekday").contains { $0.title == "Repeat on a Weekday" })`, the same for "hide".

- [ ] **Step 2: Run them; they fail.**

- [ ] **Step 3: Implement the Interfaces above.** No presentation modifier on every row (CLAUDE.md, Performance); the line is plain buttons. Measure the SE fit before choosing shorter closed-label words.

- [ ] **Step 4: Run them; they pass. Then `CalendarUITests`, `WeekPanelUITests`, `Release13UITests`, `SmartAddUITests` on iOS 26.3; all pass.**

- [ ] **Step 5: Leave uncommitted.**

### Task 7: Notes, the whole suite, and the phone

**Files:**
- Modify: `CLAUDE.md` (Models' Date repeats, `ExpiryPicker`'s Repeat row, Smart Add's repeats, the add-task row's "by then" rule), `docs/plans/2026-11-29-release-1.3.md` (an entry), `Tasquel/WhatsNew.swift` untouched (it waits for the user's wording pass)

- [ ] **Step 1: Update CLAUDE.md and the 1.3 plan** with the new case, `dateRepeatWeek`, `RepeatShows`/`dateRepeatShows`, `asksHideUntil`, `setHideUntil`, the two Smart Add rules, and the user's quotes from the design's answers section.
- [ ] **Step 2: Run the whole unit suite** on `Tasquel 27 Unit`. Expected: all pass (list any failure by name).
- [ ] **Step 3: Build Debug for the phone**; after BUILD SUCCEEDED, install and run the stack check (`-demoData -demoGoalsAndLinks -demoOpenCards`): no new crash log, the app running.
- [ ] **Step 4: Leave uncommitted;** tell the user what to try on the phone, and that `/logic-test` of 1.3 is next.
