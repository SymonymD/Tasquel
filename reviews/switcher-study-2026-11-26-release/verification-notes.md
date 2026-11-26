# Verification notes: switcher study 2026-11-26 (release candidate, 1.2 (15), cba15af)

Every claim that something is broken, and every "not found", checked against the code and the testers' screenshots and trees. Line numbers are at cba15af.

## Marcus (Todoist)

- **M1** "Gym 3x this week" got no note, and "3x" was ignored: **BY DESIGN.**
  - Return reads the words with Smart Add only when the line holds a day or a date (`TaskRowCard.swift:4254`, `submitTyped`; the user's rule, 2026-11-23). "This week" isn't a day or date, so the line is added as typed, and a plain add gets no note (a note only for a duplicate, `addTask`).
  - The sparkles would have made a goal of 3 (`ParsedTask.swift`, `goalCount`).
  - Same root as S1 (a "Name: a, b" list on Return).
- **M2** "Prep sprint demo Monday 10am" kept "Monday 10am" in its name; "Call mom Sunday" lost "Sunday": **CONFIRMED.**
  - `TaskTextHints.cleanTitle` takes a day out only at the end of the words (`ParsedTask.swift:1039`), so a time after it keeps the day in the name. Tasquel has no time field.
  - Sam's "Staff meeting Friday 3:30pm" too (S6). Two testers.
  - Fix: let the ending-day pattern take a time after the day; the day goes and the time stays in the name ("Prep sprint demo 10am").
- **M3** A new task in another week moved the screen (the sprint demo, and Set Date on the Amex): **BY DESIGN.**
  - The note says why, and has Back to This Week (`handOver`; Help, Dates).
  - It tripped Marcus twice and Sam once (S3).
- **M4** Set Date on "Pay Amex on the 15th every month" made it One-Time: **BY DESIGN, with a gap.**
  - `ChecklistStore.swift:1377` (`setOfferedDate`): a date weeks off, not a deadline, is when to do it, so the task becomes One-Time.
  - "Amex" isn't a bill word (`TypedDate.isBill`): only "pay" before a named kind (card, rent, electric…) counts.
  - Once late it behaved as a bill anyway: `markUnpaidBills` (`ChecklistStore.swift:1544`) made it Carry Over and late, and the next one (Jan 15) shows in Later.
  - Fix idea: "pay …" with an explicit "every month" is a bill.
- **M5** The late bill's own screens disagree ("Carry Over", "Carries over until Tue, Dec 15", "Until Tue, Dec 15, then it's left behind · Repeat Never") while Later and Help say it repeats and stays until paid: **CONFIRMED.**
  - The model is right: a late copy (`isPastDue`) carries until done, and its repeat moved to the next copy.
  - But the options' hint (`TaskOptionsPicker.swift:226`) and the date picker's summary (`ExpiryPicker.swift:355`) don't know about `isPastDue`.
  - Fix: for a late bill, both say "Late since Tue, Dec 15 · carries over until it's done".
  - New in 1.2 (unpaid bills, cba15af). Sam's rent shows the same under VoiceOver (S5).
- **M6** Gym's 1/3 came into the next week: **BY DESIGN.**
  - A Carry Over Week goal brings its total (`ChecklistStore.swift:2034`, `carriedCopy`).
  - It came about from M1: the line added as typed got the default Carry Over. Read by Smart Add, "this week" makes it One-Time.
- **M7** Changing Gym to Repeating changed Last Week's carried-over count: **BY DESIGN (minor).** Last Week is worked out live from this week's copies (`WeekOverview.swift:231`, `weekRollUp`). It isn't a record kept as it was.
- **M8** "Cleanup erased done history": **NOT A BUG.**
  - Standup notes was checked off and deleted in the same week (Dec 9), so last week never had it.
  - "Call mom" lost its tick because it was a new task typed again, the workaround for the missing Move (M10).
- **M9** "1:1 with Priya", Carry Over every 2 weeks, was left behind ("ran out Dec 10 · back Dec 24"): **BY DESIGN.**
  - Only an Every Month date stays until done; Every 2 Weeks runs out (`ChecklistStore.swift:1544` comment; the conflicts study's decision).
  - The "Carry Over" label misled.
- **M10** Moving a task to another card: **ABSENT.**
  - Long-press, swipe and the handle don't do it, and Help doesn't mention it.
  - On the 1.3 list (drag between categories). Marcus calls it a dealbreaker.
- **M11** "by Friday" ran out and will be left behind; a deadline doesn't stay overdue until done: **BY DESIGN.**
  - The rule: a date runs out, and Last Week lists it with Bring.
  - It tripped Marcus (the roadmap) and Sam (Grade essays, S8).
- **M12** Six words for a date: **CONFIRMED (cosmetic).**
  - "Expiration" is still in the edit-mode calendar's VoiceOver label (`TaskRowCard.swift:1391`, "Change expiration of… / Set expiration for…"), Settings ▸ Expiration Reminders (`SettingsSheet.swift:382–384`) and Help's "Dates and Expiration" (`HelpSheet.swift:73`).
  - The rest of the app says "date". "Until", "ran out", "late" and "left behind" are states, not other names.
  - Fix: "Change date of… / Set date for…", "Date Reminders", "Dates".
- **M13** "Close Work" was off-screen at the bottom: **NOT A BUG.** It's in the scroll view, under the toolbar, and the test didn't scroll first.
- **M14** "Later" lists "Ship pricing page" while it's also carrying over this week: **BY DESIGN.** Later lists dated tasks beyond this week. A carry-over with a later date is in both places.
- **M15** No Today view; no priorities; no times or reminders at a time; no karma or history: **ABSENT.**
  - Pin to the top stands in for p1.
  - Stats & Charts is a Feature Idea.
- **M16** Tapping a day number in the Dates drop-down closes it: **BY DESIGN (minor).** It picks that day, as the strip does.

## Sam (paper bullet journal)

- **S1** Return on "Groceries: milk, eggs, coffee, apples" made one checkbox; the sparkles made a list: **BY DESIGN.** It's the same rule as M1: Return reads only a line with a day or a date. Two testers (Marcus, Sam).
- **S2** "Dentist Dec 17" kept its whole name and was only offered "Until Thu, Dec 17?": **BY DESIGN.** A written-out date is offered on its line, and Set Date takes it (the conflicts study, 2026-11-25).
- **S3** Set Date changed the Dentist from Carry Over to One-Time and moved the screen: **BY DESIGN.**
  - The rule is the same as M4 (`setOfferedDate`): a date weeks off is when to do it.
  - The note explains the move but not the mode change. Fix idea: "Moved to next week, as One-Time".
- **S4** A ran-out task in a past week can't be brought back, though three places say it can: **CONFIRMED.**
  - Bringing a task from a past week (`ChecklistStore.swift:2635`, `bringIntoCurrentWeek`) refuses when its date has gone by ("Its date has gone by… so it stays in that week").
  - Yet Last Week's Bring brings the same task without its date (`droppingDate`).
  - Meanwhile, the past week's view-only note says "To bring it here, tap its mode button" (`TaskRowCard.swift:1154`), and Help's Q&A says "Yes: in that week… pick Carry Over".
  - Fix (one rule): from a past week, Carry Over or Repeating brings a ran-out task without its date, as Bring does.
  - New in 1.2 (the "ran out" state and Bring).
- **S5** Rent: on screen "Jan 1 · late", VoiceOver "ran out on Friday, January 1": **CONFIRMED.**
  - The VoiceOver text (`TaskRowCard.swift:1462`) says "ran out" for any date gone by, a late bill too (`isPastDue`).
  - Fix: "late, due Friday, January 1" when `isPastDue`. New in 1.2. Same family as M5.
- **S6** "Staff meeting Friday 3:30pm" kept "Friday 3:30pm" in its name: **CONFIRMED.** See M2.
- **S7** After the winter break (Dec 14 → Jan 4), Last Week showed "Week of Dec 21", not the week before (Dec 28), and nothing from the week of Dec 14: **CONFIRMED.**
  - `weekRollUp` (`WeekOverview.swift:231`) reviews the latest saved week before this one. Sam had paged to Dec 21 to add Report cards, so Dec 21 was saved; Dec 28 wasn't.
  - The week Sam last used (Dec 14) is never reviewed. Its ran-out "Science fair permission slips" (Dec 18) and the Dentist (Dec 17) were never listed, and "Nothing left behind" showed instead.
  - Without the paging, it would have shown Dec 14; with any gap of two weeks or more, the weeks between are skipped.
  - Fix: review every week since the last review (`lastRollUpWeek`), headed "Since Dec 14". New in 1.2 (Last Week). Christmas is when people skip weeks.
- **S8** "Grade essays by Friday" ran out and was left behind: **BY DESIGN** (M11). Bring put it back without its date.
- **S9** Two Groceries lists, both marked Duplicate, and the mark couldn't be tapped: **NOT A BUG (the tap).**
  - The mark is a link in the name's text (`DuplicateOptions`). The test looked for a button labelled "Duplicate"; the tree has the name's text with value "duplicate". A person taps the word and gets Keep Both / Delete This One.
  - Merging the two ("add these items to the existing Groceries") is an idea, not there now.
- **S10** "Later" says "1 coming up" without Report cards (undated, in the week of Dec 21): **BY DESIGN.** Later is dated tasks only.
- **S11** The ✓ on Add Category also ended Edit: **BY DESIGN** (`ContentView.swift:391`: "once it closes after an add, Edit ends"). It tripped Sam, who then had to tap Edit again to delete the samples.
- **S12** Seasonal still says Fall on Jan 4, 2027: **NOT A BUG.** The season follows the real clock (`SeasonalTheme.swift:48`, `Date()`, Nov 25 here), not `-demoToday`.
- **S13** Calendar events show only in a sheet, not beside the week; no time field: **ABSENT** (a time) and **BY DESIGN** (the sheet).

## Dev (Streaks)

- **D1** "Meditate every day at 7 AM" became a Week goal of 7, with no dots, and "at 7 AM" stayed in the name: **CONFIRMED.**
  - In `TaskTextHints.refine` (`ParsedTask.swift`), "every day" is a Day goal of 1 a day (`dayCount`). But a number the rules can't read blocks that ("strayNumber", made for "Log protein 150g every day"), and the "7" of "7 AM" is one.
  - `goalCount` then reads "every day" as 7 a week.
  - A time of day isn't taken out of the amounts the way label numbers are (`withoutLabelNumbers`, `ParsedTask.swift:713`).
  - Fix: take times ("7 AM", "7am", "7:30", "at 7") out of the amounts, as label numbers are; the time stays in the name, since there's no time field (as M2).
  - The rules apply on a phone with Apple Intelligence too (`refine` corrects the model's result).
- **D2** A day logged before the habit was set up counts: "Read 4 of 5 days" with only 3 of the 5 open days hit: **BY DESIGN (minor).**
  - `goalDaysMet` (`Models.swift:561`) counts every day logged, while `goalDaysNeeded` counts the days from setup on. Logging yesterday is what Dev wanted, so counting it is right.
  - It can show more days met than needed ("6/5 days").
  - Fix idea: a day logged before setup also adds to the days needed.
- **D3** Going over a limit shows in the open card ("30m over", orange dot) but not on the closed card or in the Goals list ("2h 30m / 2h max today"): **CONFIRMED.**
  - `goalTodayFraction` (`Models.swift:449`, new in cba15af) doesn't check `goalIsOver(onWeekday:)`.
  - Fix: "2h 30m / 2h max · 30m over", in the late orange.
- **D4** On a rest day (Thursday, for a Mon/Wed/Fri goal), the closed card says "Gym 0/1 today": **CONFIRMED.**
  - The same function doesn't check `goalPlans(weekday:)`.
  - Fix: "rest day" or "next Fri".
- **D5** A limit day with nothing logged isn't counted as kept: **BY DESIGN** (`goalIsMet`: "something logged, no more than the most"). It's a design question: Dev expected an unlogged day to count as under.
- **D6** The goal's ring can't be tapped: **BY DESIGN.** The ring is progress only (in the tree it's "Other", not a button), and +1 or + logs. A Streaks user taps the ring first.
- **D7** On the closed card, "Screen time" shrinks to "…" beside "1h 30m / 2h max today": **CONFIRMED (cosmetic)** (`08b-home-closed.png`, `11e`).
  - The longer "… max today" text (cba15af) takes the row.
  - Fix: the name keeps at least a few letters (layout priority), or the amount wraps under it.
- **D8** For screen time, the minutes box gets the cursor first: **BY DESIGN** (`TaskRowCard.swift:1848`, `openAmount`). Hours go first only for a goal that steps by an hour or more. Idea: a limit of 2h or more takes hours first.
- **D9** "Every day" (Meditate) vs "a day" (Read) gave different goals: see D1. The cause is the time, not the words.
- **D10** Per Day changed the target from 7 to 1: **BY DESIGN** (a week's 7 is 1 a day).
- **D11** After closing the cards, the board was scrolled past its end, with the top cards above the screen (y −158 in `11e`'s tree) and blank space below: **SEEN ONCE.**
  - It happened after closing all cards with the keyboard just gone. Not seen in `12c`.
  - Cause not found. To try on the phone: open a long card, scroll down, add with the keyboard, then close all cards.
- **D12** No streaks, no history beyond a week, no time-of-day reminder, no note on a log: **ABSENT.** Stats & Charts is a Feature Idea; reminders are only 9 AM the day before a date.

## Riley (Apple Notes)

- **R1** The late water bill lost "every month" from its options button. Its date showed "Until Mon, Dec 28, then it's left behind · Repeat: Never": **CONFIRMED.**
  - Same as M5: the late copy's repeat moved to January's copy, and the options and picker don't say "late" (`TaskOptionsPicker.swift:226`, `ExpiryPicker.swift:355`). Two testers (Marcus, Riley); Sam's VoiceOver (S5) is the same family.
  - Riley: "I thought my monthly bill had been switched off."
- **R2** A repeating list's checks follow two rules: **CONFIRMED.**
  - A week made fresh copies the list with its checks (`resetRecurringTask`, `ChecklistStore.swift`: "keeps its items as they were, checked ones included", d4016f8).
  - A later week already saved keeps its own checks, because `followingRepeating` syncs the items' names, not their checks.
  - Riley's week of Dec 28 was saved on Dec 9 (the packing list went there), so it came back all unticked, while the week of Dec 21 (made from Dec 14) showed Dec 14's ticks.
  - The words disagree too:
    - the tour's "repeating tasks come back unchecked";
    - Help Q&A's "Repeating brings it back unchecked" (bringing from a past week);
    - the hint's "checks kept";
    - Help Modes' "checked ones still checked".
  - Not new in 1.2 (d4016f8 is 1.1), though 1.2's previews of later weeks make it easier to see.
  - The design question: Riley (Nov 14 and now) wants a grocery list back unticked. Either one rule (comes back unchecked, like a checkbox), or keep the checks and add Uncheck All.
- **R3** No way to untick a whole list: **ABSENT.**
  - The list's own circle checks everything, and a second tap puts the old checks back.
  - It's Riley's dealbreaker for groceries (a 30-item list).
- **R4** Pasting three lines left the last in the field: **BY DESIGN.**
  - `TypedLines` (`TaskRowCard.swift:2957`) adds the lines before the last line break; what follows the last one is "still being typed". A paste from Notes has no line break at the end.
  - Fix idea: when several lines arrive at once (a paste), the last one is added too.
- **R5** On Dec 29, "Last Week" was the week of Dec 14 (Dec 21 wasn't saved), and it said "0 done" though 4 groceries were bought: **CONFIRMED (S7)** for the week shown; **BY DESIGN** for the count (done counts tasks, not list items).
- **R6** The recipe link, an item, keeps Groceries from ever finishing: **BY DESIGN.** An item is a to-do. Idea: a link item doesn't count.
- **R7** The closed card says only "Groceries", not what's left: **BY DESIGN.** Idea: "Groceries 3/8".
- **R8** A list with no date (the packing list, three weeks on) isn't in Later: **BY DESIGN** (S10).
- **R9** Return with the options popover open made the list, and the popover stayed: **NOT CHECKED** (low impact).
- **R10** Home's field said "Add List · …" in later weeks: **NOT CHECKED** (minor). Probably the add row keeping the last type picked there.
- **R11** "Close Home" and "Close all cards" weren't hittable under the bottom bar: **NOT A BUG.** They're in the scroll view, and the test didn't scroll (as M13).

## Jordan (Apple Reminders)

- **J1** Swiping right on a task row went to the week before: **BY DESIGN** (`SwipeToDelete.swift:17–21`).
  - On a closed line, a swipe left is the line's (its trash), and a swipe right is the week's (the user, 2026-11-25).
  - It tripped Jordan, who expected the row to react since a swipe left does. A row swipe flipping the week tripped four testers on Nov 14; it's now one, in one direction.
- **J2** "Dentist Thursday 3 PM": One-Time, with "Thursday 3 PM" left in the name:
  - **BY DESIGN** for the mode: a day word says One-Time (`saysMode`, `ParsedTask.swift`).
  - **CONFIRMED** for the name (M2: a time after the day keeps the day in the name). That makes three testers: Marcus, Sam and Jordan.
- **J3** A missed repeating task (the Dec 15 trash) isn't mentioned anywhere: **BY DESIGN.**
  - `weekRollUp` (`WeekOverview.swift:231`) lists as left behind only One-Time tasks and ran-out dates. A repeating one simply comes back, and Last Week's Goals covers goals, not checkboxes.
  - Idea: "Missed: Take out the trash (Tue)".
- **J4** The "Added … · carry over" note looked final while the date ("Dec 26") was only offered on the line: **BY DESIGN.**
  - A written-out date is offered, then Set Date takes it (the conflicts study). VoiceOver hears "Its date … is offered on its line", but the note on screen doesn't say so.
  - It tripped Jordan and Sam (S2). Idea: the note ends "· date below: Set Date".
- **J5** Settings said "Seasonal, now Fall" in Christmas week, while the logo had string lights: **NOT A BUG** (S12). The season follows the real clock, and the lights `-demoToday`. On a phone both are the same clock.
- **J6** The passport is in both Carry Over and Later: **BY DESIGN** (M14).
- **J7** The tap on the last row's pin hit the bottom bar: **NOT A BUG.** The row was under the floating bar, and the retry after scrolling worked.
- **J8** No notification permission was ever asked: **NOT A BUG.** `requestPermissionIfNeeded` (`ExpiryNotifications.swift:26`) returns early with throwaway data (the same as Nov 14). On a phone it asks when the first date is set with reminders on. (Worth a look on the phone days.)
- **J9** Red dots before tasks on closed cards read as "late": **BY DESIGN** (`Theme.dotIncomplete`: red is "not done"). One tester. Design question: red reads as alarm.
- **J10** The passport has no urgency color four days out: **BY DESIGN.** Green until its date; orange "ran out" after.
- **J11** No time of day, no alert per task or lead time, no flag, no Today list, no shared lists, no Siri: **ABSENT.**
  - The only reminder is 9 AM the day before, for all dated tasks.
  - Pin to the top is the flag, but it's only in the card's pencil mode (UNDISCOVERABLE from the task options, where Jordan looked first).

## Elena (Things 3)

- **E1** Picking a day (W) took away the project's Dec 18 date, and setting the date took away the day: **BY DESIGN.** Help (Dates): "A day and a date are one choice: picking a day takes the date away." The caption changes, and there's no warning. One tester; her "When vs Deadline".
- **E2** "tomorrow", "today" and "wed" made a task One-Time, which was left behind on Monday: **BY DESIGN.** A day word says One-Time (`saysMode`). It tripped Elena and Jordan (J2).
- **E3** "Portfolio refresh next week" shows this week, as a last day ("until the week of Dec 14 ends"), and is gone from Dec 21: **BY DESIGN** (`RelativeDate`: a whole week is a date). Elena read "next week" as when to start.
- **E4** A dated task "ran out" and goes, while a weekday task brought back is "late" and stays: **BY DESIGN** (M11). The rule: only a day and an Every Month date stay late. Elena: "the more important deadline is the one that disappears." Four testers in all: Marcus, Sam, Jordan (the dentist), Elena.
- **E5** A carried list drops its checked steps (Wireframes), and they aren't in Last Week's Done: **BY DESIGN.**
  - `carriedCopy` keeps unchecked items ("Carry Over brings what's unchecked"), and Last Week's Done counts tasks, not items.
  - Sam liked the same rule ("lists that carry only what's left"); Elena wanted a project's done steps kept, greyed.
- **E6** In a past week, "Dec 18 · in 4 days" counts from today, while "Next week" counts from the viewed week: **BY DESIGN (minor).** `timeLeft` is from today and `weekName` from the page's week (`TaskRowCard.swift`, `dateMark`).
- **E7** Last Week opens by itself once a week: **BY DESIGN.** It's in the drop-down after that.
- **E8** The add row said "Add List" after a list was made, and "Add Task" again after a relaunch: **BY DESIGN** (`addTask`: "with the type and mode last picked"). Riley saw it too (R10).
- **E9** Two "Done" buttons in Last Week (the ✓ and the Done tab): **NOT A BUG.** The ✓ is labelled "Close" for VoiceOver (`LastWeekSheet.swift:48`, as the tree shows), and the test tapped the tab.
- **E10** "by the 31st" stays in the name until Set Date: **BY DESIGN** (the date is offered; J4).
- **E11** "Until", VoiceOver's "expires in 9 days" and "Expiration Reminders": **CONFIRMED (cosmetic)**, with M12 (`TaskRowCard.swift:1463–1465` too). Two testers (Marcus, Elena).
- **E12** No Today list. Tapping a day in the strip does nothing on its own:
  - **BY DESIGN:** the strip is one button that opens the drop-down (1.2; the user, 2026-11-15). The 1.1 day filter is gone.
  - **ABSENT:** Today; also Marcus and Jordan.
- **E13** This Evening, a Someday out of sight, notes, search, tags, project pages, separate start and due dates: **ABSENT.**
