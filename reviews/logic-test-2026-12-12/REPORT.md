# Tasquel 1.3 logic test: 2026-12-12

This run tested what changed since the Dec 10 logic test, against the Dec 10 features and the older rules:
- two-a-month repeats;
- every N days or months;
- a task's order week to week;
- Skip's countdown;
- days tasks and a daily goal's time and alert;
- the "everyday" split;
- the Weeks calendar's rings and chips.

Build: `release-1.3` at 9b886ae, everything committed. 1.3 isn't released, so every bug is under "Fix before submitting", tagged:
- **(new):** since the Dec 10 test's build;
- **(1.3):** in 1.3 before then;
- **(live):** also in 1.2.

## How it was tested
- **Three persona testers.** Each wrote scenario tests of the data layer (`ChecklistStore`) with a fake clock, over three to four months:
  - **Ruth:** a retired teacher who uses VoiceOver. Council 2nd and 4th Tuesday, bridge, a refill every 90 days, a water bill every 3 months, a daily walk, three weeks away over the spring time change.
  - **Marco:** a restaurant kitchen. Vendors every 2 weeks, every 3 months, every quarter and yearly; "payroll 1st and 15th"; a Prep list whose order matters; the Weeks calendar over the holidays; Los Angeles.
  - **Priya:** a PhD student and marathoner. Days tasks to tick, "stretch everyday at 9pm", lab meeting 2nd and 4th Friday, every 21 days, Denver, spring break over the time change.
- **Checked after every step:**
  - the 23 invariants of Nov 29, Dec 7 and Dec 10 (IDs, one copy a week, pins, nothing past its last day, next dates, carry over, Last Week, the drop-down, reminders, alerts, search, Hide Until, skips and more);
  - four new ones:
    - a Skip counting down belongs to the week on screen;
    - a card's tasks keep their order from week to week;
    - no daily goal amount is logged after today;
    - the Weeks calendar's rings and chip counts match the tasks' dates;
  - everything is the same after a relaunch;
  - nothing typed is lost (each line through Return and ✨, with stubbed Apple Intelligence answers in several shapes).
- **I re-ran** all 13 persona files together in one fresh copy (126 tests). 146 checks failed. Each tester's failures came back, apart from four harness false failures I fixed (below). Every finding here is reproduced by a test.
- **Baseline:** the ten earlier testers' files (Nov 29, Dec 7, Dec 10) ran against today's code. **Nothing came back.** Their 88 failed checks are:
  - known causes;
  - 16 checks out of date with rules changed on purpose: Skip's Undo is now in its countdown, and a monthly weekday task's name now says its weekday;
  - a real-clock effect (finding 13);
  - one older bug found through Lena's file (finding 9).

Tests are in `tests/`:
- the harness: `LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift`, `LogicTestDec12Harness.swift`;
- every persona file;
- `VerifyDec12Repros.swift` (two repros of my own).

The plan, invariants and matrix are in `plan.md`; the causes and their evidence in `verification-notes.md`.

## Fix before submitting
1. **A task Hide Until moved to a later week vanishes when you give it an earlier date.** (1.3; the path is likely live, but common now)
   - Ruth searched her water bill, opened it in the week Hide Until had put it in, and set Jan 20. It was gone from every week, with no Undo.
   - Cause: only One-Time tasks move to their date's week (`moveToItsDatesWeek`, ChecklistStore.swift). A Carry Over task stays in the later week, dated before it, and "nothing past its last day" removes it.
   - Fix: a task dated before its week goes to its date's week, or this week at the earliest, whatever its mode (as `hideUntilWeek(of:)` reads it).
   - Also affects any carry-over task on a later week's page.
   - Repro: `PersonaRuthTests/reproRedatedAfterHideUntilVanishes`. Found by Ruth.
2. **Skipped tasks come back in the wrong order the week after.** (1.3)
   - Skip two tasks in one card, or skip one and add a task: next week's order is wrong ("Stocks, Bread dough, Mise en place, Sauces"). Saved later weeks then follow the wrong order.
   - Cause: each skipped task is put back at the place it had when it was skipped, in the order skipped (`skipThisWeek`, ChecklistStore.swift:3918; `withSkippedTasks`, Models.swift:1886). That place goes stale with every later skip or add.
   - Fix: put them back by their neighbors, as `placeLikeBefore` does.
   - Also affects next dates read through `withSkippedTasks`.
   - Repro: `PersonaMarcoTests/reproTwoSkipsComeBackOutOfOrder`, `reproSkipThenNewTaskOnTop`. Found by Marco.
