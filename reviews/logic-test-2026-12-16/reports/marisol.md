## Marisol: logic test report, 2026-12-16

**Test file:** `/Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/project/TasquelTests/PersonaMarisolTests.swift`. It holds the suite `PersonaMarisolTests`, with 4 scenario tests and 2 repros.

**Last full run:** "Test run with 6 tests in 1 suite failed … with 7 issues". The scenarios run `checkToday` at 34 steps (all four invariant sets, 1–36), `checkTodaySurvivesRelaunch` at the end of each scenario, `checkKept` after every typed line, and 45 scenario expectations.
- 3 failures are the repros' own expectations, so the findings below.
- 4 are `checkKept` failing on day words: a known false failure in the harness.
- Invariants 1–36 never failed. The relaunch checks never failed.
- Without the 4 `checkKept` misses, the scenarios themselves pass.

Every finding is on the simulator path: `hasWordModel` is false, so an effort amount alone makes a goal.

### 1. Per scenario

**S1: Weeknights set up midweek, Mar 3 → 14 (N5, T3, T8).** No real failures.
- **"study for cfp every week night at 9pm":** a days task (Repeating) on Mon–Fri at 21:00. Set up Wednesday, `goalOpenWeekdays` is Wed–Sun, so it needs 3.
- **"Practice exam weekends at 8am":** Sat+Sun at 8:00, a days task.
- **"Weeknight dinner ideas":** stays a checkbox with its name.
- **"run 3 miles every weeknight":** "Run", a Day goal of 3 miles on Mon–Fri, with no time.
- **"Read 30 pages a day":** "Read", a Day goal of 30 pages on any 7 days.
- **"Long run 10 miles a week at 7am":** the goal alone. `timeOfDay` is nil: `placingParsedTask` dropped it.
- **Panel (my helper):** "gym weeknights at 6am" opened with Mon–Fri. Picking M/W/F was kept (`goalWeekdays` [2,4,6], `goalDays` 3) at 6:00. Set up Wednesday it needs 2.
- **Ticks:** Wednesday ticked, Thursday missed, Friday ticked.
- **Mon Mar 8:**
  - Last Week's Goals row says "2/3 days".
  - The new week needs all 5 days (`goalOpenWeekdays` nil).
- **Fri Mar 12, Remind Me Tomorrow:** the snooze comes Sat 21:00 CST, though Saturday isn't a weeknight. Monday's alert is at 21:00 CDT.
- **DST on Mar 14:**
  - The next study alert is Mon 21:00 CDT.
  - Practice exam stays at 08:00 on both sides of the change.

**S2: A days task made a goal and back, Mar 15 → 27 (N1, T1, T2).** No real failures.
- **Setup:** Mon 9 PM alert → Remind Me in 1 Hour (22:00). Then a Custom… alert for Thu 18:00, Monday ticked, and the Reminder switch off.
- **Made 2 hours a day** (my goal-editor helper: `setGoalTarget`, `updateGoalProgress`, `setGoalStep`):
  - It's no longer a days task and `usedTime` is nil.
  - The time (1260), `alertAt` and `remindersOff` are kept underneath.
  - Monday's tick (1) became 60 minutes, by the editor's count→hours rule. It's 1 again after the change back.
  - The Reminder switch isn't offered while it's a goal (`hasOwnAlert` is false), so "on after the change" is only reachable after changing back.
- **Back to once a day, no unit:** a days task again with 9 PM. After switching Reminders on, the 22:00 snooze and the Thu 18:00 Custom… both came back.
- **Run and Long run made checkboxes:** neither had a time to bring back, because Smart Add never saved one.
- **Move to… Study and back:** fields kept.
- **Surprise:** from Mar 18 on, "Study for cfp" never alerts again. See finding B.

