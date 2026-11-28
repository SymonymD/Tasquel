## Update review: 1.1.1 (14) to 1.2 (15)

**How I tested**
- **Data level:** 1.1.1's own model and store code (old copy) was compiled for macOS. It simulated a month of use from Oct 26 with a moving clock, through the store calls the UI makes. 1.2's code then loaded those files.
  - Two scenarios: Monday start, Retro amber, last opened Wed Nov 25; and Sunday start, Seasonal, last opened Nov 18.
  - I compared what each version shows on Nov 26, Nov 30 and Dec 8, and compared the saved JSON field by field.
- **Simulator (iPhone 17 Pro, iOS 26.3, real data, no throwaway flags):** I put the 1.1.1-made files into 1.1.1's container and added to them through 1.1.1's UI (a new task checked, the Thanksgiving turkey ran). Then I installed 1.2 over it with `simctl install` and ran the 1.2 tests.
  - The whole flow ran twice, with the same results both times.
- The app has no sync, so local data is everything.

### Findings

**1. A 1.1.1 goal set to Days 5 with Step on Auto adds a different amount after the update. Minor.**
- **Device:** iPhone 17 Pro, iOS 26.3, real data, Retro.
- **Steps:** in 1.1.1, make a goal (target 300 pages), set Days 5 and leave Step on Auto. The 1.1.1 editor says "Target ÷ 5 days = 60 a step" and + shows "+60". Update to 1.2.
- **Expected:** + still adds 60, because the step is meant to stay the same.
- **Actual:** + adds 50, so it takes 6 taps instead of 5. More examples:
  - 5h goal: +1h becomes +45m.
  - Target 25: +5 becomes +4.
  - Auto counts of 14 or less (Water glasses 10): +2 becomes +1. This one is the goals-study rule, but updaters still aren't told.
