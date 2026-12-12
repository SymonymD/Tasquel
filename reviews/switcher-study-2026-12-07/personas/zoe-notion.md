# Switcher study: Zoe (Notion → Tasquel), 2026-12-07

Evidence folder: `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/shots/`. Each file name below is a `.png` screenshot with a matching `.txt` accessibility tree. I didn't read any code or docs. I never opened Help.

## 1. First impressions (first minute)
- **Screenshots:** `00-first-launch`, `00-tour-1` … `00-tour-4`, `00-main`.
- **The tour, skimmed:**
  - "Welcome to Tasquel: Your weekly task planner that keeps you on track."
  - "Three Kinds of Task".
  - "You Decide What Happens Next".
  - "Organized by Category".
  - "Your Calendar, Alongside".
- **The main screen:**
  - "Week of Dec 7" with day pills (today "9th" in green), and a chevron.
  - Five starter cards (Errands, Work, Fitness, Study, Appointments), each saying "No tasks yet · Tap to add".
  - Bottom bar: gear, `< calendar >`, Edit.
- **What I thought it was:** "A week board made of cards. It's like my Notion weekly template, except it's split by category, not by day, and there are no pages, databases or properties."
- **Familiar:** checkboxes, emoji icons, and "Carry Over" sounds like my manual drag-to-next-week.
- **Foreign:**
  - Days aren't sections: they're something a task has (a day or a date).
  - There's no table and no "Class" or "Status" property.

## 2. Per goal

**Goal 1: cards for each class, Work and Life. Done easily (minor friction).**
- **Steps:** Edit → the glass + that slides out of Done ("Add Category") → "Create New Category".
  - I typed the name, then tapped "Icon: Folder".
  - The 19 built-in icons had nothing science-like (Folder, Star, Heart … Ideas, Sparkles), so I used "Choose Emoji…" for 🧬 🧪 📊 🌿.
  - Then "Add Category".
  - Each add said "Added Bio 401 · add another, or tap ✓".
- **Deleting a starter:** Edit → red minus → popover "Delete Errands? … Delete Category". I deleted four.
- **Evidence:** `01b-edit-mode`, `01f-icon-menu`, `02a-bio-emoji-picker` ("Emoji Icon: Pick an emoji from the keyboard."), `02a-bio-before-add`, `02g-delete-dialog`, `02j-my-cards`.
- **Later, changing Work's icon to ☕:** the card's pencil → "Icon: Work" → Choose Emoji (`14a-work-edit`, `14b-work-icon-changed`).

**Goal 2: make it mine (look and app icon). Done easily, but it can't be sage.**
- **Where it is:** Settings ▸ Appearance (System, Light, Dark, "Seasonal Fall", Retro) and the App Icon carousel (Match Theme, Tasquel, Retro, Notepad, Goal, Light).
- **Footer:** "Match Theme: Retro's icon with the Retro theme, Tasquel's otherwise. iOS confirms each icon change."
- **Retro's options:** a [TERMINAL_COLOR] row with Green, Amber, Blue, White, Red, Purple. There's no sage.
- **What each choice asks of you:** every icon change brought up an iOS alert, which I tapped OK. Changing the look with Match Theme on brought one up too.
- **Match Theme follows the look:**
  - Retro look → Retro icon on the home screen (`04f-home-retro`).
  - Seasonal look → the default Tasquel icon (`04i-home-seasonal`).
- **A hand-picked icon stays put:** I picked Light (the cream one, the closest to my neutral/sage screen). It stayed when I switched to Dark and back to Retro (`04j`, `04q-home-dark-manual`), and it was still there on Jan 1 (`12d-home-jan1`).
- **Final choice:** Retro look with the Light icon.
- **Verdict:** "Way better than last time, but nothing actually matches sage."

**Goal 3: dump into Life, then send each task to its class. Done, with one nasty surprise.**
- **The dump:** I typed six lines into the Life card's "+ Add Task", pressing Return after each (`05c-line1`, `05d`, `05e-life-after-dump-scrolled`).
  - **Order:** new tasks go on **top**.
  - "Orgo problem set": FRI 11:59 PM with a bell.
  - "Shift": [SAT] 7:00 AM with a bell; "Shift": [SUN] 8:00 AM with a bell.
  - "Bio lab report by Dec 15": kept "by Dec 15" in its name and offered "DUE TUE, DEC 15? [SET_DATE] ✕".
  - "Stats final Dec 17": 9:00 AM with a bell, offered "**UNTIL** THU, DEC 17? [SET_DATE]".
  - "Email Prof Kim re: extension": plain carry-over.