3. **A skipped task that was carried over comes back in the same week.** (1.3)
   - A carried task made Repeating and skipped is back in this week after a swipe to next week and back. Ruth's skipped council came back and stayed late.
   - Cause: Skip dismisses the source only in a later week (ChecklistStore.swift:3903). In this week, sync carries last week's unfinished source back in.
   - Fix: note the skipped line as dismissed in this week too.
   - Repro: `PersonaRuthTests/reproSkippedCopyCarriedBack`. Found by Ruth.
4. **Switching to Sunday weeks while a Skip waits (VoiceOver), then Confirm, skips nothing.** (new)
   - Cause: the week-start switch doesn't skip what's counting down first, as a week change does (`setWeekStartsOnSunday`). `confirmSkip` then finds the old week's date and quietly drops it.
   - Fix: `confirmPendingSkips()` at the switch's start.
   - Repro: `PersonaRuthTests/reproSkipThroughWeekStartSwitch`. Found by Ruth.
5. **A Skip waiting or counting at midnight, with the app open, is lost.** (new)
   - With VoiceOver a Skip waits indefinitely; for anyone, one started at 23:59:57 has 5 seconds left at midnight. When the day turns, the week on screen has gone by, and the skip is refused. Last week keeps the task as not done.
   - Cause: `handleDayChange` → `navigateToDate` → `confirmPendingSkips` once the week is past (ChecklistStore.swift:1563); `skipThisWeek` refuses a past week.
   - Fix: confirm pending skips before the day moves on.
   - Repro: `PersonaRuthTests/reproSkipAcrossMidnightOpen`. Found by Ruth and Priya.
6. **A Skip still waits after its card is deleted.** (new, minor)
   - The entry stays until the next week change, which drops it; nothing visible.
   - Fix: deleting a card drops its tasks' waiting Skips (or confirms them).
   - Repro: `PersonaRuthTests/reproSkipOfDeletedCard`. Found by Ruth.
7. **"every 14 days", "every 2 weeks" and "biweekly" with no day are due the day they're typed.** (live; worse in 1.3)
   - Late the next morning, with a late one beside each next one: Priya had two or three timesheets at once, Marco four produce invoices.
   - Cause: the "one period on" rule (TypedDate.swift:566–571) applies only to Every Month, though its comment says any. "every 21 days" already starts 21 days on.
   - Fix: start Every 2 Weeks with no day 14 days on.
   - Repro: `PersonaPriyaTests/reproEvery14DaysStartsToday`. Found by Priya.
8. **"pay water bill jan 20 every 3 months" ignores Jan 20.** (new)
   - It's dated Apr 7 (one period from today) and named "pay water bill jan 20".
   - Cause: every N is read before the written date (`RelativeDate.find`, TypedDate.swift:581).
   - Fix: a written date is the first date, and every N says how it repeats.
   - Repro: Ruth's `linesTypedEveryWay`. Found by Ruth.
9. **Switching to Sunday weeks on a Sunday leaves a copy in a saved week after its date.** (most likely live)
   - The switch moves every saved week six days on (by design). A saved week's carried copy of a task dated that Monday stays, now past its date. It's an Every Month bill as much as two a month.
   - Cause: `keepDatesAfterWeekShift` moves the user's own tasks, not untouched copies.
   - Fix: drop such a copy, or let it follow its source.
   - Repro: `VerifyDec12Repros/sundaySwitchLeavesACopyPastItsDate`. Found through Lena's Dec 10 file.
10. **Apple Intelligence's list "tue", "thu 6am" for "intervals tue thu 6am" stays a list instead of days.** (live)
    - Cause: `dropInvented` (ParsedTask.swift:775–787) takes an item as days only when it's a day alone or a time alone; the Dec 10 fix missed one holding both.
    - Repro: `PersonaPriyaTests/reproModelDaysListWithTime`. Found by Priya.
11. **Return doesn't read "pay rent first of every month"; ✨ does.** (live, likely)
    - With Return it's a plain checkbox: no date, not a bill.
    - Cause: `holdsDayOrDate` (ParsedTask.swift:462) doesn't see "first of every month".
    - Repro: `PersonaRuthTests/reproReturnFirstOfEveryMonth`. Found by Ruth.