**S3: Days on dated tasks and Sunday weeks, Mar 26 → Apr 2 (N3, T7).** The scenario's checks pass. The repro carries the failure (finding A).
- **"submit lab grades thursday" typed on Friday:** it is not kept here. The bare weekday says a mode (`TaskTextHints.saysMode` → `weekdayNamed`), so it's One-Time, and One-Time goes to its date's week: Apr 1, week of Mar 29. That matches the spec's N3 One-Time rule.
  - So a typed weekday can never reach N3's "Carry Over stays here". Only the Day row or a deadline can (see Spec silent).
  - I can't see whether the pop-up shows. It's set by `TaskRowCard.handOver`, not the store.
- **"grade quizzes by thursday":** Carry Over, dated Apr 1, stays here. N3 holds.
- **Day row on a Carry Over task** ("Write lab report rubric"):
  - Thursday gives Apr 1 and the task stays here.
  - Then Wednesday gives Mar 31. `setTaskDay` keeps the date the day gives.
  - The day is nil: a later week's date has no day here, which is how the app is built.
- **Wednesday on lab grades in next week:** Mar 31.
- **"lab safety check every monday":**
  - Monday had gone by, so it went to next week (Repeating).
  - Every Week from Mar 29 (Don't Hide) moved it to this week, and a copy still showed in next week.
  - Wednesday picked on that copy gives Mar 31, Every Week, and invariant 31 holds.
  - This week's original kept Mon/Mar 29 (finding A).
- **Repeating "water plants" to Wednesday:** stays a day, with no date.
- **Day on "Long run" (now a checkbox, Repeating):** stays a day.
- **Sat Mar 27, Sunday weeks:**
  - Dates stay as they were.
  - The weeknight days task is still Mon–Fri at 21:00.
  - The first Sunday week needs 5 days.
  - A Sunday tick counts as a day, since an off-plan day still counts.

**S4: Spring break, Apr 2 → 18.**
- Last Week on Apr 9 covers only the week of Mar 28. That's correct: Sunday Apr 4 began the current week.
- Goals rows: Study 2/5 days, Gym 0/3.
- "Submit lab grades" (One-Time, Mar 31) is in Left Behind as ran out.
- The rubric and quizzes carried over with their past dates.
- I brought lab grades back: it came as Carry Over with no date.
- Apr 12, Apr 18, the relaunch and the relaunch checks were all clean.

### 2. Findings

**A. An Every Week task edited in next week leaves this week's copy on its old day, and a Date Reminder for that old day**
- **In her words:** "I moved lab safety to Wednesdays, but Sunday morning it still told me 'Lab safety check is tomorrow' for Monday. This week's card still says Monday."
- **Steps:** on Friday she types "lab safety check every monday". Monday had gone by, so it goes to next week. On next week's page she sets Every Week from Mar 29 (Don't Hide), which moves it to this week, though a copy still shows on next week's page. She picks Wednesday on that copy.
- **Result:**
  - Next week's copy: Wed Mar 31.
  - This week's original: Mon, dated Mar 29.
  - Date Reminders on Mar 28 (stale), Mar 30 and Apr 6. On Sunday 8 AM the Mar 28 reminder is still pending.
- **Expected:** one date per line for one date's week. Date Reminders say "one per category name, title and date". No reminder for a Monday the task no longer has.
- **Repro:** "Repro: an Every Week task edited in next week (where a day gone by sent it) keeps a stale copy this week, and its Date Reminder for the old day".
- **Likely cause:**
  - `move` (ChecklistStore.swift ~3000–3031) brings a Don't Hide task back to this week (Felix, Dec 13).
  - `setDayOnly`'s Every Week move (ChecklistStore.swift:1846–1860) changes only the viewed later week's copy, and earlier weeks never follow a later edit.
  - `expiryReminders` finds a copy dated Mar 29 in this week (`copy(of:lastDay:inWeekContaining:)`).
  - Not new since cad118d: the code is from Dec 13–14.