- **Set Date:**
  - On the Bio report it was fine: "DEC 15 · IN 6 DAYS".
  - On Stats final it **moved it out of this week** to next week, with a pop-up "MOVED TO NEXT WEEK: A one-time task goes into the week of its date. [OK] [BACK]" (`06b-after-set-stats-date`). See collision 1.
- **Moving, my first try:** swipe left showed only a trash can (`06d`).
- **Moving, second try (found it):** swipe right showed a green Move icon → a "MOVE_TO" menu of cards (`06f-orgo-swiped-right`, `06f-orgo-move-menu`, `06f-orgo-moved`).
  - The toast read "moved "Orgo…Organic Chem [UNDO]".
  - Task options also has "[MOVE]" ("Move to another card"; `10g`).
- **Due dates and times survived every move** (`06j-work`, `06k-bio`, `06o-next-week-stats`). Moved tasks land on top in their new card.

**Goal 4: Sunday Reset list. Done easily.**
- I typed "Sunday Reset every Sunday: laundry, meal prep, …, change sheets" and tapped ✨ (Smart Add).
- The note said "Added Sunday Reset · repeating list of 8". It made a list with the day [SUN] and the Repeating icon (`07b`, `07c`).
- "Faster than duplicating my Notion template."

**Goal 5: Sunday, do the reset. Done, with trouble.**
- **Ticking:** checked items drop below the unchecked ones, newest check first (`08d-one-ticked`, `08e-six-ticked`).
- **Next week, before I ticked anything:** a clean 0/8 list (`08b-next-week-reset-before`).
- **Next week, after I ticked:** "**6 of 8**". My ticks came along, and the list was folded (`08f-next-week-after-ticks`).
- **Resetting:** swipe right on the list showed two unlabeled green icons. The second is "Uncheck All in Sunday Reset" (`08g`).
  - It unchecked this week **and** next week ("0 of 8"; `08h`, `08i`).
  - The toast read "unchecked "Sunday Reset" [UNDO]".
- **Close and reopen Life:** the list was folded to "Sunday Reset 0 of 8 >" (`08j`, `08k-life-reopened`). I had to tap the chevron to see the items.

**Goal 6: search. Done (second try).**
- **Finding it:** tapping the day strip drops a panel (DATES / GOALS / ONCE / CARRY / LATER) with a magnifier at the end (`09a-lab-dropdown`).
- **"lab":** "1 found: Bio lab report · Bio 401 · This week" (`09a-lab-results`). The tap opened Bio 401 with the task in view (`09a-lab-tapped`).
- **"grandma":** "Sunday Reset · Life · This week · has call grandma" (`09b-grandma-results`). The tap opened Life with the list **unfolded** (`09b-grandma-tapped`).
- "Nice that it searches list items. But I'd never have guessed search lives under the dates."

**Goal 7: Monday. Done.**
- **Last Week opened by itself:** "[WEEK_OF (DEC 7)] 0 done · 2 carried over · 3 left behind", with groups DONE, GOALS, CARRIED, LEFT (`10a`, `10b-rollup-*`).
  - Left: both Shifts [BRING], and Orgo problem set, "**ran out Dec 11**".
  - Carried: Email Prof Kim and Bio lab report, with [GO] and [DROP].
  - Done: "Nothing checked off last week". My Sunday Reset work was gone (collision 3).
- **Nothing doubled or went back to Life** (`10c-monday-cards`, `10d`–`10f`).
- **The 8am reminder:** Task options → "Time: 9:00 AM, At the time" → wheels, with an Alert menu (None, At the time, 5/15/30 min, 1 hour before).
  - I chose "1 hour before", which showed "Alert at 8:00 AM", then [SET] (`10h-time-page`, `10j-alert-hour-before`).
  - The row still shows "THU 9:00 AM 🔔" (`10l`).
  - **On the lock screen** I'd expect "Stats final" at 8:00 with a Mark Done action. Settings ▸ Reminders' footer says "Mark Done on a checkbox's checks it off" (`03c-settings-2`).

**Goal 8: shifts. Done easily.**
- **Last weekend's shifts:** listed under Last Week ▸ Left with [BRING]. They're not in Work anymore.
- **This weekend's:** open Work → + → typed "Shift Sat 7am" and Return, "Shift Sun 8am" and Return. That gave [SAT] 7:00 AM 🔔 and [SUN] 8:00 AM 🔔, with the note "Added Shift · one-time" (`11c-work-shifts`).
- **The catch:** the alert is at the shift time. For a 7am shift that's too late, so I'd have to edit each one.

