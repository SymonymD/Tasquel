## Hana's logic test: report (2026-12-13)

**Last full run:** 14 tests, 50 issues. 42 of them are invariant 25 with K2's shape, 3 are a harness false failure in `checkKept`, and 5 are my repros failing as intended. The four scenarios, the DST test and the three rent checks raised nothing else.
**Test file:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project/TasquelTests/PersonaHanaTests.swift`. I changed no app code or harness. The log is at `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/shots/run.log`.

### 1. Per scenario

**S1, her life typed (Feb 1 → Feb 14).**
- She adds the Work, Home and Health cards that the starters lack, using `addCategory`.
- Every line is typed through ✨, and through Return where it applies. A separate typing lab runs each line through ✨, Return and the model shapes on fresh phones, so her own cards don't fill up with duplicates.
- Repeats, numbers and first dates are all right:
  - shift: every 3 days from Thu Feb 4
  - night shift: every 4 days from Feb 5
  - union meeting: two a month (n13), Wed Feb 3, named "union meeting Wednesday"
  - "pay rent on the 1st": a monthly bill, Feb 1 (today), Hide Until answered 1 Week Before
  - "pay rent monthly": Mar 1
  - car insurance: every 6 months, Aug 1
  - call mom: Repeating, Sunday
  - "gym 3 days a week" by Return: a days task, 3 a week (`holdsDaysAWeek` works)
- The model shapes (list for the meeting, goal of 8 for "meds at 8am") collapse back to the same tasks.
- Meds 8am and 8pm are not marked Duplicate, and two at 8am are. Rent's reminder says "is due tomorrow"; the union meeting's says "is tomorrow".
- She pays rent and leaves the Feb 4 shift undone. It gives way to the next one, and Last Week says "missed Feb 4".
- Failures:
  - Invariant 25, 8 times: "union meeting above night shift, week of Feb 8". This is K2's shape, but the copies below are Carry Over copies, not Repeating ones (see 4).
  - `checkKept` on "gym 3 days a week": a false failure. "days" and "week" sit in `goalDays`, which `checkKept` doesn't read.
- Surprise: every-3 and every-4-day repeats pile up gone-by rows inside one week (Finding 3).

**S2, shifts traded (Feb 14 → Feb 28).**
- S12: she skips the meeting's Feb 17 date and it moves to Mar 3. She pages to the week of Feb 22 and skips Mar 3, which moves to Mar 17. Skipped lists each skip in its own week, and the reminders follow (Mar 16, Apr 6).
- She gives a shift 7pm with an alert 1 hour before, then skips its Feb 16 date (Confirm). The alert moves to Feb 19 and none comes for Feb 16. She skips Feb 19 by letting the countdown run out.
- Bring Back for Feb 16 was gone after the second skip.
- S3: she leaves Feb 22 unworked. The late copy has no repeat, so `canSkip` is false and there is no Skip on it. She skips the next one (Feb 25), which moves to Feb 28, and the late one still stands.
- No check failed.

**S3, away Mar 1 → Mar 19 over DST.**
- S5: before leaving she skips ahead Mar 3, shown in the week of Mar 1. It is never noted missed, and the line steps over it.
- Noted missed in the week of Mar 15:
  - shift: Mar 6, 9, 12, 15, 18
  - night shift: Mar 5, 9, 13, 17
- March rent is one late row, still dated Mar 1.
- S8: she brings a missed shift from Last Week. It comes with no date and keeps 7pm with its alert. It isn't marked Duplicate here, because the next shift (Mar 21) has its day. It is marked later (Finding 1).
- S9: the unpaid March rent is a late copy with no repeat, so there is no Skip on it. April's row only arrives on Mar 22.
- No check failed.

**S4, back to routine (Mar 19 → Apr 26).**
- Evening Meds on any day with a time: alerts at 8:00 and 20:00 local, CDT. Once she ticks it, no 8pm alert comes again.
- Car insurance: Aug 1, reminders "is due tomorrow" on Jul 31 and Jan 31.
- Day and date checks:
  - Two "Pack gym bag" on Wednesday, one then dated a Friday: the date wins (day 6), and neither is marked Duplicate.
  - Remove Date on an 11:30pm deadline: its day goes, and its single alert becomes every night.
  - A cover shift Saturday 11:45pm with an alert 30 minutes before: the alert is Saturday 11:15pm.
  - A Saturday task dated in a later week: the day is cleared and it carries over.
- She leaves a week of shifts undone.
- Failures: only invariant 25, 34 times ("union meeting above Order scrubs / shift"), K2's shape again.
- In late April the brought shift sits beside the dated shift, both marked Duplicate.

**Meds over the DST night (Mar 10 → 16, app left open):** the 8am, 8pm and "9am sunday" alerts keep their local hour across Mar 14, each on its own day. The Saturday Mar 13 11:45pm shift alerts at 11:15pm. Passed.

**False alarm, now checks:** in S4 I first thought March's unpaid rent vanished. It was my log de-duplication hiding a repeated line. Three checks confirm the rent stays (two from scratch, one replaying her run).

### 2. Findings

**F1. A make-up shift is marked Duplicate beside one shift and not another, depending on how that shift arrived.**
- What happened: a next one placed a week early has no `dayOfWeek`. When its week comes it is carried in still without the day of its date. A next one placed inside its own week has the day.
  - Repro run: of the dated shifts in the week of Feb 22, the Feb 22 one had no day while its date is a Monday. The Duplicate assertion in the same repro didn't fail that run.
  - Visible in Hana's run: the shift brought from Last Week (no day, no date) wasn't marked beside the Mar 21 shift (day 1), but was marked beside the Apr 26 shift (no day).
- Expected: `isDuplicate` says "same day or both none, or one with no day dated on the other's day". The spec says "a day and a date are one choice", meaning a dated task in its date's week has that date's day. Instead the day depends on the route the task took.
- Repro: `Repro: a shift dated in this week has no day when it came in a week early, so Duplicate depends on how it arrived`.
- Cause (guess): `carriedCopy` (ChecklistStore.swift:3463) and the carry-in path don't set `dayOfWeek = dateWeekday(...)` when a dated copy enters its date's week. The placement at :2498 and :2677 sets it only when the date is in the week it is placed into. Probably older than Dec 12; the S8 effect (`bringMissed`) is new.
- A collision? Yes: Duplicates' day rule against a next one's placement a week ahead (Hide Until "a week before").
  - Fill in the day on carry-in: the brought shift is marked Duplicate beside every same-time next shift.
  - Or have `isDuplicate` use `weekdayOfDate` both ways: same result, with no data change.
- Confidence: high. This is store state reached only through `pass` and Smart Add.

**F2. A missed shift brought from Last Week alerts every evening until she checks it off.**
- What happened: `bringMissed` makes the task with no date but keeps `timeOfDay` and its alert. "Any day + a time" means every day until done, so she got 7pm alerts on Feb 20, 21, 23, 24, 25 and 26 beside the real shifts' alerts.
- Repro: `Repro: a missed shift brought from Last Week keeps its 7pm alert as every day until done`.
- Cause: `bringMissed` (ChecklistStore.swift:2449–2465), new since Dec 12 (G1).
- A collision? Yes: Missed dates' Bring ("makes the task here with no date") against the Reminder and Time row ("Any day + a time is every day until done").
  - Drop the time on Bring: one plain make-up task.
  - Or keep the time and give it today's date: one alert.
- Confidence: high.

**F3. Every 3 or 4 days, done day by day: gone-by rows pile up in one week (K1 beyond Every Week).**
- What happened: on Sunday Feb 14 the Work card shows night shift Feb 9 and Feb 13 (both unfinished, "gives way" in this week) beside Feb 17.
- Path dependence: `pass(days: 13)` in one jump leaves only one gone-by row; one day at a time leaves two.
- Repro: `Repro: every 4 days, never done: its gone-by dates' rows pile up beside the next one in the same week (K1 beyond Every Week)`.
- Cause: the same as K1. `givesWayIn` = own week makes each gone-by copy history in its own week, and a period under 7 days puts several in one week. It's new in effect.
- Confidence: high that the rows exist. Whether they are meant to show is a spec call.