- **Collision:** "A Repeating day gone by goes to next week" × "Every Week, Don't Hide, from this week" × "edits flow forward only". Options:
  - (a) A day change on an Every Week copy also moves the line's earlier unchanged copies dated into that week.
  - (b) After the move to this week, don't leave a copy showing in next week.
  - (c) Date Reminders take the date from the copy in the date's own week.
- **Sureness:** high. The calls are the UI's own: `pressReturn`, `setEveryWeek`, `pickDay`. In the persona the Sunday-weeks switch happened to hide the stale reminder.

**B. A Custom… alert on a days task, once spent, silences it for good**
- **In her words:** "I set one extra reminder for Thursday at 6. After that my 9 PM study reminder never came again, though the row still shows 9:00 PM with a bell."
- **Result:**
  - After the Thursday Custom… alert, `timeAlerts` has nothing for the task on any weeknight.
  - `hasOwnAlert` stays true, so its Date Reminders are held back too.
- **Spec:** Custom… is "a date and time of its own … it replaces minutes before", and `timeAlerts` gives Custom… alerts "once". Days tasks "keep Time and Reminder".
- **Repro:** "Repro: a Custom… alert on a weeknight days task, once spent, leaves it never alerting again (its 9 PM and bell still shown)".
- **Likely cause:** `alertMoment(of:on:inWeekStarting:)` (ChecklistStore.swift ~3318) returns only the custom moment whenever `alertAt` is set, and `alertMinutesBefore` is nil. Not new: from Dec 8. Days tasks keeping their time (N1) makes it reachable on a task meant to alert every weeknight.
- **Collision:** "Custom… replaces minutes before (once)" × "a days task alerts on each planned day". Options:
  - (a) Once a Custom… alert has gone by, the task's minutes-before alert at its time comes back.
  - (b) Custom… isn't offered on a days task.
  - (c) Leave it, and have the row's bell show that nothing more will come.
- **Sureness:** high that this is the app's behavior. Whether it's a bug is JB's call.

**Not bugs (checked):**
- T1 and T2: the hidden time, snooze, Custom… alert and the Reminder switch all survive goal ↔ days task round trips. Hiding is clean. Nothing a user never saw comes back on a checkbox, because Smart Add never saves a goal's time.

### 3. Spec silent
1. **N3 and typed weekdays.** A typed weekday makes a task One-Time ("submit lab grades thursday"), so N3's "a Carry Over one stays here" is reachable only through the Day row or deadline words ("by thursday"). Is a gone-by weekday typed alone meant to go to next week with a pop-up?
2. **Remind Me Tomorrow on a Friday weeknight days task** comes Saturday, an unplanned day. Intended?
3. **A Day goal's tick becoming an hour.** Changed from once a day to "2 hours", Monday's tick becomes 60 minutes of progress (the editor's count→hours rule). Fine for a days task?
4. **The Reminder switch while a goal.** With Reminders off, a days task made a goal can't have the switch turned back on until it's a days task again, since the switch is hidden. Acceptable?

### 4. Invariants
- **Add:** a Date Reminder's date must match the date of the line's copy in that date's own week. This would catch A.
- **Add:** a task with `hasOwnAlert` and `usedTime`, not done, in the current week, should have some future alert or be explicitly spent. This would catch B, if JB wants it.
- **`checkKept`:** it should accept "weeknight(s)", "night" (after "week") and "day" (in "a day") on a Day goal whose `goalWeekdays` or period came from them. All 4 of my `checkKept` failures were this (the known days-words false failure).

### 5. Coverage of T1–T8
- **T1:** reached. Nothing hidden came back unseen: Smart Add never saves a goal's time.
- **T2:** reached. Clean.
- **T3:** reached, including rollover, Sunday weeks and Last Week's Goals. Clean. Not reached: Skip on a days task.
- **T7:** reached. Clean apart from finding A, which is Every Week × an edit in a later week.
- **T8:** reached through my panel helper. Clean.
- **T4, T5, T6:** Kofi's.
