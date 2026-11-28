# Edge cases and small screens: Tasquel 1.2 (iPhone SE 3rd gen, iOS 26.3)

All testing was done in my own copy and on simulator 06775D20. The Mac's load average was 220–470 throughout, so each UI test took 35–75 s. I stopped at about 95 minutes. Shots are in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Edge/shots` (run logs `run1.log`, `run2.log`, `run3.log`).

## 1. Findings

### F1. Changing the week start moves a Day goal's logged amounts onto days that haven't happened yet. Major (data shown on the wrong date)
- **Device:** SE, default settings, `-isolatedDataID`, `-smartAddRules`, `-demoToday`.
- **Steps:**
  1. With `-demoToday 2026-11-22` (a Sunday), go to Settings ▸ Week Starts On ▸ Sunday.
  2. In Errands, add "Drink 8 glasses of water a day" with ✨, then Save Goal. Tap **+1**. The Sunday dot reads "today, 1 of 8".
  3. Relaunch with `-demoToday 2026-11-26` (Thursday, same data). Set Week Starts On ▸ Monday. Open Errands.
- **Expected:** Nov 22's glass stays with Nov 22, which is now last week. The coming Sunday, Nov 29, shows nothing logged.
- **Actual:** The week moves one day ahead (Nov 23–29), and the Sunday dot, now Nov 29 (still to come), shows a partial ring "1 of 8". The user's real Sunday logging will add on top of it.
- **Reproduced:** twice (run1 and run2). `testWeekStartSwitchToMondayLeavesSundayToCome` fails: `("1 of 8") is not equal to ("not done") - Sunday is Nov 29 now, still to come`.
- **Evidence:** `edge-weekstart-3-monday.png` (the Sunday dot at the end has a partial ring).
- **The same on a Sunday (from the code, not confirmed on screen):** switching Monday→Sunday on a Sunday moves the week 6 days. Every day logged Mon–Sat then lands on the coming Mon–Sat, already counted as done. My test for this, `testWeekStartSwitchOnSundayLeavesNoLogsOnDaysToCome`, tapped the goal's "Sunday" dot behind the Settings sheet instead of the Week Starts On "Sunday" segment, so the setting never changed. I fixed the query after the last run, but that fix hasn't been re-run.
- **Likely cause:** `ChecklistStore.swift:647–673` (`setWeekStartsOnSunday`) moves every week's `startDay` by `shift` days. `goalDayProgress` is indexed by weekday (`Models.swift:344–348`), and nothing remaps it. `keepGoalStartsAfterWeekShift` (`:680`) only fixes `goalOpenWeekdays`.
- **Suggested fix:** when the week start changes, move each Day goal's amounts by their real date. Amounts whose date now falls outside the moved week either go into the week that holds that date, or are dropped from the moved week and kept only in its total. In short: never leave an amount on a day after today.

### F2. The group pickers cut their labels short on the SE at the default text size. Polish
- **Device:** SE, default text size.
- **Steps:** tap the day strip to open the week's drop-down. Separately, open Last Week (`-demoRollUp`).
- **Expected:** every group name readable.
- **Actual:** the drop-down's picker shows "One-Ti…" and "Carry…"; Last Week's shows "Carried O…". VoiceOver reads the full names, and the tests can't see the cut.
- **Evidence:** `edge-thirty-1-panel.png`, `edge-thirty-2-panel-end.png`, `edge-bill-2-march-lastweek.png`, `edge-long-1.png`.
- **Likely cause:** `GroupSlicer.swift:47–51` uses a segmented control at `.controlSize(.extraLarge)`, five segments across 343pt. The labels come from `WeekOverview.swift:30–31` and `LastWeekSheet.swift:373–374`. The comment at `WeekOverview.swift:32` shows "Coming Up" was already renamed "Later" for this reason.
- **Suggested fix:** shorter labels on compact widths ("Once", "Carry", "Carried"), or a `ViewThatFits` that drops to a smaller control size or font.

## 2. Checked and fine
- **Kiritimati (UTC+14):** today is that zone's Friday Nov 27. The strip, the Day goal's today dot and +1 all use it. "Call mom tomorrow" became Saturday.
- **Travel to Pago Pago (UTC−11):** today is Thursday. One copy of each task, Call mom still Saturday, and Friday's glass stays on Friday.
- **Smart Add:** "next Thursday" typed on Sunday Nov 29 gives Thu Dec 3, shown as "Dec 3 · in 4 days" and staying in this week. On Thu Dec 24, "in two weeks" gives Jan 7 2027, and "by Friday" gives tomorrow (Dec 25).
- **Unpaid bill:** "pay electric bill dec 31st" was offered every month. Unpaid and reopened on Mar 3 2027, there's one bill marked "Dec 31 · late", and VoiceOver says "late, due Thursday, December 31". Last Week shows "1 carried over" with Go and Drop.
  - A small wording point: after 9 weeks away with only one week saved, the heading reads "Last Week · Week of Dec 28", not "Since…".
- **Long name with a link, a pin and a Duplicate mark on the SE:** the link button is 44×44 and on screen, and the Duplicate mark and pin show. The name wraps to about 7 lines beside the link button, + and mode capsule.
- **Pasted lines with links in Add Task:** a line with a link keeps its words as the name and the link on its button. A line with two links became a list whose items took page names (Page A1, B2). Plain lines became tasks, and no address was left in any name.
- **100 items pasted into Add Item:** all arrived. With Sort Checked Items on, checking Item 1 moved it to the end, with Item 2 now first.
- **30 pasted tasks in the drop-down's Carry Over:** the panel stays on screen (ends at y=531 of 667) and scrolls to Chore 30. A week later Last Week opened by itself with "30 carried over", and the last row's Go is reachable.

## 3. Test files
- `…/Edge/project/TasquelUITests/ReviewEdgeUITests.swift`
  - F1: `testWeekStartSwitchToMondayLeavesSundayToCome` (fails while the bug is there) and `testWeekStartSwitchOnSundayLeavesNoLogsOnDaysToCome` (week-start query fixed after the last run, not re-run).
  - Checked and fine: `testTimeZonesTodayAndTravel` and `testUnpaidBillOnThe31stAfterMonthsAway` (both passed), `testRelativeDatesAtWeekAndYearEnd` (passed in run3).
  - `testLongNameWithLinkPinAndDuplicateFits`: in run3 it failed only on its Duplicate check, which read the label instead of the value. The value does say "duplicate, pinned" (see the screenshot). I changed the assertion to read the value but haven't re-run it.
- `…/Edge/project/TasquelUITests/ReviewEdgeContentUITests.swift`: `testPastedLinesWithLinksIntoAddTask`, `testHundredPastedItemsWithSortCheckedItems` and `testThirtyTasksInDropDownAndLastWeek` all passed.
- F2 is visual only, so it has screenshots but no assertion.

## 4. Phone checks (couldn't check in a simulator)
- Check 30+ tasks off one after another in the drop-down: does the list stay put under your finger, or jump as rows change to checked?
- Check an item near the top of a 100-item list: does the glide to the end feel calm, or does the list lurch?
- Swipe the trash on a line whose name wraps to 7 lines beside a link button: does the trash grow at the right height, and is the swipe easy to start?
- Fly across the date line, or change the phone's time zone on a Sunday night: does Last Week open again for the wrong week, or does the week change while the app is open?
- Paste several links from Safari or Notes into Add Task: is there an "Allow Paste" prompt, and how fast do page names come in on cellular?
- Switch Week Starts On while a Day goal is open: do the dots re-order without a flicker?
