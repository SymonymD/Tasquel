# Switcher study report: Jordan (Apple Reminders user, parent of two), Tasquel 1.3 build, 2026-12-12

Evidence folder: `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Jordan/shots/` (each `<name>.png` has a matching `<name>.txt` hierarchy; small copies are in `shots/small/`). I made 19 test runs. Load average was 400–700 at the start, but runs were quick once the first build was done.

## 1. First impressions (first minute: `00-first-launch`, `00-tour-1..3`, `00b-main`)
- **What I thought it was:** a weekly planner, not a reminders app. You get a board of category cards (Errands, Work, Fitness, Study, Appointments), a strip of the week's days with "16th" highlighted, and week arrows at the bottom. The tour says each task chooses "what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week", and that there are "Three Kinds of Task" (checkbox, goal, list), plus sparkles for typing in plain words.
- **Familiar:** the lists (the tour literally says "fill a list like Groceries") and the search icon.
- **Foreign:** I saw no due times, no Today/Scheduled lists and no notifications at first glance. "One-Time / Carry Over / Repeating" is a new way to think: in Reminders a reminder simply has a date and maybe a repeat. I skimmed the tour as I would in real life.

## 2. Per goal

**G1. Set up Family, House and a grocery list: done easily.**
- Edit, then the "+" ("Add Category"), opens a sheet with "Create New Category". The field shows a folder icon, with "Cancel" and "Add Category" buttons. Both cards appeared with folder icons (`01f-create-typed-Family`, `01h-board-with-new-cards`).
- Grocery list: I opened Errands and typed "Saturday groceries" in "Add Task". Smart Add ran by itself on Return and made it a Checkbox, One-Time, day Sat. The row shows "Undo Smart Add" (`01o`).
- The ⊕ "New task options" button is disabled until you type something. I tapped it on an empty field and nothing happened (`01k`): mildly confusing.
- In the task's options I chose List + Repeating. It then said "Comes back every Saturday, checks kept" (`01p`, `02a`, `02b`).

**G2. The house rhythm, typed the way I'd say it to Siri: done, with surprises.** Smart Add took about 2 s each time. Here is what each one became:
- **"Put the trash out every Tuesday night"** became "Put the trash out": Checkbox, Repeating, Weekly, Tue, "Comes back every Tuesday, unchecked". An alert said **"Added to next week. Tuesday had already gone by this week."** [OK] [Show] (`02c`, `02n-next-week-house-options-0`). "night" was ignored, so no time was set.
- **"Recycling every other Tuesday starting December 22"** became **"Recycling starting December 22"**: the words stayed in the title. It is Checkbox, Carry Over, "2 Weeks", "Tue, Dec 22, then every 2 weeks", with the row label "Next Tue" (`02d`, `02f-house-options-0`).
- **"Ava piano every Thursday at 4:30pm"** became "Ava piano": Checkbox, Repeating, Weekly Thu, 4:30 PM with a bell, "Comes back every Thursday, unchecked" (`02g`, `02k-family-options-2`).
- **"Leo swim Monday and Wednesday at 5pm"** became a **Goal**, Repeating, 5:00 PM with a bell. The row shows "Mon, Wed • 5:00PM" with M–S dots and "0/1 day", but the options menu's DAY row has **"Any"** selected. Its line reads "Comes back every week, from zero" (`02h`, `02k-family-options-1`). I expected two plain repeating checkboxes, not a "goal".
- **"Kids allowance every 2 weeks on Friday starting December 18"** became **"Kids allowance starting December 18"**: Carry Over, "Fri, Dec 18, then every 2 weeks". The accessibility value says "expires in 2 days" (`02i`, `02k-family-options-0`). "Expires" is an odd word for a payday.
- Peeking at the next weeks with the arrows showed trash in the week of Dec 21. Carry Over items show in weeks before their date, too (`02l`, `02m`, `02p`).

**G3. Fill the grocery list: done easily.** I used "Add Item" and typed one item per line, and all six appeared (`03h-grocery-list`).

