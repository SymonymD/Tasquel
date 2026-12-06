# Switcher study report: Tom (ER nurse, 3 years on TickTick), Tasquel 1.3 in progress, 2026-12-01

Evidence folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/shots` (each `<name>.png` has a matching `<name>.txt` holding the accessibility tree; shrunk copies are in `small/`). I made about 22 runs in about 65 minutes. Days covered: Wed Jan 13, Fri Jan 15, Mon Jan 18 and Sun Jan 24, 2027.

## 1. First impressions (first minute)
I tapped Skip on the tour (`00-first-launch`). The tour said: "Your weekly task planner that keeps you on track… it stays behind, it carries over if it's unfinished, or it comes back every week."

What I saw (`00b-after-first-look`): "Week of Jan 11, 2027", a strip of days 11–17 with "13th" ringed, and five starter cards (Errands, Work, Fitness, Study, Appointments), each reading "Completed: 0/0 · No tasks yet · Tap to add". The bottom bar has a gear, ‹ calendar ›, and Edit.

My read: this is a whiteboard of lists for one week, not a task database. There's no Inbox, no Today list, no sidebar and no search icon. The lists felt familiar as TickTick lists shown as tiles. What felt foreign: everything is scoped to "this week", and there's no + button for adding a task from anywhere.

## 2. Per goal

**Goal 1: Set up Shifts, Home, Dog, Errands. Done, with trouble.**
- Edit showed "Hold and drag a card to move it", a red − on each card and a + in the bar (`01b-edit-mode`).
- + opened the "Add Category" sheet: "Create New Category" plus "Saved Categories… Tap one to add it to this week." (`01d`).
- The form has an icon button, a "Category name" field, "Just this week", and Cancel / Add Category (`01f`). After each add it says "Added Shifts · add another, or tap ✓" and keeps the field ready (`01i-shifts-added`). That's nice.
- Trouble 1: the icon menu (Folder, Star, Heart, Home, Shopping, Work, Exercise… Pets, Appointments…) is longer than the space above the keyboard. "Pets" sat under the keyboard, and my first try at it failed (`01k-dog-filled`). There's no nurse or medical icon, so I used Heart for Shifts.
- Trouble 2: tapping ✓ on the sheet also ended Edit mode, so my red − buttons were gone. I had to tap Edit again to delete Work, Study and Appointments.
- Deleting asks "Delete Work? This removes the category and its tasks from this week and later weeks…" and shows a "Deleted 'Appointments' Undo" toast afterwards (`01m-delete-confirm`, `01o-board-set-up`).
- I kept Fitness as a place for my habits.

**Goal 2: Eight tasks. Done with trouble. Each one, exactly:**

| Typed | How | Became |
|---|---|---|
| Shift Wed 7p-7a | Return | "Shift Wed 7p-7a", **no day**, Checkbox, Carry Over (`02d`) |
| Shift Thu 7p-7a | Smart Add (sparkles) | "Added Shift Thu 7p-7a · carry over", **no day** (`02f`) |
| Shift Saturday 7a-7p | Smart Add | "Shift Saturday 7a-7p", day **Sat**, one-time (`02j-smart-shift-sat-1`) |
| Pay water bill by the 20th | Smart Add | Added as typed, carry over, with the offer "Wed, Jan 20, every month?" and a [Set Date] ✕ button (`02k`). After Set Date: "Pay water bill · Jan 20 · in 7 days · monthly" (`02r`) |
| Walk Biscuit twice a day | Smart Add | "Walk Biscuit", a repeating goal, Quantity 2 per Day, Every Day. The goal editor opened with "Save Goal" (`02l-dog-1`) |
| Drink 8 glasses of water every day | Smart Add | "Drink water", a repeating goal, Custom 8 "glasses" per Day, Every Day (`02m-fitness-1`) |
| Stretch 10 min after each shift | Smart Add | "Stretch after each shift", a **carry-over goal** of Time 10m, Counts "Until Done", "2m a step, until it's done" (`02q`) |
| Call vet about Biscuit's rash | Return | Checkbox, Carry Over (`02p`) |

- To fix the Wed and Thu shifts I tapped the icons at the end of the row. That opens TYPE (Checkbox, Goal, List) / AFTER THIS WEEK (One-Time, Carry Over, Repeating) / DAY (Any, M T W T F S S, calendar), with a hint line ("Moves to next week if unfinished" / "This week only") and Done (`02e`, `02g`). I chose W or T plus One-Time. That's 4 taps a shift (`02i`).
- The stretch result is wrong for me. "After each shift" means three times a week, not 10 minutes in total once. Later I re-made it as "Stretch 3x per week", which became a repeating goal of 0/3 (`07e`, `07f`).
- A goal's editor stays open after Smart Add. The Add Task field loses focus, so the next thing I typed had nowhere to go until I tapped Save Goal and then Add Task again.

**Goal 3: "Biscuit's meds 7pm every day" with a 7 PM alert. Not possible in Tasquel.**
- Smart Add made "Biscuit's meds 7pm", a repeating goal of 1 a day. The "7pm" stays in the name and isn't a time (`03a`, `03b`).
- What I tried for a time or alert: the type/mode popover (no time, `03c`), a long-press on the task (nothing, `03d`), the goal editor (no time), and Settings.
- Settings ▸ Reminders has only "Expiration Reminders: A notification at 9 AM the day before a task's date…" (`05s-settings-1/2`). So the most I can get is a 9 AM reminder the day before a dated task. Nothing at 7 PM, and nothing "5 minutes early".

**Goal 4a: Thursday's shift moves to Friday. Done easily, in two steps.**
- Change the day: row icons ▸ F ▸ Done (`04a`).
- Fix the name: tap the name, which turns into a field (`04c`), retype, Return (`04d`: "Shift Fri 7p-7a · Fri").
- In TickTick I'd edit one date field. Here the day and the name are separate because the day is only in the name, so the name is wrong until I fix it.

**Goal 4b: "Buy dog food" from Home to Errands without retyping. Not found (workaround only).**
- Tries:
  1. Long-press the task: nothing (`04f`).
  2. Drag the row onto the Errands card: nothing (`04g`).
  3. Swipe left: only a trash button (`04h`).
  4. Card edit (pencil): rename, pin, trash and a ≡ handle (`04j`). Dragging the handle onto Errands only reordered the task inside Home (`04k`).
- Help (Tasks tab, "Rename, Reorder and Delete") says "drag a task by its handle to move it". That means move within the card, so it misled me into try 4.
- Workaround: tap the name, Select All, Copy, delete the name and press Return (that deletes the task, per Help), open Errands, Add Task, Paste, Return. That's about 9 taps (`04m`–`04q`). It worked, but it's retyping with extra steps.

**Goal 5: Friday, what's for today and overdue, and log water for Thursday and Friday. Done easily.**
- Tapping the day strip drops down Dates / Goals / Once / Carry / Later. Dates showed "4 due this week, soonest first": Shift Wed 7p-7a · Shifts · Wednesday · **late**; Pick up scrubs · Errands · today; Shift Fri 7p-7a · today; Shift Saturday 7a-7p · tomorrow (`05b`).
- Goals showed "3 goals not met yet" with Fitness · 4/8 today, and so on (`06b-dropdown-Goals`).
- This is my "Today + overdue across all lists", and it's good.
- Water: tapping the T dot on Drink water made it read "Thursday: 5 of 8 glasses"; +1 five times logged to Thursday (`05h`, `05i`). Tapping F switched it back to "Today"; I logged 4 (`05j`). The dots show partial rings. Very easy, and easier than back-filling a habit in TickTick.

**Goal 6: Find the vet task by searching "vet". Not found.**
- Tries: pull down on the board (that closes cards; no search, and 0 search fields in the tree, `06a`), Settings (no search), and the week drop-down (no search field).
- Workaround: the drop-down's **Carry** tab lists "3 carrying over… Call vet about Biscuit's rash · Dog" (`06b-dropdown-CarryOver`). That's fine for one week; it's no help across weeks.

**Goal 7: Skip stretching today on purpose (Won't Do). Not possible in Tasquel.**
- Tries: swipe left (a trash button, `07a`), long-press (nothing, `07b`), the type/mode popover (no skip), and the goal editor (Target, Per Week/Day, Aim "Reach / Stay Under", Step; no skip, `07f`).
- The app can't tell skipped from forgotten. A missed day is just an empty dot, the same as forgetting.
- Note: while I was trying this, the trash button stayed showing after I tapped elsewhere and after a long-press (`07b`). My next tap, aimed at the hidden options button, hit the trash and deleted the stretch goal ("Deleted 'Stretch after each shift' Undo", `07c`). That tap was my test code's mistake, but see item 7 in section 7.

**Goal 8: Monday, what came along and how the habits went. Done, partly (no streak).**
- The first open brought up a "Last Week" sheet: "2 goals partway · 2 of 15 days hit · 1 done · 3 carried over · 3 left behind", with tabs Done / Goals / Carried / Left.
- Left listed Pick up scrubs, Shift Fri 7p-7a and Shift Saturday 7a-7p, each with [Bring], under the footer "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out…" (`08a`, `08b`).
- The tabs only appear on that first open. On my second launch the sheet didn't come back, so I couldn't see Goals or Carried in it.
- History: ‹ to last week shows Drink water with half-filled rings on Thu and Fri, "0/5 days" (`08e`). There's no streak anywhere. Settings ▸ Feature Ideas lists "Stats & Charts: See how your weeks, goals and habits went" as not built yet.

**Goal 9: Sunday, next week's three shifts. Done with trouble.**
- › to next week shows the placeholder "Add Task · Next Week" and a green home button to come back. Both are good cues.
- "Shift Tue 7a-7p" (Return): **no day**. "Shift Wednesday 7a-7p" (Return): Wed, one-time. "Shift Fri 7p-7a" (Smart Add): **no day** (`09f`, `09g`: Dates "1 due that week").
- I set Tue and Fri by hand, with One-Time, at 4 taps each (`09k`).
- This week was exactly as I'd left it (`09a`, `09b`, `09c`). The water bill now reads "Wed · late" in orange, because I didn't pay it.

**Goal 10: Speed.**
- A task for a day, when the parser gets it ("Pick up scrubs fri"): open the card, Add Task, type, Return. That's **3 taps plus typing**. TickTick: + then type "… fri", about 2 taps.
- When the parser misses the day, as it did for every shift I typed with a short day name: **+4 taps** (icons, day, One-Time, Done).
- Logging a glass of water: open Fitness, then +1, so **2 taps**, then 1 per glass. Logging for yesterday adds a tap on the day. In TickTick, I believe it's about 1–2 taps from the Habit tab. About even.
- Moving a task to another list: about 9 taps here (copy/paste) against about 2 in TickTick (drag onto the sidebar list).

## 3. Translation table

| TickTick | Tasquel |
|---|---|
| Inbox | missing (each task must go in a card) |
| Lists (Work/Home/Dog/Errands) | Category cards (Edit ▸ + ▸ Create New Category), with an icon or emoji |
| Today | week drop-down ▸ Dates (today and late at the top), plus a green "Today" tag on rows |
| Next 7 Days | the week board (Mon–Sun, not rolling); Later tab for after this week |
| Tags (#shift) | missing |
| Priorities | missing (Pin, up to two a card, is closest) |
| Habits (water, stretching) | Goal type, Repeating: per day or week, day dots, +1, back-fill by tapping a day |
| Habit streaks | missing (last week's dots and the Last Week counts only) |
| Reminder at a time / 5 min early | missing; only a 9 AM reminder the day before a dated task |
| Drag a task to another list | missing (copy/paste the name) |
| Search | missing (the drop-down's Carry and Dates tabs partly stand in) |
| Won't Do | missing |
| Due date | day chips (Any, M–S) or a date; "by the 20th" offers Set Date |
| Recurring | Repeating (weekly); Every Month / Year on a date |
| Overdue | "late" in Dates and on the row; Last Week ▸ Left with Bring |

## 4. What I'd miss from TickTick, ranked
1. **Reminders at a time** (meds at 7 PM, 5 minutes early): *dealbreaker*. Half of my test was keeping Biscuit's stuff on time.
2. **Moving a task to another list:** *annoying*.
3. **Search:** *annoying* (it will get worse as the weeks pile up).
4. **Won't Do / skip:** *annoying*. On a 12-hour shift day I skip stretching on purpose and want that recorded.
5. **Times on tasks** (a shift is 7p–7a, not just "Thu"): *annoying*. I keep the time in the name.
6. **Habit streaks or history:** *nice to have*.
7. **Inbox for quick capture on break:** *nice to have*.
8. **Tags and priorities:** *nice to have*.

## 5. What Tasquel gives me that TickTick doesn't, ranked
1. **Last Week review with Bring.** On Monday it told me exactly what happened: shifts stayed behind, chores came along. I'd value this a lot.
2. **One-Time vs Carry Over per task.** It suits shift work: a past shift stays behind, the dog food follows me.
3. **The week drop-down.** Dates, Goals and Carry across all cards in one tap, with late items on top.
4. **Goals with day dots.** "Thursday: 5 of 8 glasses" by tapping the T. Back-filling is easier than in TickTick, as far as I know.
5. **Bills.** "by the 20th" becomes monthly, and an unpaid one shows "late" instead of vanishing.
6. **Smart Add for amounts.** "twice a day" became a goal of 2 a day.

Honestly, items 3 to 6 are nice. Only 1 and 2 are things TickTick doesn't really do.

## 6. Ideas for the next update
- **A time and alert on a task or goal** ("Biscuit's meds · 7:00 PM", optional "5 min early"), especially for repeating goals. Fixes 4.1 and goal 3.
- **Read short day names inside a phrase,** and treat a time range like "7p-7a" as the task's time. Fixes goals 2 and 9: I lost 4 taps on each of five shifts.
- **"Move to…" in the type/mode popover,** listing the cards. Fixes 4.2 and goal 4b.
- **Skip a day on a goal:** hold a day dot ▸ Skip. Show a dash, not count it as missed, and show "skipped" in Last Week. Fixes 4.4 and goal 7.
- **A search field at the top of the week drop-down,** across weeks. Fixes 4.3 and goal 6.
- **Streak counts in Last Week ▸ Goals** ("water: 2 weeks partway"). Fixes 4.6 and goal 8.
- **Smart Add: "after each shift"** should become a repeating goal of N a week (or ask), not a 10-minute total. Goal 2.
- **Keep Edit mode after ✓ in Add Category.** Goal 1.

## 7. Anything that looked broken or wrong
1. **Short day names inside a phrase aren't read.** "Shift Wed 7p-7a" (Return), "Shift Thu 7p-7a" (Smart Add), "Shift Tue 7a-7p" (Return) and "Shift Fri 7p-7a" (Smart Add) all got no day. "Shift Saturday 7a-7p", "Shift Wednesday 7a-7p" and "Pick up scrubs fri" (at the end) did get one. Help says: "Short day names ("fri")… are days."
   - Evidence: `02d`, `02f`, `02j`, `09f`, `04t`.
   - Confidence: high that it's the app's parser. This is the simulator's rules-only stand-in, so it may differ on a phone with Apple Intelligence.
2. **The Add Category (+) button isn't hittable to XCUITest.** In edit mode, the "Done Editing" element's frame ({246.3, 788}, 135.7 wide) covers it, so it needed a coordinate tap (`01b-edit-mode.txt`). This may also be what VoiceOver hits. Medium confidence.
3. **The card edit mode's ≡ drag handle isn't an accessibility element** (`04j-edit-home.txt` has no handle). Reordering isn't reachable for VoiceOver. Medium confidence.
4. **The folder image in the "Icon: Folder" button is labelled "Move"** (`01f-create-new-category.txt`). Low impact.
5. **The Wednesday shift is called "late" on Friday.** It was a one-time task that was simply over (`05b`). Arguably fine, but for a shift "late" reads oddly.
6. **An every-day goal made on Wednesday reads "0/5 days".** Mon and Tue are still tappable, so I could log days before the goal existed. Minor, by design?
7. **The swipe-left trash doesn't hide when you tap elsewhere or long-press the row** (`07a`, `07b`). My test then tapped where the options button had been and deleted a task. The tap itself was my test code's fault, but a persistent trash where the options button sits is a trap for people too. Low to medium confidence.

## 8. Verdict
Not a switch. Shifts that move: yes. Day chips, One-Time, the Last Week review and next-week planning fit a rotating week well. Keeping Biscuit's stuff on time: no. There's no 7 PM alert for his meds, and that alone sends me back to TickTick.

I might keep Tasquel next week as the weekly board beside TickTick, mainly for the Monday review. Without time alerts, search and moving tasks, I don't think it would last past a week as my only app.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/project/TasquelUITests/SwitcherTests.swift`

