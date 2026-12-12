## Marco's logic test (Tasquel 1.3, 9b886ae): report

**Test file:** `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/TasquelTests/PersonaMarcoTests.swift` (suite `PersonaMarcoTests`; helpers are inside `MarcoLife` and `MarcoTyping`).

**Last full run:** all 10 tests ran. 4 passed: scenarios 1, 2 and 4, plus the typing test's other 34 ways of typing. 6 failed with 12 issues:
- scenario 3: 4 issues;
- the typing test: 1 issue;
- the 5 repros: 7 issues, each failing as intended.

About 230 `checkEvery` runs, plus a relaunch check at the end of each scenario. That count is estimated from the 56 step calls in the file, run once per day in the daily loops; it was not counted at run time.

### 1. Per scenario

**S1. Vendors typed, Sep 15 → Oct 20.** No check failed.
- **What he did:** typed the 10 lines, answered each Hide Until pop-up as it came, then lived it day by day. He held the staff meeting, ran inventory, picked up the linen and renewed the permit on time. He moved the grease trap's date to Oct 1 and left it and the produce invoice unpaid.
- **What the lines became:** every N is one period on (the grease trap and the hood are Every 3 Months from Dec 15; the walk-in is every 40 days from Oct 25). The staff meeting is two a month #13 from Sep 16, and inventory is the last Friday, Sep 25. Every 2 Weeks comes back a week before: the linen was there the week before Sep 21, Oct 5 and Oct 19 ("Next Mon").
- **S4 did not happen for Carry Over.** The grease trap due Oct 1 stays late (the deadline rule, `staysUntilDone`) and its next one comes. The hood stayed late after Dec 15 too (seen in S4).
- **Surprises:**
  - "pay produce invoice every 2 weeks" is dated the day it's typed, so it's late the next morning. This is the same class as the known "cut hair monthly".
  - Every missed produce date stays late as its own row. By Oct 20 Vendors held 4 "pay produce invoice" rows: Sep 15, Sep 29 and Oct 13 late, plus Oct 27.
  - "payroll 1st and 15th" becomes a plain carry-over checkbox. Checked off Oct 1, it never comes back for the 15th.

**S2. Prep's order, Oct 20 → Nov 16.** No check failed.
- **What he did:**
  - built Prep (6 Repeating tasks, typed bottom first);
  - saved next week ahead with a one-off braise and a rename ("Desserts & pastry");
  - added "Pickle onions" (it went first), moved Sauces to Admin and back, and skipped Bread dough;
  - typed "sharpen knives every 6 weeks" and answered 1 Week Before, which moved it ahead;
  - dragged Line check up in the week of Nov 2.
- Bread dough came back in its place. The drag held through the weeks after. Next ones, the late walk-in and the late inventory bill all arrived in their places.
- The LA trip (Nov 9–13) and DST (Nov 1) fall inside this scenario's dates, so the calendar checks for them ran here. The Weeks calendar's rows didn't change on landing in LA or across Nov 1.
- **Surprise:** Move to Admin and back is not a no-op. Sauces comes back first in Prep, not 4th. That is per spec ("Move to… goes first"), but Marco expects his line order back.

**S3. The countdown, Nov 16 → Dec 7.** Invariant 25 failed at steps S3.9, S3.11 and S3.12, and my own order check failed on Nov 23.
- **What he did:** Undo, Confirm and the countdown ending; a chip tapped mid-count (Sauces was skipped first, correctly); a Skip in a later week; a Skip, then a trip away; a delete and its Undo during a countdown (the Skip survived); a delete, then the countdown ending, then Undo.
- **S5 did not happen:** the Repeating staff meeting skipped the week of Dec 2 had Dec 16 back on Dec 7, and the Repeating linen skipped the week of Nov 30 had Dec 14.
- Two bugs showed up: findings 1 and 2.

**S4. The Weeks calendar, Dec 7 → Dec 28.** No check failed.
- **Pending Skip:** the day stays ringed while the Skip counts down, and the ring goes once it's skipped.
- **Done tasks:** they stay ringed.
- **Hide Until move:** the liquor license (1 Month Before) moved ahead, and Jan 15 is ringed in its own week.
- **Sunday weeks:** the rings followed (Dec 22 and 25 in the Sunday week of Dec 20).
- **Hood cleaning:** unpaid after Dec 15, it stayed late.
- **Relaunch:** the calendar was identical.
- **S9 did not happen.**

### 2. Findings

**F1. Several prep tasks skipped in one week come back next week out of order.** This is S6.
- **What happened:** Marco skipped Mise en place, then Stocks. Next week Prep read Stocks, Bread dough, Mise en place, Sauces. It also happens when he skips one task and then adds a new one on top: next week the skipped task comes back one place too high.
- **In his life:** after a busy week of skips, Nov 23 read "Sauces, Stocks, deep clean walk-in, Bread dough, Mise en place, …, Line check". Saved later weeks then followed that wrong order.
- **Expected:** the spec says the week after is built "from `withSkippedTasks`, the week with them back in place", and "A task's order never changes week to week".
- **Repros:**
  - `reproTwoSkipsComeBackOutOfOrder`: got ["Stocks", "Bread dough", "Mise en place", "Sauces"].
  - `reproSkipThenNewTaskOnTop`: got ["Pickle onions", "Mise en place", "Stocks", "Bread dough"].
