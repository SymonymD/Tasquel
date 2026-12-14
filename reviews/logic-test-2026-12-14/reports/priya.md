## Priya (logic test 2026-12-14): report

I added tests only and changed no app code. I used my own project copy and simulator. Nothing went online.

### 1. Per scenario

**S1, old data, Nov 22 → 23 (T5).** I built the phone with the add row (School/Library/Home/Health cards; "run 15 km" and "gym tue thu" by ✨ became a Week goal and a Repeating Day goal). Next week was saved by adding "Draft lit review" there. Then I wrote the pre-tonight shape straight into `store.weeks` and saved, a path no control takes:
- days with no dates on "Read ch. 4" (Carry Over, Wed, `daySetOn` Nov 20), "Lab report" (One-Time, Fri) and next week's "Draft lit review" (Mon);
- next week's carried copy of Read ch. 4, with the same day;
- a past week of Nov 15 holding "TA office hours" (One-Time, Thu).

After `relaunch()`, checked by hand:
- **Dated correctly:** Read ch. 4 → Wed Nov 24 (`expirySetOn` Nov 20, `dateIsDay`); Lab report → Fri Nov 26; Draft lit review → Mon Nov 29 with its day.
- **Left alone:** both goals (no dates) and last week's TA office hours (still day only).
- **IDs and order:** unchanged in this week and the past week.
- **Next week's saved copy of Read ch. 4 is deleted on load** (failed at S1 step 1, my hand checks). See F3.
- `pass(days: 1)` changed nothing more. No harness invariant failed.

**S2, deadlines and seminars, Nov 28 → Dec 17 (T7, G2, G3, T4).** It passes. What happened:
- On Sunday Nov 28, "paper 1 due friday" typed twice (✨, then Return) gave two Carry Over deadlines for Fri Dec 3. They stay in this week and are marked Duplicate next week; I deleted one.
- "seminar every tuesday 2pm" → Repeating, then `setEveryWeek` Nov 30. Also added "submit grades by dec 15", "pay rent on the 1st" (a bill) and "return books wednesday".
- "Email advisor" through the modes: Thu → Repeating (date cleared, day kept) → Carry Over (Thu Dec 2 again) → One-Time. All as the spec says.
- Return books past Wednesday: late (overdue), carried with its Dec 1 date. It has no Skip (`canSkip` false, no date repeat).
- Seminar: Skip on Dec 7 then Bring Back worked. Day row → Thursday moved the Every Week date to Dec 9, and its alert followed.
- Search found the day task. The Weeks calendar rang Dec 1, 2 and 3 for day tasks.
- **Surprises (no check failed):**
  - The seminar's Nov 30 date was in Last Week's Left Behind on Dec 6, "missed Nov 30" (F2).
  - "return books wednesday" came in One-Time in a carry-over card; I made it Carry Over by hand.
  - "paper 1 due friday" isn't marked `dateIsDay` (F5).

**S3, holidays, Dec 18 → Jan 4 (G1 × H1).**
- Before leaving, from next week's page: "Wrap presents" (One-Time, Thu Dec 23) and "Grade finals" (Carry Over, Wed Dec 22). Typed: "call grandma monday" and "buy gifts friday".
- Date Reminders said "is tomorrow" for the One-Time ones and "is due tomorrow" for Grade finals. Correct.
- `pass` 17 days. Last Week covered Dec 13–20:
  - Buy gifts, Call grandma and Wrap presents: Left Behind, "ran out". Expected.
  - Grade finals: carried, late. Submit grades and rent: carried, late.
  - The seminar's Dec 16 date was in Left Behind again (F2).
- Bring on Wrap presents: it came as Carry Over with no date and no day, **but still marked `dateIsDay`**. Invariant 36 failed at S3 step 4 (F1).
- Reminders after returning: only rent's.

**S4, January, Jan 4 → 25.**
- On Sunday Jan 9, "meet advisor monday" went to the week of Jan 10 and the screen stayed. Correct.
- Any on it in that later week cleared its date and day; it stays there, dateless. Correct.
- Every failure in S4 (10, at steps 1–5 and after the relaunch) is F1's brought "Wrap presents" being carried week to week with `dateIsDay` and no date. It survives the relaunch.

