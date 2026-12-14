## Nora's logic test report (2026-12-14 run, on the night of Dec 13)

**Setup note:** the brief's clock, `TestClock(2100, 1, 3, …)`, falls on a **Sunday**, not a Monday. Jan 19, 2100 is a Tuesday. I kept the brief's date, so Nora plans on Sunday, the last day of the Monday week of Dec 28. That means every day she typed had already gone by, so each day task went into next week. I switched to Sunday weeks on Wed Jan 20.

**Last full run:** 9 tests (4 scenarios and 5 repros), 8 issues. One issue is in Scenario 1: the H4 `checkKept` on a side phone. The other 7 are in the repros. Scenarios 2–4 pass every invariant, 1–36, at every step and on every relaunch.

### 1. Per scenario

**S1: Her week typed (Jan 3 → Jan 4).**
- She typed six lines with ✨, and each line again with Return on a fresh phone at the same moment. Return and ✨ gave the same task every time.
- "invoice acme friday", "order flour tuesday", "deep clean ovens saturday" and "call supplier tomorrow" all became **One-Time** (a day typed is One-Time, as the spec says).
  - They are dated Jan 8, 5, 9 and 4, each with `dateIsDay`, and went into the week of Jan 4.
  - "pay rent on the 1st" became Carry Over, Feb 1, Every Month. "farmers market every saturday" became Repeating, Saturday, no date.
- "Invoice Acme Fri" typed again is marked ⧉ Duplicate with the first one. "invoice acme jan 14" stays Carry Over in this week, is not a duplicate, and its copy in the week of Jan 11 gets Thursday.
- The Weeks calendar rings Jan 4, 5, 8 and 9 (two chips on the 8th). Date Reminders read "is tomorrow" for the One-Time tasks and "is due tomorrow" for the deadlines.
- Model shapes:
  - "Invoice for Acme Corp" became "Invoice Acme" (H4 worked).
  - "Saturday market visit" became **"Saturday market"**, which loses "farmers" (finding F3).
- Failed: only that `checkKept` (S1 line 134). Everything else passed.

**S2: She changes her mind (Jan 5 → Jan 16).** All checks passed.
- One-Time flour given Monday (already gone) moved to Jan 11 in next week. Any there cleared its date and day.
- Ovens made Carry Over: its reminder became "is due tomorrow". It was late on Sunday Jan 10 and carried into Jan 11's week, late. Last Week listed it as carried.
- Invoice mode toggles behaved as the spec says:
  - Carry Over → Repeating: date cleared, day kept.
  - → One-Time: back to Jan 8, `dateIsDay`.
  - → Repeating: cleared again.
- The typed Jan 14 date made Repeating kept its date.
- The Day row on the Every Week market moved its date to Sunday Jan 17.
- Clear Date on a day task removed the day too.
- Rent's reminders switched off stayed off on its copies and on the next month's copy.
- Surprise: the carried ovens copy keeps "Sat" with last week's date (finding F2).

**S3: Sunday weeks midway (Jan 17 → Feb 6).** All invariants passed, relaunch included.
- Next week was saved, and staff given Thursday there became Jan 28.
- Count register given Fri Jan 22: its copy left next week's saved week. That is the existing deadline rule (the copy comes back once the date passes), not a bug.
- The Repeating invoice given Thursday: next week's saved copy took Thursday.
- The switch: "Restock sugar" (Sun Jan 24) moved to the week after, with its note. "Mop floors" Tue Jan 19 reads late, which is correct. Card order was unchanged.
- Surprise: the Every Week Sunday farmers market read "Sun · late" from Monday every week, and later showed up in Left Behind (finding F1).

**S4: Old data and the long run (Feb 7 → Feb 27).** All invariants passed.
- I wrote day-without-date tasks straight into this week (One-Time Tue; Carry Over Mon with `daySetOn` in a past week) and into the next saved week (Carry Over Thu). This is a path no control takes today, and the test's name says so.
- After a relaunch each got its date (Feb 9, Feb 8, Feb 18) with `dateIsDay`. A goal given a day and a Days task were left alone.
- Then three weeks of normal use with two Last Weeks.
- Surprises:
  - "valentines cookies order friday" became Valentine's Day, Sun Feb 14, Carry Over (finding F4).
  - Last Week Feb 14 listed "Farmers market" as Left Behind (F1).

### 2. Findings

