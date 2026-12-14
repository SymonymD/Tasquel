## Felix: logic test report (2026-12-13, Tasquel 1.3 at 07e3f59)

Test file: `/Volumes/T7/Scratch/logic-test-2026-12-13/Felix/project/TasquelTests/PersonaFelixTests.swift`, suite `PersonaFelixTests`. The last full run had 12 tests and recorded 38 issues: 8 tests failed and 4 passed. No app code or harness was changed. About 70 `checkToday` steps ran, plus 4 relaunch checks.

The 38 issues are: 7 in scenario 1 (one root cause), 1 in scenario 2 (my own expect, S4), 22 in scenario 4 (most likely a knock-on of S4) and 8 across the repro tests. Most of the 8 repros fail on purpose: each one is a fix's failing test. Two repro tests are labelled "Repro check" and pass.

The test has one timeline class, `FelixLife`. Each `@Test` replays every scenario up to its own, and checks are on only during its own scenario. Felix's typing is in a separate `typing()` test on fresh phones, so the duplicate lines don't land in his timeline.

### 1. Per scenario

**Scenario 1, the kids' weeks (Oct 1 → 21).**
- Felix typed his six lines through ✨. Child support came in with no repeat (see "Spec silent"), so I set Every Month on the 5th in its calendar.
- Soccer was made Repeating. `setEveryWeek` Sat Oct 17, answered Week Of: it hid until the week of Oct 12, then showed every Saturday. It got 9 AM, and no alert came before its week.
- "piano every tuesday at 4pm" landed in next week, since Tuesday had gone by. Piano got Every Week Tue Oct 6 (Don't Hide), then Wed Oct 7 from this week's row, then 5 PM with a 15-minute alert.
- Swim lessons came in through `addTyped(... hideUntil: .weekOf)` and went to the week of Oct 19, as it should.
- Child support: unpaid on Oct 6 it was late, then paid. Call grandma (Fri 6 PM) was dated Oct 30, then Remove Date.
- **Checks that failed, at steps 13 and 14 (Piano moved to Wed):**
  - "Piano … week of 2099-10-05 repeats every N with no N"
  - "the alert for Piano on 10-07, past its last day 10-06" and "its day that week is 10-06"
  - "the alert … not 0 min before 16:00"
  - These clear by the next week change.
- Piano's day did follow its date (Wed) and its alert followed to 4:45 PM on Wednesdays. Nothing was marked Duplicate.
- K1 was seen as known: two Piano rows on Oct 18. No new effect.

**Scenario 2, Sunday weeks (Oct 21 → Nov 8).**
- In the saved week of Nov 2, Soccer's Nov 7 was a next one shown ahead, so it was skipped with `skipAhead`.
- In the saved week of Nov 30: child support's Dec 5 (also shown ahead) was skipped, and Ski lessons' Dec 5 (a real copy with Week Of) was skipped with Skip, which uses `skipDate`.
- Then `setSundayWeeks(true)` on Oct 22.
  - Soccer stayed on Saturday.
  - Ski lessons, on Week Of, stayed hidden until the week of Nov 29.
  - School pickup's weekday alerts and the Kids card order stayed right.
- DST ended Nov 1: Piano still alerted at 4:45 PM local.
- **One failure (my expect):** Bring Back of Ski's Dec 5 after the switch left no Ski in that week, and two saved weeks starting Nov 29 appeared (finding 4).
- Child support's Bring Back worked. Soccer's Nov 7 was "brought back", but no game showed on Nov 7 (finding 2).

**Scenario 3, holidays (Nov 8 → 23).**
- Skip on Piano (Repeating, Every Week date): `canSkip` uses `skipDate`, not `skipThisWeek`. Its date moved to Nov 18 and the row stayed in this week. **The 4:45 PM alert on the skipped Nov 11 still came** (finding 1).
- Pack the kids' bags was skipped in the saved week of Nov 22, then renamed and given a time this week, then brought back there. It came back as one task with the new name and time, so S11 did not happen.
- Bedtime story was counting down when the week changed: it was skipped, as it should be.
- A delete and its Undo while Soccer counted down: the countdown survived.
- Bring Back of Piano while Soccer counted down: it worked.
- The card order held all the way through. No checks failed.

**Scenario 4, away at Thanksgiving (Nov 24 → Dec 28).**
- Felix was in Chicago and away 13 days. Last Week listed Swim, Piano, Soccer and Ski with their missed dates, each noted once. Bring on Soccer made a carry-over "Soccer" with no date, beside the repeating one; it wasn't marked Duplicate and carried every week after.
- The kids' dentist (Nov 18, Carry Over) stayed with its date through December. Piano alerted at 4:45 PM by the Chicago clock, then by Denver's after the flight home.
- **22 failures from Dec 7 on:**
  - "pay child support (week of 2099-11-29) still repeats monthly from 12-05, gone by"
  - "2 separate tasks repeat by date as money | pay child support"
  - "Last Week lists kids' dentist / pay child support as left behind, but it's in this week"
- The same bill steps with no Sunday switch pass (`Repro check: a bill's date skipped ahead…`). So these most likely come from the doubled Nov 29 week of finding 4. That is likely, not proven.

### 2. Findings

**Finding 1. A skipped piano lesson still rings.** (S10, Repeating task's day × Skip a date × time alerts)
- What happens: Felix skips this Wednesday's lesson, and its 4:45 PM alert still comes that Wednesday.
- Expected: "Skip a date … `skipDate` moves its date on to the next one". A date that has moved on shouldn't alert on the old day.
- What I got: the task is dated next Wednesday, but `timeAlerts` still schedules this week's Wednesday.
- Repro: `Repro: a Repeating task's skipped Every Week date still alerts at its time that day`.
- Cause: `ChecklistTask.timeDay` (Models.swift:1519) returns the task's own weekday (`day(inWeekStarting:)`) before it looks at `expiresOn`. For a Repeating task that `skipDate` left in this week (Don't Hide puts it in this week), the day wins. The `timeDay` code is old; the path is new (Skip a date on Repeating tasks and Every Week since Dec 12).
- **Collision:** "A repeating task's day is its own, every week" against "skipDate moves its date on".
  - If the date wins, Felix loses this week's alert, which is what he meant by Skip.
  - If the day wins, Skip on an Every Week task quietly does nothing for alerts.
  - The row also stays on screen ("Next Wed"). Felix may expect it gone, as with Skip This Week.
- How sure: high. This is the UI's call path.

**Finding 2. A game skipped ahead, then brought back once its week arrives, doesn't come back.** (S5-like; not caused by the Sunday switch)
- What happens: Felix skipped next Saturday's game from its "Not here yet" pop-up. In that week he taps Bring Back, it leaves Skipped, and Soccer stays dated the Saturday after.
- Expected: "Bring Back … takes the date out of the line's skips". `canBringBack` still offers it, so the user expects the date back.
- What I got: when the week came, `placeNextDates` had already stepped the line over the skipped date (Oct 17 in the repro). Bring Back only clears `skipsDates` (`setSkip(… skipped: false)`), so nothing is ever dated Oct 10.
- Repro: `Repro: Bring Back of a date skipped ahead, once its week has come, brings nothing back`.
- Cause: ChecklistStore.swift `bringBackSkippedDate`, the `movedFrom == nil` branch (around line 4410), and `canBringBack` (around line 4355). Both are new since Dec 12.
- Not a collision: a gap in one feature.
- How sure: high.

**Finding 3. Set from next week's row shows the date after the one Felix set.** (G3 × saved later week)
- What happens: in next week, Felix sets Piano to Every Week Wed Oct 7 with Don't Hide. That week's row then reads Oct 14 (shown ahead), not Oct 7, until he pages away and back.
- Expected: "the date's weekday becomes its day … there every week from this one". The week holding Oct 7 should show Oct 7.
- What I got: the Weeks calendar rings Oct 7 while the cards show nothing dated that week (invariant 27).
- Repro: `Repro: Set on a later week's copy (Every Week, Don't Hide) shows the date after it there`.
- Cause: my guess is `relocate` moves the task into this week (the Don't Hide target), leaving the viewed week's saved copy gone, so `withNextDates` shows the next after Oct 7. The selected week isn't rebuilt after Set. New since Dec 12, from G3.
- Related: in scenario 1, changing the date from this week's row afterwards left the saved copy in the week of Oct 5 as Every N days with no N, dated Oct 6. The cause looks like `setDateRepeat` (around ChecklistStore.swift:2147): `repeats?.week(nil, for:)` drops N for `.everyDays`. That code is old; G3 newly exposes it.
- My minimal try at that second part passes (`Repro check (passes…)`), so only scenario 1 step 13 shows it.
- How sure: high for the shown date and the calendar; medium for the cause of the N loss.

**Finding 4 (S4). Bring Back after switching to Sunday weeks makes a second week and loses the task.**
- What happens: Felix skipped Ski's Dec 5 in the saved week of Nov 30, switched to Sunday weeks, then tapped Bring Back. Ski is gone from that week, and the store now holds two weeks starting Sun Nov 29.
- Expected: Bring Back "gives the task its date back in the week it was skipped from".
- What I got: no Ski dated Dec 5 anywhere on screen. Scenario 4 then gets 22 failures (bill copies, Last Week) from Dec 7.
- Repro: `Repro: Bring Back of a date skipped in a saved later week, after Sunday weeks, makes a second week and loses the task`.
- Cause: `setWeekStartsOnSunday` shifts `Week.startDay`. `keepSkipsAfterWeekShift` (ChecklistStore.swift:1212) only fixes `skippedTasks`, so `SkippedDate.movedFrom` keeps the old Monday. Then `bringBackSkippedDate` takes `target = max(movedFrom, …)` = Mon Nov 30, and `relocate`/`addTask(toWeekStarting:)` builds a week for it that lands as a second Nov 29. New since Dec 12.
- **Collision:** the week-start switch ("keep their real date") against Skipped's Bring Back target. Shifting `movedFrom` with the weeks is the obvious fix.
- How sure: high. No invariant caught the doubled week (see section 4).

**Finding 5. Collision: a Friday 6 PM call, dated then undated, now alerts every day.**
- What happens: Felix had Call grandma on Fri at 6 PM. He gave it "by Oct 30", then Remove Date. Now he gets a 6 PM alert every day of the week.
- Each rule is in the spec:
  - "A day and a date are one choice … a later week's date takes its day away".
  - Remove Date only clears the day the date gave.
  - "Any day + a time is every day by then" (G4).
- What I got: day none, and alerts on Oct 1 through Oct 7.
- Repro: `Repro: a Friday 6 PM task given a later date, then Remove Date, alerts every day`.
- What each option means for Felix:
  - Keep the rules: a brief date change turns one weekly alert into seven.
  - Remember the day while a later date hides it, and give it back on Remove Date: his Friday returns.
- How sure: this is spec'd behaviour combining badly, not a code slip.

**What I aimed at that did not happen:**
- **S6** (Week Of across the switch and the gap): Ski stayed hidden correctly.
- **S11** (Bring Back after an edit): brought back the edited task.
- **S13** (countdowns with a delete's Undo or Bring Back): all held.
- **The coordinator's asks:**
  - No alert came before a Week Of task's week.
  - DST and the Chicago trip moved alerts to local wall-clock time, correctly.
  - School pickup's alerts survived Sunday weeks.
  - Piano's day and alert followed its new Wednesday date.
  - Nothing was marked Duplicate.

### 3. Spec silent
- "pay child support on the 5th" is read as a one-off date, with no Every Month, through ✨, Return and both model shapes. Should "on the 5th" alone mean every month?
- "kids every other weekend" becomes a plain carry-over, not Every 2 Weeks on a weekend day. Is that intended?
- A model answer shaped as a list ("Soccer": "every", "Saturday") is kept as a list with those items, Repeating Sat. Should the zoo rule stop that?
- The spec says missed dates are "not for weekly Repeating tasks, which have no date", but an Every Week Repeating task has a date. After being away, Piano and Soccer are noted missed and listed in Last Week with Bring. Is that wanted?
- Bring on a missed weekly game makes a carry-over "Soccer" with no date beside the repeating one. It isn't marked Duplicate and carries every week until checked. Is that wanted for a weekly event?
- A foreseen (shown-ahead) bill copy carries `day:7` (Dec 5's weekday) where its other copies have no day. Does it matter?
- After Sunday weeks, `givesWayIn` keeps the old Monday (for example 10-19 in the week of Sun 10-18). It reads the same today, but it isn't shifted.

### 4. Invariants
- **Add: saved week start days are unique, and each falls on the first weekday.** Finding 4's doubled Nov 29 week passed every invariant, and it took my own check to see it.
- **Add: no `TimeAlert` on a day before a date-repeating task's `expiresOn` when that date was moved on by a skip.** Invariant 33 covers Date Reminders only; invariant 12 didn't catch finding 1.
- Invariant 27 fired correctly on finding 3. I don't think any invariant is wrong.

### 5. Coverage
- **Reached:**
  - G3 × L2 (Hide Until): Set's question, the add row's Hide Until
  - G3 × O1 (week start); G3 × gap; G3 × N3 (time and alerts)
  - G2 × G3; G2 × O8 (saved later weeks); G2 × O1; G2 × F4 (countdown); G2 × O10 (delete and Undo); G2 × F3 (card order); G2 × bills
  - G1 × G3 (Every Week missed while away); G1 × O9 (Last Week)
  - O7 (DST and a time zone) × alerts; F5 (days goal) × O1
  - G5 (typed lines, model shapes)
- **Not reached:**
  - G6 search
  - G1 × two a month
  - G4's Reminder wheel (view only)
  - Custom… alerts with skips
  - Store clock against real clock beyond the 2099-vs-2026 gap, which showed nothing.
