# Tasquel 1.3 logic test: plan (2026-12-14, run the night of Dec 13)

**Why:** JB, 2026-12-13 night: "After that, update and run the logic test." Since the Dec 13 logic test (07e3f59) the working tree has its fixes (1–10, picks 11–16a) and JB's evening changes, all uncommitted. This run centers on the evening changes, against the Dec 13 features and older rules.

**Build:** `release-1.3` at 07e3f59 plus the uncommitted working tree. Diff given to testers: `changes-since-07e3f59.diff` (app code: the Dec 13 fixes and tonight's changes). Unit suite: 1,087 pass (unit14, after the marks change).

## Features in play (new tonight, H)
- **H1 A day is a date** off Repeating: `setTaskDay` gives a non-Repeating, non-goal task with no date repeat the day's date (this week's, next week's once gone by; `dayDate`), Any clears a date in the week shown; Smart Add / Return / the add row (`placingParsedTask`, `dateIsDay`, `dateWeek` when a typed day's date is before the week shown); saved tasks with a day and no date get one on load and each new day (`giveDaysTheirDates`, from `daySetOn` or today, dayOfWeek dropped when the date is outside the week); mode changes: Repeating → other gives this week's date (even gone by), other → Repeating clears a `dateIsDay` date keeping the day. `setTaskExpiry` clears `dateIsDay`. The 15a give-back (`dayBeforeDate`) is gone.
- **H2 Remind Me Tomorrow past a date** unless Repeating (JB's pick (b)): `snoozeAlert` / `timeAlerts` let a snooze of a One-Time or Carry Over task come the day after its date, from the week's last day too.
- **H3 The Reminder switch** (`remindersOff`): silences the task's own alert, Custom… alert, snoozes and its Date Reminder; copied by `takeExpiry`; Reminder green when anything would notify.
- **H4 Smart Add keeps only typed words in a name** (`onlyTypedWords` in `dropInvented`).
- **H5** Clear Date (rename only); the marks beside a name are text (UI only, out of scope).

**From Dec 13 (G):** G1 missed dates give way, noted while away, Last Week's Bring; G2 Skip on any date that repeats, Skip ahead, Skipped with Bring Back; G3 Every Week and Week Of; G4 the Reminder and Time row; G5 duplicates by date and time, "is due"/"is". Plus the Dec 13 fixes 1–10 and picks 11–16a (now untested by personas). **Older:** carry over, deadlines (`staysUntilDone`), Last Week, week start (O1), time zones and DST, saved later weeks, delete and Undo, Settings ▸ Reminders, search, the Weeks calendar, goals and days tasks (H1 excludes goals).

## Invariants
`checkToday` = 1–27 (`checkEvery`), 28–33 (`checkDec13`) and **new 34–36** (`checkDec14`, `LogicTestDec14Harness.swift`):
- **34. A day is a date off Repeating** (CLAUDE.md, A day is a date): in a week that isn't past, a task not Repeating, not a goal, with no date repeat, that has a day, has a date (not a whole week's) on that weekday.
- **35. Reminders off** (Reminders off, a task at a time): no time alert (own, Custom…, snoozed) for a copy whose reminders are off in its alert's week; no Date Reminder for a date whose copy has them off.
- **36.** `dateIsDay` only with a date.
New steps: `pickDay(_:in:_:)` (the options' Day row → `setTaskDay`), `switchReminders(_:in:on:)` (→ `setRemindersOff`).

**Proof:** fresh; a One-Time day task, its day changed, a time, the switch off (no alerts, no reminders) and on, a week on, relaunch: all pass. Broken on purpose: 34 (date removed), 35 (off with alerts scheduled), 36 (flag, no date): each fails readably. Proof test deleted. Found by the proof: picking a day already gone by sends a One-Time task to next week (H1's rule: expected).

## Suspected collisions (targets)
- **T1** H1 × week-start switch (Sunday weeks): a day's date, `dateIsDay`, `keepDatesAfterWeekShift`, a day task gone by in the shifted week.
- **T2** H1 × Carry Over = deadline (`staysUntilDone` is any date in Carry Over): a Carry Over "Friday" task is now late after Friday, a Date Reminder "is due", Last Week's rows; a weekly-errand user's Carry Over day task.
- **T3** H1 × duplicates: "Invoice Acme Friday" typed twice, once on a date; two weeks' copies; Keep Both.
- **T4** H1 × mode toggles: Repeating ↔ One-Time ↔ Carry Over with a day, with a date, with an Every Week date; `dateIsDay` cleared or kept; a later saved week's copy.
- **T5** H1 × `giveDaysTheirDates` on old data: a task saved with a day and no date in a later saved week, a past week, a carried copy; `daySetOn` in a past week; a goal or days task left alone; IDs and order unchanged.
- **T6** H1 × saved later weeks and sync: a day picked this week on a task whose copy is in next week's saved week; the copy's date.
- **T7** H1 × Skip / Skip This Week / Hide Until: a day task isn't Repeating so has no Skip; Carry Over dated by day past the week.
- **T8** H2 × week's last day × Sunday weeks × time zones; snooze then the task checked, deleted, moved, its date cleared; Repeating still ends.
- **T9** H3 × copies: switch off this week, next week's saved copy, carried copies, a repeat's next one (`nextOne`: does the next date keep it?), Move to…, Undo of a delete; Settings ▸ Reminders off then on; a snooze already scheduled.
- **T10** H4 × names with typos the checker fixes, accents, numbers, a link, a list's items, a model's renamed name; nothing typed lost (`checkKept`).

## Personas and scenarios

| Tester | Persona | Scenarios (targets) |
|---|---|---|
| **Nora** | small-bakery owner, Portland (America/Los_Angeles); Mon Jan 3, 2100 → Feb | N1 her week typed: "invoice acme friday", "order flour tuesday", "deep clean ovens saturday", "pay rent on the 1st", "farmers market every saturday", "call supplier tomorrow", by ✨ and Return, model shapes (H1, H4, T3, T10). N2 changes her mind: days moved, Any, modes toggled, Carry Over day tasks running late (T2, T4, T7). N3 Sunday weeks midway (T1), a saved later week edited (T6). N4 relaunch, old-format data given dates (T5). |
| **Owen** | night-shift paramedic, Phoenix (America/Phoenix, no DST); Thu Mar 4, 2100 → April | O1 meds with times and alerts, shift tasks with days, "Remind Me Tomorrow" on One-Time, Carry Over and Repeating, on the week's last day, across a flight to Denver (H2, T8). O2 Reminder switch on and off across copies, next dates, Move to…, delete and Undo, Settings ▸ Reminders (H3, T9). O3 away a week then back: snoozes and switched-off tasks, Last Week, relaunch. |
| **Priya** | grad student with a part-time job, Boston (America/New_York); Mon Nov 22, 2100 → Jan 2101, DST is over, year end | P1 old habits: a file of tasks saved by the build before tonight (days without dates in this, last and a saved later week, goals, days tasks), loaded (`giveDaysTheirDates`, T5). P2 deadlines by day vs by date, Every Week seminars, Skip and Bring Back (T7, G2, G3 × H1). P3 away over Christmas: day-dated tasks missed, Last Week, carried deadlines, reminders (G1 × H1). P4 January: search, the Weeks calendar's rings for day tasks, relaunch. |

## Baseline
Re-run in the Baseline copy, on tonight's code and harness: the Dec 13 persona files (Amara, Felix, Hana) and `OldRefDec13Repros.swift`, plus the Dec 12 folder's persona files.
