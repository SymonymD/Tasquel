# Verification notes: switcher study 2026-12-01 (Tasquel 1.3 so far)

Checked against `release-1.3` at 99bf6da. Line numbers are from that commit.

## Priya (Google Keep)

- P1 "Diaz 40 cupcakes Saturday 9am" became the goal "Diaz 9am", 40 cupcakes; the goal editor opened by itself (twice): CONFIRMED, and not the simulator's stand-in.
  - Return on a line that names a day runs Smart Add (`TaskRowCard.swift:4493` `submitTyped`; the user's 2026-11-23 rule, after testers expected Return to read the day).
  - Smart Add's rules then read any "number + plural word" as a goal in that unit (`ParsedTask.swift:484` `unitAmount`, applied in `refine`). The rules run after the model on a phone too ("the words win over the model's amount"), so a phone does the same.
  - A new goal takes the keyboard for its target (`addTask`, `taskAwaitingFirstInput`), so the next typed line went into the goal's editor.
  - Who it hits: anyone typing quantities with a day: "Buy 12 eggs Saturday", "Chen 2 dozen lemon bars Friday" escaped only because "dozen" doesn't end in s.
  - Fix idea (one rule): Return reads only the day, date and mode; the type and amount come only from the sparkles. Or: from Return, a goal is offered as a chip ("Goal of 40 cupcakes?"), like a typed date.
- P2 Undo Smart Add deleted the task and the typed words: BY DESIGN (`TaskRowCard.swift:4138` `undoAdd`: "Takes the task back entirely … nothing left in the field"). The question: should Undo put the words back in the field, as typed, so they can be added plainly with Return?
- P3 Title cleanup inconsistent ("Friday" kept in Chen's name, "Thursday" dropped from Okafor's, "Tuesday" dropped but "8 AM" kept): BY DESIGN (`ParsedTask.swift:1074` `cleanTitle`: a day leaves the name only at the end or before a time, so "Friday team lunch" keeps its name, testers 2026-11-14). Times of day stay in the name. Minor; the chip shows the day either way.
- P4 Set Date on "on the 1st every month" moved the app to the week of Feb 1 and made the task One-Time: BY DESIGN (the far-off dates rule: a date after this week with no mode picked is One-Time, in its date's week, and the screen follows with "Moved to the week of Feb 1 · OK / Back to This Week"). Priya's test then typed into the Feb 1 week by mistake; the question is whether the screen should stay ("Moved to Feb 1 · View").
- P5 The delete toast lasts about 3 s: NOT A BUG. It's 5 s (`ContentView.swift:1059`), and stays with VoiceOver on; the simulator under load (load average 250–480) shortened what she saw. Her real point, nothing to fall back on after it, stands: Recently Deleted is ABSENT.
- P6 Bottom of an open card under the floating bar (a tap meant for "Close Market Day" started board Edit): NOT CHECKED. The tester marked it low confidence and largely her test's; a known XCUITest trap with the bottom bar.
- P7 A finished list's circle unticks all items with no undo: BY DESIGN (`ChecklistStore.swift:2814` `toggleTask`). Unticking straight after ticking puts the old checks back; after items were ticked one by one, unticking clears them all. This is the hidden form of Uncheck All, 1.3's step 4. No Undo message today.
- Not found:
  - Search: ABSENT (no `.searchable`; step 7 of the plan).
  - Move a task to another card: ABSENT (step 3, Move to…).
  - A time of day with a notification: ABSENT (step 5).
  - Uncheck All: UNDISCOVERABLE (P7: the list's own circle).
  - Recently Deleted / longer undo: ABSENT.
  - A colour per card: ABSENT (a card has a name, a symbol, This week only and a pin; `Models.swift:975`).
  - Changing several tasks to Repeating at once: ABSENT. Picking Repeating before typing is kept for that card's next tasks (`newTaskModes`, not saved across launches), which Priya found on her second list.
- Over the weeks, Monday: Restock came back 0/12, so she couldn't tell which 4 she hadn't bought. BY DESIGN (repeating tasks come back unticked; a repeating *list* keeps its checks, the user's rule 2026-11-26). Her ask: mark what was left unticked last week.

## Linda (paper wall calendar, Accessibility L text)

- L1 The date picker in a task's options popover is unreadable at large text (day numbers broken over two lines, "Re-/peat"): CONFIRMED (screenshot 10b). The popover keeps its iPhone width; the cardiologist's picker, from Set Date's own path, was wider and readable. Fix idea: at accessibility sizes, open the calendar as a sheet, or let the popover take the screen's width. NEW? It has been like this since the calendar went into the popover (1.1); not new in 1.3.
- L2 "Cardiologist Dr. Patel Thursday Jan 21 at 10:30": Set Date left "Cardiologist Dr. Patel", the 10:30 gone: CONFIRMED. iOS's date detector reads "Thursday Jan 21 at 10:30" as one date, time included, and `TypedDate.find` (`TypedDate.swift:141`) takes the whole match out of the name. The rule for a bare day already keeps a time in the name ("Dentist Thursday 3 PM" is "Dentist 3 PM", as there's no time field); a written-out date doesn't. Fix idea: end the date's range before "at <time>" so the time stays in the name, until step 5 gives tasks a time.
- L3 "Bake sale Saturday Feb 20, bring 2 pies" became "Bake sale , bring", a goal of 2 pies: CONFIRMED, two causes.
  - The stray " ,": `TypedDate.title(_:without:)` (`TypedDate.swift:319`) joins the words before and after the date with a space, so a comma after the date is left after a space. Fix: no space before a comma.
  - "2 pies" became a goal: the same rule as P1 (`unitAmount`), from Return-with-a-day or the sparkles.
- L4 "…8am and 8pm every day" became 1 a day; "Refill Frank's prescription every month" became a plain Carry Over: CONFIRMED as parser gaps, the same on a phone (the rules decide both after the model). "Morning and night" is read as twice a day, but two times of day are not. "Every month" with no date has no day to repeat from (`TypedDate.withRepeat` needs a date or a day of the month), so the words stayed in the name.
- L5 Set Date jumped to the date's week, and the next tasks typed went there; the field's warning cut to "Add Task ·…": BY DESIGN (the far-off dates rule, as P4) and CONFIRMED truncation at accessibility sizes (screenshot 08c). Two testers in two hours typed into the wrong week after this jump.
- L6 The refill twice after five weeks, "Jan 22 · late" and "Today · monthly": BY DESIGN. Any Every Month task left unchecked is treated as an unpaid bill (`markUnpaidBills`: late and carried until checked) and the next month's comes too (`placeNextDates`). Right for a bill (two payments owed); for a refill it reads as a duplicate. Also, the drop-down calls the late one "until Fri, Jan 22", a past "until": a wording slip, minor.
- L7 Last Week after five weeks: "Since the Week of Jan 18 · 0 of 16 days hit", goals of one week only: BY DESIGN. The roll-up covers every week since the app was last opened; weeks never opened have no goal copies, so only Jan 18's count. "0 of 16 days hit" after a trip away reads as failure.
- L8 "+1" works on a day that isn't one of the goal's days: BY DESIGN ("a day off the plan still counts").
- L9 Text cut or crowded at Accessibility L: CONFIRMED for:
  - Last Week's Carried row ("Refill / Frank' / s / pre- / scrip- / tion" beside Go and Drop; screenshot 20-…CarriedOver);
  - the Last Week sheet at half height, showing only its header and tabs (15a). It can be dragged up;
  - the add field's "Add Task · Next Week" cut to "Add Task ·…" (08c);
  - the delete message cut to "Delete…House"".

  Not checked: the tour pages (they scroll by design at large sizes), closed cards' one-line previews (by design), the options popover's Done, and Go to Week's title.
- L10 Edit's "+" not hittable at first: NOT REPRODUCED. It worked on her later runs, and iOS's "slide to type" tip was over the screen at the time.
- L11 Wording: a date picker headed "Until … Pick the task's last day" for an appointment: BY DESIGN (a date is a task's last day), but it doesn't fit an appointment. "Go" / "Drop" unclear to her.
- Not found:
  - Help: UNDISCOVERABLE, and her test's doing. It's in Settings ▸ Help ("How to Use Tasquel", "Show Welcome Tour"; `SettingsSheet.swift:159`), between Categories and Feature Ideas. At her size Settings is 7 screens tall, and a swipe went from Categories (13j) to Feature Ideas (14a) past it. "The tour can only be read once" is wrong for the same reason. Still worth noting: Help is reachable only through Settings.
  - A time on a task, and a reminder at a time: ABSENT (step 5).
  - Morning and evening as two named parts of a goal: ABSENT.
  - A month view: ABSENT (Go to Week shows months only to pick a week).
- "Tasquel 1.2 (16)" in About: EXPECTED (the version bump for 1.3 hasn't been made).

## Tom (TickTick)

- T1 Short day names mid-name not read ("Shift Wed 7p-7a", "Shift Thu 7p-7a", "Shift Tue 7a-7p", "Shift Fri 7p-7a" got no day; "Shift Saturday 7a-7p", "Shift Wednesday 7a-7p", "Pick up scrubs fri" did): CONFIRMED, a parser gap, the same on a phone (the rules decide the day). `ParsedTask.weekdayNamed` (`ParsedTask.swift:897`) reads a short name only after on/every/each/this/by/due/until/before, after "for", or ending the words with an optional part of the day or a time (`dayTail`: "8am", "at 2", "2:30 pm"). "7p" and a range "7p-7a" aren't times it knows, so "Wed" isn't at the end. A full name is read anywhere. Help says "Short day names ("fri") … are days" without the limit. Fix idea: let `dayTail` take "7p"/"7a" and a range ("7p-7a", "9-5", "7pm–7am"). He lost 4 taps on each of four shifts. Five shifts in all; the one full name worked.
- T2 "Stretch 10 min after each shift" became a carry-over goal of 10 min until done: CONFIRMED as a parser gap ("after each <thing>" isn't a frequency). Minor.
- T3 A new goal from Smart Add takes the keyboard; the next typed line had nowhere to go: the same as P1 (`taskAwaitingFirstInput`). Two testers.
- T4 Moving a task between cards: ABSENT (step 3). Help's "drag a task by its handle to move it" (`HelpSheet.swift:52`) means reorder within the card, and sent him dragging the handle onto another card. Wording fix: "to reorder it".
- T5 Search: ABSENT (step 7). The drop-down's Carry and Dates tabs stood in for one week.
- T6 A time and an alert (meds at 7 PM): ABSENT (step 5). Settings ▸ Reminders offers only the 9 AM reminder the day before a dated task. His only dealbreaker.
- T7 Won't Do / skip a day on a goal: ABSENT. A missed day and a skipped one look the same.
- T8 The Add Category sheet's ✓ ended Edit: BY DESIGN (`ContentView.swift:11`, "Edit ends when it closes"). He had to tap Edit again to delete the starter cards. One tester.
- T9 Add Category's + not hittable to XCUITest (Done Editing's frame covers it): KNOWN, test-only. On iOS 27 Done's accessibility frame takes in the +'s glass; taps go to each (1.3 step 1, `ContentView.swift:1536`).
- T10 The card edit mode's ≡ handle isn't an accessibility element: BY DESIGN. It's hidden from VoiceOver, which uses Move Up / Move Down on the task (`TaskRowCard.swift:1417`).
- T11 The "Icon: Folder" button's image is labelled "Move": NOT A BUG for VoiceOver users. The button reads "Icon: Folder"; "Move" is the SF Symbol's own name for its image, seen only in the tree.
- T12 Wednesday's one-time shift "late" on Friday: BY DESIGN (a past day unticked is late in Dates). Reads oddly for a shift that simply happened.
- T13 An every-day goal made on Wednesday reads "0/5 days", with Mon and Tue still tappable: BY DESIGN. Minor.
- T14 The swiped-open trash stayed after a tap elsewhere and a long-press; his test's next tap, meant for the options button under it, deleted the goal (Undo shown): BY DESIGN (`SwipeToDelete.swift:11`: it closes when tapped, swiped back, the line is tapped, or another line opens; not on a tap elsewhere). The trash grows over the line's icons, so the options button sits under it. Mail closes on any tap elsewhere. The tap was his test's; worth considering closing on a tap elsewhere.
- T15 "Last Week's tabs only appear on that first open": NOT A BUG, UNDISCOVERABLE. The drop-down's "Last Week" button reopens it all week (`WeekPanel.swift:177`); he used ‹ to last week instead.
- T16 No streaks or habit history beyond last week's dots: ABSENT ("Stats & Charts" is listed in Feature Ideas).
- T17 Icon menu taller than the space above the keyboard ("Pets" under it); no medical icon: NOT CHECKED (simulator keyboard); minor.

## Zoe (Notion)

- Z1 Later listed a task she had deleted ("Read ch. 7-8 · CHEM 310 · Mon, Jan 18", beside her retyped BIO 340 one), until Jan 18: CONFIRMED (tree 25b-later-tab). `comingUp(after:)` (`WeekOverview.swift:201`) reads saved later weeks as stored, without syncing them. Her view had gone to the week of Jan 18 earlier ("Added to next week"), which saved that week with the reading carried in. `deleteTask` (`ChecklistStore.swift:2838`) removes only this week's task; next week's carried copy goes when that week next syncs (it was gone on Jan 18). Tapping the stale row would show a week where it's no longer there. Probably live since 1.2 (Later is 1.2's). Fix idea: Later reads each later week as it would be shown (synced or previewed), or a delete in this week drops untouched carried copies in saved later weeks.
- Z2 After Repeating (on Sunday, by her test's mistake) → One-Time, the exam's row showed "Sun" and its date, while the options showed only the date ("Until Fri, Jan 29, then it's left behind"): CONFIRMED (trees 15c, 15d). `updateTaskMode` (`ChecklistStore.swift:2877`) keeps `dayOfWeek`; the popover hides the day when a non-repeating task has a date (`dateIsTheDay`, `TaskOptionsPicker.swift:281`). Picking "Any day" then cleared the date as well, by design. Fix (one rule): a task that isn't Repeating and has a date has no day; leaving Repeating with a date drops the day. Minor; reached only through Repeating with a day and a date.
- Z3 Add Category's + not hittable to XCUITest: KNOWN, test-only (T9). Two testers.
- Z4 "Work Sat and Sun 7-1" stayed a plain task, no message: BY DESIGN. Return reads words only with one day or a date (two days are a goal, from the sparkles). Repeating on two days: ABSENT (Repeating has one day; several days are a goal). Two tasks were her workaround.
- Z5 "CHEM problem set every Tuesday" on Wednesday: "Added to next week. Tuesday had already gone by this week" and the view jumped to Jan 18; Set Date on "BIO 340 exam Jan 29" jumped to the week of Jan 25: BY DESIGN (the far-off dates rule, as P4 and L5). Three testers of four now met the jump; Zoe asked for "Moved to week of Jan 25 · View" without the jump, as Priya did.
- Z6 The Sunday Reset (a repeating list) came back on Monday with last week's 4 checks: BY DESIGN (a repeating list keeps its checks, the user's rule 2026-11-26). The options say "Comes back every Sunday, checks kept". "Nearly a dealbreaker" for her; she found the list circle's tap-twice reset (P7) on her third try. Two testers met that hidden reset (Priya, Zoe). Step 4 (Uncheck All) answers it; she asked for "Fresh each week / Keep checks" at the mode.
- Z7 Changing a card's icon took 3 tries (long-press, tapping the name in board Edit, then Saved Categories ▸ Edit): PRESENT, UNDISCOVERABLE. The card's own pencil shows the icon as a menu while renaming (`CategoryCard.swift:272`), and Help's Q&A says so ("How do I rename a card?"). She opened Help only for moving tasks.
- Z8 Only Retro changes the app icon: BY DESIGN ("Match App Icon to Theme" has the Retro icon only). Her ask: an icon to match Seasonal, and her own colours (sage accent). Data point for the app icon picker.
- Z9 Icon menu items below the fold ("Nature"), like Tom's "Pets": NOT CHECKED; a system menu that scrolls, missed by her test's tap. Two testers.
- Z10 "Read ch. 7-8 by Monday" left the board after its date (Last Week ▸ Left, "ran out Jan 18", Bring): BY DESIGN (a date is a task's last day; only monthly dates stay until done). She wanted unread readings to stay until done. One tester.
- Z11 The exam not in Later after "Any day": BY DESIGN (it became a task in a later week without a date; Later lists dates).
- Z12 Moving a task between cards: ABSENT (step 3); she deleted and retyped. Help didn't answer it.
- Z13 Search: ABSENT (step 7).
- Z14 Several cards open at once sent her test's "Add Task" to the wrong card: TEST ARTIFACT (her own note).
- Not found, also: accent colours, covers, a flag or highlight on a task (she used 🚨 and a pin), status beyond done, a month view or recap ("Stats & Charts" in Feature Ideas), a widget.

## Marcus (Todoist; re-run from 2026-11-26)

- M1 A late monthly bill reads "Pay Amex · Personal · until Fri, Jan 15" in the drop-down's Dates, while its card says "Jan 15 · late": CONFIRMED (trees 22a, 23c, 22f). `WeekPanel.detail` (`WeekPanel.swift:466`): a date outside the week gets "until <date>", with no check of `isOverdue` (`Models.swift:947`), which the overview uses to list it as due (`WeekOverview.swift:170`). The Nov 26 study's bug 2 (cba15af) gave a late bill "Late since … · carries over until it's done" in its options, its date and VoiceOver; the drop-down row was missed. Linda saw the same ("until Fri, Jan 22", L6). Two testers. Live since 1.2. Fix: "Jan 15 · late" for an overdue bill there, as on the card.
- M2 "by Friday" and "in 2 weeks" applied at once; "by Feb 26" and "on the 15th every month" only offered, keeping the words until Set Date: BY DESIGN (Help: a day is applied; a date in the words is offered, "until you tap Set Date or ✕"). The split between a day and a date tripped him; the Nov 26 study's rec A2 ("the Added note says when a date is only offered: · date below") wasn't built. Tom and Zoe met the offer too, without complaint.
- M3 Add Category's + not hittable to XCUITest: KNOWN, test-only (T9). Three testers.
- M4 Moving a task between cards: ABSENT (step 3). A dealbreaker for him. Help says nothing on it. Delete and retype loses sub-tasks, pins and checks, and a relative phrase ("in 2 weeks") gives another date when retyped.
- M5 A time and a reminder before it (the 1:1 at 3:30, 15 min early): ABSENT (step 5). A dealbreaker for meetings. "…at 3:30pm remind me 15 min before" was added as typed.
- M6 Search: ABSENT (step 7). A dealbreaker "once there are about 30 tasks". The drop-down's Later found his dated passport task.
- M7 Two quick deletes: Undo brought back only the last: BY DESIGN (one Undo). Recently Deleted: ABSENT. Two testers (Priya, Marcus).
- M8 The pinned "by Friday" roadmap left the card when its date ran out, and Bring brought it back without its date, nothing showing it slipped: BY DESIGN (a date is a task's last day; Bring drops a ran-out date, `bringIntoCurrentWeek`). Two testers this study (Zoe, Marcus); four in the Nov 26 study, whose rec B1 (deadlines that stay until done) is still the user's call.
- M9 Return left "Gym 3x this week" as typed: BY DESIGN (Return reads only a day or a date). The Nov 26 study's rec A4 (Return reads counts) wasn't built. Marcus again; he didn't try the sparkles.
- M10 Pin as priority: PRESENT (card pencil), found this time with 3 taps; not shown in the drop-down. No priorities or labels: ABSENT.
- M11 His test may have ticked "Stats & Charts" in Feature Ideas: TEST ARTIFACT, throwaway data; nothing was sent (Send was never tapped).
- M12 His test typed four lines into Work's field, which was still focused: TEST ARTIFACT (his note).
- Since Nov 26: the moving-task dealbreaker is unchanged (planned, step 3). The late bill's own wording is fixed everywhere except the drop-down (M1). He found the drop-down's Last Week button this time. The screen jump after a far-off date didn't come up for him this time (he used Set Date on Feb 26 and the 15th without remarking on it).

## Jordan (Apple Reminders; re-run from 2026-11-26)

- J1 On Feb 1 the sheet said "Last Week · Week of Jan 18" although he'd skipped the week of Jan 25; the trash missed on Tue Jan 26 was mentioned nowhere: CONFIRMED as wording, the span itself BY DESIGN. `rollUpWeeks` (`WeekOverview.swift:262`) covers the saved weeks from the week last opened in (Jan 18); Jan 25 was never opened or saved ahead, so it's left out, and `coversWeeks` (`WeekOverview.swift:108`) is true only when more than one week is covered, so the heading isn't "Since the Week of Jan 18" (as Linda's was, with later weeks saved). The carried tasks did come through. Fix: "Since the Week of …" whenever the first week covered isn't the week before. Missed repeats in Last Week: ABSENT (the Nov 26 study's rec A6, Jordan then too).
- J2 Add Category's + not hittable to XCUITest: KNOWN, test-only (T9). Four testers.
- J3 No notification permission prompt: NOT A BUG. Throwaway data never asks (`ExpiryNotifications.swift`, `requestPermissionIfNeeded`).
- J4 "Take out the trash every Tuesday night" on Wednesday: "Added to next week… Tuesday had already gone by", and the view stayed on next week, so "Rent…" went into next week: BY DESIGN (the jump, P4). His test didn't tap OK, which would have kept him there too; Back to This Week returns. Four testers of six met the jump (Priya, Linda, Zoe, Jordan); the Nov 26 study's rec A3 (stay, with "· Go") wasn't built.
- J5 "3:40 PM" stayed in the name and nothing uses it; "night" left the name: BY DESIGN (no time field; a part of the day goes with the day, 2026-11-23). His ask: say what Smart Add didn't use.
- J6 A time and an alert before it: ABSENT (step 5). His dealbreaker, as on Nov 26. Settings ▸ Reminders has only the 9 AM reminder the day before a date; a task with a day and no date gets none, which nothing says (his J5 ambiguity).
- J7 Reusing last week's 12 grocery items: about 42 taps, each item turned Repeating from the past week, with a jump and an "OK" dialog per item: BY DESIGN (`bringIntoCurrentWeek`: the screen goes there with a note). His asks: "Bring all back unchecked" in Last Week ▸ Done, or Uncheck All. (His groceries were 12 tasks, not a list; a Repeating list with Uncheck All would have done it.)
- J8 Moving a task between cards: ABSENT (step 3); copy, delete, paste. Help didn't answer.
- J9 Search: ABSENT (step 7). He found the slip among "14 carrying over" in the drop-down.
- J10 Pin as a flag: PRESENT, found through Help ("Pin a Task"). Not shown in a closed card's preview: NOT CHECKED (cosmetic).
- J11 A shared Groceries list: ABSENT (paid version plans).
- J12 A stray task "T" from his test pressing the field during the keyboard's animation: TEST ARTIFACT (his note).
- Since Nov 26: no alert at a time is still his dealbreaker. Carry Over by default kept everything for him again. The jump after a day gone by got him again. Pin needed Help both times. Missed repeats are still not in Last Week.
