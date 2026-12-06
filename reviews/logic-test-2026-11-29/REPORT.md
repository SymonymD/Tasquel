# Tasquel 1.2 logic test: 2026-11-29

**What was tested:** 1.2's new rules (links, dates that repeat and bills, Carry Over by default, dates that stay until their week ends, Last Week, the week's drop-down and Later, Smart Add's dates, goals, repeating lists' checks, swipe to delete) against each other and against the older ones.

**Build:** `release-1.2` at 8fd396f, which is 1.2 (16) as Apple approved it that day.

**Why:** to see whether anything is bad enough for a 1.2.1.

**Verdict:**
- Nothing here crashes, loses data at an ordinary week change, or breaks the update from 1.1.1.
- The worst finding is a bill that silently never comes after a month without opening the app (1).
- Next are two link copies that go wrong in a later week saved ahead (2, 3).

All ten are worth fixing. Whether any justifies a 1.2.1 is your call, and 1 is the only one I'd weigh for it.

## How it was tested
- **3 persona testers.** Each wrote scenario tests of the data layer (`ChecklistStore`) with a fake clock in 2099–2100, playing weeks to months per scenario.
  - **Rosa** keeps a household's bills: monthly on the 1st, "the 15th" and the 31st, yearly, every other Friday, with a link, a missed payment, two weeks away over New Year, and Sunday weeks. Nov 18 → Feb 22.
  - **Theo** is a freelancer living in links and typed deadlines: lists of links, "by Friday", "in two weeks", a Just this week launch card, planning ahead, and London and back. Jun 10 → Jul 31.
  - **Grace** is a night-shift nurse with Day goals, limits and a weekly goal logged at night across the DST Sunday, a standing grocery list, Sunday weeks, and three weeks' leave. Mar 4 → May.
- **After every step they checked 11 invariants:**
  - IDs are unique, and there's one copy of a task a week;
  - at most two pinned tasks a card;
  - nothing is past its last day;
  - a date that repeats stops once gone by, and only one next one comes;
  - last week's unfinished carry-over tasks arrive;
  - Last Week matches what's in this week;
  - the drop-down and Later list only tasks still to do, each once;
  - reminders are listed once, never in the past, and never for a task checked off;
  - no goal amount is below zero;
  - everything survives a relaunch.
- **The harness:** I wrote it and proved it before any tester used it. Every invariant passed on fresh data, on demo data, and on a card lived through a year. Each one failed when its state was broken on purpose.
- **The combined run:** I re-ran all three testers' tests together in one fresh copy. 31 tests ran, with 26 failures, exactly those reported, so every finding below is reproduced.
- **Severity probes:** three more tests showed that the ordinary cases next to finding 2 are fine.
- **New or live:** settled with `git grep` / `git show` on `release-1.1.1`. The repros use 1.2's store API, so they don't compile on 1.1.1.
- **Baseline:** the 2026-11-14 persona tests no longer compile, because `Category.maxPins` went when the card pin cap was removed. Their fixes' own tests (`LogicTestFixesTests`) passed in today's 624/624 unit run.
- **Your phone:** its newest Tasquel crash report is Nov 27, 9:24 PM: the goal-card crash, fixed before build 16. There are none since.

Tests: `tests/` (`PersonaRosaTests.swift`, `PersonaTheoTests.swift`, `PersonaGraceTests.swift`, `PersonaProbeTests.swift`, and the harness template; each file has its own copy of the harness). Plan, invariants and matrix: `plan.md`.

## For a 1.2.1, or first in 1.3 (new in 1.2)
1. **A bill paid on its day, then a month without opening the app: next month's bill never appears, and no reminder comes for it.**
   - Rosa pays the car payment on Dec 18, Every Month, and next opens the app on Jan 20. January's payment is skipped, neither in its week nor late. February's is next.
   - Every Two Weeks paydays do the same after two weeks away.
   - Until the app is opened after a date, the next one has no reminder.
   - Cause: `ChecklistStore.swift:1681`. `placeNextDates` places the next date on or after today ("dates the app wasn't opened for are skipped"), and only the latest copy, which was paid, is checked for being unpaid. The next one is only shown, not saved, until its date before has gone by, so `expiryReminders` can't see it.
   - Also affects: every date that repeats (a yearly birthday skipped after a year away is right), Last Week's "back …", and Later.
   - Repro: `PersonaRosaTests/reproSkippedBillAfterAGap`, `reproNoReminderForNextOneWhileAway`. Found by Rosa.
   - **This is a decision as well as a fix:**
     - (a) For bills (`staysUntilPaid`), the first missed date comes back, late, and the rest follow from there.
     - (b) Keep skipping, but say so in Last Week ("Jan 18 skipped").
     - Recommended: (a). A skipped bill is the "it ran out" dealbreaker from the conflicts study.