### 2. Findings

**F1. A day task brought back from Last Week stays marked "dated by its day" with no date.**
- **What she sees:** nothing yet. The flag sits on the task and on every copy carried after it.
- **Expected:** `dateIsDay` only with a date (invariant 36). Got `dateIsDay` true with no date.
- **Repro:** "Repro: Last Week's Bring on a ran-out day task keeps dateIsDay with no date (inv 36)".
- **Cause:** `bringIntoCurrentWeek` (ChecklistStore.swift ~4973–4977) clears `expiresOn` and `dayOfWeek` when the date went by, but not `dateIsDay`. The copy is made by `carriedCopy` → `takeExpiry`, which copies the flag (new tonight). New tonight.
- **Collision?** Mild: pick 14a's "brought without its date" × H1's flag. Harmless today: the mode-change code also requires a date.
- **Sure:** high.

**F2. An Every Week seminar's missed date shows in Last Week's Left Behind when the app was opened after the date but before the new week.**
- **What she sees:** "Seminar · missed Nov 30" with Bring, every week she opens the app between Tuesday and the new week.
- **Expected:** pick 13a says "an Every Week Repeating task's dates aren't noted missed or left behind". Got a Left Behind row, `notedMissed`, `missed [Nov 30]`.
- **Repros:** "Repro: an Every Week seminar's gone-by date is in Last Week's Left Behind (pick 13a says not)" fails (opened Thursday, then Monday). The control "Repro: the same, never opened between" passes.
- **Cause (a guess):** once the next one is placed, the gone-by copy loses its repeat (`placeNextDates`), so the `!task.isEveryWeekRepeating` guards (ChecklistStore.swift 2074; 2518) no longer see an Every Week task. `comesEveryWeek` in WeekOverview.swift ~351 handles that case, but the noted-missed path doesn't use it.
- **New?** It's in the Dec 13 fixes in the diff, which no persona had run yet. It may share a root with K1 (the gone-by copy staying in the week). I report it because the effect, a Last Week row, is not K1's.
- **Collision:** pick 16a ("noted missed there for Last Week") × pick 13a (Every Week never noted).
- **Sure:** fairly. I didn't find which `noteMissed` call notes it.

**F3. Next week's saved copy of a Carry Over task disappears when the task gets a day's date, and with it any name of its own.**
- **What she sees:**
  - On loading her old data, Read ch. 4 is no longer in next week's saved week.
  - If she had renamed that copy ("Read ch. 4 + notes p. 30"), the name is gone for good: on Nov 29 a fresh copy comes back as "Read ch. 4", new ID, link to the saved copy lost.
  - The same happens tonight when she picks Wednesday in the Day row.
- **Expected:** `giveDaysTheirDates` says "the same date for its copies after", which implies the copies stay. Got a deadline still ahead of today being "gone from later weeks past it" (`isExpired`). That deletes the saved copy, user's name included.
- **Repros:**
  - "Repro: old data (written as a pre-tonight build saved it): next week's saved copy of a Carry Over day task, renamed there, is deleted on load";
  - "Repro: Wednesday picked this week (a day is a date) on a Carry Over task loses next week's copy's own name";
  - "Reference (pre-tonight path, also fails)": the same with the date picked directly, so this is the old behavior.
- **Cause:** `ChecklistTask.isExpired` (Models.swift ~1401) through `removeExpiredTasks`. The name isn't kept in `ownNames` for this kind of leaving.
- **New?** It existed for dates. Tonight H1 extends it to every day picked on a Carry Over task, and to old data on load.
- **Collision:** H1 (a day is a deadline) × deadlines leaving later weeks × a copy's own name. The options:
  - (a) keep a copy that has its own name or edits;
  - (b) note its name in `ownNames` so it comes back with the task;
  - (c) accept the loss.
- **Sure:** high.