- **Evidence** (in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/run-monday-retro/`):
  - `shots-before/before-card-Study.png` shows +60 and +5; `shots-after/after-card-Study.png` shows +50 and +4.
  - `ReviewUpdateAfter.test3_OldDaysFiveGoalKeepsItsStep` fails: "Read's + adds 60, as 1.1.1's Days 5 set it (found ["Add 50", "Add 4"])".
  - Unit test `ReviewUpdateDataTests.oldDaysFiveGoalKeepsItsAutoStep` fails: 50 ≠ 60 and 45 ≠ 60.
- **Likely cause:**
  - `project/Tasquel/Models.swift:676-684`: `goalStepOrAutomatic` ignores `goalDays` for Week goals.
  - The comment at `Models.swift:318-319` and the spec ("1.1.1's Smart Add saved them beside a step") assume Days only ever came with a step. But 1.1.1's goal editor had a Days 5 | 7 toggle that saves Days with Step on Auto (`old-project/Tasquel/TaskRowCard.swift:1315-1336` and `:1716-1717`).
- **Suggested fix:** a one-time step when loading data: a Week goal with `goalDays` 1–6 and no `goalStep` gets `goalStep = ceil(target ÷ days)` (1.1.1's `automaticStep`), then `goalDays = nil`.

**2. Tasks with a day move down their card after the update. Minor.**
- **Steps:** in 1.1.1, give tasks a day. 1.1.1 showed tasks with a day first, in weekday order. Update to 1.2.
- **Actual:**
  - Home: "Trash out · Today" moves from the top to third.
  - Errands: "Buy pie" moves from the top to last.
  - What's New doesn't mention it.
- **Background:** the change is deliberate (2026-11-22, "leave it where it is"), but updaters see their cards reshuffled with no explanation.
- **Evidence:** in the same folder, `shots-before/before-02-home.png` vs `shots-after/after-card-Home.png`, and `before-01-grid.png` vs `after-02-grid.png`. Unit test `ReviewUpdateDataTests.oldCardKeepsItsShownOrder` fails.
- **Likely cause:** `project/Tasquel/Models.swift:926-933` vs `old-project/Tasquel/Models.swift:416-425`.
- **Suggested fix:** on the first 1.2 launch after an update (`lastLaunchedVersion` < 1.2), rewrite each card's saved `tasks` order into the order 1.1.1 showed, so nothing moves. Otherwise, add a line to What's New ▸ And More.

**A note, not a finding:** a dated task that 1.1.1 had already removed ("Submit form", dated Tue Nov 24, gone on Wed) comes back after the update as "Ran out Tue". Work's count goes from 0/5 to 0/6, and the task is listed in Last Week ▸ Carried Over with Go and Drop. This follows 1.2's ran-out rule and is the only task added (`after-card-Work.png`, and the JSON compare shows "ADDED Submit form").

### Checked and fine
- 1.2 reads 1.1.1's files with no load error, in both scenarios.
- Every type and mode, sub-tasks and their checks, the folded list, and the repeating list with checks all carry over unchanged. So do:
  - days and dates: this week, next week, a whole week, months away, and the ran-out date;
  - pins (2 cards, 2 tasks) and the reordered card order;
  - the This week only card;
  - the copy renamed ahead ("Quarterly report v2") and the repeating copy deleted ahead;
  - the deleted card and task (still gone);
  - duplicate items: both "Milk" kept and still flagged;
  - Retro amber and Seasonal, Monday and Sunday start.
  - The views match on Nov 26, Nov 30 and Dec 8, and the JSON has no changed or missing old value.
- Goals made in 1.1.1 are Week goals with the same target, progress, unit and typed step.
- No task gains a link, repeat, limit, Day period, "late", offered date or Keep Both.
- The repeating list keeps its checks next week and the week after.
- Reminders are the same: 4, with the same days and wording.
- What's New pill: shows for the updater and is still there after two relaunches.
- Last Week: opens by itself on the first 1.2 launch (covers Nov 16: "2 goals partway · 2 done · 13 carried over") and doesn't open again on relaunch.
- Relaunching twice shows the same. An edit (+ on Read) survives a relaunch, and 1.2's first save rewrote the file with only new keys added.
- UserDefaults: only `lastLaunchedVersion` and the What's New keys change, plus one edit time.
- New features on old tasks: all survive a relaunch.
  - Every Month on "Pay rent".
  - Every 2 Weeks on old repeating "Trash out": comes back Dec 10, unchecked, skipping Nov 30.
  - Switching to a Day goal.
  - A link, added at the data level only.
  - Swipe-delete (the trash's tap).

### Test files
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/old-project/TasquelUITests/ReviewUpdateSeed111.swift`: the 1.1.1 side; adds through the UI and takes the "before" shots.
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project/TasquelUITests/ReviewUpdateAfter.swift`. These need the seeded container, so run them through the script.
  - test1 (Last Week, pill, cards): fine.
  - test2 (relaunch twice): fine.
  - test3: reproduces Finding 1 (fails).
  - test4 (edit, then relaunch): fine.
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project/TasquelTests/ReviewUpdateDataTests.swift`. These don't need the seeded container.
  - `oldDaysFiveGoalKeepsItsAutoStep`: Finding 1 (fails).
  - `oldCardKeepsItsShownOrder`: Finding 2 (fails).
  - `oldGoalsGainNothing`: fine.
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/update_check.sh` repeats everything: the data-level drivers, building both versions, seeding 1.1.1, installing 1.2 over it, the UI tests and the compares. Options: `[monday-retro|sunday-seasonal] [--no-build] [--data-only]`.
  - The drivers are in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/datalevel/`: `old/OldMain.swift`, `new/NewMain.swift`, `Common.swift`, `compare_json.py`, `normalize.py`.
  - Logs: `update_check-run1.log` and `update_check-run2.log`.
  - The container snapshots are `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/data-before` and `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/data-after`.
- In the simulator, only Monday/Retro ran; Sunday/Seasonal ran at the data level only (`./update_check.sh sunday-seasonal` runs it in the simulator).

### Couldn't check in a simulator (phone checklist)
- Update from the live App Store 1.1.1 on the phone in Thanksgiving week: does the first open feel crowded with the turkey, the Last Week sheet and the What's New pill all at once? The pill was still sliding out, partly off screen, when the sheet came up.
- Do date reminders that 1.1.1 scheduled (9 AM the day before) still arrive after updating?
- With Match App Icon to Theme on in Retro, does the Retro icon stay after the update?
- How long is the first 1.2 launch on a phone with months of 1.1.1 weeks?
- On the phone, does tapping + on an old Days 5 goal now show +50 where it used to show +60 (Finding 1)?