2. **A link pasted alone this week can vanish at the next week, when next week already has its own link alone from the same site.**
   - Theo pastes a Google Doc alone into next week's page, then another doc alone into this week. Both are named "Google Docs". At the new week, this week's doc never arrives, and Last Week lists it nowhere.
   - It needs that next week was saved with a same-site link alone in it. At an ordinary week change, two different docs both arrive (probes 1 and 2).
   - Cause: `TaskLines.swift:22`. `isNamesake` treats a task of the same name, day and mode as the same task, ignoring the link, while the Duplicate mark groups by link (`Models.swift:1084`).
   - Fix: a namesake also needs the same link, or both none.
   - Also affects: every sync path that asks "does this week already have it" (`Week.copy`): carry-over, repeating, a saved later week following, Bring.
   - Repro: `PersonaTheoTests/reproNamesakeIgnoresLink`. Found by Theo.
3. **A list of links from one site gets the first link on every item in a later week saved ahead.**
   - Theo pastes "Moodboard" with two Instagram posts, so both items are named "Instagram". Next week's saved copy opens the first post twice, and it stays that way once that week arrives.
   - Cause: `ChecklistStore.swift:2328`. `keepDuplicates(of:in:)` matches items by name, so the first link wins.
   - Fix: match items by their link when they have one.
   - Also affects: repeating lists of links (`followingRepeating`), and possibly checked items dropped by name in the same path (not tested).
   - Repro: `PersonaTheoTests/reproItemLinksFollowedByName`. Found by Theo.
4. **An ✕ on an offered date, made while a delete's Undo shows, comes back with that Undo.**
   - Cause: `ChecklistStore.swift:1570`. `dismissOfferedDate` keeps the Undo but doesn't make the change in its snapshot, as a rename does (`changeInUndo`).
   - Fix: make it in the snapshot too.
   - Repro: `PersonaTheoTests/reproDismissOfferUndone`. Found by Theo. Small: an Undo lasts seconds.

## Decisions needed (two rules collide, new in 1.2)
5. **Smart Add "Meditate 10 min daily" in a Just this week card makes a repeating goal and quietly turns Just this week off, so the card comes back next week.** "A task in a Just this week card is One-Time" (Help) meets "'daily' makes a goal repeat".
   - (a) In a Just this week card, Smart Add's words make a task One-Time unless a mode is picked.
   - (b) The words win, and the note says the card will now come back every week.
   - Recommended: (a). A Just this week card was made for this week.
   - Cause: `TaskRowCard.swift:4161` and `keepCategory` (`ChecklistStore.swift:2461`). Repro: `PersonaGraceTests/reproSmartAddDailyGoalEndsJustThisWeek`.
6. **Back from a break, Last Week over-counts goals.** A week never opened counts a weekly limit as "kept", and a carry-over goal shows as partway once for every week away ("2 goals partway · 2 limits kept" for one of each). "After a break Last Week covers every saved week" meets "a carry-over goal is one total" and "a limit not gone over is kept".
   - (a) Count a carry-over goal once, at its latest copy, and leave out goals with nothing logged in weeks the app wasn't opened.
   - (b) Keep it as it is.
   - Recommended: (a).
   - Cause: `WeekOverview.swift:290`, `LastWeekSheet.swift:322`, `Models.swift:517`. Repro: `PersonaGraceTests/reproLastWeekAfterLeaveCountsUnopenedWeek`.

