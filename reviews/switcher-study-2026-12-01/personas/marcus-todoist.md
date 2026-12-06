# Switcher study report: Marcus (Todoist, 5 years), Tasquel 1.2 (16) copy, 2026-12-01

All evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Marcus/shots/`. Each step has a `<name>.png` and `<name>.txt`; the file names are cited below. The session ran about 70 minutes, over the 60-minute aim. Almost all of that was build and run time on a Mac whose load average was in the hundreds.

**One mistake in my test code you need to know about:** in run 09 my helper typed into the first "Add task" field on screen. That was Work's field, which was still open and focused. So "Gym 3x this week", "Pay Amex…", "Ship pricing page…" and "Renew passport…" all landed in Work, when I meant three of them for Personal. A person would have tapped Personal's own Add Task. This was my code's fault, not the app's. It did give me four personal tasks to move out of Work in goal 3. Later (19l–19n) I added a work task to Personal by mistake on purpose, so the move problem was tested in both directions.

## 1. First impressions (first minute)
- **The tour** said: "Welcome to Tasquel · Your weekly task planner that keeps you on track · Tasquel organizes your tasks into weekly checklists. For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week." I tapped Skip at once (00-first-launch).
- **The board** showed "Week of Jan 11, 2027", a row of day pills (11, 12, **13th**, 14 … 17, ⌄), and five cards: Errands, Work, Fitness, Study and Appointments. Each card said "No tasks yet · Tap to add". The bottom bar had a gear, "‹ 📅 ›" and "Edit" (00b-after-first-look).
- **What I thought it was:** a weekly board of lists, where cards are projects. It's a planner for this week, not a task database.
- **Familiar:** cards work like projects.
- **Foreign:** there's no floating + for Quick Add, no Inbox, no Today, no search icon, and no priority flags. My first worry was "where do I throw a thought when I don't know its project yet?"

## 2. Per goal

**Goal 1: set up Work, Personal and Side Project. Done easily (one detour).**
- **Adding:** Edit → "+" ("Add Category") → sheet "Add Category" → "Create New Category" → field "Category name", toggle "Just this week" → blue "Add Category".
- **Confirmation:** "Added Personal · add another, or tap ✓". That's nice: it's built for adding several in a row (04a-personal-added).
- **Removing the four defaults:** Edit → red minus → sheet "Delete Errands?" ("This removes the category and its tasks from this week and later weeks. Past weeks keep their history…") → "Delete Category" (05a, 06b-three-projects).
- **Minor:** the "+" button was never hittable for XCUITest in Edit mode. Its frame {246,788,52,52} sits inside "Done Editing"'s frame {246,788,135.7,52} (01a .txt). A coordinate tap worked.

**Goal 2: Quick-Add style lines. Done easily.** Return in a card's "Add Task" field parses the line much like Todoist does. Each add shows a note "Added … " with Undo. The keyboard stays up, so you can type one line after another.

| Typed | Card | Became | Repeat | Note or offer | Evidence |
|---|---|---|---|---|---|
| Draft Q1 roadmap by Friday | Work | "Draft Q1 roadmap", green "Fri", Carry Over | no | "Added Draft Q1 roadmap · carry over · until Fri, Jan 15" | 08a |
| 1:1 with Priya every other Thursday (✨ Smart Add) | Work | "1:1 with Priya", "Thu · every 2 weeks" | every 2 wks | "Added 1:1 with Priya · carry over · Thu, Jan 14, every 2 weeks" | 08b |
| Call mom Sunday | Work (wrong) | "Call mom", grey clock "Sun", One-Time | no | "Added Call mom · one-time" | 09a |
| Standup notes tmrw | Work | "Standup notes", "Thu", One-Time | no | "Added Standup notes · one-time" | 09b |
| Gym 3x this week | Work (test-code error) | name kept word for word, Carry Over, no day | no | no note | 09d |
| Pay Amex on the 15th every month | Work (test-code error) | name kept word for word | — | offer: "Fri, Jan 15, every month?" [Set Date] [✕]; after Set Date → "Pay Amex", "Fri · monthly" | 09e, 10b |
| Ship pricing page in 2 weeks | Work | "Ship pricing page", "Jan 27 · in 2 weeks" | no | "… · carry over · until Wed, Jan 27" | 09f |
| Renew passport by Feb 26 | Work (test-code error) | name kept word for word | — | offer: "Due Fri, Feb 26?" [Set Date]; after → "Renew passport", "Feb 26 · in 6 weeks" | 09g, 10c |

- **Surprised me:** "by Friday" was applied straight away, but "by Feb 26" and "on the 15th every month" only got an offer, and their names kept the date words until I tapped Set Date. In Todoist all three would just be applied. This may be the simulator's simpler stand-in parser.
- **"Gym 3x this week":** Help says the ✨ button makes "Run 3x per week" a goal when Apple Intelligence is on. Return did nothing with it, and I didn't try ✨ on that line.

**Goal 3: move tasks to the right project. Not possible in Tasquel; I deleted and retyped, after Help.**
- **Try 1:** long-press the name. Nothing happened (10d).
- **Try 2:** the options pill. It offers Type (Checkbox, Goal, List), After this week (One-Time, Carry Over, Repeating) and Day. There's no card or project choice (12a).
- **Try 3:** drag the name onto the Personal card. Nothing moved (13c).
- **Try 4:** the pencil's "≡" handle, dragged toward Personal. It only reordered the task inside Work (14a).
- **Help** (Settings ▸ Help ▸ "How to Use Tasquel"; tabs Q&A, Weeks, Cards, Tasks, Types, Modes, Dates): it covers "Rename, Reorder and Delete" and "Undo brings it back", and says nothing at all about moving a task to another card. It answered only by leaving moving out.
- **Workaround:** swipe left → trash ("Deleted "Gym 3x this week" Undo"), then open Personal, Add Task, retype, and tap Set Date again (18b–18i).
- **What I kept and lost:** because I retyped the same words, the day and repeat came back. Anything I had added by hand would have been lost (sub-tasks, pin, checks, an accepted offer). A relative phrase also changes meaning on a later day: "in 2 weeks" typed on Thursday would give a different date.
- **Work task, other direction:** "Ship pricing page" typed into Personal, then swipe, trash, Close Personal, Open Work, Add task, retype (19l–19o).

**Goal 4: find the passport task by typing. Not found (no search).**
- **Tries:** pulling down on the board found no search field (19b, `searchFields=0`). The bottom calendar "Go to Week" only picks a week (19e).
- **What works instead:** tapping the day pills opens a drop-down with tabs Dates, Goals, Once, Carry and Later. Later listed "Renew passport · Personal · Fri, Feb 26 · in 6 weeks" (19c, 19d).
- **Honest caveat:** I'd already read Help's "What's due this week?" while hunting for Move. Without that, I'd only have found the drop-down by luck; the ⌄ is small.
- **With three full projects:** I'd open every card and scan, or hope the task has a date so it shows in Later. Undated tasks can only be found by scanning.

**Goal 5: the roadmap is my p1. Done, partly.**
- There are no priorities. Pin is the nearest thing: pencil → pin icon ("Pin Draft Q1 roadmap to the top") → ✓, which is 3 taps (19f, 19g).
- It shows a brown pin after the name, and the accessibility value is "Friday, pinned". It stays top of Work only.
- It isn't highlighted in the Dates drop-down and can't be ranked against other projects. Help says up to two pins per card.

**Goal 6: Thursday, a nudge 15 minutes before the 3:30 PM 1:1. Not possible.**
- **Date chip:** opens "Until" with Date/Week, a calendar, "Thu, Jan 14, then every 2 weeks", Repeat "Every 2 Weeks", "✕ Date", Cancel and Set. There's no time field (20c).
- **Options pill:** no time either (20h).
- **Typed:** "Priya 1:1 at 3:30pm remind me 15 min before" was added word for word as a new task, with no offer, so I deleted it (20g, 20i).
- **The only reminder:** Settings ▸ "Expiration Reminders": "A notification at 9 AM the day before a task's date". For this 1:1 that means 9 AM Wednesday, which is useless for a 3:30 nudge.

**Goal 7: delete two fast, one by mistake, get it back. Done with trouble.**
- I deleted "Ship pricing page" (the mistake), then "Standup notes", each with swipe left → trash. The toast said "Deleted "Standup notes" Undo".
- Undo brought back only the last one, Standup notes. The mistake was gone, with no second Undo and no Recently Deleted. I retyped it (19h–19j, 19l–19n).

**Goal 8: Monday review. Done easily, and the best part of the app.**
- **What I expected:** a Todoist-style red "Overdue" block on Today, with the roadmap flagged.
- **What I found:** on the first open, a "Last Week" sheet: "Last Week · Week of Jan 11 · 2 done · 4 carried over · 2 left behind", with tabs Done, Goals, Carried and Left (21a).
  - Done: 1:1 with Priya, Standup notes.
  - Carried: Ship pricing page and Gym, each with Go and Drop. The other two carried tasks (passport and Amex) were probably below the fold; I didn't check.
  - Left: "Draft Q1 roadmap · ran out Jan 15 · Bring" and "Call mom · Bring", with "Not done last week, and not in this one…".
- **Shock:** my pinned p1 had vanished from Work, because its "by Friday" date ran out.
- **Decisions:** I tapped Bring on both (22d, 22e). The roadmap came back still pinned but with **no date**, so the slip isn't marked anywhere. Call mom came back as carry-over, "Sun".
- **Amex:** shows "Jan 15 · late" in orange on the card (22f). Priya isn't in this week; the next one is in Later for Jan 28.
- **Reopening the sheet:** it didn't reappear on the second open. "Last Week" at the bottom of the drop-down brings it back (22a).

**Goal 9: Wednesday, the passport and Amex. Done.**
- Passport: "Feb 26 · in 5 weeks" on the card and in Later.
- Amex: "Jan 15 · late" on the card. I paid it; it was struck through ("Jan 15") and the card ring went to "Completed: 1/4". Later then listed the next one: "Personal · Mon, Feb 15 · in 4 weeks · every month" (23b, 23e, 23f).
- No karma, streak or all-time count anywhere. There's a per-card "Completed: x/y" with a ring, and "2 done" in Last Week. "Stats & Charts" appears only under Settings ▸ Feature Ideas.

**Goal 10: speed (counted from my runs).**
- **A task for a day:** open the card (1), Add Task (1), type, Return (1), so 3 taps, or 2 if the card is already open. Todoist: + (1), type with #Work, send (1), so 2 taps. Tasquel's Return keeps the field open, which is as fast as Todoist for a batch, but only into one card.
- **Moving a task:** swipe (1), trash (1), close the card (1), open the other card (1), Add Task (1), retype, Return (1), Set Date (1). That's 6–7 taps plus retyping the whole line. Todoist: about 3 taps (… → Move to → project) or one drag, with no retyping.

## 3. Translation table
| Todoist | Tasquel |
|---|---|
| Quick Add with natural language | Each card's "Add Task" + Return (days, "tmrw", "by Friday", "every other Thursday", "in 2 weeks"); ✨ Smart Add; some phrases become offers |
| Inbox | missing (Help suggests making a card) |
| Projects | Categories (cards) |
| `#project` in Quick Add | missing |
| Today | closest: drop-down ▸ Dates (this week, soonest first); no today-only view |
| Upcoming | drop-down ▸ Later; › next week |
| Priorities p1–p4 | missing; Pin to top (2 per card) |
| Labels | missing |
| Filters | fixed tabs: Dates, Goals, Once, Carry, Later |
| Search | missing |
| Drag or Move to… | missing (delete and retype) |
| Reminder at a time | missing; only 9 AM the day before a date (global switch) |
| Recurring | Every 2 Weeks, Every Month, Every Year, Repeating (weekly) |
| Deadline | the date is the "until" day; "ran out" afterwards |
| Sub-tasks | "+" Add sub-task |
| Undo | one-level toast Undo |
| Karma, completed count | per-card x/y ring; Last Week "n done"; no history or streak |
| Sunday review | Last Week sheet (Bring, Go, Drop) |

