# Verification notes: Tasquel 1.3 logic test, 2026-12-10

**The combined run:** Ines's, Desmond's and Lena's files ran together in one fresh copy of `release-1.3` (f52ac0e) plus the working tree's uncommitted 1.3 work (the Baseline copy, with the same harness).
- 41 tests, 284 issues: Ines 220, Desmond 27, Lena 37. Each tester's count is exactly what they reported, so every finding came back.
- Counted by cause (each issue's own message): C1 152, C2 4, C3 48, C4 7, C5 4, C6 5, D7 8, D8 2, D9 1, D10 5, D11 1, the title 1, test artifacts 46. Most of C1's are one root failing at every later step of Ines's January: a "Meditate" repeating monthly with no date in each later saved week, then no Meditate at all.

**New or live** (`ZZLiveCheckTests`: the same store calls on `release-1.2` (8fd396f) and on 1.3):
- "gym mon wed fri 6am" (rules alone):
  - 1.2: "Gym mon wed 6am", a One-Time Day goal on Mon/Wed/Fri;
  - 1.3: "Gym mon 6am", the same goal with "wed fri" gone from the name.
  - Without the time, both give a Repeating Day goal "Gym".
- A plain Every Month date moved from the 29th to the 22nd with next week saved, then paid: on both, nothing is placed and the line is gone by Feb 2.
- A bill in a card added after a later week was saved: on both, no next one, because that week has no such card.
- Skip This Week is new in 1.3 (`skipThisWeek` and `skippedTasks` don't exist in release-1.2). Custom… alerts (`alertAt`) and `hasOwnAlert` are new in 1.3.

## C1: next dates read later saved weeks as they were saved
- Checks: 152 (Ines 147, Desmond 5).
  - Invariant 5 (a date that repeats is a single date) fails on every later saved week from Ines's S2.6 on.
  - The testers' own checks fail for the missing next ones.
- Repros:
  - `PersonaDesmondRepros` "the 4th Friday picked in the calendar: next week's saved copy keeps the old date with the new place";
  - `PersonaInesTests` "a weekly Repeating goal given a monthly date (Show Always) is gone after the date…";
  - `PersonaInesTests` "a bill moved to a new card; its next one comes back in a week saved before the card existed…";
  - `PersonaDesmondRepros` "a later week saved before an own alert was set: Settings still reminds of next month's water bill";
  - `ZZLiveCheckTests` (both on 1.2 too).
- Cause:
  - `placeNextDates` (ChecklistStore.swift:1975–2050) picks each line's latest copy from `weeks` as stored (1996–2006). It clears the due copies' repeats (2008–2018) before checking that copy. A later saved week that hasn't caught up holds a copy with the old date (a date changed this week) or no date (a weekly task given a date). So nothing is placed and the line ends.
  - `setDateRepeat` (1872–1910) writes the repeat and the place on later copies, but not the date. On a dateless copy it writes the repeat alone.
  - `addTask(_:toWeekStarting:categoryNamed:)` (2048) fails when the saved week lacks the card. That happens when the card was added after the week was saved: only a final sync adds cards.
  - `nextDateHeads` (2144) reads the same raw weeks for reminders ahead.
- Grade: BUG. The spec says "a task and its copies are one … the copy in the latest week decides" and "one next one for them all".
- New in 1.3: no, live since 1.2. The repro gives the same result on 1.2. 1.3 makes it likelier:
  - Hide Until's moves save weeks from a week to a year ahead. Ines's birthday saved a week of Feb 2101.
  - 1.3's place in the month adds another way to change a date.
- Also affects:
  - the drop-down's Later, the calendar's rings and reminders ahead (all read the heads);
  - Last Week, which says "ran out" for Ines's Meditate.

## C2: a Custom… alert is copied onto the next date unchanged
- Checks: 4 (Desmond).
- Repros: `PersonaDesmondRepros` "a Custom… alert gone by leaves next year's property tax with no reminder at all", and "…then Hide Until moves the bill: nothing reminds him before its date".
- Cause:
  - `nextOne` (ChecklistStore.swift:2056) copies the task whole, `alertAt` included, so next year's tax keeps "Dec 8, 2099, 8 PM".
  - `hasOwnAlert` (Models.swift:604) is true for any `alertAt`, past or not.
  - So `expiryReminders` (2433, 2442) leaves out Settings' reminder, and the alert itself never comes (it's gone by).
- Grade: BUG. The spec says "A task with its own alert gets no Settings reminder before its date", and an alert a year gone by isn't one before its date.
- New in 1.3: yes (Custom… and the own-alert rule, 2026-12-08).
- Also affects: `withNextDates` (the next one shown ahead) and the alert's text on the Time page.

## C3: days before a time are lost
- Checks: 48 (Ines 39, Lena 9), all from `checkKept` and the testers' own checks.
- Repros: `PersonaInesTests` "“gym mon wed fri 6am” becomes a One-Time checkbox “Gym mon”…" and `PersonaLenaRepros` `soccerDaysLost()`.
- Cause:
  - The list of days must end the words (`weekdayListPatterns`, ParsedTask.swift:1021, `weekdayList + \s*$`).
  - A single day may be followed by a time (`dayBeforeTime`, ParsedTask.swift:1138, new in 1.3; `endOrTime`).
  - So the last day before the time wins as One-Time, and the other days are dropped from the name.
- Grade: BUG. The spec says "'Gym Mon Wed Fri' (spaces only) is a list of days like 'Mon, Wed, Fri'", and nothing typed should be lost.
- New in 1.3: worse in 1.3. On 1.2 the name kept the days ("Gym mon wed 6am", One-Time); on 1.3 they're gone ("Gym mon").
- Also affects:
  - "tue thu 4:30pm";
  - "Tue, Thu 4:30pm", which becomes "Soccer practice Tue";
  - "tues and thurs at 4:30", which becomes "Soccer practice tues and".

## C4: Skip This Week in a week saved ahead freezes the task
- Checks: 7 (Lena).
- Repros: `PersonaLenaRepros` `skipFreezesItems()`, `skipFreezesName()`, `skipBringsBackDeleted()`.
- Cause:
  - In a later week, `skipThisWeek` (ChecklistStore.swift:3505–3523) dismisses the source there and keeps a snapshot (`skippedTasks`).
  - The week after is built from `withSkippedTasks` (Models.swift:1735; used at ChecklistStore 1378 and 2724), which inserts the snapshot as it was.
  - So items added this week, a rename, a move or a delete never reach the weeks after.
- Grade: BUG. Skip "takes the task out of this week only"; untouched copies follow their source; and "a delete stops it repeating".
- New in 1.3: yes.

## C5: skipping a Repeating task with a monthly date ends its line
- Checks: 4 (Lena; invariant 20 three times).
- Repro: `PersonaLenaRepros` `skipRepeatingMonthly()`, with the control `repeatingMonthlyControl()`.
- Cause:
  - The snapshot's date is before the week after, so the expiry cutoff drops it there.
  - `placeNextDates` and `nextDateHeads` read only the cards, never `skippedTasks`, so the line has no head.
- Grade: BUG. The spec says "back next week" and "one next one".
- New in 1.3: yes.

## C6: the switch to Sunday weeks leaves 1.3's week records a week off
- Checks: 5 (Ines 2, Lena 3).
- Repros: `PersonaInesTests` "after Sunday weeks, a birthday Hide Until moved to the week before Feb 14 (a Sunday) shows a week early"; `PersonaLenaRepros` `skipMovesWithSundayWeeks()`.
- Cause:
  - `setWeekStartsOnSunday` (ChecklistStore.swift:784) moves every week by six days.
  - `keepDatesAfterWeekShift` re-files tasks with a day or a date, but not `skippedTasks` (with its dismissal).
  - It also doesn't re-file a task Hide Until placed by its come-back day: a carry-over task dated after its week stays where it is.
- Grade: BUG. A skip is for its week's days, and a next date comes back at "max(week of the come-back date, this week)".
- New in 1.3: yes. It only happens with a skip or a Hide Until move in a saved later week, switched on a Sunday (or with a come-back day that's a Sunday).

## D7: the Hide Until question ends at the week's turn
- Checks: 8 (Desmond 2, Ines 4, Lena 2).
- Repros:
  - `PersonaDesmondRepros` "an unanswered Hide Until question is gone once its week rolls over";
  - `PersonaInesTests` "a carry-over task left unanswered stops asking Hide Until once the week turns, and the calendar's 1 Week Before (its default) then isn't an answer".
- Cause:
  - `asksHideUntil` stays on the task only, and carried copies don't take it. This is the design (2026-12-09, line 125: "Kept until answered … Copies don't take it").
  - Past weeks hide the line.
  - Then in the calendar the default is already checked, and `calendarPickAnswers` (Models.swift:1146) refuses an unchanged pick when there's no question. So picking 1 Week Before can't move the task. The workaround is Show Always, then 1 Week Before.
- Grade: COLLISION between "Kept until answered, … whatever else is added meanwhile" and "copies start without it".
- New in 1.3: yes.

## D8: an earlier Hide Until choice never moves a task back
- Checks: 2 (Desmond).
- Repro: `PersonaDesmondRepros` "Every Month with 1 Week Before moves the insurance ahead; back to Every Year, 1 Month Before, it stays hidden".
- Cause: `setHideUntil` (ChecklistStore.swift ~1928) moves only to a later week (`target > start`).
- Grade: COLLISION between the move rule ("this week or a gone-by week, it stays") and Show Always ("puts each next date into the current week").
- New in 1.3: yes.

## D9: "every 30 days" and "every 4 weeks" are dated today
- Checks: 1 (Ines), plus Lena's piano (in her S2 notes, with no check).
- Repro: `PersonaInesTests` "“haircut every 30 days” is due the day it's typed, so the next day it's late, beside the next one".
- Cause:
  - TypedDate's every-28–31-days rule (2026-12-09) gives today as the first date.
  - A Carry Over date gone by is a deadline (2026-12-08), and an unchecked Every Month checkbox is an unpaid bill.
  - So the task is late from the next day, and stays late beside each next one. Lena had three piano lessons by Dec 7.
- Grade: COLLISION between "every 30 days … from today" and "a Carry Over task's date is a deadline".
- New in 1.3: yes.

## D10: Just this week and a date after the week
- Checks: 5 (Ines 2, Lena 3).
- Repros: `PersonaLenaRepros` `justThisWeekDropsLaterDate()`; `PersonaInesTests` "a monthly line typed into a Just this week card comes in Carry Over…, turning the card off; its repeat is dropped".
- Cause:
  - Turning the switch on (`setCategoryThisWeekOnly` → `madeOneTime`, ChecklistStore.swift:3167, 3206) makes a task dated after the week One-Time without looking at its date. So the task is gone after the week, and its line with it.
  - The other way round: a monthly line typed into such a card has no card in its date's week, so it carries over until then (`dateMode`, ParsedTask 178–185). That turns the card off (`keepCategory`), and Smart Add drops the line's repeat there.
- Grade: COLLISION between "On: its carry-over and repeating tasks become one-time … later weeks lose the category" and "a date after this week says the card will come back every week".
- New in 1.3: the switch is older (1.1), but 1.3's monthly lines reach it more often.

## D11: two a month gets a wrong date without a word
- Checks: 1 (Lena).
- Repro: `PersonaLenaRepros` `scoutsWrongMonday()`.
- Cause:
  - `isTwoAMonth` leaves "2nd and 4th monday" to the other rules, as designed.
  - The bare-day rule then makes it One-Time on the coming Monday (the 1st), named "Scouts 2nd and 4th".
  - "every 2nd monday and 4th monday" becomes Every 2 Weeks.
- Grade: SPEC SILENT, needs a decision. The design's non-goal says "two weekdays a month … left to the other rules".
- New in 1.3: leaving it to the other rules is 1.3's; the other rules are older.

## Smaller
- **The week's title by the real clock** (Desmond, 1 issue): `Week.displayTitle` defaults to `Date()` (Models.swift:1772). It shows a year only with Debug's `-demoToday` in another year. Known since Dec 7.

## Test artifacts (46)
- **`checkKept` (25):**
  - repeat words of an offered date, "annually" and "yearly" (Desmond 4);
  - a model stub's "Dias" for "Diaz" (Desmond 2; spec silent);
  - a time goal's "min", a Day goal's days, and "every day" (Ines 11);
  - number words such as "four" (Lena 8).
- **Invariant 20 reading a saved later week raw (Ines 13):** every failure falls between Jan 31 and Feb 6, while the week of Feb 7 was saved but not caught up. On Feb 7 the gym is back. I checked this with a diagnostic print in the Verify copy, then removed it.
- **Invariant 12 (Desmond 6):**
  - a snoozed Custom… alert (the snooze branch requires `alertMinutesBefore`);
  - the same raw-saved-week reading.
- **Invariant 19 (Ines 1):** a copy given a new repeat in its own week asks, which is right. The invariant should say "never on a copy the app made".
- **Desmond's own expectation (1):** he expected the calendar's 1 Week Before to save, but it's the default, so there's nothing to save. That's by design; see D7 for when it hurts.

## The baseline (Dec 7's and Nov 29's persona files, in the same copy)
- **Counts:** 66 tests, 32 issues: Grace 6, Jamal 4, Nadia 2, Omar 2, Rosa 12, Theo 6, probes 0. After Dec 7's fixes they were Jamal 4, Rosa 11, Grace 4, others 0.
- **One change to compile:** the old files call `isExpired(before:)`, which takes `today:` since the deadline rule (2026-12-08). I passed the store's day.
- **Nothing came back.** The new failures are tests out of date with rules changed on purpose since Dec 7:
  - **A Carry Over date gone by is a deadline** (the user's pick (a), 2026-12-08). These tasks are now late, not left behind:
    - Theo's "Send invoice by Friday" (6);
    - Omar's "Cancel Hulu trial" and "Cancel gym membership" (2);
    - Grace's "CPR recertification April 14 every year" (1; it's Carry Over now, by the by-then rule).
  - **A task with its own alert gets no Settings reminder** (2026-12-08): Nadia's premium has a 10 AM alert (2).
- **The rest are Dec 7's C11 artifacts, unchanged:**
  - the old files' reminder order after a relaunch (Rosa 4, Grace 2);
  - Rosa's Rent typed twice on purpose (6). That's two more than on Dec 7, because the second Rent now carries over here by the by-then rule.
  - open issue 7 (Rosa 1);
  - the old harness copies' Smart Add and Return (Grace 3, Rosa 1);
  - Jamal's stub names and "Practice weekdays 3:30pm" (4).
