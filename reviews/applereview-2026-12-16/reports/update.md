## Update review: 1.2 (16) to 1.3

**How I tested**
- **Data level:** I compiled 1.2's own store code (old-project) for macOS. It played two scenarios of use from Nov 30, with a moving clock and the same store calls the UI makes:
  - **Monday start, Retro amber:** last opened Tue Dec 15.
  - **Sunday start, Seasonal:** last opened Dec 9.
  - Both include every type and mode, sub-tasks, a folded list, a repeating list with checks and a duplicate item, Keep Both, Week goals, Day goals (some on set weekdays), a limit, a time goal, pins, the card order, days, dates (this week, next week, Mar 15 and a whole week), a date that ran out, Every 2 Weeks, monthly on the 31st, yearly, an unpaid bill going late, a paid bill, edits made ahead in Christmas week, and a deleted card and task.
  - 1.3's code then loaded those files. I compared what each version shows on Dec 16, Dec 22, Jan 5, Jan 13 and Feb 2, and compared the saved JSON field by field.
- **Simulator (iPhone 17 Pro, iOS 26.3, real data):** I installed 1.2, seeded the Monday files and added a task through 1.2's UI. Then I installed 1.3 over it with `simctl install` and ran the 1.3 UI tests.
- **Sync:** the app has none, so this covers everything it stores.

### Findings

**1. A Carry Over task that 1.2 had already let run out comes back after the update, marked late. Minor.**
- **Device:** iPhone 17 Pro, iOS 26.3, real data, Retro. The data-level check shows the same in both scenarios.
- **Steps:** in 1.2, give "Submit form" (Carry Over) the date Fri Dec 11 and don't finish it. 1.2 drops it from the week of Dec 14: Work shows 0/6 and it's listed in Last Week as left behind. Update to 1.3 on Dec 16.
- **Expected (the brief):** no task gains "late". What 1.2 had already let run out stays gone.
- **Actual:**
  - Work becomes 0/7. "Submit form" is back with VoiceOver "late, due Friday".
  - It is in every week from then on until it's checked off.
  - In the Sunday scenario it also shows under Last Week ▸ Carried Over.
  - It's the only task added on the update.
- **Evidence:**
  - Screenshots in `/Volumes/T7/Scratch/applereview-2026-12-16/Update/shots/run-monday-retro/`: `shots-before/before-card-Work.png` (6 tasks) and `shots-after/after-card-Work.png` (7, with "Submit form").
  - Container compare in `shots/update_check.log`, after launches only: "ADDED … [Work].tasks Submit form", PROBLEMS 0 otherwise.
  - `shots/datalevel/out/*/viewdiff.txt`, first lines.
- **Likely cause:** `project/Tasquel/Models.swift:1421-1429`. `isExpired` keeps any `staysUntilDone` task whose date is before today. When 1.3 syncs the week from Dec 7, where the task still sits unfinished, it carries the task forward. 1.3 has no step on update (only `updatedFromBefore12`, `ChecklistStore.swift:372`).
- **Suggested fix:**
  - Either: on the first 1.3 launch after an update (`lastLaunchedVersion` < 1.3), don't carry a dated Carry Over task whose date was before the week 1.2 last opened. Mark it as 1.2 left it.
  - Or accept the change and say in What's New that "Dates That Wait for You" also brings back ones that ran out in 1.2.

**Not a finding:** a One-Time task with a day ("Buy pie", Thursday) gains `dateIsDay` and the date Dec 17 on load. It still means Thursday of this week, and 1.2 reads it back fine.

### Checked and fine
- 1.3 reads 1.2's files with no load error in both scenarios. 1.2's files and 1.3's after three launches differ only by "Submit form" (simulator container: PROBLEMS 0).
- Kept unchanged:
  - every card, task, sub-task, check, pin, the card order, the folded list, and the duplicate Milk with Keep Both;
  - goals: target, progress, step, Day period, weekdays, day dots and limit;
  - renames and deletes made ahead in Christmas week, and the deleted card and task.
- No task gains a time, an alert, a skip or Hide Until. `timeAlerts` is empty, and no row shows a time.
- Repeats' next dates are where 1.2 puts them through Feb 2027:
  - Every 2 Weeks: Dec 31, Jan 14, Jan 28, Feb 11.
  - Monthly on the 31st goes to Feb 28.
  - Yearly goes to Jan 8, 2028.
  - Late bills stay until paid, beside their next one.
- The What's New pill shows for the updater (data level; seen on screen). UserDefaults gain only `lastLaunchedVersion` 1.3, `whatsNewPending` 1.3 and the rating counters.
- Settings ▸ Reminders: the updater gets 1 day before at 9:00, with Date Reminders and Time Alerts on (data level).
- Last Week: in the Sunday scenario it opens once on the first 1.3 launch and not again.
- Relaunching twice shows the same, at the data level and on screen.
- An edit in 1.3 (Return library books checked) survives a relaunch, and the first save rewrote 1.2's file, adding only new keys.
- 1.3's new things on 1.2's tasks survive a relaunch:
  - a time and an alert on Team sync, scheduled;
  - Skip on repeating Trash out, which is back the next week;
  - Skip on Pay rent's date (moves on to Jan 31);
  - Move (Buy pie to Home);
  - Uncheck All on 1.2's checked Groceries, also on screen;
  - Monday picked on Wednesday, dated next Monday.
- The other way: 1.2 loads 1.3's files (after the update, and after those new things) with no load-error screen. It reads unknown fields as nothing: the time is lost, and skipped Trash out is missing from next week in 1.2, as expected.

### Test files
- `/Volumes/T7/Scratch/applereview-2026-12-16/Update/shots/update_check.sh` repeats everything. Options: `[monday-retro|sunday-seasonal] [--no-build] [--data-only]`.
- Data-level drivers in `shots/datalevel/`:
  - `old/OldMain.swift`: 1.2 seeds; `--read` makes 1.2 open 1.3's files.
  - `new/NewMain.swift`: CHECK/FAIL lines for the update checks.
  - `viewdiff.py` and `compare_json.py`.
- `old-project/TasquelUITests/ReviewUpdateSeed12.swift`: the 1.2 side; adds a task through the UI and takes the "before" shots. Passes.
- `project/TasquelUITests/ReviewUpdateAfter13.swift`, which needs the seeded container:
  - test1: the shots it took show Finding 1. Its failures after the first card are my test's fault: its closeCard swipes left the grid in Edit mode.
  - test2 and test3 failed in test code: test2 at opening Work, test3 because Retro Settings has no collection view to swipe. Neither is an app bug; both need fixing before a re-run.
  - test4 (edit, then relaunch) and test5 (Uncheck All on an old list) pass.

### Couldn't check in a simulator
- Update from the App Store on the phone with real months of data: does anything a 1.2 Carry Over date had let run out come back late?
- After the update, does the first Date Reminder arrive at 9 AM the day before, and only once (not also on 1.2's old schedule)?
- Do a time alert set on an old task, and its Mark Done and Remind Me buttons, actually fire on the phone?
