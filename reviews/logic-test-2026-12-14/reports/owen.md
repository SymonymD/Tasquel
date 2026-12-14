## Owen (night-shift paramedic, Phoenix): logic test report, 2026-12-14 run

I found three app findings. One is new tonight and gets in the way of a checked rule (A), one is a new collision tonight (B), and one is an older bug that tonight's H1 makes common (C). There were also two false failures from harness invariants that predate H3, and a few questions for the spec. Scenario 1 (snoozes, H2) found nothing.

### 1. Per scenario

**Scenario 1: alerts and snoozes, Mar 4 → Mar 22. No check failed.**
- **What Owen added:**
  - "take meds 7am every day" and "evening meds 7pm every day" by ✨. Each became a **Repeating goal** (a Day goal) with a 7:00 or 19:00 alert every day, and the name kept.
  - "renew paramedic cert by mar 12" became a Carry Over deadline on Mar 12. He gave it 8 AM.
  - "restock bag sunday" came out One-Time with date Sun Mar 7 and `dateIsDay`. He gave it 4 PM.
  - "team debrief", Repeating, Wednesday 9 AM, from the add row. It went into next week, because Wednesday had gone by on Thursday.
- **Snoozes (Remind Me Tomorrow):**
  - One-Time restock, snoozed Sunday (the week's last day), came Monday 4 PM in the new week, with no Mark Done.
  - Carry Over cert, snoozed on its date, came Sat 8 AM. Checking it off removed the snooze.
  - Repeating debrief with no date, snoozed Wednesday, comes Thursday.
  - Repeating "cpr refresher" (every Tuesday until Tue Mar 16), snoozed on its last day, did **not** come past it. That is correct.
- **Six One-Time Tuesday tasks, each snoozed to Wednesday, then changed:**
  - Checked off: the snooze goes.
  - Deleted: the snooze goes.
  - Moved to Work: the snooze stays.
  - Clear Date: the day goes too, and the task now alerts **every day** at its time. The snooze merges into Wednesday's own alert.
  - Day changed to Thursday: the snooze stays, plus Thursday's own alert.
  - Day changed to Monday, which had gone by: the task moved into next week (Mar 22) and **the Wednesday snooze silently went**.
- **Flight:** "pack uniform" was snoozed in Phoenix for Thursday 8 PM. After flying to Denver Thursday (after DST began Mar 14) it came at 8 PM Denver time. Meds stayed at 7:00 local.
- Surprises, though no check failed: the Clear Date "every day" nag, and the snooze lost when a gone-by day moves the task to next week.

**Scenario 2: the Reminder switch, Mar 22 → Apr 4. One failure, step 12 (finding B).**
- **Meds switched off:** no alerts. Next week's untouched saved copy took `remindersOff` at once.
- **Debrief switched off:** next week's copy had been edited (given 10 AM there), so it stays on and rings Wed Mar 31. That is the copy rule; see the questions.
- **Date only:**
  - "photo of cert card to HR" (Carry Over by Mar 26): its Date Reminder went when switched off.
  - "pay union dues" (Every Month, Mar 25): switched off, neither the reminder for this date nor the one ahead came. After the date, the next one (Apr 25) kept `remindersOff` through `nextOne`, both while unpaid and after paying.
- **"call mom", snoozed then switched off:** the snooze stopped.
- **Kept off through:** delete then Undo, Move to Home, and Settings ▸ Reminders off then on.
- **Custom… on the switched-off "call mom":** no alert. Switched back on, the Custom… alert for Tue Mar 23 came, but the task's date (from its day, Monday) is Mar 22. That is invariant 12's failure, finding B.

**Scenario 3: a week away and back, Apr 4 → Apr 25. Failures at steps 1–9.**
- **Steps 1–2 (false failures):** invariant 12b says "has its time today but no alert" for the switched-off "defrost freezer" and "clean fridge". The harness doesn't read `remindersOff`; see section 4.
- **Steps 4–9 (finding A):** Last Week's Bring on "defrost freezer" (One-Time, Sun Apr 4, switched off) made a Carry Over copy with no date, no day and no time, but `dateIsDay = true`. Invariant 36 fails from then on, through the relaunch.
- **Also seen, no check failed:**
  - The "change smoke alarm batteries" snooze, Sunday into Monday, survived the week away.
  - Last Week (since the break) listed the day-dated One-Time tasks with their dates.
  - The carried "clean fridge" kept `remindersOff`.
  - "service AC thursday" by ✨ came out **One-Time** in a carry-over card (same as "restock bag sunday").
  - The relaunch compare passed.
- **Surprise (finding C):** the carried "clean fridge", late since Apr 4, still reads Sunday in the weeks of Apr 12 and Apr 19.

### 2. Findings

**A. Bring from Last Week leaves a task marked "dated by its day" with no date (invariant 36)**
- **For Owen:** he brings back a Sunday chore from Last Week. Nothing visible goes wrong; the task just carries a stale flag.
- **Expected:** `dateIsDay` only with a date (invariant 36; the spec says it's "marked `dateIsDay`" when a day gives the date).
- **Got:** `carryOver, date nil, day nil, dateIsDay true`.
- **Repro:** `Repro: Last Week's Bring of a day task gone by leaves it marked dated by its day, with no date`. The same failure shows in `Probe: snoozed Sunday into Monday, then brought from Last Week and checked off`.
- **Cause:** `ChecklistStore.bringIntoCurrentWeek`, the `wentBy` branch (around ChecklistStore.swift:4973–4988). It clears the date, day, time and repeat but not `dateIsDay`.
- **New tonight?** Yes: `dateIsDay` is new.
- **Collision?** Mild: H1 (day → date, flagged) × Last Week's Bring (a gone-by date is dropped). Effect today is nil, because `updateTaskMode` needs a date and `setTaskExpiry` clears the flag. But it's stale state any later `dateIsDay` reader would trust.
- **Sure it's the app:** high.

**B. A Custom… alert after a day task's date still comes, though the spec says none past its last day**
- **For Owen:** "call mom" on Monday (now dated Mar 22 by H1), with a Custom… alert Tue 6 PM. The alert is scheduled for Tuesday.
- **Expected (CLAUDE.md, Time alerts):** "none once done or past its last day".
- **Got:** `custom|…|2100-03-23|1080` is scheduled. The UI's Custom… date picker (TaskOptionsPicker.swift:1000) has no range, so this is reachable.
- **Repro:** `Repro: a Custom… alert the day after a day task's date comes, past its last day`. Also scenario 2, step 12.
- **Cause:** the Custom… branch of `timeAlerts` (ChecklistStore.swift around 3189) never compares `custom.day` with `expiresOn`.
- **New tonight?** The code isn't, but H1 makes it reachable from a plain day: before tonight "call mom Monday" had no date, so Tuesday's Custom… was within the rules.
- **Collision:** H1 (a day is a date, which is a last day) × Time alerts' "none past its last day".
  - (a) Keep the rule. Owen's Tuesday reminder to call mom is silently dropped, unlike Remind Me Tomorrow, which H2 lets past the date.
  - (b) Let Custom… come past a non-Repeating task's date, as H2 does for snoozes. The spec and invariant 12 then need that line.
  - H2's spirit points to (b).
- **Sure it's the app (against the spec as written):** high. Whether the spec should change is JB's call.

**C. A carried Carry Over day task keeps its weekday in weeks after its date (T2)**
- **For Owen:** "clean fridge" picked Sunday (so Apr 4), not done. The next week it still has day Sunday, so it's due Sunday Apr 11. The week's drop-down lists it under **Dates**, though it has been late since Apr 4. Same in later weeks.
- **Expected (CLAUDE.md, A day and a date are one choice):** "A later week's date clears the task's day". `giveDaysTheirDates` drops the day when the date is outside the week, and `withItsDatesDay` gives the day only in the date's week.
- **Got:** `dayOfWeek 1`, `dueDay` = Apr 11, listed in the overview's dates.
- **Repro:** `Repro: a carried Carry Over day task keeps its weekday in a week after its date`.
- **Cause:** `carriedCopy` / `following` → `takeExpiry` (Models.swift:1445) copies `dayOfWeek`, and nothing removes it outside the date's week.
- **New tonight?** No. "wipe counters", given the same date with the calendar, behaves the same. But H1 makes every Carry Over day task a dated deadline, so it now hits every one of them.
- **Collision:** H1 (day → date, Carry Over is a deadline) × carry-over copying the day.
  - (a) Drop the day on a carried copy outside its date's week. It reads as late.
  - (b) Keep it. It reads as due again this Sunday, which is the old "Sunday chore" meaning, but contradicts the date.
- **Sure it's the app:** medium-high on the data. I didn't look at what the row draws.

No repro was needed for the false failures in section 4.

### 3. Spec silent (questions)
- **Snooze, then switch off, then on:** the old snooze comes back (`Probe: a snooze, Reminders off, then on`). Should switching off end a pending snooze for good?
- **Next week's edited copy:** Reminders off this week leaves next week's *edited* copy ringing (`Probe: Reminders off this week; next week's edited copy still rings`, alert Mar 31). That follows the copy rule, but Owen asked that "nothing notifies for the task". Should `remindersOff` spread to edited copies the way a date does?
- **Day moved to a gone-by day:** a snooze pending on a One-Time task goes silently when a new day moves the task into next week. Intended?
- **Clear Date:** on a One-Time day task it also clears the day, so the task alerts every day until done. Expected by the rules, but surprising for a "Tuesday" errand.
- **Typed days and mode:** "restock bag sunday" and "service AC thursday" by ✨ come out One-Time in a carry-over card, so a typed weekday picks the mode. Intended?
- **Repeating with a gone-by day:** "team debrief", Repeating on Wednesday, added Thursday, goes into next week (no copy this week).

### 4. Invariants
- **12b ("has its time today but no alert") is wrong after H3:** it must skip tasks with `remindersOff == true`. It fired twice, at scenario 3 steps 1–2.
- **12 ("past its last day") needs updating** if JB picks B(b): exempt Custom… on non-Repeating tasks, as it already exempts snoozes.
- **Add:** a non-Repeating task whose date is before the week shouldn't have a `dayOfWeek` (catches C; 34 passes because the weekday still matches).
- **Add:** after switching off, no copy of the line in this or later saved weeks still notifies, or else name the edited-copy exception in the spec.

### 5. Coverage
- **Reached:**
  - **T8, fully:** One-Time, Carry Over and Repeating with and without a date; the week's last day into next week; checked off, deleted, moved, Clear Date, day changed in the week and to a gone-by day; Denver across DST; Bring then check.
  - **T9, fully:** own alert, date only, an untouched and an edited next-week copy, a date repeat's `nextOne`, a pending snooze, delete and Undo, Move to…, Settings ▸ Reminders off and on, Custom…, Last Week's Bring, a carried copy, relaunch.
  - **T2, partly:** Carry Over day deadlines carried late (C).
  - **T4, lightly:** Carry Over → One-Time on a day task kept the date.
- **Feature pairs:** H1 × Custom…, H1 × Bring, H1 × carry-over, H2 × Last Week, H3 × date repeats, H3 × sync.
- **Not reached:** T1 (Sunday weeks), T3, T5, T6 (only the H3 side of saved later weeks), T7, T10 (the only Smart Add names were plain, and all kept their words), H4 with a model answer.

### 6. Test file and last run
`/Volumes/T7/Scratch/logic-test-2026-12-14/Owen/project/TasquelTests/PersonaOwenTests.swift` has two suites:
- `PersonaOwenTests`: the three scenarios.
- `PersonaOwenRepros`: three repros and three probes.

The last full run had 9 tests in 2 suites: about 55 `checkToday` rounds plus a relaunch compare after each scenario. It recorded **15 issues**:
- A: 8 (invariant 36, 6 of them in scenario 3 after the Bring)
- B: 2
- C: 1
- harness false failures (12b): 3
- the Bring repro's direct expectation: 1
