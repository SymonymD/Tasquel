## Jamal's logic test report (Tasquel 1.3, Sep 7 to Dec 13, 2099)

**Short version:** in the four scenarios, none of the shared `checkAll` invariants failed (93 live steps), and no relaunch check failed either. The 1.3 rules do clash with each other and with older rules: I found 2 bugs and 2 collisions, and each has a failing repro. One more bug is old (live in 1.2). The 44 issues in the last run break down as 6 on those findings, 2 on my own collision expectations inside scenario 4, and 36 from the harness's typed-words check (`checkKept`) or my model shapes (see §4).

Scenarios 1 and 2 overlap in dates, so they share one timeline (`autumn()`). Each step is checked only for the scenario that's live.

### 1. Per scenario

**S1, good weeks and the rating ask (Sep 7 → Oct 11).** No failures.
- **Setup:** 9–10 tasks a week: repeating and carry-over tasks, a Week goal "Weekly miles" (20 mi), a Week limit "Coffee" (14 cups) and a Groceries list. Most were done, and something changed every day. A relaunch on Thu Sep 10 was needed: a version's first launch never asks.
- **Mon Sep 14:** Last Week opened by itself; no ask.
- **Tue Sep 22:** Jamal skipped Monday.
  - At the 7 AM open, Last Week opened by itself; no ask.
  - In the same open he deleted a task and used Undo, then came back within the minute; no ask.
  - The 9 AM open asked.
  - No second ask through Oct 11.
- **Sunday weeks (side phone):** switched to Sunday weeks on Wed Sep 16. Sun Sep 20 didn't ask (Last Week, then a later open). Mon Sep 21 asked.
- **What counts toward the ask:**
  - Repeating copies count as tasks every week.
  - Carry-over copies of unfinished tasks count again in each week ("Copy unit test" was "not done" in two weeks).
  - A met Week goal counts as done.
  - **A Week limit with nothing logged counts as done** (Coffee 0 of 14).
  - A list counts when every item is checked.

**S2, the meet bag (Sep 14 → Oct 25).** No failures. This was a repeating list of 6 items, checked in a different order each week, with the order checked after every tick.
- Every check showed unchecked items first in saved order, then checked ones latest first.
- Next week's copy came back with its checks and their numbers, so the order carried too.
- Next week was saved ahead before checking. Its copy followed every check and the order.
- Uncheck All on Sunday: the saved later copy followed. Undo restored both weeks.
- A new item went last among the unchecked.
- Deleting a checked item while next week was saved removed it there too.
- Sort Checked Items off showed saved order; back on, the sorted order returned.
- Closing the card folded the bag, and next week's copy was folded too.
- Surprises: see C1.

**S3, practice times and running goals (Oct 26 → Nov 15).** No invariant failures; 2 `checkKept` issues (§4).
- **Typed lines:** I typed his five lines.
- **Day goal "Morning run":** 3 mi on Mon/Wed/Fri, 6 AM, alert 10 minutes before.
  - It alerts every day, including Tue/Thu/Sat/Sun and days already met (F3).
  - Once the week's goal was met on Friday, Sat/Sun alerts stopped.
  - Across the DST end on Nov 1, Monday's alert stayed at 5:50.
- **Team dinner:** Mark Done from the notification while next week was on screen checked it off, and the screen stayed on next week.
- **Snooze across the week's end:** Sunday Nov 8's alert, snoozed Tomorrow, merged with next week's own Mon 5:50 alert.
- **48-alert limit:** ten daily timed tasks capped alerts at 48, covering only Mon–Thu (Nov 9–12). A 1-hour snooze still fit.
- **Time Alerts switch:** off cleared all alerts; on brought them back.
- **Move to… on the goal:** "Morning run" moved to Study kept its time, Day goal, planned days and Repeating mode.
  - Its alert IDs stayed the same; the text now says "in Study".
  - Next week's saved copy moved too, and tapping its alert found it.
- Switched to Sunday weeks on Nov 15.