12. **The model's list for "payroll 1st and 15th" loses a word.** (live, minor)
    - It's named "Payroll 1st" holding "15th"; "and" is gone.
    - Cause: the zoo rule (ParsedTask.swift:792–812).
    - Repro: `PersonaMarcoTests/reproPayrollListZooRule`. Found by Marco.
13. **Real clock: "due Dec 10" isn't read once Dec 10 has gone by in the real calendar.** (live)
    - Apple's date detector reads "due …" as a span from the real now.
    - On a phone that's only a date already gone by this year, written after "due"; it stays in the name.
    - In tests, results change with the real date: Desmond's test passed on Dec 10.
    - Repro: `VerifyDec12Repros/dueDateReadByTheRealClock`. Found by the baseline.

## Decisions needed (two rules collide)
14. **A Skip's countdown ending takes away another task's "Deleted … · Undo".** "Any other change ends the chance to undo" meets "the countdown ends by itself".
    - Marco skipped Stocks, then deleted Pickle onions by mistake; Stocks' countdown ended, the Undo went, and Pickle onions was lost.
    - (a) The skip keeps the delete's Undo, and is made in its snapshot too, as a rename, fold or pin is.
    - (b) Keep it: a Skip ending under a delete's message ends its Undo.
    - Recommended: (a). A change the user didn't make just then shouldn't cost them an Undo.
15. **A tick on a faint dot (before a days task was set up) finishes its week and cancels its next alerts.** "Set up partway through a week, only its days from then on count" meets "a tap on a day up to today checks it off".
    - (a) Faint dots take no tap.
    - (b) A faint day's tick is kept but doesn't count, and the week stays open.
    - Recommended: (a), the simpler rule. (b) if a day done before set-up should be recordable.
16. **A missed two-a-month meeting stays, late, beside the next one.** "Two a month … a meeting: it runs out on its day" meets "a Carry Over task with a date is a deadline, late until done".
    - Smart Add makes them Carry Over, so they never run out. Ruth's Church card held five past meetings by April.
    - (a) Two a month runs out on its day, whatever its mode.
    - (b) Keep the deadline rule: every missed meeting has to be checked off or deleted.
    - Recommended: (a), as the spec says for meetings.
17. **Move to… another card and back puts the task first.** "A task the user brings to a card goes first" meets "a task's order never changes week to week". It stays first in every week after.
    - (a) Moved back to the card it came from that week, a task goes back to its old place.
    - (b) Move to… counts as the user reordering that card.
    - Recommended: (a).