- **Cause:** `Week.withSkippedTasks` (Models.swift:1886–1895) puts the skipped tasks back in the order they were skipped, each at the index it had when it was skipped (`index: ti`, ChecklistStore.swift:3918). That index is out of date once anything else in the card is skipped, added or removed later the same week. The heads that place next ones are read through it too (`placeNextDates`, `nextDateHeads`). New in 1.3.
- **Collision:** F3 (order) against Skip, and against "new tasks go first".
- **Confidence:** high. Only the UI's own steps are used.

**F2. A delete's Undo vanishes when another task's Skip countdown ends, and the deleted task is lost.**
- **What happened:** Marco started a Skip on Stocks, then deleted "Pickle onions". Seconds later Stocks' countdown ended, and the "Deleted … · Undo" message disappeared before its 5 s were up. Undo does nothing; Pickle onions is gone. In scenario 3 it never came back.
- **Repro:** `reproSkipCountdownEndsDeleteUndo`.
- **Cause:** `confirmSkip` → `skipThisWeek` → `save()`, which clears the Undo (ChecklistStore.swift:655: "Any other change ends the chance to undo"). New in 1.3 (the countdown).
- **Collision:** "any other change ends the chance to undo" against the countdown, an automatic change ≤5 s after Swipe ▸ Skip, while the delete's message is still up.
  - (a) Keep it as is: Marco loses the delete's Undo whenever a Skip ends under it.
  - (b) Let the skip's save keep the Undo: the snapshot is from before the delete, when Stocks wasn't skipped yet, so Undo would also un-skip Stocks unless the skip is re-applied to it.
- **Confidence:** high in the store. The window is the overlap of two 5-second timers.

**F3. A quarterly bill set One-Time runs out unpaid, while a monthly one stays late.** This is S4.
- **What happened:** "hood cleaning quarterly" and "pay hood vendor bill dec 15" were both picked One-Time, and neither was paid. A week after Dec 15 the monthly bill is late in Vendors; the quarterly one is gone.
- **Repro:** `reproQuarterlyOneTimeBillRunsOut`.
- **Cause:** `staysUntilPaid` (Models.swift:803) and `markUnpaidBills` cover Every Month only. New in 1.3 (every N).
- **Spec:** silent on every N months as a bill. As Carry Over, the deadline rule hides the gap.
- **Collision:** bills (Every Month) against every N months.
  - (a) Count every N months as a bill too: it stays late until paid, like rent.
  - (b) Keep it: a One-Time quarterly runs out on its day.
- **Confidence:** high. The One-Time pick is the options popup's normal path.

**F4. The model's list for "payroll 1st and 15th" loses an item.** Low priority.
- **What happened:** replaying the answer "Payroll" with items "1st" and "15th" gives a list named "Payroll 1st" holding only "15th". The word "and" is lost (the Diaz check).
- **Repro:** `reproPayrollListZooRule`.
- **Cause:** the zoo rule (ParsedTask.swift:792–812). "Payroll" is inside the first clause, "payroll 1st", so the list is named by that whole clause. The item "1st" is then dropped as being in the name. Not new in 1.3.
- **Confidence:** medium. This is a replayed model shape, not a recorded answer.

### 3. Spec silent (questions)
- CLAUDE.md's Unpaid bills paragraph still says "Yearly and Every 2 Weeks still run out". The code and the deadline rule keep any Carry Over date late, and each missed date piles up as its own row (4 produce invoices by Oct 20). Which rule stands? Should the late ones collapse into one?
- "payroll 1st and 15th" (two days of the month) is unsupported and silently becomes a one-off checkbox. Should Smart Add say so, or offer two monthly tasks?
- Move to… and back in the same week puts the task first. Should a return to the card it just left restore its place?
- Done dated tasks keep their ring in the Weeks calendar. Intended?
- A yearly next one with 1 Month Before saves a week 11 months ahead (week of Sep 13, 2100). That week fills with carried copies of late tasks. Intended?
- Store clock against real clock: a Skip's `ends` is real time (2026) while the store is in 2099. Nothing compares the two, so nothing broke. `Week.displayTitle` is already known.

### 4. Invariants
- **The harness's `answerHideUntil` is wrong for every N.** It checks `RepeatShows.choices(for: kind)` without the count, so every N months offers no choices and every N days offers none at 28 or more. I answered through `store.hideUntilQuestion` and `setHideUntil` instead, as the pop-up does.
- **Invariant 25 can't see a skip's return.** A skipped task is in only one of the two weeks, so F1 was caught only one week further on. I'd add: the week after a week with `skippedTasks` keeps the order the card had before the skips. The checker would have to record that order itself rather than use `withSkippedTasks`, which is the buggy code.

### 5. Coverage
- **Reached:**
  - F2 with bills, Hide Until, Carry Over and One-Time;
  - F1 with Smart Add, Skip, Repeating and the calendar;
  - F3 with next ones, late bills, Hide Until moves, Move to…, a skip's return, a week saved ahead, a drag and sync;
  - F4 with the Weeks calendar (chips), a later week, leaving the app, Undo and two a month / every 2 weeks;
  - F7 with skips, moves, next ones, done tasks, Sunday weeks, LA, DST, relaunch and past weeks;
  - F8: Every 2 Weeks back a week before.
- **Not reached:** F5 (days tasks), F6 (a goal's time and alert), VoiceOver skips, and Sunday weeks while a Skip waits (S1).
