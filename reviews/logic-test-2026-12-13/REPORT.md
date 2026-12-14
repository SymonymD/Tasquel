# Tasquel 1.3 logic test: 2026-12-13

Tested everything new since the Dec 12 logic test's fixes (9d62b7b): missed dates giving way and Last Week's missed list, Skip on any repeating date with Bring Back, Every Week and Week Of, the Reminder and Time row, Duplicate by date and time, "is due" vs "is". Build: `release-1.3` at 07e3f59 (pushed, nothing uncommitted). JB asked to look hardest at day, date and time conflicts, so every tester aimed there first.

## How it was tested
- **3 persona testers**, each playing weeks to months through `ChecklistStore` with a fake clock:
  - Hana, an ER nurse in Chicago: shifts every 3 and 4 days, rent, meds at 8am and 8pm, 19 days away over the DST night.
  - Felix, a divorced dad in Denver: Every Week piano and soccer, a child-support bill, a switch to Sunday weeks midway, a flight to Chicago at Thanksgiving.
  - Amara, a bookkeeper in Atlanta: invoices twice a month, quarterly taxes, holiday skips over the year end, and a scenario of days, dates and times set against each other.
- After every step they checked the shared invariants (`plan.md`): the 27 from earlier runs plus 28–33, new this run (missed dates give way, skipped dates stay skipped, missed dates noted once, Every Week's day is its date's weekday, Duplicate tells dates and times apart, no reminder for a skipped date), and that everything survives a relaunch.
- **I re-ran** all three persona files together in one fresh copy: 124 failed checks, exactly the testers' 50 + 38 + 36. They come down to 18 causes.
- **New or older:** the causes that need nothing new this round were re-run on 9d62b7b (`OldRefDec13Repros`). Four of them (5, 6, 8, 15) fail there too, so they were already in the code before this round.
- **Baseline:** the 13 persona files and the repros from the Dec 12 runs, on today's code (67 failed checks) and on a5aa8ea, this morning's commit before "Week Of is a choice" (66). One check came back: Rosa's reminders come out in a different order after a relaunch. It's the same 15 reminders on the same days, so it's harmless: the check compares order.

Tests: `tests/` (`PersonaHanaTests`, `PersonaFelixTests`, `PersonaAmaraTests`, `OldRefDec13Repros`, on `LogicTestDec13Harness`). `LogicTestHarness.swift` gained a test-only `hideUntil:` on `addTyped`. Plan and invariants: `plan.md`. Causes, with their evidence: `verification-notes.md`.

## Fix before submitting
1. **Bring Back after switching to Sunday weeks loses the task and makes a second copy of that week.** (new)
   - Felix skips Ski lessons' Dec 5 in the saved week of Nov 30, switches to Sunday weeks, then taps Bring Back. No Ski is dated Dec 5 anywhere, and two saved weeks start on Sun Nov 29. From then on his child-support bill repeats from a gone-by date and Last Week lists tasks that are still here (22 knock-on checks).
   - Cause: the week-start change shifts each week's start but not a skipped date's "moved from" week (`keepSkipsAfterWeekShift`, `ChecklistStore.swift:1212`, fixes only skipped tasks), so `bringBackSkippedDate` (`:4378`) builds a week at the old Monday. Fix: shift `SkippedDate.movedFrom` (and `givesWayIn`) with the weeks. Also affects: Skipped's list after a switch.
   - Repro: `PersonaFelixTests/reproBringBackAfterSundayWeeks`. The 22 knock-on checks most likely share this cause; re-running Felix's scenario 4 after the fix will show it.
2. **A skipped Every Week date still rings at its time that day.** (new)
   - Felix skips this Friday's piano lesson; its date moves on to next Friday, but the 4 PM alert still comes this Friday.
   - Cause: a task's alert day is its weekday before its date (`ChecklistTask.timeDay`, `Models.swift:1516`), and a Repeating task that Skip moved on stays in this week with its day. Fix: for a task that repeats by date, a date after this week means no time this week. Also affects: the row's orange "time passed" mark and Bring Back of such a task.
   - Repro: `PersonaFelixTests/reproSkippedDateStillAlerts`.
3. **Bring Back of a date skipped ahead does nothing once its week has come.** (new)
   - Felix skips next Saturday's game from its "Not here yet" pop-up. In that week he taps Bring Back: the line leaves Skipped, but Soccer stays dated the Saturday after.
   - Cause: by then the line has already stepped over the date; the shown-ahead branch of `bringBackSkippedDate` (`ChecklistStore.swift:4404`) only clears the skip. Fix: give the line's task that date back, as Bring Back does for a skip that moved a task.
   - Repro: `PersonaFelixTests/reproBringBackSkippedAheadAfterItsWeekCame`.