**F4. Last Week lists one shift line as several rows, one per late copy.**
- What happened: Feb 4 and Feb 7 come up as two "shift" rows, each "missed …". In April, three shift rows and two night shift rows showed. The spec says Last Week lists missed dates "once, on the task's row".
- Repro: `Repro: Last Week lists one shift line's missed dates as separate rows, one per late copy`.
- Cause: `WeekRollUp.missed` is per late copy. New with G1.
- Confidence: medium. This is a UX call.

**F5 (where the store's clock and the real one disagree). An alert's words give another time than the alert itself.**
- What happened: with the store in Chicago or Honolulu and the simulator in New York, the 8pm Meds alert fires at 20:00 store-local but its body says "9:00 PM" or "1:00 AM". The 7pm shift alert says "at 8:00 PM", and the 11:45pm cover shift says "at 12:45 AM".
- Repro: `Repro (store clock vs real zone): an 8pm alert's words say another time when the phone's zone isn't the store's`.
- Cause: `TaskTime.text` / `alertBody` read the real `TimeZone`. This is a listed seam.
- Confidence: on a device the two zones normally agree, so this is low risk unless the store's calendar and `TimeZone.current` can drift apart, for example after flying with the app open.

**Suspected collisions:**
- **S3:** did not happen. The late copy has no Skip, skipping the next works, and the invariants held.
- **S5:** did not happen. A date skipped ahead is never noted missed.
- **S8:** happened, as F1 (Duplicate depends on the day) and F2 (daily alerts).
- **S9:** did not happen as a bug. An owed bill can't be skipped: the late row has no repeat. Only the next month's row can be skipped once it arrives.
- **S12:** did not happen. The sooner date skipped moves to the later one, and the reminders follow.

### 3. Spec silent (questions)
- After skipping two dates of the same line, the first skip's Bring Back disappears ("the task as the skip left it"). Should she be able to bring back the first one?
- "meds at 8pm" becomes a Carry Over task, so once she ticks it no 8pm alert ever comes again. Should a daily pill typed with a time be Repeating?
- Remove Date on a task with a time turns one alert into one every night ("Any day + a time"). Is that wanted for a deadline?
- An untimed "Meds" beside Meds 8am and 8pm marks all three Duplicate, since no time counts as matching any time. Is that intended?
- "pay rent monthly" typed on the 1st starts Mar 1, while "on the 1st" starts today (Feb 1). Should they match?
- The union meeting is named "union meeting Wednesday": the weekday stays in the name.

### 4. Invariants
- **Add:** a task that isn't Repeating, dated on a day (not a whole week) and in its date's week, has its date's weekday as its day. That catches F1.
- **25 (K2's scope):** the K2 shape also hits Carry Over copies and carry-over deadlines dated later, such as "Order scrubs", not only Repeating copies. All 42 failures are a next one placed first into a later week before it was saved. Widen K2's note.
- **`checkKept`:** it should read `goalDays` ("3 days a week" on a days task). It's a false failure today.
- **28b:** it only looks at copies dated before the week, so F3's in-week pile-up passes.

### 5. Coverage
- **Reached:**
  - G1 × G2: Skip beside a late copy, a date skipped ahead while away
  - G1 × bills: an owed bill and its Skip
  - G1 × G5: a brought task and Duplicate
  - G1 × G4: a brought task's alert
  - G2 × alerts and reminders (they follow the skipped date)
  - G2 × two a month (S12)
  - G2 × saved later week (skipping from the week of Feb 22)
  - G5 × Return (holdsDaysAWeek) and the model shapes
  - G4 × DST, done days
  - day × date, date × time, Remove Date × time, a late-night alert, a later-week date × day
  - relaunch at the end of every scenario
- **Not reached:**
  - G3 Every Week and Week Of (no Repeating task given a date)
  - Sunday weeks
  - `fly(to:)`
  - Bring Back of a skip that moved into a later week
  - the Weeks calendar beyond invariant 27
  - search

### 6. Test file
`/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project/TasquelTests/PersonaHanaTests.swift`, suite `PersonaHanaTests`:
- 4 scenarios, the typing lab, Meds over DST
- 3 "Check (no bug)" rent tests
- 5 repros: F1–F4, plus the zone repro for F5

Last full run: 14 tests, 50 issues (42 are invariant 25 with K2's shape, 3 are `checkKept` on gym, 5 are the repros).