## 4. What I'd miss from Todoist (ranked)
1. Move or drag a task between projects. **Dealbreaker.**
2. A time on a task, plus a reminder before it. **Dealbreaker** for meetings.
3. Search. **Dealbreaker** once there are about 30 tasks.
4. `#project` in Quick Add, to fix where a task goes while typing. **Annoying.**
5. Overdue that stays visible: a "by Friday" p1 that disappears from its card and comes back undated. **Annoying.**
6. Multi-level undo or Recently Deleted. **Annoying.**
7. Priorities and labels, and filters across projects. **Annoying.**
8. Karma, streaks, completed history. **Nice to have.**
9. An Inbox. **Nice to have** (I'd make a card).

## 5. What Tasquel gives me that Todoist doesn't (ranked)
1. **The Last Week sheet.** A ready-made Sunday or Monday review with Done, Carried and Left, and one-tap Bring, Go and Drop. Better than my manual Todoist ritual.
2. **Explicit "after this week" per task** (One-Time, Carry Over, Repeating). Nothing silently rots in Overdue.
3. **Bills handled sensibly.** An unpaid monthly bill shows "late" and the next one is already queued.
4. **The whole week on one board,** with a Completed x/y ring per card.
5. **The "Added … · carry over · until Fri, Jan 15" note with Undo** after each Return. It tells me what it understood.

Honestly, items 3–5 are small; item 1 is the real draw.

## 6. Ideas for the next update
- **"Move to…" in the task options pill, and drag a task onto a collapsed card.** Fixes item 4.1 and goal 3.
- **Typing "#Work" in Add Task sends the task to that card.** Fixes item 4.4 and goals 2 and 10.
- **A search field (pull down on the board) across cards and weeks.** Fixes item 4.3 and goal 4.
- **A time of day, plus "remind me N min before"; read "at 3:30pm" when typed.** Fixes item 4.2 and goal 6.
- **Keep a ran-out task in its card in red ("overdue since Fri"), at least when pinned; Bring keeps the old date marked late.** Fixes item 4.5 and goal 8.
- **Several levels of Undo, or a short Recently Deleted per card.** Fixes item 4.6 and goal 7.
- **Apply clear date phrases ("by Feb 26", "on the 15th every month") directly with Undo, like "by Friday".** Fixes goal 2's inconsistency.
- **A priority flag, or show pinned tasks first in the Dates drop-down.** Fixes item 4.7 and goal 5.
- **A completed history or streak** (the "Stats & Charts" idea). Item 4.8.

## 7. Anything that looked broken or wrong
1. **A late bill is worded as not late in the Dates drop-down.** On Mon Jan 18 and Wed Jan 20 it said "Pay Amex · Personal · until Fri, Jan 15", and it was counted in "1 due this week". The card at the same moment said "Jan 15 · late" in orange (22a, 23c, 22f). Confidence: high that it's the app; the text comes from the accessibility tree.
2. **Date phrases are handled inconsistently on Return.** "by Friday" and "in 2 weeks" were applied, while "by Feb 26" and "on the 15th every month" only got an offer and kept the words in the name (09e, 09g). Confidence: medium. It could be the simulator's stand-in parser.
3. **The Edit-mode "+" (Add Category) frame sits inside "Done Editing"'s frame,** so XCUITest couldn't hit it (01a .txt). This is possibly a VoiceOver-by-touch problem too. Confidence: medium-low.
4. **The brought-back roadmap lost its date and shows no sign that it slipped** (22f). This is probably by design, but it's misleading for a deadline task.
5. **Test artifacts, not the app:**
   - the Work/Personal mix-up in run 09;
   - in test15 my predicate matched "See **how**…", so I tapped the "Stats & Charts" Feature Idea row and may have ticked it locally. Nothing was sent; I never tapped Send.

## 8. Verdict
- **Would I switch?** No.
- **Would I still use it after a week?** Maybe for Personal weekly routines and bills, next to Todoist; not as my main tool.
- **What would send me back:** the first time a task lands in the wrong card and I have to retype it, the first meeting I can't get a nudge for, and the first time I can't find something without search.
- **My judging question:** "Can I throw my week at it in my own words, fix what lands wrong, and trust what it did?"
  - Throwing it in: mostly yes.
  - Fixing what lands wrong: no.
  - Trusting it: partly, since the Last Week sheet earns trust but the vanishing p1 costs it.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Marcus/project/TasquelUITests/SwitcherTests.swift` (test00 to test23)

## 10. Over the weeks
- **Thu Jan 14.**
  - Expected: the 1:1 and Standup flagged for today.
  - Found: "Today · every 2 weeks" and "Today" on them; the roadmap still showed "Fri" (20c).
  - I checked off both, and Work showed 2/4 with the ring (20f). Nothing had moved.
- **Mon Jan 18.**
  - Expected: an overdue list.
  - Found: the Last Week sheet, "2 done · 4 carried over · 2 left behind" (21a).
  - The app had:
    - moved the roadmap and Call mom out of the cards into "Left", the roadmap marked "ran out Jan 15";
    - carried Ship pricing page, Gym, the passport and the late Amex into this week;
    - hidden Priya until her next date (Jan 28, in Later).
  - I brought back the roadmap (still pinned, now undated) and Call mom (22d–22f).
- **Wed Jan 20.**
  - Expected: no change.
  - Found: no change and no new sheet (23a, 23b).
  - Amex was still "late" on the card but "until Fri, Jan 15" in Dates (23c).
  - After I paid it, the next Amex appeared in Later for Feb 15, and the passport showed "Feb 26 · in 5 weeks" (23e, 23f).
  - No karma or streak anywhere (23g is the final board).
- **Did it still make sense?** Mostly yes. The one thing that didn't was the deadline task silently leaving its card.
