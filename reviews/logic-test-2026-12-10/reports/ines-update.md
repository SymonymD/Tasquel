## Ines: update after your message

My report is unchanged apart from the points below.

**Invariant 12 false failures: 0 in my last full run.** I checked the run log (13 tests, 220 issues). It has no "snoozed alert …", "custom alert …" or "no time or alert" messages at all.
- I never set a Custom… alert.
- My one snooze test (`reproSnoozeThenHideUntilMove`) passes.

**Duplicates of what another tester already found:**
- **F3 is a duplicate.** It's your "an unanswered Hide Until question goes away when its week rolls over". The only new detail: once it's gone, the calendar's 1 Week Before is already the default, so picking it saves nothing and can't move the task. The workaround is Show Always, then 1 Week Before.
- **F6 is very likely the same root cause** as your "`placeNextDates` … reads saved later weeks without catching them up". In Ines's case, Mom's birthday move had saved the week of Feb 14 before she created the Money card, and that week was never caught up. `placeNextDates` then couldn't place the Mar 1 card payment there, so the bill's repeat ended without a word. Without that saved week, the next payment comes as it should.
- **F5 probably has the same root cause too**, through `setDateRepeat` and `placeNextDates`:
  - `setDateRepeat` writes Every Month onto the not-caught-up copies in later saved weeks without the date.
  - `placeNextDates` then reads one of those undated copies as the line's latest and places no next one.
  - What Ines sees is still worth recording with it: a weekly Repeating goal given a monthly date disappears after the date. 35 "no meditate" issues and all 107 "repeats monthly without a single date" issues come from this.

**Still new, as far as I can tell:**
- F1: "gym mon wed fri 6am" becomes a one-time "Gym mon". The new day-before-a-time rule beats the list of days.
- F2: "haircut every 30 days" is dated today, so it's late the next day.
- F4: switching to Sunday weeks puts a Hide Until move a week early. This is a week-start shift, not the known "choice that would bring a task earlier".
- F7: a monthly line typed into a Just this week card turns the card off.

**Invariant 20 may be a false failure of the same kind as your invariant 12 (2).** All 13 of its failures say the skipped gym "isn't back in Fitness the week after". That week was saved before the gym task existed and read without being caught up. Judge these by hand.

**Housekeeping:** the test runs had written 4 .xcresult bundles under `derived/Logs/Test`, and I've deleted them. The 5 under `project/.superpowers/sdd/…` came with the copied project, so I left them alone.

Test file: `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/project/TasquelTests/PersonaInesTests.swift`