4. **Set from a later week shows the date after the one picked, and a saved copy loses its "every N".** (new)
   - In next week, Felix sets Piano to Every Week from Wed Oct 7 (Don't Hide). That week's row reads Oct 14 until he pages away and back; the calendar rings Oct 7 with no task there. Changing the date again from this week leaves next week's saved copy as "every N days" with no N, and its alert lands past its last day.
   - Cause: Set moves the task into this week and the viewed week isn't rebuilt; `setDateRepeat` (`ChecklistStore.swift:2148`) gives other copies `repeats.week(nil, for:)`, which drops N for Every N Days. Fix: keep the copy's N, and rebuild the viewed week after Set.
   - Repro: `PersonaFelixTests/reproSetInLaterWeekShowsNextDate`; the N loss shows in scenario 1, steps 13 and 14.
5. **A dated task that came into its date's week from the week before has no day.** (older)
   - Hana's shift dated Mon Feb 22 has no day, because its copy was placed a week early. A shift placed inside its own week has its day. So a make-up "shift" is marked Duplicate beside some shifts and not others.
   - Cause: a carried-in copy doesn't take its date's weekday (`carriedCopy`, `ChecklistStore.swift:3463`); placement sets it only when the date is in the week it's placed into. Fix: set the date's weekday when a dated copy enters its date's week.
   - Repro: `PersonaHanaTests/reproNextOneWithoutItsDay`; also fails on 9d62b7b.
6. **Tasks change order from one week to the next when a next date lands in a week not yet saved.** (older)
   - Hana's union meeting sits below night shift one week and above it the next. The next one is placed first, and the copies that sync in afterwards go after it. That's 56 checks across Hana and Amara, from any repeat: Carry Over or Repeating, saved week or not.
   - Cause: `addTask(…toWeekStarting:)` (`ChecklistStore.swift:3993`) saves the preview with `didFinalSync = false` and inserts the next one; the final sync then adds the rest after it. Fix: place the synced copies like the week before.
   - Repro: `OldRefDec13Repros/k2Order`; also fails on 9d62b7b.
7. **Last Week lists one repeat's missed dates as several rows.** (new)
   - Hana's shift shows as two rows, "missed Feb 4" and "missed Feb 7". The spec says each task's missed dates are listed once, on its row.
   - Cause: `WeekRollUp.missed` has a row per late copy. Fix: one row per repeat, with all its dates.
   - Repro: `PersonaHanaTests/reproLeftBehindRowsPerCopy`.
8. **"invoice acme 2 weeks from friday" is named "Invoice acme 2 weeks from" and loses its date.** (older)
   - Cause: the bare-weekday rule takes "friday" and leaves "2 weeks from" in the name. Fix: read "N weeks from <day>".
   - Repro: `PersonaAmaraTests` (“invoice acme 2 weeks from friday”); also fails on 9d62b7b.
9. **A line the model reads as a list whose items are all dropped stays an empty list.** (older)
   - "client invoices 1st and 3rd monday" with the model's list shape becomes a list with no items; the plain shape gives a checkbox.
   - Cause: `dropInvented` drops both items but keeps the list type. Fix: an empty list becomes a checkbox.
   - Repro: `PersonaAmaraTests` (the model's list of the parts).
10. **Alert and reminder words use the phone's time zone, not the app's clock.** (older)
   - With the store in Chicago and the simulator in New York, the 8pm alert says "9:00 PM". This only matters if the two zones can differ while the app runs, for example after a flight with the app open.
   - Cause: `TaskTime.text` and `expiryReminders`' date words (`ChecklistStore.swift:~2900`) format with the real zone. Fix: format with the store's calendar.
   - Repro: `PersonaHanaTests/reproAlertBodyZone`, `PersonaAmaraTests` (reminder words in Tokyo).

## Decisions needed (two rules collide)
11. **The options' Day row on an Every Week task gives it a day its date isn't on.** "Every Week: the date's weekday becomes its day" meets "the Day row sets any day". Amara's Thursday team sync reads Tuesday, every week. (new)
   - (a) Picking a day moves the date to that weekday ("every Tuesday" is what she means).
   - (b) The Day row is locked while the task is on Every Week.
   - Recommended: (a). It's one rule: the day and the date stay one choice.
12. **Bring on a missed date that gave way does nothing, and says nothing.** "A given-way date is a Left Behind row with Bring" meets "only one copy of a repeat per week". Amara taps Bring on "client invoices · missed Jan 4 · next Jan 18" and nothing happens; the "already here" message is cleared (`LastWeekSheet.swift:444`). (new)
   - (a) Bring makes a dateless late copy, as Bring on a noted missed date does.
   - (b) Given-way rows have no Bring.
   - Recommended: (a). It matches the other Bring, and she gets the invoice row she asked for.
13. **An Every Week Repeating task's dates are noted missed.** The spec says missed dates are "not for weekly Repeating tasks, which have no date", but Every Week gave them a date. Felix comes back to "missed" piano and soccer; Bring makes a carry-over Soccer beside the weekly one. (new)
   - (a) Don't note them, as with plain weekly Repeating tasks.
   - (b) Keep noting them, and change the spec line.
   - Recommended: (a). A weekly class you missed while away isn't a task to make up.
14. **A missed date brought back keeps its time, so it rings every day until done.** "Bring makes the task here with no date" meets "any day + a time is every day until done". Hana brings a missed 7pm shift and gets 7pm alerts on six days with no shift. (new)
   - (a) Bring drops the time: one plain make-up task.
   - (b) Bring keeps the time and dates it today: one alert.
   - Recommended: (a). A make-up has no set time yet.
15. **Remove Date after a later week's date leaves "any day", so one alert becomes seven.** "A later week's date takes the day away" meets "Remove Date clears only the day the date gave" and "any day + a time is every day". Felix's Friday 6 PM call gets a 6 PM alert every day. Hana hit the same with an 11:30pm deadline. (older)
   - (a) The day comes back on Remove Date.
   - (b) Keep it: no day, an alert every day.
   - Recommended: (a). Taking a date off should undo what the date did.
16. **A repeat faster than weekly piles up gone-by rows beside its next one.** By Sunday, Hana's night shift shows Feb 9 and Feb 13, both unfinished, beside Feb 17. An Every Week task with Don't Hide shows twice from the day after its date (Felix's two Piano rows; K1 from the harness proof). Each gone-by copy gives way only in its own week. (new in effect)
   - (a) One row per repeat: a gone-by copy gives way as soon as its next one is in the same week.
   - (b) Keep each until its week ends.
   - Recommended: (a). It's the same rule as the week-to-week one, applied within a week.

## Known, or not the app's
- **The same repeat typed twice shares one line** (Amara's bank rec, 4 checks): known since Dec 12 (Rosa's "same bill twice"), still open. Both copies are marked Duplicate, as the spec says.
- **Test false failure (8 checks):** the harness's "nothing typed is lost" check doesn't read "week" or a goal's days, so "every week" and "3 days a week" count as lost. Fix in `LogicTestHarness.swift`.
- **Baseline:** Rosa's reminders come back in a different order after a relaunch (07e3f59 only): the same 15 reminders on the same days. The check should compare sets.

## Spec silent (my default in brackets)
- "pay child support on the 5th" is one date, not monthly. [Leave: "every month" or "monthly" makes it repeat.]
- "kids every other weekend" is a plain carry-over. [Leave for now.]
- A missed Every Year date that isn't a bill stays late for 11 months. [Give way, as dated repeats do.]
- A dated meeting with a time, added with no mode, carries over late forever. [Leave: Carry Over is what it says.]
- "quarterly" is read only at the end of the words. [Read it anywhere, as "monthly" is.]
- Two unpaid months of a bill are two late rows. [Leave: each month is owed.]
- "meds at 8pm" is Carry Over, so once ticked its alert never comes again. [Leave: "every day" makes it Repeating.]
- An untimed "Meds" is a Duplicate of Meds 8am and Meds 8pm. [Leave.]
- "pay rent monthly" typed on the 1st starts next month, while "on the 1st" starts today. [Make "monthly" start today too.]
- After two skips of one line, the first skip's Bring Back is gone. [Leave: the later skip replaced it.]

## Checked and fine
- DST nights and a flight: alerts keep their local hour (Hana's meds over Mar 14, Felix in Chicago and home).
- Sunday weeks: Soccer stays on Saturday, Week Of stays hidden, School pickup's weekday alerts and the card order hold.
- Skip a date: alerts and reminders follow the new date, including two skips in a row on a twice-a-month meeting and a bill's quarterly date.
- A date skipped ahead is never noted missed, and the line steps over it.
- A delete's Undo and Bring Back while a Skip counts down: the countdown survives.
- Duplicate by time (8am vs 8pm, 10 vs 3), "is due" vs "is", Return's "3 days a week", Week Of opt-in with a time.

## Not covered
- Search over later weeks (G6) and the Reminder wheel (view only).
- Custom… alerts with skips; Bring Back of a skip that moved into a later week; two-a-month dates missed while away.
- Store clock against the real clock beyond the 2099/2026 gap.
- The limits: AI testers through the data layer, not the screen; the fake clock covers the store only.

## Status
Built 2026-12-13 on release-1.3 (uncommitted), from JB's picks on the page: fix 1–10, (a) for 11–16. Each fix started from its failing repro test, now in the project as `TasquelTests/LogicTestDec13FixTests.swift` (21 tests, all pass) on `LogicTestDec13Harness.swift`.

Failed checks before → after, by cause (this run's three testers, re-run in a fresh copy with every persona file):

| Cause | Before | After | Fix |
|---|---|---|---|
| C1 Bring Back after Sunday weeks | 25 | 0 | the week-start change shifts `SkippedDate.movedFrom` and `givesWayIn`; Bring Back's week is the later of the moved-from week and this one |
| C2 skipped date still rings | 1 | 0 | `ChecklistTask.datesAfter`, read first by `alertsOn` and `timeDay` |
| C3 Bring Back after its week came | 1 | 0 | `lineTask` finds the line's task dated the next one (by line, else name in its card), gives the date back, clears it from the line's skips |
| C4 Set from a later week | 10 | 0 | `move` catches the saved weeks up to the one on screen; `setDateRepeat` keeps every N's number on later copies |
| C5 dated copy without its day | 1 | 0 | `withItsDatesDay` in rollover and sync |
| C6 order week to week | 56 | 0 | `insertLikeSource`: sync places an added copy by its source's neighbors |
| C7 Last Week rows per copy | 1 | 0 | `weekRollUp` merges a repeat's ran-out copies into one row |
| C8 "2 weeks from friday" | 2 | 0 | a `RelativeDate` rule for "N days/weeks from/after <weekday>" |
| C9 empty list from the model | 1 | 0 | `dropInvented`: a list left with no items is a checkbox, unless a list word or colon |
| C10 words in the phone's zone | 3 | 0 | `TaskTime.text` and `TaskTime.dayWords` in the store's calendar's zone |
| C11 (a) Day row on Every Week | 5 | 0 | `setTaskDay` moves the date to that weekday |
| C12 (a) Bring on a given-way date | 2 | 0 | `bringIntoCurrentWeek` skips the "already here" check for the repeat's next one; the brought copy and the next one keep both (`keepBesideNextOnes`, also for `bringMissed`) |
| C13 (a) Every Week noted missed | 1 | 0 | `isEveryWeekRepeating`: not given way/noted in `placeNextDates`, not Left Behind (`comesEveryWeek`, also once it stopped repeating) |
| C14 (a) brought date keeps its time | 1 | 0 | `bringMissed` and `bringIntoCurrentWeek` drop time, alert and repeat |
| C15 (a) Remove Date leaves no day | 1 | 0 | `ChecklistTask.dayBeforeDate` (new saved field, lenient decode) |
| C16 (a) gone-by rows pile up | 1 | 0 | `isExpired` gives way in its own week too; `removeExpiredTasks` notes it missed |
| Known: same repeat typed twice | 4 | 4 | still open (Rosa S6, Dec 12) |
| Test: `checkKept` | 8 | 0 | the harness reads "every week", "N days a week", "N weeks from <day>" |
| **Total** | **124** | **5** | |

The fifth is new, hidden until fix 8 gave the task its name: **Amara S1.14, "invoice acme friday" is marked Duplicate beside "invoice acme" carrying over to Fri Dec 18.** `isDuplicate(of:)` matches a dated task with no day by its date's weekday even when the date is weeks away. Recommendation: by the weekday only when the date is in the week shown (`duplicateTaskIDs` needs the week). Left open for JB.

Earlier runs' persona tests (13 testers): 67 → 53. Gone: Rosa's relaunch reminders (now compared as sets; Grace's check too, both review copies), Desmond's faucet alert (2) and Ruth's water garden (11), which were invariant 12 reading a later saved week before it caught up (the harness now reads `weekAsItWillBe`, as the alerts do; the Dec 12 notes listed it as a known artifact), and Desmond's "Unit B's collect rent of Feb 1 placed once", which fails only now and then (Dec 12 notes). Desmond's "rent A here" check fails as before, its copy now with day 3 (C5's fix). The 53 left are those runs' open items.

Tests changed to the new rules: `LogicTest13Harness.swift` (`checkKept`, invariant 12's later weeks), `LogicTestHarness.swift` (the review copy's `hideUntil:` for `addTyped`), Rosa and Grace's relaunch checks in `reviews/logic-test-2026-11-29/` and `-2026-12-12/`, Hana's narrow-space check (U+202F before PM) here.

Full unit suite after the fixes: 1,084 of 1,084 pass (one known issue, Review 1.2's renamed copy). It caught one rule the first cut of fix 9 broke: a list named "Bugs" holding only "Bugs" stays a list (`listTitleIsntAnItem`), so only items besides the name count. No view code changed, so no UI run or phone stack check was needed.