**Goal 9: Jan 1. Done.**
- **What it showed about the missed weeks:** Last Week opened itself: "[SINCE (DEC 14)] 0 done · 1 carried over · 4 left behind" (`12a`, `12b-rollup-LeftBehind-more`).
  - Left: the Dec 19/20 Shifts; "Bio lab report, ran out Dec 15"; "Stats final, ran out Dec 17".
  - Carried: Email Prof Kim.
  - Footer: "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out. Bring one to this week, carrying over until it's done."
- **My choices held:** the Retro look and the Light icon were still there.
- **Festive:** pixel confetti around the [t] mark (`12c-mark.png` in `small/`). The Dec 14 week had pixel string lights (`06b`, `10a`). Subtle, cute, nothing odd.

**Goal 10: taps.**
- **Add an assignment with a due date to a class:**
  - Steps: tap the card (1), tap + (2), type "Read chapter 12 due Jan 8", Return, tap [SET_DATE] (3).
  - Total: **3 taps + typing** (2 if the card is already open) (`13b`, `13c-date-set`).
  - My guess at Notion (memory may be dated): + New, title, Class, pick, Due, pick a date, close ≈ 6 taps, plus load time.
- **Move to another class:**
  - Steps: swipe right (1), Move (2), the card (3).
  - Total: **3** (`13e-move-*`). That's about the same as Notion's Class property.

