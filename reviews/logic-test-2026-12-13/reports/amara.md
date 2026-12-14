## Amara (freelance bookkeeper, Atlanta): logic test report, 2026-12-13

**Last full run:** 12 tests (4 scenarios, 1 lines test, 7 repros). All 12 ran. 36 issues recorded. Only scenario 2 passes clean.

**Test file:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project/TasquelTests/PersonaAmaraTests.swift`. The helpers are in my own class, `AmaraLife`; nothing in the harness was changed. Run log: `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/shots/run.log`. The `AMARA DUMP/ALERTS/REMINDERS/CALENDAR/ROLLUP` lines in it show each week's state.

### 1. Per scenario

**S1: her clients typed, Nov 30 → Dec 7.** She added the cards Clients, Taxes and Admin, then typed all nine lines. A separate `lines()` test runs each line through ✨ and through Return, plus the model shapes.
- What each line became:
  - Invoices: two a month (#13), first date Dec 7, named "client invoices Monday" (the spec's rule that the weekday stays in the name).
  - "Every 14 days": Every 2 Weeks from Dec 14. The spec reads it so.
  - Domain: Every Year, Feb 3, 2100.
  - Bank rec: monthly from Dec 5.
  - "Client calls 3 days a week" by Return: a days task with `goalDays` 3 (G5 works).
  - "Pay quarterly estimated taxes": a plain Carry Over. The spec only reads "quarterly" at the end of the words. She then set Every 3 Months from Jan 15 in the calendar.
  - "Invoice acme 2 weeks from friday": parser bug (F4).
- Laptop backup, Carry Over plus Every Week (S7): one row each week, the reminder says "is tomorrow", it gives way properly.
- Duplicates: the bank rec typed twice on the same date is marked Duplicate. Acme on Dec 4 vs Dec 18 is not.
- Failures:
  - S1.10: F4.
  - S1.13: invariant 4 on the bank rec typed twice (F7).
  - S1.7 and S1.9: `checkKept` on "every week" and "days a week". These are false failures in the harness (section 4).

**S2: holiday skips planned, Dec 7 → Dec 18. Passes clean.**
- Skipped ahead with `skipAhead`: invoices Dec 21, laptop Dec 25 and Jan 1, payroll Dec 28.
- Laptop Jan 1: Bring Back worked (the next one shown ahead was Jan 1 again), then she skipped it again.
- Taxes (a bill, S9): skipped on its row in the saved week of Jan 4. It moved to Apr 15, and its reminders moved to Apr 14 / Jul 14 ("is due").
- Skipped lists were correct in each week. No reminder came for any skipped date.

**S3: away Dec 18 → Jan 11.**
- Last Week covered Dec 14 → Jan 4.
- Never noted as missed: any of the skipped dates.
- Noted while away: laptop Jan 8, shown as a NOTED row. Bring made it with no date beside Jan 15, and it was not marked Duplicate (S8 didn't happen).
- Jan 4 invoices: the copy was placed before she left. It gave way to Jan 18 and shows as "missed [Jan 4] · back Jan 18".
- Bank rec Jan 5 (a bill): one late row.
- Payroll: one row on Jan 11.
- Reminders: "is due" only for bills and the one-off 1099s deadline.
- **Failure S3.8:** Bring on the Jan 4 invoices row did nothing (F1).

**S4: days, dates and times, Jan 11 → Feb 25.** What worked:
- "Call acme Monday" dated Thu Jan 14: its day becomes Thursday.
- "Review contracts Wednesday" dated Jan 27: moves to the week of Jan 25.
- Remove Date on "file receipts friday 3pm": keeps Friday and 3 PM.
- Client calls at 2 PM with no planned days: alerts every day (G4).
- Bright Co calls on Jan 21 at 10 and 3: not duplicates. A second one at 10: Duplicate.
- E-file at 11:30 PM Feb 1 with its alert the day before: fires Jan 31 at 11:30 PM (`day` is the task's day, the alert's time is right).
- Payroll at 10 AM, alert 30 min before, then Jan 25 skipped:
  - no alert or reminder for Jan 25;
  - an alert for Feb 8;
  - Feb 8 missed: no alert for the late copy, and it gave way when the Feb 22 one arrived;
  - while it had its own alert, no Settings reminder came.
- Calendar rings and chips were correct (three Clients chips on Jan 21, no ring on the skipped Jan 25).

Failures:
- **S4.10:** Day row on the Every Week task (F2).
- **Team sync noted missed:** Jan 28 was noted missed while the app wasn't opened (F3).
- **S4.22:** reminder wording when the store's zone isn't the simulator's (F6).
- **Invariant 25 (order) from Jan 25:** K2-like.

Surprises with no failing check:
- A missed Every Year date (the domain, Feb 3) stays late for 11 months, until Jan 3, 2101.
- The Bright Co call at 3 PM, a meeting, carries over late forever as a "by then" deadline, because it was added with no mode.

### 2. Findings

**F1. Bring on a missed date that gave way does nothing, and says nothing.**
- Last Week shows "client invoices · missed Jan 4 · back Jan 18". She taps Bring and nothing happens; VoiceOver even announces "is in this week, carrying over".
- Expected: Missed dates says these rows are in Left Behind, and Last Week's Bring brings a task into this week carrying over.
- Got: `bringIntoCurrentWeek` returns nil with "“client invoices Monday” is already here". The one rule for copies counts the line's Jan 18 next one as this task's copy. `LastWeekSheet.bring` (LastWeekSheet.swift:444) then sets `addedElsewhere = nil`, so the "Already in this week" pop-up never shows.
- Repro: "Repro: Last Week's Bring on a date that gave way (“missed Jan 4 · next Jan 18”) brings nothing, and its “already here” is swallowed".
- Cause: ChecklistStore.swift around 4700 (`weeks[cw].copy(of:comingAs:card:from:lines:)`) together with LastWeekSheet.swift:444. **New since Dec 12** (G1: `givesWayIn`, `WeekRollUp.missed`).
- **A collision:**
  - Rule A, Missed dates: a given-way date is a Left Behind row with Bring.
  - Rule B: only one copy of a line per week.
  - Option (a): Bring makes a dateless late copy, as `bringMissed` does for NOTED rows. She gets her late invoice row beside Jan 18.
  - Option (b): hide Bring on such rows. She has to retype the task.
- Sure: high. The UI's own calls, same result in the 4-step repro.

**F2. The options' Day row on a Repeating task on Every Week gives a day its date isn't on.**
- Team sync on Every Week from Thu Jan 14. She picks Tuesday in the Day row: it now says Tue with a Thursday date, here and in every later week.
- Expected: Every Week says "the date's weekday becomes its day" (invariant 31).
- Got: day 3 with date Jan 14 (a 5).
- Repro: "Repro: the options' Day row on a Repeating task on Every Week gives it a day its date isn't on (Tue beside Thu, Jan 14)".
- Cause: `setTaskDay` (ChecklistStore.swift:1752) sets `dayOfWeek` and leaves `expiresOn` and the repeat alone. **New since Dec 12** (G3).
- **A collision:**
  - Rule A, Every Week: the day is the date's weekday.
  - Rule B: the Day row sets any day.
  - Option (a): the Day row moves the date to that weekday this week. "Every Tuesday" is what she means.
  - Option (b): the Day row is locked or hidden while the task is on Every Week.
- Sure: high.

**F3. A Repeating task on Every Week has its dates noted missed.**
- Team sync, not opened for 3 weeks. Last Week lists "missed Jan 21, Jan 28" for a weekly meeting.
- Expected: Missed dates says "Not for weekly Repeating tasks, which have no date".
- Got: `missedDates` holds them. In S4 it noted Jan 28 after 11 days unopened.
- Repro: "Repro: a Repeating task on Every Week has its dates noted missed while the app wasn't opened (spec: not for weekly Repeating tasks)".
- Cause: `noteMissed`. Every Week gave weekly Repeating tasks a date. **New** (G1 × G3).
- **A collision:**
  - Rule A, noting: any repeat with a date gets noted.
  - Rule B: weekly Repeating tasks are never noted.
  - Option (a): skip Every Week Repeating tasks when noting, as plain weekly ones are skipped.
  - Option (b): keep noting them and fix the spec line.
- Sure: high on the behaviour. Whether it's wrong is the owner's call.

**F4. "invoice acme 2 weeks from friday" becomes "Invoice acme 2 weeks from", One-Time, on this Friday (Dec 4).**
- Expected: Fri Dec 18, named "Invoice acme".
- Got: the words left in the name, and a date two weeks early.
- Repro: "Repro: “invoice acme 2 weeks from friday” is named “Invoice acme 2 weeks from” and lands on this Friday".
- Cause: a parser gap in `RelativeDate`; the bare-day rule takes "friday". Probably old, not in the diff.
- Sure: high.

**F5. The model's list of the parts gives an empty list.**
- For "client invoices 1st and 3rd monday", a model answer of the list "Client invoices" with items ["1st", "3rd monday"] gives a list "Client invoices Monday" with no items.
- Expected: a checkbox, which is what the plain shape gives.
- Repro: "Repro: the model's list of the parts for “client invoices 1st and 3rd monday” becomes a list with no items".
- Cause: `dropInvented` drops both items but keeps `.list`. Old. Sure: medium (it replays the harness's copy of the pipeline).

**F6. Reminder wording follows the phone's real zone, not the store's.**
- With the store's zone in Tokyo and the simulator in New York, all 12 reminders name the day before their date ("due Thursday, February 18" for Fri Feb 19).
- Repro: "Repro: a reminder's words name the day before its date when the store's zone is ahead of the phone's (real-zone formatting)".
- Cause: `expiryReminders`' `lastDate.formatted(...)` has no time zone (ChecklistStore.swift around 2905). On a real phone the store's calendar is `.current`, so this is low and seam-only.

**F7. The same repeat typed twice.**
- Two bank recs on the same date are marked Duplicate, as the spec says.
- But invariant 4 fails: two tasks share one line, and only one comes back. A week on, there are two identical late rows.
- Repro: "Repro: a date that repeats typed twice in one card: two tasks share one line (invariant 4), marked Duplicate". Low.

**K2-like (invariant 25).** "client invoices Monday" goes above "Client calls" in the week of Jan 25, and above "renew domain" in the week of Feb 8, but sits below them the week before. A next one placed into a later week goes first there. In the week of Jan 25 the week was already saved and the Repeating copy was already in it, so the "not yet saved" in K2's wording is too narrow. Same root; no separate repro.

### 3. Spec silent (questions)
- Every Year (not a bill) missed: should it stay late about 11 months until its next one comes back?
- A dated task with a time, added with no mode (a meeting), carries over late forever. Intended?
- "pay quarterly estimated taxes" isn't read, while "hood cleaning quarterly" is. Should "quarterly" be read anywhere in the words?
- Two unpaid months of a bill show as two late rows (Jan 5 and Feb 5). Is "one row" per date or per line?
- Should an empty list become a checkbox?

### 4. Invariants and harness
- `checkKept` gives false failures: "week" isn't in `repeatWords`, so "every week" on a Repeating task and "days a week" on a days task count as lost.
- The S2.1 failure of invariant 19 in my first run was the known one (a copy given a new repeat).
- I'd add three checks:
  - every row with Bring in Left Behind brings something (F1);
  - a task's day equals its date's weekday whenever both are in the same week (catches F2 beyond Every Week);
  - `missedDates` holds no weekly Repeating line (F3).

### 5. Coverage
**Pairs reached:** G1×G2, G1×bills, G1×G3, G1×G5 (Bring vs Duplicate), G2×L2, G2×bills, G2×N3 (a skipped timed date's alerts), G3×day row, G3×Carry Over, G4 any day + time, G5 by date and time, G5 Return days-a-week, the reminders' "is due"/"is", F1 two a month after a gap, F7 calendar, O8 saved later weeks, O7 a time zone (store only).

**Suspected collisions:**
- S5: did not happen. Skipped dates were never noted; unskipped ones were.
- S7: did not happen. Gives way weekly, one row, "is tomorrow".
- S9: did not happen. The skip moved the bill and its reminders.
- S12: the dates worked, but Bring on the given-way one failed (F1).
- S8: not Duplicate.

**Not reached:** Sunday weeks, DST, a delete's Undo, Skip's countdown left to run out, Bring Back after its date had gone by, the Every Week question's Week Of answer, search.

The store never went online; no step needed the network.