**F1. An Every Week task on the week's first day reads late all week and is listed as left behind.**
- **What Nora sees:** her Sunday farmers market says "Sun · late" from Monday on, even though next Sunday hasn't come. Next week's Last Week lists it as Left Behind.
- **Expected:** pick 13a says an Every Week Repeating task's dates "aren't noted missed or left behind".
- **Got:** the week's only row is dated next week (Jan 11 in Monday weeks, for a Monday task), with its day → late. Last Week shows "Staff meeting 2100-01-04", `notedMissed: true`.
- **Not tied to Sunday weeks:** it happens in plain Monday weeks with a Monday task.
- **Repros:** "Repro: Every Week on the week's first day reads late and is left behind" and "Repro: Every Week on Sunday in Sunday weeks reads late from Monday".
- **Likely cause:** the Left Behind part is the pick-16a block in `removeExpiredTasks`, ChecklistStore.swift:2074. Its guard `!task.isEveryWeekRepeating` checks the gone-by copy, which has already lost its repeat, so it gets noted missed. That code is new in the diff. The "late" part is the next one placed into its own week, the same mechanism as K1. K1 says "shows twice"; since 16a it shows once, but late.
- **Collision:** Every Week (G3) × pick 16a ("one row a repeat"). Option (a): the week keeps the gone-by date's copy, done or not. Option (b): the next one shows ahead, without "late".
- **Confidence:** high that it's the app.

**F2. A carried deadline keeps its day while holding last week's date.**
- **What Nora sees:** "deep clean ovens saturday", made Carry Over and not done, carries into Jan 11's week with day Saturday (Jan 16) and date Jan 9. On Jan 16 the row's day reads "Today".
- **Expected:** "A day and a date are one choice". `giveDaysTheirDates` drops a day whose date is outside the week (ChecklistStore.swift:2112).
- **Got:** rollover and sync keep the day. `carriedCopy` copies `dayOfWeek`, and `withItsDatesDay` (line 3686, called at line 1617 and in sync) only ever adds a day. The same thing shows on "count register drawer" and rent's late copy for weeks.
- **Repro:** "Repro: a carried day deadline keeps its day with last week's date".
- **New tonight?** Yes in effect: before H1, a Carry Over Saturday task had no date, so each week's Saturday was its own.
- **Collision:** H1 × Carry Over deadline (T2). Option (a): drop the day when the date is before the week (the rule `giveDaysTheirDates` already uses). Option (b): keep it as "the day it was due".
- **Confidence:** medium. Invariant 34 passes because the weekday matches.

**F3. A model's renamed name still loses a word she typed (H4).**
- **What Nora sees:** "farmers market every saturday", answered by the model as "Saturday market visit", is named "Saturday market". "farmers" is gone and the day word stays in the name. The plain answer gives "Farmers market".
- **Expected:** H4 drops invented words, which works ("visit" goes). `checkKept`'s rule is that every typed word is kept.
- **Repro:** "Repro: a renaming model's name keeps a day word and loses a typed word".
- **Likely cause:** `onlyTypedWords` (ParsedTask.swift:948, called at line 774) only removes words. It doesn't restore typed words or take out the weekday that became the day.
- **Confidence:** medium. The brief lists "checkKept on a model's renamed name" as a known false-failure type, but this is exactly what H4 is meant to fix.

**F4. A holiday in the words beats a typed day (spec silent).**
- **What Nora sees:** "valentines cookies order friday", typed Wed Feb 10, becomes Carry Over, Sun Feb 14 (Valentine's Day). Friday is dropped without a word.
- **Repro:** "Repro: a holiday in the words wins over a typed day".
- **New tonight?** No: the code before H1 picks the same date. It matters more now that a day is a date.

### 3. Spec silent
- Two dates in one line (a holiday and a weekday): which one wins, and should the other be offered?
- Should a carried deadline's day show as "Today" on its weekday in later weeks (F2)?
- A deadline copy leaves a saved later week as soon as it gets a date this week, and comes back only once the date passes. Is that intended?
- The rule "from the day it was set, `daySetOn`" in `giveDaysTheirDates` is only used for `expirySetOn`. The date always comes from the first non-past week the task is in.

### 4. Invariants
- **Add (34b):** a non-Repeating task whose date is outside its week has no day. It would have caught F2.
- **Add:** Last Week never lists an Every Week Repeating line, or a gone-by copy of one, as Left Behind. It would have caught F1.
- I didn't find any of the existing invariants wrong.

### 5. Coverage
- **Reached, no bug:**
  - T3: duplicates by date and by a week on.
  - T4: mode toggles with a day, a typed date and an Every Week date.
  - T6: Repeating and Carry Over copies in a saved week.
  - T5: old data in this week and in a later saved week, a goal and a Days task.
  - T1: the switch moved a day task out with its note, `dateIsDay` held, order held.
  - T9: partly, via rent's next one and its copies.
  - H5: Clear Date.
- **Reached, with findings:** T2 (F2), T10/H4 (F3), and Every Week × 16a (F1).
- **Not reached:** T7 (Skip / Hide Until on day tasks), T8 / H2 (snoozes), and T9's Move to…, Undo and Settings ▸ Reminders. Those belong to Owen's and Priya's briefs.

### 6. Test file
`/Volumes/T7/Scratch/logic-test-2026-12-14/Nora/project/TasquelTests/PersonaNoraTests.swift`. The log is `/Volumes/T7/Scratch/logic-test-2026-12-14/Nora/shots/run.log`.

Last run: "Test run with 9 tests", 8 issues: 1 in Scenario 1 (F3's `checkKept`) and 7 across the 5 repros. I changed no app or harness code.