## For later (already in 1.1.1, small)
7. **A renamed copy in a later week loses its name** if its source is checked off by mistake, the later week looked at, and then unchecked. The copy comes back fresh under the source's name. Since 1.1 (`hasOwnTitle`, sync re-adding a fresh copy).
8. **A written date earlier than the later week on screen isn't read.** "Order gifts by Dec 15" typed on January's page goes into January with the words but no date. Smart Add reads dates only from the viewed week's first day (`earliestExpiry`), as in 1.1. The calendar can date it back.
9. **Two Rents due the same day in one card aren't marked Duplicate.** A dated copy carried into its date's week has no day, while the one typed with that date has its weekday. The mark groups by day, as since 1.1. (This is what made invariants 6 and 9 fail: Rosa typed Rent twice on purpose. With two real tasks, Later rightly lists both, so those failures are the test's.)

## Spec silent
10. A repeating list with every item ticked comes back checked off, and Last Week then counts it done for a week nobody touched. Intended under your rule that repeating lists keep their checks? (Grace)

Questions:
- A late bill carried week to week keeps its old date's weekday (a "Mon" task in later weeks), but one carried straight in after a gap gets none. Which is right? (Rosa)
- The same bill gets a different mode depending on how it's added: Smart Add's rent is Carry Over, shown every week until its date, while one with the date picked is One-Time, hidden until its week. Intended? (Rosa)
- Deleting next month's bill in its later week ends the repeat for good, without a word. Should it say so? (Rosa)
- When Just this week is turned off midweek, the tasks added while it was on stay One-Time and land in Left Behind. Should they take Carry Over then? (Theo)
- ✕ on an offered date leaves the date's words in the name ("Renew domain 7/15") for weeks. Intended? Separately, an offer never answered stays saved on every carried copy after its day. (Theo)
- A Week limit with nothing logged is "kept", but a Day limit's day needs something logged. And "Takeout no more than 2 times this week" comes out One-Time because of "this week". (Grace)
- A yearly date's next one saves a week 51 weeks ahead, with copies of every repeating task. Fine? (Grace)

## Checked and fine
- **Bills:** months of them on the 1st, the 15th and the 31st (Feb 28 in 2100), yearly dates, Every Two Weeks paydays, a link on a bill, paying early, on time and late, Drop by mistake and Undo, Bring, and Sunday weeks with late bills and back.
- **Links:** alone, with words, as a list, the same link twice (marked), two "Brief"s with different links (not marked), copies keeping links, pins, a renamed copy following a changed link.
- **Smart Add and Return dates:** "by Friday", "next Thursday", "in two weeks", "6/30" with Set Date and ✕, "tomorrow" on a Sunday, a day gone by (into next week, with the screen following), and "tomorrow" while next week shows.
- **Running out:** a dated task stays until its week ends, then Last Week's Left Behind, and Bring without the date.
- **Last Week:** opens exactly once a week, including flying to London and back across Monday midnight. After a relaunch it doesn't open again.
- **Goals:** goals logged at 23:00–03:00 across the DST Sunday keep their days. Last Week's met, partway, kept and over are right. Amounts survive Sunday weeks and back, by date.
- **The repeating grocery list:** comes back with its checks, a later week saved ahead follows until its own checks change, and through a week-start switch.
- **Just this week:** stays so with dated and One-Time tasks, and comes back with goals' amounts when turned off.
- **Undo:** across a later week's delete, and a log ending it as the spec says.
- **The drop-down and Later** throughout.
- **Reminders:** never in the past, never twice.
- **Relaunch:** every scenario's state survives it.
- **Severity probes:** two same-site docs carry over at an ordinary week change and into a later week saved ahead, and two tasks kept with Keep Both both carry over.

## Not covered
- Goals with links, and Every Two Weeks with goals.
- A card deleted and brought back (Saved Categories) with 1.2's features.
- Time zones with goals.
- A pin arriving by sync into a later card that already has two.
- Holidays (the simulator's region).
- Page-name lookups (never online), so a name arriving mid-rename (the 1.2 review's 9) wasn't touched.
- Anything only the screen shows: layout, wording, what a control displays. Nothing in this test drove the screen. The add row's kept type ("Add List", found today) is a screen-state issue you put off to 1.3.

## Status
Nothing fixed yet. The choices are listed in the terminal.