18. **A quarterly bill set One-Time runs out unpaid; a monthly one stays late.** Bills are Every Month only.
    - (a) Every N months counts as a bill too: late until paid.
    - (b) Keep it: only Every Month.
    - Recommended: (a). As Carry Over (Smart Add's default) a quarterly bill already stays late.

Still open from Dec 10: **decision 7** (an unanswered Hide Until question goes at the week's turn). The question is now a pop-up asked at once, so it's rarely left unanswered.

## For later
- **Repeats left unchecked pile up as late copies.** Every 2 Weeks, every N and Carry Over Every Month tasks sit beside their next one (5 physio rows, 4 produce invoices). Collapse late copies of one line into one? CLAUDE.md's Unpaid bills paragraph still says "Yearly and Every 2 Weeks still run out"; under the deadline rule they don't.
- **Two days of the month** ("payroll 1st and 15th") aren't supported. It becomes a plain checkbox that never comes back for the 15th.

## Spec silent
- Should done dated tasks keep their ring and chip count in the Weeks calendar? (They do.)
- A yearly next one with 1 Month Before saves a week 11 months ahead, which fills with carried copies. Intended?
- Is "physio every 3 weeks on thursday" this Thursday or three weeks on? (This Thursday.)
- After switching to Sunday weeks on a Sunday, last week's ticks belong to the new week (by date), so last week's dots read empty. Is that what Last Week should show?
- With Don't Hide, a quarterly bill's next one sits beside the late one under the same name for months. Intended?
- Should a settings change or a card delete end a VoiceOver Skip, or confirm it? (Findings 4 and 6 take "confirm".)

## Checked and fine
- **Two a month and every N:**
  - kinds, places, counts and first dates (every N one period on); no Hide Until for two a month, Every 2 Weeks or every N under 28 days; the choices from 28 and 60 days and for months;
  - next dates after weeks away over a month's end and a time change;
  - a two-a-month meeting and every-2-weeks linen skipped in their dates' weeks came back on their next dates.
- **Skip's countdown:** Undo, Confirm, the countdown ending, a week change through a chip mid-count, a Skip in a later week, the app going to the background, a delete's Undo during a countdown (the skip survived), a card delete's Undo then Confirm.
- **Order:**
  - next ones, late bills, Hide Until moves and a skip's return arrive in their places;
  - a drag holds through the weeks after;
  - order held over Ruth's three weeks away.
- **Days tasks and alarms:**
  - "stretch everyday at 9pm" is a daily alarm; "buy everyday essentials" keeps its word;
  - alerts only on planned days, dropped for a day already ticked, none in a skipped week, back the week after;
  - right across Denver and both time changes;
  - Sunday weeks keep ticks on their dates.
- **The Weeks calendar:** rings and chip counts through Sunday weeks, Los Angeles, the time change, Hide Until moves, pending skips (ringed) and done ones (gone), next ones ahead and a relaunch.
- **Smart Add:** words kept on every path tried, except findings 8, 10, 11 and 12.

## Not covered
- An every-N task skipped. A two-a-month task moved onto one of its places. Bills in Priya's life. Time zones in Ruth's.
- Apple Intelligence's answers were stubs in the shapes earlier runs recorded, not recorded on a device today.
- The screen: what a faint dot or a waiting Skip looks like, and VoiceOver's own behavior, are out of scope.
- **Limits:** the testers are AI playing personas through the data layer. They call the store the way the UI does, as far as they could read it. The fake clock covers the logic layer, and the real-clock reads listed in `plan.md` may behave differently on a device.

## Status
**Fixed 2026-12-12** (uncommitted on release-1.3): the user picked 1–13, (b) for 14 and (a) for 15–18 ("Fix 1-13. 14 - b, 15 - a, 16 - a, 17 - a, 18 - a."). Tests: `TasquelTests/LogicTestDec12FixTests.swift`, 22 tests, one or more per item; whole unit target 1005 pass (+1 known issue).

**What each fix did** (CLAUDE.md, "The third 1.3 logic test's fixes"):
1. `moveToItsDatesWeek`: a task that isn't One-Time, dated before the later week it's on, goes to this week (carrying over until its date) or the week its Hide Until brings it back in (`hideUntilWeek(of:)`); its day is kept only off Repeating.
2. `SkippedTask.order` (the card's task IDs at the skip) and `place(among:)`: each comes back after the nearest task above it that's still there, else before the nearest below, else at its old place; the last skipped first. Old files (no `order`) fall back to the place.
3. Sync leaves a line skipped in a week out of that week (`syncTasks`' `skippedLines`). A first try dismissed the carried copy's source, as a delete does; that read as the line deleted and cost a skipped two-a-month council its next dates (Ruth), so it was replaced.
4. `setWeekStartsOnSunday` confirms waiting Skips first.
5. `confirmSkip` makes a Skip in its own week even once that week has gone by (`skipTask(at:)`, shared with `skipThisWeek`).
6. `deleteCategory` confirms the Skips waiting in the card first (the delete's Undo brings the card back with them skipped).
7. "every 14 days", "every 2 weeks", "biweekly", "fortnightly" with no day: 14 days on (`RelativeDate.find`).
8. A written date beside every N or every 2 weeks with no day is the first date, taken out of the name.
9. `setWeekStartsOnSunday` ends with `removeExpiredTasks`. Also touched: `keepDatesAfterWeekShift` now places what it moves by its line's place (`placedLike`, the card as it was); test 9 showed it appended, against invariant 25.
10. `dropInvented`: a model's list of a day and a time ("tue", "thu 6am") is days.
11. `holdsDayOrDate` asks `TypedDate.withRepeat`, so Return reads "first of every month".
12. `dropInvented`: a model's list named by the first part, with the rest of that part one of its items, keeps its name. Also touched: the harness's `checkKept` lets "and"/"then" go on a list with items (its parts are split there by design).
13. `TypedDate.blankingSpanWords`: "due", "until", "till", "before" are blanked (same length) before `NSDataDetector` reads the words, unless "from" is there. Checked with a macOS script: after those words the detector reads a span from the real now and finds nothing once the date has gone by in the real calendar.

Decisions: 14 (b) kept, no code change; 15 (a) `ChecklistTask.takesAmount(onWeekday:)` in `toggleGoalDay`, `setGoalDay`, `logGoal` and the dots' `canTap` (read as the faint days before set-up only; a day off the plan still takes a tick); 16 (a) `staysUntilDone` leaves two a month out, and `placeNextDates` makes a carry-over two-a-month copy One-Time as it stops repeating (its repeat fields are cleared there, so `staysUntilDone` couldn't tell); 17 (a) `moveTask` remembers the card a task left that week (`movedOutOf`, in memory) and puts it back where it was, its later weeks' copies too; 18 (a) `staysUntilPaid` includes Every N Months.

**Tests updated to the new rules** (unit target): `DayGoalTests` ×2, `HideUntilTests.movedGoalKeepsItsAmountsByDate` and `PhoneCheck1128Tests`' Day goals are set up before the days they log (15a); `SmartAddDatePhraseTests`' biweekly, fortnightly and every 14 days are 14 days on (fix 7).

**Persona tests re-run** in a fresh copy of the fixed project (all 13 files, `VerifyDec12Repros`, the one harness): **146 → 66 failed checks.**

| Cause | Before | After |
|---|---|---|
| C01 skips out of order | 6 | 0 |
| C02 a Skip's end ends a delete's Undo (14b, kept) | 2 | 0 (repro now expects 14b) |
| C03 week-start switch and a waiting Skip | 3 | 0 |
| C04 a waiting Skip outlives its card | 3 | 0 |
| C05 midnight drops a Skip | 3 | 0 |
| C06 a skipped carried copy comes back | 3 | 0 |
| C07 faint dots count (15a) | 10 | 0 |
| C08 two a month stays late (16a) | 3 | 0 |
| C09 every 14 days starts today | 1 | 0 |
| C10 Move to… and back goes first (17a) | 3 | 0 |
| C11 quarterly One-Time bill runs out (18a) | 1 | 0 |
| C12 a re-dated task in a later week vanishes | 2 | 0 |
| C13 model list of days with a time | 1 | 0 |
| C14 payroll list loses a word | 3 | 0 |
| C15 Return misses "first of every month" | 2 | 0 |
| C16 written date beside every N ignored | 2 | 0 |
| C17 the date detector and the real clock | 14 | 0 |
| C18 Sunday switch leaves a copy past its date | 2 | 0 |
| Skip's Undo is the countdown's (old files) | 15 | 0 (tests updated) |
| A monthly weekday's name says its weekday (old file) | 1 | 0 (test updated) |

Persona tests changed to the new rules (in `tests/` here, and the same steps in `../logic-test-2026-12-10/tests/`):
- Ruth: Confirm after the week-start switch only if the Skip still waits (fix 4 makes it first), and her S1 check allows a Sunday task's skip keeping its day (`keepSkipsAfterWeekShift`: Sunday Feb 7 is in the next week after the switch); the card-delete repro the same (fix 6); the two-a-month repro expects it not late on Jan 13 (shown as ran out for the rest of its week, as One-Time is) and gone the week after (16a).
- Marco: the Undo repro expects 14b; his Nov 23 order check leaves out Pickle onions, which 14b keeps deleted.
- Ines and Lena (Dec 10 files): Skip, Undo, Skip use the countdown's Undo (`startSkip`/`undoSkip`, `beginSkip`/`cancelSkip`); Lena's skipped-after-snooze step takes the Skip back while it counts, since one made can't be undone; Ines's book club alert is matched by prefix.

**Left, all known before this run and unchanged** (66): the harness's false failures (invariant 12 on raw saved weeks and snoozed Custom… alerts 17, invariant 19 on a copy given a repeat 1, `checkKept` on fields it doesn't read 15); Dec 10's decision 7 (8); the old files' out-of-date expectations (deadlines 9, Nadia's own alert 2, Grace's Just this week Smart Add 3, Rosa's Rent typed twice 6, open issue 7 1, Smart Add on a later page 1); Dec 7's order-dependent "reminders differ after relaunch" (3, between 3 and 7 across today's runs).

The harness was fixed during the run, in `TasquelTests/`, uncommitted:
- `answerHideUntil` now knows every N's count;
- `checkKept` reads "every day" on a Day goal, and lets "and"/"then" go on a list with items;
- invariant 7 allows a task skipped this week;
- invariant 20 reads saved later weeks as they will be.