**S4, the Invitational week, the holidays and the icon (Nov 16 → Dec 13).** The 2 issues are my own expectations for F1; all invariants passed.
- **Invitational card:** a Just this week card. Typed tasks came in One-Time.
- **"Cancel Hudl trial by Dec 1":** offers Add Cancel Link (Hudl isn't in the list). After ✕, Set Date, Move and Undo it still skips the offer, and so does its carry-over copy.
- **Search "spikes":** with the bag folded, it found this week's bag with the matched item; tapping it unfolded the list.
- **Moved into Invitational:** "Confirm bus times" (Carry Over, 7 AM) and the pinned Meet bag. A new task went first among the unpinned, under the two pins.
  - **The bag then vanished from next week. Moved back to Fitness, it stayed One-Time. After Just this week was turned off, "Confirm bus" stayed One-Time** (F1).
- **Holiday looks with Sunday weeks:** all as specified.
  - Thanksgiving week shows the look on Wed and Fri, none on Sat.
  - Thanksgiving week paged back to from December shows none.
  - Next year's Thanksgiving week shows it.
  - New Year's week ahead shows confetti, and Dec 13 shows the lights.
- **Icon:**
  - Retro with Match Theme asks for AppIconRetro, and still does after a relaunch.
  - Dark gives the app's own icon.
  - I didn't redo the old `matchAppIconToTheme` key alone; `AppIconChoiceTests` already covers it.

### 2. Findings

**F1. A task moved into a Just this week card loses its mode for good.** (Collision; new in 1.3.)
- **What Jamal sees:**
  - He moved his repeating Meet bag into the Invitational card for the meet week, then moved it back. It stayed One-Time, and next week it was gone.
  - "Confirm bus" (Carry Over), moved in, stayed One-Time when he turned Just this week off.
- **Expected:** CLAUDE.md says "Off: the tasks get their modes back exactly as before (`restoreModes`)". Turning the switch on and sync's arrivals both go through `madeOneTime`, which remembers the mode. Move to… "keeps its type, mode…".
- **Repros:**
  - `Repro: a repeating task moved into a Just this week card and back stays One-Time`
  - `Repro: a carry-over task moved into a Just this week card stays One-Time when the card is kept`
- **Cause:** `ChecklistStore.swift:3169`, `placeMoved`, sets `task.mode = .oneTime` directly instead of calling `Self.madeOneTime(task)`. Nothing restores the mode when the task moves out of the card. The moved task also isn't marked edited, unlike tasks there when the switch was turned on.
- **The two rules:** "Into a Just this week card, it becomes One-Time, as anything added there does" against "Off: modes back exactly as before" and "Move keeps its mode".
  - **Remember the mode:** it comes back on Off, and probably on moving out. Jamal's bag returns next week.
  - **Keep as is:** a repeating list (and its weekly time alerts) silently stops for good after one move.
- **Confidence:** high. The repros use the same store calls as the swipe's Move, Undo and the card's switch.

**F2. "Remind Me Tomorrow" on a task's last day alerts the day after it ran out.** (Bug; new in 1.3.)
- **What happens:** "Turn in mileage report", dated Thu, alerts at 3 PM. Snoozed Tomorrow, it alerts Fri 3 PM, though the task ran out Thursday.
- **Expected:** time alerts come with "none once done or past its last day". A snooze comes "only while that week's copy still has its alert and isn't done". Shared invariant 12 catches this one.
- **Repro:** `Repro: Remind Me Tomorrow on a task's last day alerts the day after it ran out`
- **Cause:** the snooze loop at `ChecklistStore.swift:2229–2236` checks done and time but not `expiresOn`. A task that ran out stays in its week until the week ends, so the copy is found.
- **Confidence:** high. The harness's snooze uses the store's clock and calendar, as a phone does.

**F3. A Day goal with a time alerts on days off its plan, and on a day already met.** (Collision; new in 1.3.)
- **What Jamal sees:**
  - "Morning run" is planned for Mon/Wed/Fri at 6 AM. It also nudges him at 5:50 on Tue, Thu, Sat and Sun.
  - It nudges him on Mon and Wed after he'd already logged that day's 3 miles.
  - "Practice 3:30pm weekdays" became a Day goal (1 a day, weekdays) and alerts at 3:30 on Saturday and Sunday.
  - A goal's notification has no Mark Done, so he can't silence it from the lock screen.
- **Repro:** `Repro: a Day goal planned Mon/Wed/Fri with a 6 AM time alerts on Tue, Thu, Sat, Sun and on a day already met`
- **Cause:** `Models.swift:989–996`, `alertsOn`, looks only at the task's day or date. It ignores `goalWeekdays` and whether today's amount is met.
- **The two rules:** "with neither [a day nor a date], every day until it's done" against Day goals' planned days (the Today line already says "Today isn't one of its days") and a day being met.
  - **Alert on planned days only, and not once today is met:** Jamal gets 3 nudges a week.
  - **Keep as is:** he gets 4 extra 5:50 AM nudges on rest days, plus one right after his run.
- **Confidence:** high on the behaviour. Whether it's a bug is the developer's call: the spec's wording allows it.

**F4. ✨ "Run 20 miles, this week" is named "Run , this week".** (Bug; live in 1.2, not in the diff.)
- **Expected:** "'this week' after an amount leaves the name too". Without the comma, "Run 20 miles this week" correctly gives "Run". The plain-model answer gives the same wrong name.
- **Repro:** `Repro: ✨ “Run 20 miles, this week” is named “Run , this week”`
- **Cause:** `ParsedTask.swift:347`. The `week` pattern allows only whitespace between the amount and "this week", so a comma breaks it and leaves " , this week" in the title.
- **Confidence:** high.

**Collisions with no failing check:**
- **C1. Uncheck All against Last Week and the rating count.**
  - Reset on Sunday after the meet: Monday's Last Week leaves the bag out of Done, though it was checked off Saturday, and the rating count loses it.
  - Wait until Monday: the new week's bag starts checked off. It counts as done on day one, makes the week "a past week with something done", and isn't in the drop-down.
  - The rules: "Repeating lists still come back with their checks, and this is how they're reset" against Last Week's Done and the rating's count.
  - Either way one week's record is wrong. Probe: `Probe: a repeating list that came back checked counts as done in the new week`.
- **C2. Limits with nothing logged.** The rating's `countsDone` (`ChecklistStore.swift:3987`, through `goalWasMet` → `goalIsKept`) counts Coffee at 0 of 14 as done. Last Week says "nothing logged". This can push a week over the 75% line.

### 3. Spec silent (questions)
- With 12 timed alerts a day, the soonest-first 48 reach only four days. Should Fri–Sun alerts depend on the app being opened again before then?
- Should Return read "Run 20 miles this week"? Today it's added as typed: a Carry Over checkbox that carries "this week" in its name into next week.
- "Practice 3:30pm weekdays" becomes a goal of 1 a weekday with no unit and no Mark Done on its notification. Was a timed weekday checkbox meant?
- If the model drops words from a title ("Cancel" for "Cancel Hudl trial") and its invented amount is then dropped, should the name fall back to the words as typed? Hudl and trial were lost, and so was the cancel-link offer.
- **Snooze across DST** (probe: `Probe: Remind Me Tomorrow with a calendar other than the store's, across DST`): computed with a UTC calendar instead of the store's, Remind Me Tomorrow lands at 4:50 instead of 5:50. On a phone the notification code's `Calendar.current` and the store's calendar agree, so this only matters if they could ever differ.

### 4. Invariants
- **`checkKept`:** it should accept "weekdays", "weekends" and "daily" when the task is a Day goal with planned days. It should accept "this week" when the task is One-Time or a Week goal. 32 of the 35 typed-word failures are these. The other 3 come from my own unrealistic model answer that kept only the first word as the title.
- **To add:** "A task moved into a Just this week card gets its mode back when the card is turned off or the task moves out" (F1).
- **To add, if the developer picks that side of F3:** time alerts for a Day goal only on its planned days.
- **Invariant 16:** it counts a limit at 0 as done, the same way the code does. That's fine as a check, but see C2.
- **Invariant 12:** it already covers snoozes past the last day, which is how it caught F2.

### 5. Coverage
**Reached:**
- The rating ask against: week start, Undo, Last Week opening, relaunch, goals, limits, lists, repeating and carried copies, and Uncheck All.
- Checked-item order against: repeating copies, a saved later week, Uncheck All, Undo, adding and deleting items, Sort Checked Items, and folding.
- Time alerts against: Day goals and planned days, DST, snooze across the week's end, the 48 limit, the Time Alerts switch, Move to…, a tapped alert, Mark Done while another week is shown, and the week-start switch.
- Move to… against: Just this week, pins, new tasks on top, saved later weeks, and Undo.
- Search against a folded list; cancel-link ✕ against Set Date, Move, Undo and carry-over; holidays against Sunday weeks and paging; the icon against theme and relaunch.

**Not reached:** flights and time zones, bills with alerts, duplicates with Move to…, Last Week's Bring with Move to…, Canadian holidays, and the old icon key (left to `AppIconChoiceTests`).

### 6. Test file and last run
- File: `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Jamal/project/TasquelTests/PersonaJamalTests.swift`. It holds two suites, `PersonaJamalTests` and `PersonaJamalReproTests`; run both with `-only-testing`.
- **Last full run:** 15 tests, 7 passed, 8 failed, 44 issues.
  - **Passed:** S1, S2, Sunday weeks, and four probes (one of them the deleted-checked-item probe).
  - **Failed:** S3 (2, `checkKept`), S4 (2, F1), typed lines (33: 30 `checkKept`, 3 from my model shapes), and the five repros: F2 (2 issues), F1 ×2 (2 + 1), F4 (1), F3 (1).
- **`checkAll` runs:** 93 live steps across S1–S4 (25/36/19/13), each scenario ending with `checkAllSurvivesRelaunch`. On top of that, 102 `checkAll` runs in the typed-lines test, 4 on the Sunday-weeks phone, and 8 in the repros and probes.
- No invariant failed except invariant 12 in F2's repro.