**G4. A one-hour-early reminder by default: not possible as a default; done per task, with Help.**
- Settings ▸ Reminders has Time Alerts (on), Expiration Reminders (on), "Remind: 1 Day Before" and "At: 9:00 AM" (`04b`). The "Remind" choices are On the Day / 1 Day / 2 Days / 3 Days / 1 Week Before (`04c`). Those are for dates, not times, and nothing there means "1 hour before my timed tasks".
- Per task: options ▸ the "4:30 PM" chip opens an Alert menu (None, At the time, 5/15/30 min before, **1 hour before**, 1 day before, Custom…). I set it for piano and swim (`04h`, `04i-piano-alert-picked`, `04j-swim-alert-picked`).
- The row still just shows "4:30 PM" with a bell, so you can't see the offset (`04k`).
- **Help, opened once,** via the "?" beside Reminders. It opened "How to Use Tasquel" on the Dates tab (`04d`). It answered how to do it per task, and indirectly that no default exists. Word for word:
  - "**Reminders** — In Settings ▸ Reminders, Time Alerts turns on tasks' alerts: a notification at a task's time, or as long before as its alert says. Press and hold one to mark the task done, or have it come back in an hour or tomorrow. Expiration Reminders tell you before a task's date, or a bill's due day: Remind picks how long before, At the time of day. A task's own alert takes its place. Notifications must be allowed for Tasquel in the Settings app."
  - "**A Time and an Alert** — In a task's options, tap Time beside Day, then pick a time and an alert. Typing works too: "Call Mom 7pm". The time shows after the name, with a bell. With no day or date, the alert comes every day until it's done. Press and hold the notification to Mark Done or be reminded later. Settings ▸ Reminders turns them off."
- What I'd expect: piano to notify Thursdays at 3:30 PM and swim at 4:00 PM on Mon/Wed. Nothing could arrive in this setup.

**G5. Saturday Dec 19: groceries, swim and allowance: groceries done; swim not possible; allowance shown as "late".**
- Ticking five items and leaving coffee was easy (`05c`).
- **Leo's Monday swim could not be recorded.** On the goal's dots only Wed–Sat are buttons; Monday is a plain element, probably because I created the task on Wednesday.
  - Tries: tapping the M dot, holding it, and "Edit goal" (which has Days, Mon/Wed, Reach/Stay Under, but no past-day log). Evidence: `05d`, `05g`, `05h`, `05i`.
  - I left Wednesday un-ticked.
- **Allowance:** the row shows "Fri · late" in orange (`05d`). Its options now say "**Late since Fri, Dec 18 · carries over until it's done**", and the "2 Weeks" repeat chip is gone (`05j`, `05k`; the date picker is titled "Until"). I ticked it, since I'd paid (`05m`).
- Piano also shows "Thu · late" in orange, though the lesson simply happened.

**G6. Drop piano on Dec 24 and Dec 31, keep January; get trash night back after a swipe: done with trouble.**
- Swiping left on piano in the week of Dec 21 gives a blue "Skip Ava piano This Week" and a red trash button (`06b`). I skipped both weeks; the skipped row goes grey with Undo (`06c`, `06f`). January 4's week still has piano (`06g`), and on Dec 28 the Family card had no piano at all (`08j`). That's exactly what I wanted, and easier than in Reminders.
- Trash: swiping left and tapping the trash button deleted it with no question, only a toast: "Deleted "Put the trash out" Undo" (`06k`). My test didn't tap Undo before the toast faded (test timing, not the app).
  - After relaunching there was no Undo. Search found "Put the trash out — House · Week of Dec 28" with a "Go" button (`06m`), but the week of Dec 28 had no trash (`06u`). The delete had removed the whole series.
  - I got it back by retyping "Put the trash out every Tuesday night" in the week of Dec 21. It returned once, not doubled, in Dec 21 and Dec 28 (`06w`, `06y`).

**G7. Change the home-screen picture: done easily.** Settings ▸ App Icon offers Match Theme, Tasquel, Light and Retro. We picked Retro and iOS confirmed: "You have changed the icon for "Tasquel"." (`07a`, `07b`, `07c`). Ava found four "t" variants a small choice. The in-app logo had holiday decorations, but the icons have none.