## 10. Over the weeks
- **Friday, Jan 15** (`05a`, `05b`, `06b-*`): I expected Wednesday's shift to be marked done or gone. It was still there, "late", because I hadn't ticked it.
  - The Thu→Fri swap held ("Shift Fri 7p-7a · today"). "Pick up scrubs" was "today".
  - The water bill was carrying over "until Wed, Jan 20 · every month". The daily goals had reset ("Today: 0 of 8 glasses"), and Thursday's dot was empty until I back-filled it.
  - Everything made sense.
- **Monday, Jan 18** (`08a`, `08b`, `08d`, `08e`, `08g`): the Last Week sheet showed up unasked. Left behind: Pick up scrubs and the Fri and Sat shifts, with Bring. Right: they were one-time and I hadn't ticked them.
  - Carried over: dog food, the water bill, the vet call. The Shifts card was empty, as it should be.
  - The goals restarted at 0/7 days. Last week's water shows partial rings on Thu and Fri. No streak.
  - This was the clearest moment of the trial.
- **Sunday, Jan 24** (`09a`–`09c2`, `09f`, `09k`, `09l-sun-final-board`): everything was where I'd left it. The unpaid water bill now reads "Wed · late" in orange and keeps carrying over, as Help said.
  - Next week already shows the carried items and goals. I added three shifts there; two needed their days set by hand.

## Help log
I opened Help twice.
1. **Q&A**, looking for how to move a task and for reminders. It answered reminders: 9 AM the day before, nothing at a time. It said nothing about moving a task between cards. Partly answered.
2. **Tasks / Cards / Modes tabs.** These answered renaming (tap the name), Carry Over vs One-Time and Just this week. On moving, "drag a task by its handle to move it" misled me: it only reorders inside the card. Help also promised short day names work, which they didn't for my shifts.

Settings ▸ Reminders answered the alert question directly.