**F4. A carried deadline keeps its weekday as a day in weeks after its date.**
- **What she sees:** Return books, Carry Over, Wed Dec 1, unfinished. In the week of Dec 6 it still has day Wed, so `dueDay` is Wed Dec 8 and the week overview's Dates lists it there, while it's also late for Dec 1. Read ch. 4 (Nov 24) still shows Wed every week through January.
- **Expected:** "A day and a date are one choice for a one-time or carry-over task". Tonight's own `giveDaysTheirDates` drops the day when the date is outside the week, and that's what happened to next week's loaded copy in S1. Rollover keeps the day, so the two paths disagree.
- **Repro:** "Repro: a carried deadline from a day keeps its weekday as a day in weeks after its date (a loaded copy loses it)".
- **Cause:** `carriedCopy` → `takeExpiry` copies `dayOfWeek`. `withItsDatesDay` (ChecklistStore.swift 3686) only adds a day and never takes one away.
- **New?** Yes in effect: before tonight a Carry Over day task had no date.
- **Collision:** H1 × carry-over rollover. Options: (a) drop the day outside the date's week, as load does (one rule); (b) keep the weekday as a nudge.
- **Sure:** high on the data; medium on what the row shows.

**F5. "paper 1 due friday" and "paper 2 friday" are both Fri Dec 3, but only the second counts as a day's date.**
- **What she sees:** made Repeating, paper 2 drops its date and keeps Friday; paper 1 keeps Dec 3 as a Repeating task with a date.
- **Expected:** "Smart Add, Return and the add row the same … marked `dateIsDay`". When the parser finds the weekday as a date ("due friday"), `placingParsedTask` skips the H1 branch, because `lastDay` is already set.
- **Repro:** "Repro: “paper due friday” isn't a day's date (dateIsDay) but “paper friday” is: Repeating keeps one date, clears the other".
- **Cause:** ParsedTask.swift ~179 (`parsed.lastDay == nil` guard). New tonight.
- **Collision:** the deadline phrasing × H1's mode-change rule.
- **Sure:** high on the behavior. The spec may intend a deadline to keep its date.

### 3. Spec silent
- A weekly Carry Over errand ("Read ch. 4" on Wednesdays) is now a deadline that stays late with a November date into January. Before, it came round each Wednesday, not late. Intended for weekly errands? (T2)
- "return books wednesday" typed in a carry-over card came in One-Time. Which word sets that?
- Should Bring of a ran-out day task keep its weekday? It comes with neither day nor date.
- Is a copy's own name or edit in a later week meant to survive its source becoming a deadline? (F3)

### 4. Invariants
- **Add: Every Week is never left behind.** No Every Week Repeating line (or its gone-by copy) appears in Last Week's Left Behind or `missedDates` (pick 13a). Nothing checks this now.
- **Tighten 34:** a non-Repeating, non-goal task with a day should have its date inside that week, not just on the same weekday. As written, 34 passes F4's state.
- **Add: copies with their own names don't vanish.** A copy renamed or edited in a later saved week doesn't disappear without its line keeping the name.

### 5. Coverage
- **Reached:**
  - T5 (old data);
  - T7 (no Skip on a day task; a Carry Over day task past its week);
  - T2 (late deadline, "is due" reminders, carried, Last Week rows);
  - T4 (Repeating ↔ Carry Over ↔ One-Time with a day: per spec);
  - T3, partly (same-day duplicate from ✨ + Return, marked);
  - T6, through F3;
  - G1 (away 17 days across the year end), G2 (Skip / Bring Back), G3 (Every Week, its Day row 11a);
  - search, the Weeks calendar, Any in a later week, relaunch.
- **Not reached:** T1 (Sunday weeks), T8 (H2 snoozes), T9 (H3 switch), T10 (H4). For T10, every `checkKept` on my plain lines passed.

### 6. Test file
`/Volumes/T7/Scratch/logic-test-2026-12-14/Priya/project/TasquelTests/PersonaPriyaDec14Tests.swift`

Last full run: 12 tests (4 scenarios, 7 repros, 1 reference), 23 issues recorded, 10 tests failed.
- S2 and "Repro: the same, never opened between" pass.
- S1 has 3 issues (F3, my hand checks).
- S3 has 1 and S4 has 10, all invariant 36 (F1).
- The repros fail as described above, and so does the reference test, on purpose: it shows F3's name loss already happens on the pre-tonight date path.

The log is `/Volumes/T7/Scratch/logic-test-2026-12-14/Priya/shots/run.log`.