**G8. Monday Dec 28: done, with a doubled task.**
- A "Last Week" sheet opened (`08a`): "Since the Week of Dec 14 · 0 of 1 days hit · 1 done · 2 carried over". Tabs: Done / Goals / Carried / Left.
  - Under Carried: "Unfinished last week, so they're in this week too", listing "Kids allowance starting December 18" (which I'd ticked) and "Recycling starting December 22", each with [Go] [Drop]. Footer: "Go shows one in its card. Drop takes it out of this week."
- Piano off this week: yes. Trash for Tuesday: yes (`08k`). Allowance: "Fri", i.e. Jan 1 (`08j`).
- **Recycling appears twice**, both tagged "Duplicate": one "late, due Tuesday, December 22" and one "expires in 8 days, on Tuesday, January 5" (`08k`, `08l`: "Tue, Jan 5, then every 2 weeks").
  - I ticked the late one. It stays in the list ticked, marked "was Tuesday, December 22" (`08o-dec28-house-late-ticked`).
- Grocery list: it came back with last Saturday's checks still on (milk, eggs, bread, apples, candles ticked; coffee open) (`08n`). It isn't a fresh list.
  - I looked for "Uncheck All": held the title, opened its options ("Comes back every Saturday, checks kept", `08q`), and swiped it (only Skip / Delete, `10f`). **Not found** after 3 tries.

**G9. Add "batteries": done.** It took 5 taps from the board: open card, expand the folded list, Add Item, Return, dismiss the keyboard, plus typing (`09a-batteries-added`). If the list is already open, it's 3. In Reminders that's about 4 taps; with Siri it's 0 ("add batteries to Groceries"). Tasquel is slower than Siri and about the same as Reminders by hand.

**G10. Thursday Jan 14, after two weeks away.**
- **What I expected:** piano today, swim done for the week, recycling Jan 5 missed and Jan 19 next, allowance tomorrow, nothing doubled.
- **What I found:**
  - Sheet: "Since the Week of Dec 28 · 0 of 2 days hit · 1 done · 2 carried over". Done: "Recycling starting December 22". Goals: "Leo swim, 0 of 2 days". Left: "Nothing left behind" (`10a`, `10b-lastweek-*`). It doesn't say anything specific about the week of Jan 4.
  - Piano: there today (`10d-jan14-Family`). Swim: "off today", 0/2.
  - Trash: "Tue · late" (`10d-jan14-House`).
  - **Recycling doubled:** "late, due Tuesday, January 5" plus "expires in 5 days, on Tuesday, January 19".
  - **Allowance doubled:** "late, due Friday, January 1" plus "expires tomorrow", both tagged Duplicate.
  - Groceries still carry the Dec 19 checks.
  - Swiping the late duplicate offers only Delete, with no Skip (`10h`). After the trash episode I'd be afraid it deletes the whole series.

## 3. Translation table
| Apple Reminders | Tasquel |
|---|---|
| Lists (Family, Groceries) | Category cards (+ in Edit) and a "List" task type inside a card |
| Shared list with Sam | missing (no sharing seen) |
| Due date | Day of the week, or a date ("Until"), which works as a deadline: late after it |
| Due time | Time chip in options, or typed ("4:30pm") |
| Repeat weekly | After this week: Repeating + day |
| Repeat Every 2 Weeks | Date + "2 Weeks" repeat (Carry Over by default) |
| Early Reminder | Per-task Alert "1 hour before"; **no default** |
| Siri "remind me…" | Smart Add typing in plain words (didn't look for Siri itself) |
| Today / Scheduled lists | Week board + day strip; preview weeks with the arrows |
| Completed / history | "Last Week" sheet (Done / Goals / Carried / Left) |
| Subtasks | Sub-tasks (+) and list items |
| Skip one occurrence | "Skip … This Week" swipe. I'm not sure Reminders has this; I'd just complete it |
| Delete a repeating reminder | Delete (removes the whole series, no question; Undo toast) |
| Search | Search (tasks and list items) |
| Uncheck / clear a list | missing (repeating lists keep checks) |
| Flags, priority, location | not seen |

## 4. What I'd miss from Apple Reminders (ranked)
1. Every-2-weeks items piling up as duplicates when I don't tick them (recycling, allowance). In Reminders a missed occurrence just rolls on to the next date. *Dealbreaker* for those two items.
2. A shared grocery list with Sam. *Annoying* (I shop alone, but Sam adds things).
3. A default early reminder for timed things; per task is fine for two lessons but tedious. *Annoying.*
4. Siri voice add (0 taps for batteries). *Annoying.*
5. A fresh grocery list each week, or Uncheck All. *Annoying.*
6. Lessons that just happen, with no "late" in orange. *Nice to have.*

## 5. What Tasquel gives me that Reminders doesn't (ranked)
1. **Skip This Week** for one lesson, without touching January's. This was clearly better than Reminders.
2. Seeing the whole family week on one board, and peeking ahead at Dec 28 or Jan 4 to check what's coming.
3. Smart Add turning "Ava piano every Thursday at 4:30pm" into a repeating, timed task with an alert in one line.
4. The "Last Week" roll-up with Go/Drop (useful, though its wording confused me).
5. Swim as day dots, to see which lessons Leo made, if I could log Monday.
6. The app flagging "Duplicate" itself, at least.

## 6. Ideas for the next update
- A missed every-N-weeks occurrence should be replaced by the next one, or show "Missed Dec 22: clear it?", rather than a second copy (4.1, G8/G10).
- A Settings default for time alerts, e.g. "Alert: 1 hour before" (4.3, G4). Show the offset on the row (e.g. "4:30 PM · 🔔 1 h").
- Let a goal log days earlier in the week it was created in (G5, Monday swim).
- An "Uncheck all" action, or a "Repeating: fresh each week" choice, for lists (4.5, G8).
- Smart Add should drop "starting December 22" and "every other" leftovers from titles (G2), and read "night" as an evening time.
- An "event" style for lessons: after its day it greys out quietly instead of "late" (4.6, G5).
- Keep "then every 2 weeks" visible in the options when a dated task is late (G5).
- Deleting a repeating task should ask "Only this week / All weeks", or point to Skip. Offer Skip/Drop on a late duplicate's swipe as well (G6, G10).
- A shared list for groceries, even as a paid feature (4.2).
- Keep popover buttons above the bottom bar (section 7).

## 7. Anything that looked broken or wrong
- **Doubled carry-over repeats:** recycling on Dec 28 and Jan 14, allowance on Jan 14 (`08k`, `10d-jan14-House`, `10d-jan14-Family`). High confidence it's the app: the app labels them "Duplicate" itself.
- **Search shows a deleted task:** it found "Put the trash out · Week of Dec 28", but that week had no trash (`06m`, `06u`). High confidence.
- **Swim options vs row:** the DAY row shows "Any" selected while the task row says "Mon, Wed" (`02k-family-options-1`). High confidence it's what the app draws.
- **Allowance repeat hidden once late:** after its date passed, the options lost the "2 Weeks" chip and the text reads "carries over until it's done" (`05j` vs `02k-family-options-0`). The repeat itself still worked: after I ticked it, the date became "Fri, Jan 1, then every 2 weeks" (`06d`). So this is display only. High confidence.
- **Popover overlaps the bottom bar:**
  - The options popover's Move/Done row and the time editor's "Set" sit under the floating "Edit" button (`02n-next-week-house-options-0`, `04i-piano-alert-picked`). My test's "Done" tap there landed on Edit and opened Edit mode (`02o`).
  - The Undo toast sits behind the bottom bar (`06c-piano-skip-tapped`).
  - Medium-high confidence: it's visible in the screenshots, though a tap by a person could differ from a test tap.
- **"Next Fri" label is ambiguous:** after ticking the Dec 18 allowance, the week of Dec 21 showed it unticked with "Next Fri" (reads as Dec 25), while its date was Jan 1 (`06a`, `06d`). Medium confidence it's confusing rather than wrong.
- **Accessibility label:** the Study card's icon (a book) is labelled "Bookmark" (`01b-add-category-0.txt`). Minor.
- **Not the app:** two mis-taps were my test code. A tapCenter on an off-screen row hit the Settings gear (first `test08c` run), and I missed the Undo toast because of test timing. The keyboard's "slide to type" tip is iOS.

## 8. Verdict
Would I switch? **For the weekly stuff, yes.** Trash comes back every Tuesday. Piano comes back every Thursday and stays quiet in the weeks I skip, with January intact. Swim comes back. That covers most of my one test.

The every-2-weeks items don't stay quiet: if I miss a week, I get two recycling rows and two allowances tagged "Duplicate". I'd still be using it after a week for the board and the groceries.

What would send me back to Reminders for those items: the duplicates, having no shared list with Sam, and setting "1 hour before" on every single task.

## 9. Test file
`/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Jordan/project/TasquelUITests/SwitcherTests.swift` (tests `test00`–`test10b`).

## 10. Over the weeks
- **Sat Dec 19.** I expected yesterday's allowance to look paid or past, and piano to be just "done".
  - Found: allowance "Fri · late" in orange, options "Late since Fri, Dec 18 · carries over until it's done" (repeat hidden); piano "Thu · late"; groceries "Today"; swim "off today" with Monday not tappable (`05a`, `05d`, `05j`).
- **Mon Dec 28.** I expected piano off, trash Tuesday, recycling next on Jan 5, allowance Jan 1, and a list ready for Saturday.
  - Found: a Last Week sheet covering since Dec 14, calling my ticked allowance "Unfinished last week". Piano off ✓, trash ✓, allowance Fri ✓.
  - Recycling doubled (late Dec 22 + Jan 5). Groceries kept the old checks. (`08a`, `08j`, `08k`, `08n`)
- **Thu Jan 14.** I expected piano today, recycling Jan 19 next, allowance tomorrow, nothing doubled.
  - Found: piano ✓, swim 0/2 "off today", trash "Tue · late".
  - Recycling doubled (late Jan 5 + Jan 19) and allowance doubled (late Jan 1 + tomorrow).
  - The sheet says "Since the Week of Dec 28" with one set of numbers; nothing distinct about the week of Jan 4. Groceries still had Dec 19's checks. (`10a`, `10b-lastweek-*`, `10d-jan14-*`)
- **Overall, while I was away:** weekly Repeating tasks quietly reset. Carry Over + every-2-weeks tasks piled up one copy per missed date. The list kept its checks indefinitely.

## 11. Collisions
1. **Carry Over × every-2-weeks repeat:** a missed occurrence carries over and the next one is added as well, so I get duplicates (`08k`, `10d-jan14-House`, `10d-jan14-Family`). I expected one row with the next date. High confidence it's the app.
2. **Date passing × repeat display:** once late, the allowance's options drop the "2 Weeks" chip and say "carries over until it's done", so I feared the repeat was lost (`05j`). It wasn't (`06d`). High confidence.
3. **Delete × search:** after a swipe-delete of the repeating trash, search still listed it in the week of Dec 28, and "Go" took me to a week without it (`06m`, `06u`). High confidence.
4. **Tick × Last Week wording:** I ticked the allowance on Dec 19, yet the Dec 28 sheet listed it as "Unfinished last week, so they're in this week too" (`05m`, `08a`). It was really the Jan 1 occurrence sitting early as Carry Over. High confidence on the wording.
5. **Smart Add × options menu:** swim's row says "Mon, Wed" while its options' DAY row has "Any" selected (`02k-family-options-1`). High confidence.
6. **Created mid-week × goal days:** a goal created on Wednesday can't log Monday (`05d`, `05g`). High confidence.
7. **Repeating list × weekly shopping:** "checks kept" means the grocery list is never fresh for the next Saturday, with no Uncheck All found (`08n`, `08q`, `10f`). This is by design (the app states it), but it collides with how I shop.
8. **Delete × repeat:** a swipe-delete in one future week removed the whole trash series, with no choice and no Skip suggestion, only a short Undo toast (`06k`, `06u`). High confidence.
9. **Popover × bottom bar:** popover buttons sit under the floating Edit button, and a tap on "Done" opened Edit mode (`02n-next-week-house-options-0`, `02o`). Medium-high confidence.