## 3. Translation table
| Notion | Tasquel |
|---|---|
| Weekly planner page with a toggle per day | Week view; days are a tag on a task ([SAT], FRI); the DATES drop-down. No per-day sections |
| Assignments database | One card per class. **No table view or properties** |
| Class property (one tap) | Swipe right → Move → card, or Options ▸ [MOVE] |
| Due property | A day, date or time on the task (typed or Set Date). **But a date is a "last day", so the task "ran out"** |
| Status (Not started / In progress / Done) | Checkbox only. **Missing** |
| Sunday Reset template, duplicated weekly | Repeating list on SUN, plus Uncheck All |
| Page icons | Built-in icons and Choose Emoji (hidden on cards in Retro) |
| Covers | **Missing** |
| Search across everything | Magnifier in the day-strip drop-down (tasks and list items, across weeks) |
| Reminders | Time + Alert (at the time … 1 hour before) |
| Inbox | No inbox; type into any card (Smart Add) |
| Widgetsmith widget | None seen in Settings or the tour (I didn't check the widget gallery) |
| Theming | 5 looks, 6 terminal colours, 6 app icons + Match Theme |

## 4. What I'd miss from Notion (ranked)
1. **Overdue assignments staying put until I mark them done.** Here a due date "runs out" and the task drops off. *Dealbreaker during finals.*
2. **Status / In progress.** *Annoying.*
3. **A sage or custom colour, for both the look and the icon.** *Annoying*, given my one test.
4. **A home-screen widget.** *Annoying.*
5. **A table of every assignment sorted by due date.** The DATES group half-covers it. *Annoying.*
6. **Covers, and notes inside a task.** *Nice to have.*
7. **Toggles per day.** *Nice to have.*

## 5. What Tasquel gives me that Notion doesn't (ranked)
1. **Typing speed.** One line gets me a date, day, time and alert. One sentence made a repeating list of 8.
2. **Automatic weekly rollover**, plus a "Since Dec 14" catch-up with Bring.
3. **An app icon I can pick**, and Match Theme. That fixes my old complaint, though not in sage.
4. **Alerts on tasks**, with Mark Done from the notification.
5. **Search that sees list items.**
6. **Holiday touches.** Small.

## 6. Ideas for the next update
- **Due ≠ gone.** An unfinished task with a due date should stay as "late", not "ran out" (4.1, collision 2).
- **Set Date shouldn't silently change a task's mode or move it out of this week.** Say "ON THU" for an exam rather than "UNTIL" (collision 1).
- **On a repeating list, an option for "next week starts unchecked",** so this week's ticks stay as history (collision 3).
- **Show category emoji on Retro cards** (collision 5).
- **A sage/custom tint,** or an app icon that follows iOS's tinted home screen (goal 2).
- **Words on the swipe-right buttons** ("Move", "Uncheck All"). I had to guess the icons.
- **Show the alert time on the row** ("🔔 8:00").
- **A widget for the DATES group** (4.4).
- **A visible search entry point,** not only inside the day strip.

## 7. Anything that looked broken or wrong
1. **Set Date changed Stats final from Carry Over to One-Time and moved it to next week.** Life lost it (`05e.txt` line 63 → `10g.txt`; `06b`, `06c`). High confidence it's the app.
2. **"UNTIL THU, DEC 17?" for "Stats final Dec 17".** Odd wording; "by Dec 15" got "DUE". High.
3. **A carry-over task with a due date "ran out" and left the class card** (`09a-lab-dropdown`, `10b-rollup-LeftBehind.txt`, `12b-…-more`). High (probably by design, but wrong for assignments).
4. **Uncheck All erased this week's ticks, so Last Week said "Nothing checked off last week"** (`08h`, `10b-rollup-Done`). High.
5. **Retro cards don't show the category icons** (`04e` vs `02j`). High.
6. **The Move and Uncheck toasts show a trash-can icon** (`06f-orgo-moved`, `08h`). Medium.
7. **"[CANCE…" is cut off on the Time page in Retro** (`10h`). High.
8. **The "Done Editing" accessibility frame (246,788, 136×52) covers the "Add Category" + (246,788, 52×52).** It wasn't hittable, so I tapped by coordinate (`01b-edit-mode.txt`). Medium; it could partly be the tool.
9. **Settings shows "What's New in 1.2" and "Version 1.2, Build 16"** (`03d`, `03e`). Low; may just be this build.

## 8. Verdict
- **Would I switch?** For speed, yes: adding is faster than Notion. For "make it mine", it's half there: the icon fits, but there's no sage, and Retro hides my emoji.
- **Still using it after a week?** Yes, for shifts and the Sunday Reset.
- **What would send me back:** assignments silently "running out", and Stats final vanishing from this week when I set its date. In finals week, losing track of a deadline is the one thing I can't risk.

## 9. Test file
`/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/project/TasquelUITests/SwitcherTests.swift`

## 10. Over the weeks
- **Sunday, Dec 13**
  - Expected: my tasks just sitting there.
  - Found:
    - The DATES drop-down already called Orgo problem set "ran out" and Saturday's Shift "late" (`09a-lab-dropdown`).
    - Next week's Sunday Reset mirrored my ticks.
- **Monday, Dec 14**
  - Expected: unfinished things to come along.
  - Found:
    - Bio items and Email carried over, and Stats final was in Stats.
    - Orgo was gone ("ran out"), and the shifts were left behind with Bring.
    - The reset showed "0 done" (`10a`–`10f`).
- **Friday, Jan 1**
  - Expected: a pile of overdue stuff.
  - Found:
    - A clean board: only Email Prof Kim carried over.
    - The Bio report and Stats final were "ran out", in Last Week only (`12a`–`12g`).
    - My look and icon held.

## 11. Collisions
1. **Set Date vs carry-over and this week.**
   - Did: Set Date on "Stats final Dec 17".
   - Expected: it stays in Life this week with a date.
   - Happened: it became One-Time and moved to next week, with a pop-up (`06b`, `06c`, `10g`).
   - Sure: high.
2. **Due date vs carry-over.**
   - Did: gave carry-over assignments a due date (typed, or with Set Date).
   - Expected: overdue tasks still show.
   - Happened: they "ran out" and dropped to Last Week ▸ Left (`10b-rollup-LeftBehind.txt`, `12b-rollup-LeftBehind-more`).
   - Sure: high.
3. **Repeating list vs reset.**
   - Did: ticked 6/8 on Sunday, then used Uncheck All to reset next week.
   - Expected: next week starts fresh and this week keeps its record.
   - Happened: next week showed "6 of 8" until I unchecked, and unchecking wiped this week too, so Last Week said "0 done" (`08f`, `08h`, `08i`, `10b-rollup-Done`).
   - Sure: high.
4. **Closing a card vs the list.**
   - Did: closed the Life card.
   - Expected: the list stays open when I come back.
   - Happened: closing Life folded the list, and the fold reached next week's copy (`08f`, `08k`).
   - Sure: high.
5. **Retro look vs my icons.**
   - Did: picked emoji icons, then the Retro look.
   - Expected: my icons on the cards.
   - Happened: the emoji vanished from the cards; they show only in card edit and in Last Week (`02j` vs `04e`, `14b`).
   - Sure: high.
6. **Alert vs row.**
   - Did: set the alert to 1 hour before.
   - Expected: the row shows when I'll be alerted.
   - Happened: the time page says "Alert at 8:00 AM"; the row shows "9:00 AM 🔔" (`10j` vs `10l`).
   - Sure: high; minor.
7. **No collision:** moving carried tasks didn't double them or send them back to Life (`06p`, `10c`).
