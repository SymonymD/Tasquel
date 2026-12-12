# Priya, logic test of 2026-12-12 (Tasquel 1.3 at 9b886ae)

Last full run: 10 tests in `PersonaPriyaTests` (4 scenarios, 1 typing matrix, 5 repros), 13 issues. 5 findings, all with repros. I changed no app code and didn't touch the harness.

## 1. Per scenario

**Scenario 1: her training typed, Jan 11 → Jan 25 (F5×F6).**
- Priya typed her training lines with ✨ and set up four cards. The fresh store already had starter cards.
  - "stretch everyday at 9pm" became a Repeating days task with a 9 PM alert, every day.
  - "intervals tue thu 6am" became a days task with Tue/Thu dots and a 6 AM alert.
  - "strength mon wed fri" and "foam roll every day" became days tasks.
  - "buy everyday essentials" stayed a checkbox and kept "everyday".
  - "run 20 miles this week" became a One-Time Week goal of 20 miles.
  - "long run sat" became a One-Time Saturday checkbox.
  - "physio every 3 weeks on thursday" became Carry Over, Thu Jan 14, every 21 days.
- She switched the long run and the 20 miles to Repeating, ticked days, and gave strength 6:30 PM with an alert 15 minutes before (through Save Goal's calls).
- Alerts behaved:
  - A day ticked before its alert (stretch on Wednesday morning, strength on Friday morning) dropped that day's alert.
  - Strength alerted only on Mon/Wed/Fri.
  - A tick on a day off the plan (strength on Thursday) counted.
  - The next week's copies alerted again.
- Checks that failed: only `checkKept` on "foam roll every day" ("day" lost). That is a harness false failure (section 4).

**Scenario 2: days tasks across weeks, Jan 25 → Feb 22 (F5 with week start, Last Week, Skip, Move to…, a time zone).**
- Foam roll set to Carry Over, strength to Repeating.
- On Wed Jan 27 she added "ice bath mon thu 7pm" (its open days were Wed–Sun) and ticked Monday. **This failed: finding 1.**
- On Sunday Jan 31, with ticks that day, she switched to Sunday weeks. Today's Sunday ticks stayed, and invariant 26 held. Mon–Sat ticks moved into the new week's off-week amounts by date, so the week of Jan 24 shows empty dots. That matches the spec.
- Skip:
  - A Repeating days task skipped by the countdown left the week, and its alerts that week went.
  - A Skip on another one, then Undo, kept its tick.
- Move to… Home and back kept the ticks, but put foam roll first in Training. **Invariant 25 failed at step 13: finding 5.** She then dragged it back to its place.
- Store clock against real clock: at 11 PM Saturday she started a Skip on the long run (counting real seconds), then midnight came with the app open (`passWhileOpen`). The week turned and the Skip was dropped without skipping anything, because the week had gone by. Harmless, since that week is now history.
- Denver: the 6:00 AM intervals alert came at 06:00 MST. A tick at 11 PM Thursday in Denver (1 AM Friday in Boston) counted for Thursday.
- The relaunch check passed.

**Scenario 3: semester dates, Feb 22 → Mar 5 (F1, F2, F3, F7, Hide Until).**
- What the School lines became:
  - "lab meeting 2nd and 4th friday" became "lab meeting Friday", two a month (#24), Feb 26, Carry Over, no Hide Until.
  - "advisor check-in every 2 weeks" and "submit timesheet every 14 days" became Every 2 Weeks **dated today**.
  - "renew library books every 21 days" was dated Mar 15 (21 days on, as the spec says).
  - "pay tuition every 4 months" was dated Jun 22 and asked Hide Until. She picked 1 Month Before, and it moved to its later week.
- She checked the lab meeting off; its ring stayed and the chip still counted it.
- She moved the advisor check-in to Mar 4 with the date's calendar. By then it had already stopped repeating, because its next one (Mar 8) had come the day after Feb 22. She now has two advisor check-ins.
- School's order stayed the same week to week as next ones arrived and after the move.
- Weeks calendar, through May: rings and chip counts were right in every week I logged, including next ones ahead (Mar 12, Apr 9, Apr 23) and done tasks.
- No invariant failed.

**Scenario 4: spring break, Mar 6 → Mar 21, then to mid-April (F2 after a gap, F6 with DST).**
- `pass(days: 15)` over DST. Last Week covered both saved weeks (Feb 28 to Mar 7).
- After the gap:
  - Stretch alerts at 21:00 EDT tonight and every day after.
  - Intervals at 06:00 EDT, strength at 18:15 EDT.
  - Next dates skipped what she was away for: timesheet and advisor Mar 22, library Apr 5, physio Apr 8, lab meeting Mar 26.
- **Mar 12's lab meeting was still in the week, late (finding 2).**
- The weekly steps to Apr 18 and the relaunch passed every invariant.

**Typing matrix: each line by ✨ and by Return, plus two model answers for three lines.**
- Return adds "foam roll every day" and "run 20 miles this week" as plain checkboxes, since they have no day, date or time. That matches the spec.
- The model answers for stretch (a goal of 9) and for the lab meeting (a list) were corrected.
- **The intervals list of "tue" and "thu 6am" stayed a list (finding 4).**

## 2. Findings

**1. A tick on a faint dot, before set-up, finishes a days task's week and cancels its next alert.**
- What happens to Priya: she adds "ice bath mon thu 7pm" on Wednesday and ticks Monday's dot for Monday's bath. The task checks itself off, and Thursday's 7 PM alert disappears.
- Expected: the Goal row's Days tasks text says "Set up partway through a week, only its days from then on count that week (`goalOpenWeekdays`)".
- Got: `goalDaysNeeded` is 1 (Thursday is the only planned day left), and Monday's tick counts toward `goalDaysMet`, so the week is complete.
- Repro: `reproTickBeforeSetUp`.
- Cause:
  - `toggleGoalDay` (ChecklistStore.swift:4587) and the row's `canTap` (TaskRowCard.swift:2141) allow any day up to today, ignoring `goalCounts`.
  - `goalDaysMet` (Models.swift:988) doesn't filter by `goalCounts`.
  - The dot also stops looking faint once ticked (`isBefore` needs progress of zero).
- New in 1.3 in this form (days tasks). A Day goal's picked day plus + could already do it in 1.2.
- Collision: "set up partway, only its days from then on count" against "a tap on a day up to today in the current week checks it off". Two options for Priya:
  - Faint days can't be tapped: she can't record Monday's bath at all.
  - The tick is kept but doesn't count: it's recorded, the week stays open, and Thursday still alerts.
- Sure it's the app: yes. These are the exact calls the dot makes.

**2. A two-a-month meeting typed with ✨ stays, late, after its day, beside its next one.**
- What happens to Priya: the lab meeting on Mar 12, not checked off, is still there on Mar 21 next to the Mar 26 one. Every missed meeting piles up.
- Expected: the spec's Two a month part says "not a bill (a meeting: it runs out on its day, `staysUntilPaid`)".
- Got: Smart Add makes it Carry Over (a date with no mode picked is "by then"). `staysUntilDone` (Models.swift:816: any Carry Over task with a date) keeps it late until it's checked.
- Repro: `reproTwoAMonthStaysLate`.
- New in 1.3: two a month (Dec 11) meets the deadline rule (Dec 8).
- Collision: "two a month runs out on its day" against "a Carry Over task with a date is a deadline, late until done, and its next one still comes". Two options for Priya:
  - Exempt two a month from staying late: a missed meeting quietly goes.
  - Keep it: she must check off or delete every missed meeting.
- Sure it's the app: yes. It's typed with ✨ and seen after `pass`.

**3. "every 14 days" with no day is due the day it's typed, so a late one sits beside each next one.**
- What happens to Priya: "submit timesheet every 14 days" on Feb 22 is dated Feb 22 and late on Feb 23. Its next one comes anyway, so School shows two timesheets most weeks, and three after spring break.
- Expected:
  - F2 says the first date is one period on, which "every 21 days" does (Mar 15).
  - The late Dec 10 fixes say "every 30 days starts 30 days on (pick 9a)".
  - TypedDate.swift:545's own comment says "With no day named, the first is one period on … a late one beside each next one".
- Got: TypedDate.swift:567–571 applies that rule only to `.monthly`. `.everyTwoWeeks` ("every 14 days", "every 2 weeks", "biweekly") with no day stays at `today`.
- Repro: `reproEvery14DaysStartsToday`.
- When it started: the date-today parse is live since 1.2. The pile-up comes from 1.3's `staysUntilDone`.
- "every 2 weeks" with no day is the same case as the known "cut hair monthly" item. "every 14 days" is an every-N-days phrase, so pick 9a's rule should cover it.
- Not a collision; it's one rule applied unevenly.
- Sure it's the app: yes.

**4. The model's list of "tue" and "thu 6am" stays a list instead of becoming a days task.**
- What happens to Priya: with that answer, "intervals tue thu 6am" becomes a Repeating list whose two items are "tue" and "thu 6am", with no dots.
- Expected: the late Dec 10 fixes say "a model's list of the days and the time too" is days (`dropInvented`).
- Got: ParsedTask.swift:775–787 accepts an item only if it's a day alone or a time alone. "thu 6am" is both in one item.
- Repro: `reproModelDaysListWithTime`.
- When it started: the same gap was live in 1.2. The Dec 10 fix missed this shape.
- Sure it's the app: as sure as the replayed model answer is a real one; it's the shape the brief gives.

**5. Move to… another card and back puts a task first, above tasks it was under the week before.**
- What happens to Priya: foam roll goes to Home and back, lands at the top of Training, and stays there in every week after.
- Expected: the user's rule (2026-12-11), "The order of tasks in cards should not change week to week".
- Got: invariant 25 fails, and only a drag exempts a card. The spec never says where a moved task lands.
- Repro: `reproMoveAndBackOrder`.
- New in 1.3 (Move to… and the order rule).
- It's arguably a decision rather than a bug. Options:
  - Moving back to the card a task came from puts it in its old place (`placeLikeBefore`).
  - Or Move to… counts as the user reordering that card.
- Sure it's the app: yes, through the harness's `moveTo`.

## 3. Spec silent: questions
- Every 2 Weeks, every N days and Carry Over Every Month tasks left unchecked pile up as late copies beside each next one. Priya ends with 5 physio rows by April and 3 each of timesheet and advisor. The `staysUntilDone` comment says "the user took that on knowingly", but CLAUDE.md doesn't say so for the new repeats. Is that wanted for every-N chores?
- A late, no-longer-repeating copy moved with the calendar (the advisor moved to Mar 4) keeps no repeat, while its already-placed next one stays. Should moving the late copy take over the line's repeat?
- "physio every 3 weeks on thursday" is dated this Thursday (3 days away), not 3 weeks on. Which did she mean?
- Smart Add makes "long run sat" One-Time and "run 20 miles this week" a One-Time goal. Both are her weekly routine. Expected by the spec, but every weekly item needed a mode change.
- After a switch to Sunday weeks on a Sunday, last week's (Jan 24–30) ticks live as off-week amounts of the new week, so the week of Jan 24 shows empty dots. Is that what Last Week should show?
- A Skip counting down across midnight with the app open is silently dropped (the week went by). No harm, but the row "bounced away" for nothing.

## 4. Invariants
- **`checkKept` false failure:** it counts "day" in "foam roll every day" as lost, though the days task shows it ("Every day" mark). It should accept "day" after "every"/"each" when `isDayGoal`.
- **Harness bug, `answerHideUntil`** (LogicTest13LateHarness.swift:70): it checks `RepeatShows.choices(for: kind)` without the count.
  - So it refuses 1 Month Before for every 4 months.
  - It may wrongly offer choices for every N days under 28.
  - I worked around it by calling `store.setHideUntil` as ContentView's pop-up does.
- **Additions I'd suggest:**
  - Invariant 27 only covers the week on screen and past weeks. Add weeks ahead: rings for next ones of a date that repeats (the spec's "the next ones … too").
  - A days-task check: no day before `goalOpenWeekdays` counts toward `goalIsComplete`.
- **My own check, in my file (`priyaCheckAlerts`):** each Day goal's alert comes on a planned day, not on a ticked day, at its time less its minutes, in the phone's time zone. It never failed, including across Denver and DST.

## 5. Coverage
- **Reached:**
  - F5×F6, F6 with typed lines, F5 with: week start, Last Week, Skip, Move to…, a time zone.
  - F4 with a midnight while open, F4 with F5.
  - F1×F2, F2 with Hide Until, F1/F2 with F3 and with F7, F7 with done tasks and next ones.
  - F2 and F1 after a gap, F6 with DST, relaunch.
- **Not reached:**
  - Two a month skipped (hers is Carry Over, so it has no Skip) or moved onto a place.
  - F7 with skips pending.
  - Saved later weeks edited ahead (O8).
  - Bills.

## 6. Test file
`/Volumes/T7/Scratch/logic-test-2026-12-12/Priya/project/TasquelTests/PersonaPriyaTests.swift`

Last full run: 10 tests, 13 issues.
- **Ran:** 103 `checkEvery` (67 in the scenarios, 32 in the typing matrix, 4 in the repros), 4 relaunch checks, about 46 `checkKept`.
- **Failed:**
  - 2 are the `checkKept` false failure.
  - 1 is invariant 25 (finding 5).
  - 3 are scenario expects (findings 1 and 2).
  - 7 are the repros, failing as intended.
