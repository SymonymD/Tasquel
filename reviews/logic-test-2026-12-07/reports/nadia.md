## Nadia, logic test of Tasquel 1.3: report

**Test file:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Nadia/project/TasquelTests/PersonaNadiaTests.swift`

The starter file did not compile. Its `dump` and `dumpAlerts` had `\(/bin/bash)` where `$0` belonged, so I fixed those two helpers. I changed no app code and neither harness file.

**Last full run:** 16 tests, 6 passed, 10 failed with 11 issues.
- 5 scenario tests. The live steps (about 70) each ran `checkAll` plus my own checks N1 and N2 (below), and every scenario ended with `checkAllSurvivesRelaunch`.
- 1 typed-lines test: 96 adds, each followed by `checkKept` and `checkAll`.
- 10 repro, collision or probe tests.
- S1, S3 and S4 pass. S2 fails 1 check (finding 1) and S5 fails 1 (finding 2). The other 9 failures are repro and collision tests that are meant to fail until the fix.

### 1. Per scenario

**S1. Pills across the clock change (Oct 26 → Nov 8).** Passes.
- **Set-ups tried:** a Repeating checkbox at 8:00 with no day; a Day goal of 2 a day at 8 PM; a Day goal on Mon/Wed/Fri; repeating tasks with days, one at Sunday 1:30 AM; "Dad's pills 8am daily" by Return.
- **Clock change:** alerts stay at 8:00 local before and after Nov 1. The 1:30 AM alert on Nov 1 is listed once, at the first 1:30 (EDT). A Tomorrow snooze made Saturday at 8 PM EDT lands Sunday at 8 PM EST and is correctly merged with that day's own alert.
- **Mark Done while next week is on screen** works: the screen stays on next week, and next week's saved copy stays unchecked. Mark Done on Monday's first alert, before the app had opened that week, also works and is still there once the app opens.
- **Surprises (no check failed):**
  - The Repeating checkbox with no day stops alerting for the rest of the week once it's checked on Monday. That follows "every day until it's done", but in practice it alerts once a week.
  - Day goals alert on days already met, and on days outside their planned days (finding 7).

**S2. Appointments and the L.A. trip (Nov 9 → Nov 29).** Fails 1 check (finding 1).
- **Typed lines** are read well: "Dr. Patel appointment Thursday 2:30pm" becomes One-Time, Thu, 14:30. "refill lisinopril by friday" becomes Carry Over with Fri Nov 13 as a deadline. "call pharmacy tmrw at 9" gets Tue at 9:00. "pick up dad 5:15 pm sat" gets Sat at 17:15.
- **Reminders (2 days before, 7 AM)** come at 7 AM in L.A. after the flight. Alerts follow the phone's time zone and are listed once each.
- **Move to…:** the alert keeps its id, Mark Done from the alert listed before the move finds the task in its new card, and a carry-over appointment's untouched copy in the saved next week moves too.
- **Undo:**
  - Rename, then Undo after a Mark Done: nothing happens, because the check ended Undo (as the spec says).
  - Move, rename, Undo: the task goes back to its card with its new name.
- **Thanksgiving look:** on Friday in L.A. it's there, and still there at 10 PM Friday L.A. time (already Saturday in New York). It's gone on Saturday.

**S3. Pill organizer (Nov 30 → Dec 13).** Passes.
- The checked order is right after each day's check, including Wed checked late: Fri, Sat, Sun, Wed, Thu, Tue, Mon.
- Uncheck All then Undo puts the checks and check numbers back. With an item checked in between, Undo does nothing, as the spec says.
- After Uncheck All, next week's saved copy follows once paged to (as saved, it is stale until sync runs).
- Closing the card folds both weeks' lists. Searching "lisinopril" finds the pharmacy list (by its item) first; tapping it opens the list.
- Next week's copy comes back with "Sun" checked as #1.
- **Surprise:** on Sunday morning, once the last slot was checked, the 6 PM refill alert disappeared (finding 6).

**S4. Sunday weeks, bills, holiday looks (Dec 14 → Dec 19).** Passes.
- Switching to Sunday weeks mid-week leaves the alert list exactly the same.
- "Dad's Medicare premium on the 21st of every month" is offered as Dec 21; after Set Date it is Every Month and treated as a bill. Its reminder is Dec 19 at 7 AM, "is due Monday", and its 10 AM alert is listed.
- **Lights and confetti with Sunday weeks** (`HolidayMark.of` with the header's today, a pure function):

  | Header's today | Week of Dec 13 | Week of Dec 20 | Week of Dec 27 |
  |---|---|---|---|
  | Dec 26 | lights | lights | confetti |
  | Dec 27 | none | none | confetti |
  | Jan 2 | none | none | confetti |
  | Jan 3 | none | none | none |

- Thanksgiving's week paged back to from December shows nothing.

**S5. Away for Christmas (Dec 19 → Jan 4, 2100).** Fails 1 check (finding 2).
- On Jan 4, the snoozes have gone from the list. The premium is late (Carry Over) and its Jan 19 reminder is listed.
- Last Week covers only the week of Dec 13, since no week was saved while she was away.
- Mark Done on a Dec 20 notification does nothing. A tap on an alert in next week finds and lights the task.
- **Surprises:**
  - A reminder for Feb 19 is listed beside January's.
  - The late premium never alerts again at its 10 AM time.

### 2. Findings

**1. Remind Me Tomorrow, then a flight west: two alerts the next morning.**
- **What happens:** Nadia snoozes Dad's 8 AM alert for tomorrow in New York, then flies to L.A. On Sunday she gets the snooze at 5 AM L.A. time (8 AM New York) and the task's own alert at 8 AM L.A.
- **Expected:** "Remind Me Tomorrow (the day after today, at the alert's time) … not where it alerts at that moment anyway ('Tomorrow' on a task with no day)". **Got:** two alerts for one task, 3 hours apart.
- **Repro:** `reproSnoozeThenFlight()`. Also found live at S2 step 14 by my check N2.
- **Cause:** `SnoozedAlert` stores a fixed moment (`snoozeAlert`, ChecklistStore.swift:1031; `TaskNotifications.snoozeUntil`, TaskNotifications.swift:179). Own alerts are worked out again in the phone's current zone (`alertMoment`, ChecklistStore.swift:2248). The merge in `timeAlerts` (ChecklistStore.swift:2229–2236) only matches moments within 60 s. New in 1.3.
- **Collision:**
  - The rules: "alerts follow the phone's clock" (times float with the zone) against "a snooze is one moment".
  - Option A: save Tomorrow as a day plus a clock time, so it floats with the zone and is merged by task and day.
  - Option B: keep the fixed moment and merge a Tomorrow snooze with that day's own alert. Either way Nadia gets one alert.
  - Flying east gives the mirror case: the snooze arrives after the task's own alert.
- **Confidence:** high. `fly(to:)` changes the zone the way a phone does.

**2. Remind Me Tomorrow on the week's last day, on a one-time task still to do: it never comes.**
- **What happens:** on Saturday (Sunday weeks), Nadia snoozes "Pharmacy delivery" (One-Time, not done) for tomorrow. The snooze is saved but never listed, so it never fires.
- **Expected:** "it comes once more then … only while that week's copy still has its alert and isn't done". **Got:** tomorrow is next week, where a one-time task has no copy, so the snooze is dropped silently.
- **Repro:** `reproSnoozeAcrossWeekEnd()`. Also live at S5 step 2.
- **Cause:** ChecklistStore.swift:2229–2233 looks the task up in the week holding the snooze's moment (`weekAsItWillBe(startingOn: weekStartDay(containing: snooze.until))`). New in 1.3.
- **Collision:**
  - The rules: "One-time tasks never carry" against "Remind Me Tomorrow comes once more".
  - Option A: look the task up in the week of the alert being snoozed, so it comes on Monday unless she has done it.
  - Option B: don't offer Tomorrow on such alerts (the notification's actions are chosen when it is scheduled).
- **Confidence:** high.

**3. Same root as 2: Remind Me Tomorrow on Sunday's repeating task, then she checks it off, and the snooze still comes Monday.**
- **Why:** the snooze reads next week's copy, which comes back unchecked.
- **Repro:** `reproSnoozeRepeatingAcrossWeekEnd()`.
- **Spec vs intent:** this follows the spec's words ("that week's copy … isn't done") but not what Nadia meant ("remind me unless I've done it"). Fixing finding 2 with option A fixes this too.
- **Confidence:** high.

**4. A snooze past a dated task's last day: the code lists it, invariant 12 rejects it.**
- **What happens:** a Dermatology appointment dated today, snoozed for tomorrow. The snooze is listed for Nov 11, after its last day of Nov 10.
- **Repro:** `reproSnoozePastLastDay()`.
- **Cause:** the snooze block in `timeAlerts` never checks `expiresOn`.
- **Which is right is open:** the code follows "that week's copy still has its alert" (the task is still there, ran out). The invariant follows "none … past its last day". It is also inconsistent with finding 2: the same snooze survives past the last day within a week but vanishes across the week's end.
- **Confidence:** high on behavior, medium that it's a bug.

**5. Mark Done on a goal's alert checks the goal off with nothing logged.**
- **What happens:** `completeFromAlert` toggles `isCompleted` on a goal. In the repro it returned true with 0 of 2 logged, and every alert for that goal was gone for the week.
- **How she can reach it:** a goal's notification offers no Mark Done. But a notification delivered while the task was a checkbox keeps its Mark Done action. She makes the task a goal, then taps Mark Done in Notification Center.
- **Repro:** `reproMarkDoneGoal()`.
- **Cause:** ChecklistStore.swift:2319 checks only `!isCompleted`, then calls `toggleTask` (ChecklistStore.swift:3075). New in 1.3. Fix: return false for goals.
- **Confidence:** medium on how often it happens, high on the behavior.

**6. The pill organizer's refill alert goes silent when it's most needed (a collision).**
- **(a)** A Repeating list with a Sunday 6 PM alert: once the last slot is checked on Sunday morning, the list checks itself off and the 6 PM alert is gone. Repro: `collisionListRefillAlert()`, and live in S3.
- **(b)** Mark Done on the refill notification checks every item. The list "comes back with its checks", so next week's organizer is all checked and done, and no refill alert comes on any later Sunday until Uncheck All. Repro: `collisionMarkDoneRepeatingList()`.
- **The rules colliding:** "a list checks itself off", "a repeating list comes back with its checks", "time alerts: none once done", and Mark Done = the checkbox.
- **What it means for Nadia:** her refill reminder stops exactly when the organizer is empty, and "Mark Done" (she means "refilled") empties it for next week.
- **Options:**
  - Offer Mark Done only on checkboxes, not lists.
  - Let a repeating list's alert come whether or not its items are all checked.
  - Make Mark Done on a list mean Uncheck All.
  - Keep it as is and say so in Help.
- **Confidence:** high. Both behaviors follow the spec's rules.

**7. Day goals alert every day (a collision).**
- **What happens:** with 2 of 2 logged at 7 PM, the 8 PM alert still comes. A goal planned on Mon/Wed/Fri alerts on Tue, Thu, Sat and Sun too.
- **Repro:** `collisionDayGoalAlerts()`.
- **The rules:** `alertsOn`'s "with neither [day nor date], every day until it's done" (Models.swift:989) against Day goals' planned days ("unplanned days faint, 'Today isn't one of its days'").
- **Options:** alert only on planned days, and only while today's amount isn't met; or keep alerting daily.
- **Confidence:** high.

**8. Low confidence: Smart Add with mock model answers.**
- **Goal shape:** when the model's title has already lost the time's digits, the leftovers stay in the name: "Dad's pills AM", "Dad's pills daily at". `TaskTextHints.title(_:withoutTime:)` removes only the whole phrase.
- **List shape:** day and time words stay as items as well as being read into the task's day and time. For example, "Dr. Patel" with items "appointment", "Thursday", "2:30pm", plus day Thu and 14:30.
- **Caveat:** my mock answers split the words naively, so this depends on what Apple Intelligence actually returns. Every typed word was kept in all 96 adds.

### 3. Spec silent (questions)
- Should a late bill (`isPastDue`) with a time still alert after its date? Right now it never does, because of `alertsOn`'s last-day check.
- Is a February reminder for the premium wanted while January's is still pending? Both Jan 19 and Feb 19 are listed: `nextDateHeads` gives the next one after the one already placed.
- Times float with the phone's zone. A 10 AM New York dermatology appointment alerts at 10 AM in L.A. Is that intended?
- A Repeating checkbox with a time and no day: should checking it on Monday silence the rest of the week?
- A saved later week's repeating-list copy follows checks only once synced (when paged to). Search reads saved weeks as stored, so it could show a stale later copy.
- The reminder for "refill lisinopril by friday" says "expires Friday" although it's a deadline.

### 4. Invariants
- **I'd add N2** (in my file): a snooze never lands on the same day within 6 hours of that task's own alert. It caught finding 1.
- **I'd add:** a saved snooze is listed until its moment unless the task it was for is done in that alert's week. That would catch findings 2 and 3.
- **I'd add N1** (in my file): each alert falls on its own day in the phone's zone. It passed.
- **Question:** should invariant 12's "past its last day" apply to snoozes? See finding 4; the spec's snooze rule says otherwise.

### 5. Coverage
**Reached:**
- Time alerts × clock change, Day goals (planned days, a day already met), repeating copies in a saved later week, Move to…, flights, week start, bills after a gap.
- Mark Done × the week on screen, a new week before the app opens, goals, repeating lists, old notifications.
- Snoozes × clock change, a flight, the week's end (one-time and repeating), dated tasks, a long gap.
- Move to… × Undo and rename, saved later copies, a Just this week card (a probe: becomes One-Time, no copy next week, correct).
- Uncheck All × Undo, a saved later week, checked order.
- Checked order × copies. Folding on close × later copies and search's tap. Search × list items.
- Reminder settings × time zones and bills. Holiday ends × time zones and Sunday weeks. Last Week × a gap and a late bill.

**Not reached:** cancel links, the app icon choice, the rating ask actually firing (invariant 16 held at every step, but no ask came), pins or duplicates × Move to…, and the real-clock code paths (`Week.displayTitle`, `handOverMessage`, `TypedDate`'s region for holidays). `snoozeUntil` with another zone's calendar gave the same moment here (24 hours later), so a mismatch would only show around a clock change.

### 6. Tests run
`/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Nadia/project/TasquelTests/PersonaNadiaTests.swift`

| Test | Result |
|---|---|
| `scenario1()` | passes |
| `scenario2()` | fails 1 (finding 1) |
| `scenario3()` | passes |
| `scenario4()` | passes |
| `scenario5()` | fails 1 (finding 2) |
| `typedLines()` | passes |
| `snoozeZoneMismatch()` | passes |
| `probeMoveIntoJustThisWeek()` | passes |
| `reproSnoozeThenFlight()` | fails (finding 1) |
| `reproSnoozeAcrossWeekEnd()` | fails (finding 2) |
| `reproSnoozeRepeatingAcrossWeekEnd()` | fails (finding 3) |
| `reproSnoozePastLastDay()` | fails (finding 4) |
| `reproMarkDoneGoal()` | fails (finding 5) |
| `collisionListRefillAlert()` | fails (finding 6a) |
| `collisionMarkDoneRepeatingList()` | fails, 2 issues (finding 6b) |
| `collisionDayGoalAlerts()` | fails (finding 7) |

Last run: 16 tests, 10 failed with 11 issues. The logs are in `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Nadia/shots/run.log` (grep `NADIA`).
