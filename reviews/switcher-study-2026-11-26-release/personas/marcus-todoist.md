# Switcher study: Marcus (Todoist, 5 years) on Tasquel 1.2 (15)

Evidence folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Marcus/shots`. Each piece of evidence has a `.png` and a `.txt` hierarchy, and shrunk copies are in `small/`. I made about 36 runs in about 60 minutes. I opened Help once.

## 1. First impressions (first minute)
- **The tour:** "Welcome to Tasquel. Your weekly task planner that keeps you on track… For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week." I tapped **Skip** right away (`00-first-launch`).
- **The board:** "Week of Dec 7", a day strip (7, 8, **9th**, 10…13 plus a chevron), and five preset cards (Errands, Work, Fitness, Study, Appointments), each saying "No tasks yet · Tap to add". At the bottom: a gear, ‹ calendar ›, and Edit (`00b-after-skip`).
- **What I thought:** this is a weekly board of project-like cards, closer to a paper weekly planner than to Todoist.
- **Familiar:** cards feel like projects.
- **Foreign:** no Inbox, no red + for Quick Add, no Today or Upcoming tabs, no priorities. My first worry was "Where do I throw a task in?"

## 2. Per goal

**Goal 1. Set up Work, Personal and Side Project: done easily.**
- Edit ▸ + ("Add Category") ▸ "Create New Category", with the placeholder "Category name", a "Just this week" toggle and an "Add Category" button. After adding, the hint said "Added Side Project · add another, or tap ✓" (`02b-create-new`, `03b-side-project-added`).
- I deleted the other four presets with the red minus ▸ "Delete Category". Each delete showed a "Deleted "Fitness" Undo" toast (`04e-board-three-projects`).
- Stumble: the keyboard's "done" key and the sheet's ✓ are both "Done", so it took me two tries to close the sheet.

**Goal 2. Quick Add lines: done, but the results were mixed.**
- There is no global add. I opened Work and used its "Add Task" field. Return adds the task, shows a note with Undo, and keeps the field open for the next line, which felt Quick Add-fast.
- A sparkles button appears while typing (`06b`). I pressed Return as I would in Todoist and never tried the sparkles.

All of these landed in **Work**, the card I typed in:

| Typed | Became | Note or offer shown |
|---|---|---|
| Draft Q1 roadmap by Friday | "Draft Q1 roadmap", green "Fri" chip, Carry Over, no repeat. Accessibility value "expires in 2 days" | "Added Draft Q1 roadmap · carry over · until Fri, Dec 11" + Undo (`06c`) |
| 1:1 with Priya every other Thursday | "1:1 with Priya", "Thu · every 2 weeks", Carry Over | "Added 1:1 with Priya · carry over · Thu, Dec 10, every 2 weeks" (`07a`) |
| Gym 3x this week | Name kept exactly as typed; plain checkbox, Carry Over; "3x" ignored | **No note at all** (`07b`) |
| Pay Amex on the 15th every month | Name kept as typed, no date | Offer "Tue, Dec 15, every month?" with **Set Date** / ✕, plus "Added Pay Amex on the 15th every month · carry over" (`07c`) |
| Call mom Sunday | "Call mom", "Sun", One-Time | "Added Call mom · one-time" (`07d`) |
| Standup notes tmrw | "Standup notes", "Thu", One-Time | "Added Standup notes · one-time" (`07e`) |
| Ship pricing page in 2 weeks | "Ship pricing page", "Dec 23 · in 2 weeks", Carry Over | "…carry over · until Wed, Dec 23" (`07f`) |
| Read the config recap https://www.example.com/config-recap | "Read the config recap" with a purple link chip ("Open link, example.com"), Carry Over | No note (`07g`) |
| *(mine)* Review PRD with design p1 | Kept as typed; "p1" ignored | None (`07h`) |
| *(mine)* Book flights home #Personal | Kept as typed; **stayed in Work** with "#Personal" in the name | None (`07i`) |
| *(mine)* Prep sprint demo Monday 10am | Name kept **"Monday 10am"**, day Mon, One-Time, put in **next week**. The screen jumped to Week of Dec 14 with the popover "Added to next week. Monday had already gone by this week." [OK] [Back to This Week] | "…one-time · here, as Monday had gone by" (`07j`) |

- I tapped **Set Date** on the Amex offer. The task was renamed "Pay Amex", "Tue · monthly", its mode became One-Time, and the **screen jumped to next week** with "Moved to next week. A one-time task goes into the week of its date." (`08d`)
- Gym: I tapped the options pill ▸ **Goal** ("Quantity" + "Target" + "Set"), typed 3 ▸ Set, and got "0/3" with − / +1 / + buttons (`09b`, `10a`, `12c`). That took me three runs, partly because of my own test: once it picked the "Time" unit by accident, which didn't stick.

**Goal 3. Today and Upcoming: no Today view; Upcoming found on the first try.**
- Tapping the day strip opens a drop-down with the tabs Dates / Goals / One-Time / Carry Over / Later. Dates showed "4 due this week, soonest first": "1:1 with Priya · Work · tomorrow", "Standup notes · tomorrow", "Draft Q1 roadmap · Friday", "Call mom · Sunday" (`13a`).
- It isn't grouped by day, and tapping a single day number (10) just closes the drop-down (`13b`). Nothing says "today".
- "Later" lists dated tasks beyond this week (`14-tab-Later`). Its "Pay Amex · Tue, Dec 15" is the date from the Set Date step in goal 2, which comes later in the run (my test checked the tab after accepting it).
- I checked off **Standup notes** and **Call mom** in the drop-down ("Checking one off here checks it off in its card."). The card went to "2 of 9" (`14b`).

**Goal 4. Roadmap as p1: done, with trouble (2 tries).**
- Long-pressing the task did nothing (`15a`).
- The card's pencil showed per-row calendar, pin, trash and handle buttons. "Pin Draft Q1 roadmap to the top" gave it a pin and kept it on top (`15c`, `16b`).
- There's no priority level or colour. In the drop-down it doesn't stand out: it's sorted by date (`16d`).

**Goal 5. Move "Call mom" to Personal: not possible in Tasquel (Help visit #1).**
- Try 1: tapping the name only renames it (`17a`).
- Try 2: long-press did nothing (`18b`).
- Try 3: swipe left showed only "Delete" (`18c`).
- Try 4: dragging its handle in pencil mode just collapsed the card (`19a`).
- **Help** (Settings ▸ "How to Use Tasquel"; Q&A, Tasks and Cards tabs) says nothing about moving a task (`20b`, `21-help-Tasks`, `21-help-Cards`). Help did not answer.
- Workaround: re-add "Call mom Sunday" in Personal, tick it again, and swipe-delete the Work copy (`22a`–`22c`). The tick was lost on the way.

**Goal 6. Delete two fast, undo one: done easily.**
- Swipe left ▸ "Delete" on Standup notes, then on "Read the config recap" by mistake. The toast "Deleted "Read the config recap"" [Undo] brought it back in place, with its link (`22d`–`22f`).
- Only the latest delete can be undone.

**Goal 7. Thursday: done easily.**
- Tapping the date chip opened an "Until" calendar saying "Until Fri, Dec 11, then it's left behind". I picked 15 ("Until Tue, Dec 15, then it's left behind") ▸ Set. The chip became "Dec 15 · in 5 days", still pinned (`23d`, `24a`, `24c`).
- Gym "+1" made it 1/3 (`24c`).

**Goal 8. Monday review: done easily, and the best moment of the study.**
- What I expected: a Todoist-style Today with Priya's 1:1 overdue and the roadmap due tomorrow.
- What I got: a "Last Week" sheet popped up on its own: "1 goal partway · 1 done · 6 carried over · 1 left behind", with the tabs Done / Goals / Carried Over / Left Behind (`25a`).
  - **Left Behind:** "1:1 with Priya · ran out Dec 10 · back Dec 24" [Bring].
  - **Carried Over:** each row has [Go] / [Drop] (`27a`).
- My decisions:
  - Kept the roadmap, pricing page and config recap.
  - Dropped "Review PRD" and "Book flights home #Personal" (the dialog says "Drop … from this week? It's taken out of this week and stops carrying over. Last week keeps it.") (`28a`, `28b`).
  - Left Priya behind.
  - Gym came along **at 1/3**. I switched it to Repeating ("Comes back every week, from zero") and tapped − to get 0/3 (`29a`, `29d`, `30a`).
  - Re-added "Book flights home by Friday" in Personal (`30b`).
- The sheet can be reopened from the drop-down's "Last Week" button (`26b`).

**Goal 9. How did the week go: not found (no karma, streak or history).**
- The only count is the Last Week summary. Its Done tab listed only "Call mom" (`31a`).
- Previous week (‹) shows "This week is over" and per-card "0 of 7" / "1 of 1" (`31c`, `31d`).
- Settings ▸ Feature Ideas lists "Stats & Charts: See how your weeks, goals and habits went" as not in Tasquel yet (`31f-settings-2`).

**Goal 10. Speed: about 3 taps versus about 2 in Todoist.**
- Tasquel: open card (1) + Add Task (1) + type "Write launch post Friday" + Return (1) = **3 taps**. It became "Write launch post", Fri, One-Time (`30d`).
- Todoist: + (1) + type "…Friday #Side" + send (1) = **2 taps**.
- Each further task in an open card is just type + Return, which matches Quick Add. But cards are closed after every relaunch, and on a long card "Add Task" is at the bottom.

## 3. Over the weeks, and collisions

**Thursday (`23a`, `23b`):** what I expected matched. Priya showed as "today", the roadmap "tomorrow", and the deleted standup was gone.

**Monday:** the Last Week sheet, as described in goal 8. The surprises were Gym's 1/3 and Priya being left behind even though its mode said Carry Over.

**Wednesday Dec 16, my last day (`34b`, `34c`):**
- Roadmap: "ran out Tue" in orange.
- Amex: "Tue · late".
- Sprint demo: "Mon · late".
- Drop-down: "5 due this week, soonest first", with late and ran-out items on top.

Collisions:
1. **A new task moved my screen.** Typing "Prep sprint demo Monday 10am" on Wednesday jumped the whole board to next week mid-entry (`07j`). Accepting the Amex Set Date did the same thing (`08d`). After that I opened Gym's options while still on next week ("DAY · NEXT WEEK", `08e`). Sure it's the app.
2. **A goal's progress carried into the next week.** "Gym 3x this week" (Goal, Carry Over by default) showed 1/3 in the week of Dec 14 (`25a`, `29a`). Last Week's Goals tab also showed "1 of 3". The one Thursday session counted in both weeks. Sure it's the app.
3. **Changing a mode this week rewrote last week's review.** After switching Gym to Repeating, Last Week went from "4 carried over" (`28b`) to "3 carried over", and Gym vanished from the Carried Over list (`31a`, `32a`). Fairly sure.
4. **Cleanup erased done history.** I had checked off Standup notes, then deleted it while tidying, and it disappeared from last week's "done" (only "1 done", `25a`, `31a`). The delete-and-re-add move of Call mom lost its tick (`22a`). Sure.
5. **The Amex bill: three parts of the app disagree.**
   - Monday, its options: "One-Time" selected with "Tue, Dec 15, then every month" (`33b`).
   - Wednesday, once late, its options: "Carry Over" with "Carries over until Tue, Dec 15". Its date picker: "Until Tue, Dec 15, then it's left behind · Repeat Never" (`35b`, `35c`).
   - Meanwhile "Later" says "Pay Amex · Fri, Jan 15 · every month" (`35a`), and Help says "A bill doesn't run out… carries over, late, until you check it off."
   - I'm sure about what's displayed. I didn't test what happens at the end of the week.
6. **"by Friday" and "Friday" mean different things.** "by Friday" made a carry-over with a last day that "ran out" and will be left behind at the end of the week. "Friday" made a One-Time day task. In Todoist both just mean due Friday. A p1 roadmap that "ran out" doesn't stay overdue until done (`34b`; Help Q&A in `20b`).
7. **A Carry Over task was left behind.** "1:1 with Priya" was labelled "Carry Over, every 2 weeks" but ended up in Left Behind, "ran out Dec 10" (`25a`). The sheet does explain "tasks whose date ran out". Medium: it's by design, but the label misleads.
8. **Different words for a date.** Normal mode says "Change date of…". The card's pencil mode says "Change expiration of…" / "Set expiration for…". Settings has "Expiration Reminders". Elsewhere it's "until", "ran out", "late" and "left behind": six terms for one idea (`16a` txt, `31f-settings-0`). Sure.

## 4. Translation table
| Todoist | Tasquel |
|---|---|
| Inbox | missing (Help suggests making a "Someday" card) |
| Quick Add anywhere | per-card "Add Task" field; Return parses; no global add |
| Natural-language dates | days, "tmrw", "by Friday", "in 2 weeks", "every other Thursday" all worked; "on the 15th every month" only offered; "10am" ignored |
| #project in Quick Add | missing ("#Personal" stays in the name) |
| Projects | category cards |
| Move task to project | missing |
| Today | missing (drop-down Dates is week-wide) |
| Upcoming | drop-down Dates (this week, soonest first) + Later; no per-day grouping |
| Priorities p1–p4 | "Pin to the top" (one level, per card) |
| Labels / filters | missing; fixed tabs Goals / One-Time / Carry Over / Later |
| Recurring tasks | Repeat every N weeks / monthly; Repeating mode |
| Overdue | "late" (bills, day tasks) / "ran out" (deadlines, which then get left behind) |
| Reschedule | date chip ▸ "Until" calendar |
| Delete + undo | swipe ▸ Delete ▸ Undo toast |
| Sunday review | Last Week sheet (Go / Drop / Bring) |
| Karma / completed count | missing; only Last Week counts ("Stats & Charts" is a Feature Idea) |
| Reminders at a time | missing; only a 9 AM reminder the day before a date |
| Habit counts | Goals (0/3, +1); Todoist has nothing like it |
| Links in tasks | link chip with the page name |

## 5. What I'd miss from Todoist, ranked
1. Moving a task, or #project in the add line: **dealbreaker** (my whole flow is throw everything in, then sort).
2. Overdue that stays until done, for deadlines: **dealbreaker-adjacent**. A "ran out" p1 getting left behind breaks "trust what it did".
3. A Today view across projects: **annoying**.
4. A global Quick Add / Inbox: **annoying**.
5. Priorities p1–p4: **annoying** (pin is a fair stand-in).
6. Times ("10am") and reminders at a time: **annoying**.
7. Karma / completed history: **nice to have**.
8. Labels / filters and Upcoming grouped by day: **nice to have**.

## 6. What Tasquel gives me that Todoist doesn't, ranked
1. **The Monday Last Week sheet** (Carried Over with Go/Drop, Left Behind with Bring). It was better than my manual Sunday review.
2. **Goals with counts** (Gym 0/3, +1).
3. **A note after every add** that says what it understood, with Undo.
4. An explicit per-task fate at week end (One-Time, Carry Over, Repeating).
5. Link chips; a one-glance board with a ring per card.

Honestly, this is moderate: valuable for routines, thin for work.

## 7. Ideas for the next update
- Read "#Personal" or "in Personal" in the add line, and add a "Move to…" in the task options or swipe (goal 5; miss 1).
- When a new task lands in another week, stay on this week and say "Added to Dec 14 · Go" instead of jumping (collision 1).
- A carried-over goal starts the new week at 0, or asks first (collision 2).
- Let a deadline stay "late until done", like bills do, or say in the add note: "until Fri, then left behind if not done" (collision 6; miss 2).
- Make the bill's options and date picker say "Monthly · late until paid", in line with Later and Help (collision 5).
- Keep the Last Week record fixed once the week is over, even after later edits or deletes (collisions 3 and 4).
- A "Today" segment in the drop-down for today plus late items, across cards (goal 3).
- "p1" or "!" in the add line pins the task; a flag colour (goal 4).
- Offer "10am" the way dates are offered, or at least take the day words out of the name: "Call mom Sunday" lost "Sunday", but "Prep sprint demo Monday 10am" kept "Monday 10am" (goal 2).
- A weekly done count or streak, i.e. ship Stats & Charts (goal 9).
- Use one word for a date ("due") everywhere (collision 8).

## 8. Anything else that looked broken or wrong
- **"Monday 10am" stays in the name** while "Sunday" is stripped from "Call mom Sunday" (`07j`). Fairly sure it's the app.
- **"Gym 3x this week" got no note at all** on Return, not even "added as typed" (`07b`). Sure; the sparkles button was untried.
- **The card's collapse button sits off-screen at the bottom.** On a long card, "Close Work" is at y 852, under the toolbar. My tap did nothing (`16b`, `16c`). Low confidence: my test didn't scroll first.
- **"Later" duplicates "Carry Over".** It lists "Ship pricing page" as "coming up" while it's also carrying over on this week's card (`14-tab-Later`). Minor.

## 9. Verdict
Not a switch. I'd keep Tasquel next to Todoist for weekly routines (Gym, bills, Personal) and for the Monday review, which I'd honestly miss.
- After a week: I'd still use it for Personal, not for Work.
- What sends me back:
  - I can't move a task or route one with "#project".
  - A p1 deadline that "runs out" gets left behind.
  - The bill's own screen says "Repeat Never… left behind" while Later says monthly.

"Can I throw my week at it in my own words and trust what it did?" Words: mostly yes, and the notes help. Trust: not yet.

## 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Marcus/project/TasquelUITests/SwitcherTests.swift` (test00 to test35). No app code was changed.
