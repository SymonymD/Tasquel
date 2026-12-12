Jordan's report: switcher study, 2026-12-07. Comes from Apple Reminders; tested Tasquel 1.3 build 16 on iPhone 17 Pro (iOS 27.2) with the app's clock moved through Dec 9, 12, 14 and 24.

All evidence files are in /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/shots/ as `<name>.png` and `<name>.txt`. Smaller copies are in `shots/small/`, and `run.log` holds the last run.

## 1. First impressions (the first minute)
- **What I saw** (00-first-launch, 00-tour-1…5, 00-main):
  - A five-page tour that I swiped through. It covers task types, "After this week" modes ("repeating tasks come back unchecked (a list with its checks)"), cards and calendar.
  - The main screen: "Week of Dec 7", a row of day pills with "9th" in green, and a grid of cards (Errands, Work, Fitness, Study, Appointments), each saying "Completed: 0/0 · No tasks yet · Tap to add".
  - The bottom bar: a gear, `< calendar >` and Edit.
- **What I thought it was:** a weekly planner where everything lives inside a week, not a reminders app.
- **Familiar:** the cards feel like my lists, and there are checkboxes.
- **Foreign:**
  - There's no Today, Scheduled or Flagged list.
  - The week, not the due date, decides where things are.
  - Every task has an "after this week" fate.
  - I didn't ask for Work, Fitness or Study cards, and there's no Family or Groceries card.

## 2. Per goal

**Goal 1: Family, Groceries, Errands and the grocery list. Done easily.**
- Edit, then the glass + beside Done, then "Create New Category". I typed Family and tapped "Add Category". The sheet said "Added Family · add another, or tap ✓". I did the same for Groceries; Errands already existed (01h, 01j).
- In the Groceries card I tapped the + ("Add Task") and typed "Groceries: milk, eggs, bread, bananas, apples, cheese, yogurt, chicken, rice, coffee". I tapped the sparkles because the tour suggested it.
- Result: "Added Groceries · carry over list of 10" (01r).
- Odd: the result is a list called Groceries inside a card called Groceries.

**Goal 2: tasks with times and alerts. Done; the alert at 2 took some digging.** I used Smart Add each time.
- **"Dentist Thursday 3 PM":** a One-Time checkbox shown as "⏲ Thu 3:00 PM 🔔", with the alert at the time by default (02a). For "alert at 2":
  - Tap the icon capsule at the row's end, then the "3:00 PM 🔔" button.
  - A time wheel opens with "Alert: At the time ⌃". I picked "1 hour before" from None / At the time / 5 / 15 / 30 min / 1 hour before.
  - It said "Alert at 2:00 PM"; I tapped Set, then Done (02k, 02m).
  - The row still shows only "Thu 3:00 PM 🔔" (02o). Nothing on the row says the alert is at 2.
- **"Ava's piano every Tuesday 4:30pm":** Repeating, "📅 Tue 4:30 PM 🔔".
  - A pop-up said "Added to next week · Tuesday had already gone by this week" with OK and Back to This Week, and the screen jumped to the Week of Dec 14 (02b).
  - Reminders would just have scheduled next Tuesday without moving me anywhere.
- **"Trash out every Sunday 8pm":** Repeating, "📅 Sun 8:00 PM 🔔" (02i).
- **"Pick up Ava's birthday cake Dec 23 at 5pm":**
  - The screen was still on next week, so the cake landed in next week's Errands. The placeholder did say "Add Task · Next Week".
  - It came out as a Carry Over task named "Pick up Ava's birthday cake Dec 23", at 5:00 PM 🔔, with "📅 Until Wed, Dec 23? Set Date ✕" under it (02f).
  - "Until?" confused me: Dec 23 is when I pick up the cake, not a deadline.
  - Set Date renamed the task, made it One-Time and moved it to the week of Dec 21: "Moved to the week of Dec 21 · A one-time task goes into the week of its date" (02r).
- **How alerts show:** the same bell after the time on every task. The minutes-before setting is only visible in the options.

**Goal 3: what an alert lets me do. Needed Help, which answered.**
- On the task: only the bell. In the options: the Alert menu above.
- Settings ▸ Reminders (03b-settings-1) has Time Alerts and Expiration Reminders switches. Its footer mentions "Mark Done on a checkbox's checks it off" but says nothing about snoozing.
- Help (Settings ▸ How to Use Tasquel): Q&A and Tasks didn't cover it. The **Dates** tab did; it's the last pill, half off-screen on the right (03c, 03d-help-dates). Its "A Time and an Alert" section says: *"Tap the notification to go to the task, or press and hold it: Mark Done checks a checkbox off, and Remind Me in 1 Hour or Remind Me Tomorrow brings the alert back then, if it isn't done. Once the moment has come, the bell jingles until the task is done."*
- So I'd expect, from the lock screen: Mark Done (checkboxes only) and two fixed snoozes. As far as I remember, Reminders offers about the same (I'm not certain of its exact snooze choices).
- Notifications can't arrive in this setup, so none of this was seen working.

**Goal 4: Saturday grocery run. Done easily.**
- Each tick moved the item instantly to the top of the ticked group at the list's bottom, struck through with a green dot. The unticked items closed up in their original order. The order after each tick:
  - bananas: milk eggs bread apples cheese yogurt chicken rice coffee | ✓bananas
  - apples: … | ✓apples ✓bananas
  - bread: milk eggs cheese yogurt chicken rice coffee | ✓bread ✓apples ✓bananas
  - milk: eggs cheese … | ✓milk ✓bread …
  - cheese: eggs yogurt chicken rice coffee | ✓cheese ✓milk …
  - eggs: yogurt chicken rice coffee | ✓eggs ✓cheese ✓milk ✓bread ✓apples ✓bananas
- My test failed the two extra cheese taps the first time, because the checkbox label changes to "Mark cheese incomplete". I redid them in test04b, so they came after eggs:
  - Unticking cheese put it back first among the unticked items.
  - Ticking it again put it back on top of the ticked items (04h, 04i).
- This is what I want in the store. The ticked items stay visible rather than hiding as they do in Reminders, but they're out of the way.
- Closing and reopening the card: the list came back folded, "Groceries  6 of 10" with a chevron (04e, 04j). I had to tap › to see the items again.
- Screenshots: 04c-01 … 04c-08.

**Goal 5: get the list ready for next week. Done with trouble.**
- **Before:** next week's copy held only the 4 unticked items (yogurt, chicken, rice, coffee). The 6 ticked ones were left behind (05c).
- **Finding "untick all":** I looked in the options first (no reset there), then swiped right on the list's line. That showed two blue icon-only buttons, "Move Groceries" and "Uncheck All in Groceries" (05e).
  - I'd read in Help's Tasks tab (goal 3) that a right swipe shows Move, which is the only reason I tried it.
  - Uncheck All unticked all 10 in the original order (05f).
- **After:** next week's list had all 10 unticked, but the 6 returned items were tacked on at the end: yogurt, chicken, rice, coffee, milk, eggs, bread, bananas, apples, cheese (05g). My store order was lost.

**Goal 6: make the list come back by itself. Done easily.**
- Options ▸ Repeating; the hint read "Comes back every week, checks kept" (06b).
- Next week, and the week after, now showed all 10 unticked in the original order (06d, 06e). So it undid nothing from goal 5, and it fixed the scrambled order.
- "Checks kept" worried me, so I tested it: ticking coffee this week ticked it in next week's list immediately (06f), and unticking it unticked it there (06g).

**Goal 7: Monday Dec 14. Done.**
- A "Last Week" sheet opened by itself: "0 done · 1 left behind", with Family ▸ Dentist [Bring] under the Done / Goals / Carried / Left tabs (07a).
- Family had "Ava's piano 📅 Tue 4:30 PM 🔔" and "Trash out 📅 Sun 8:00 PM 🔔" (07d). The trash is still every Sunday at 8.
- The Groceries list came in with all 10 unticked, in order (07e).
- The unticked Dentist stayed behind in last week, plain, with no "late" mark (07f).
- In Reminders it would stay in Today as overdue. Here it's gone from my week unless I tap Bring.

**Goal 8: move the cake and switch alerts off. Move done easily; alerts off shows no change.**
- The options' Move opened a "Move to" menu (Groceries, Family, Appointments, Study, Fitness, Work). I picked Family and got "Moved “Pick up Ava's birthday cake” to Family" (08c).
- The date (Wed, Dec 23), the time (5:00 PM) and the alert ("At the time") all came along (08e).
- Settings ▸ Time Alerts off (08k): the cake and the piano still showed "5:00 PM 🔔" and "4:30 PM 🔔" (08l), and the cake's options still said "At the time" (08m).
- Turned back on: nothing changed either (08o).
- In my first run the switch didn't flip, because my test tapped the middle of its row; that was my test's fault.

**Goal 9: Christmas Eve. The ran-out cake shows clearly; "skip one week" isn't possible in Tasquel.**
- The cake shows "📅 ran out Wed 5:00 PM 🔔" in orange. The drop-down shows "Family · Wednesday · ran out" (09d, 10a).
- Piano: "Tue · late" (09d).
- **Looking for a skip:**
  - Holding the name: no menu.
  - The options: only "Comes back every Tuesday, unchecked" and Weekly; no skip (09g).
  - Swiping left showed a trash; I tapped it and got "Deleted “Ava's piano” · Undo" (09j, 09k).
- **Result:** the piano disappeared from next week (Dec 28) and from Jan 4 too (09l, 09m), although next week had it just before (09e).
- I retyped it with Smart Add in next week (09n, 09o), and Jan 4 then had it (09p).

**Goal 10: search. Done easily, with one glitch.**
- Tapping the day pills drops down the week. The magnifying glass ("Search") is at the end of the group tabs.
- "piano": "2 found", "Ava's piano · Family · Next week" and "Ava's piano · Family · Last week". This week's copy is gone because I deleted it (10c).
- "cake": "1 found", "Pick up Ava's birthday cake · Family · This week" (10e). Tapping it opened Family with the row in view (10f).
- Tapping the next-week piano went to the Week of Dec 28, but Family stayed closed and the task wasn't shown (10d, and again in 10m).

**Last day** (11a–11d): the cards are mostly the empty starter ones. The drop-down's Later says "Nothing dated after this week".

## 3. Translation table
| Apple Reminders | Tasquel |
|---|---|
| List (Family, Groceries, Errands) | Category card (Edit ▸ + ▸ Create New Category) |
| Shared grocery list | A List task inside a card. **Sharing: missing** |
| Reminder | Task (checkbox) |
| Due date | A Day (weekday) or a date, but a date is a "last day" ("Until…?", "expires", "ran out") |
| Due time | Options ▸ Time |
| Alert / early alert | Alert menu: none, at the time, 5/15/30 min, 1 hour before; a bell on the row |
| Repeat weekly | Repeating mode / Weekly |
| Snooze from the notification | "Remind Me in 1 Hour" / "Remind Me Tomorrow" (per Help; not seen) |
| Mark completed from the notification | "Mark Done", checkboxes only (per Help; not seen) |
| Today view | Today's pill plus the drop-down's Dates ("due this week"). No real Today list |
| Scheduled view | The drop-down's Later (partial) |
| Flags | Missing (pins are the nearest thing) |
| Search | Drop-down ▸ magnifying glass, results labelled by week |
| Drag into another list | Options ▸ Move, or swipe right ▸ Move |
| Show/hide completed | Ticked items sorted to the bottom; can't hide them; closing a card folds the list |
| Tick all back / clear completed | Uncheck All (swipe right). Clear completed: missing |
| Overdue | "late" / "ran out" in orange, or left behind in last week with Bring |
| Skip one occurrence | Missing (deleting removes the future too) |
| Siri | Missing (typed Smart Add instead) |
| Subtasks | Sub-tasks (+) |

## 4. What I'd miss from Apple Reminders, ranked
1. **Sharing the grocery list with my partner.** *Dealbreaker* for groceries.
2. **Skipping one occurrence safely.** Deleting this week's piano silently removed every future one. *Dealbreaker* if I hadn't noticed.
3. **Overdue items staying in front of me.** The Dentist dropped into last week. *Annoying.*
4. **Today and Scheduled lists.** *Annoying.*
5. **Siri.** *Annoying.*
6. **Seeing the alert time on the row**, such as "alert 2:00 PM". *Nice to have.*
7. **Hiding or clearing completed items.** *Nice to have.*
8. **Flags.** *Nice to have.*

## 5. What Tasquel gives me that Reminders doesn't, ranked
1. Ticked items drop instantly to the bottom, and unticked ones go back to their place. Uncheck All plus a Repeating list means next week's groceries are ready. This is genuinely better for my routine.
2. One line typed into Smart Add made the whole list of 10.
3. A week view with today highlighted, plus "late" and "ran out" marks. Seeing that piano is "Tue · late" is useful.
4. The Last Week sheet and Bring. It's mildly useful.
5. Move to another card keeps the date, time and alert.

The rest (goals, modes, holiday marks) means little to me.

## 6. Ideas for the next update
- **"Skip this week"** on a repeating task's swipe or options (ties to goal 9 and item 4.2). Failing that, have deleting a repeating copy ask "Just this week / This and all future weeks".
- **Keep the store order** when ticked items return to a carried list (ties to goal 5, 05g).
- **Say "Repeating" up front for shopping lists.** An unfinished carried list drops its ticked items next week, which surprised me (05c).
- **Show the alert time on the row**, for example "3:00 PM · 🔔2:00" (ties to goal 2 and item 4.6).
- **Grey out or strike the bells when Time Alerts is off**, or add a line like "Time Alerts are off in Settings" (ties to goal 8).
- **Put snooze in the Settings footer and on the Time page**, not only in Help ▸ Dates, the last pill. Something like "From the notification: Mark Done, Remind Me in 1 Hour, Remind Me Tomorrow" (ties to goal 3).
- **Treat "Dec 23 at 5pm" as "on" the date, not "until"**, and don't silently turn a Carry Over task into One-Time on Set Date (ties to goal 2).
- **Label the swipe-right buttons**, "Move" and "Uncheck All", instead of icons only (ties to goal 5).
- **Offer "Show in Today" for overdue one-time tasks** rather than leaving them behind (ties to item 4.3).

## 7. Anything that looked broken or wrong
- **Deleting this week's repeating task deletes all future weeks' copies** (09e then 09l, 09m). High confidence it's the app.
- **A search result in another week doesn't show the task.** Tapping "Ava's piano · Next week" went to that week, but the card stayed closed (10d, 10m; reproduced twice from a fresh launch). A this-week result did open its card (10f). Medium-high confidence.
- **Time Alerts off changes nothing on the tasks** (08l, 08m). The screen and Settings disagree. High confidence about what was shown.
- **VoiceOver and the screen disagree on the ran-out cake.** The name's value says "Wednesday, late" while the screen says "ran out Wed", and the checkbox says "ran out on Wednesday, December 23" (09d.txt). High confidence.
- **Settings says "Version, 1.2" and "What's New in 1.2"** on build 16 (03b-settings-2/3). Low confidence it matters; it may simply not be bumped yet.
- **The Last Week sheet doesn't mention the missed repeating "Trash out"** (Sun Dec 13): it said "0 done · 1 left behind" (07a). Low severity.
- **Not app bugs:**
  - The Add Category + not "hittable" in XCUITest, the Time Alerts switch not flipping, and the failed cheese re-taps were all my test's doing.
  - Text left typed but not added was lost when my test killed the app. That's a test artifact, not a person's experience.

## 8. Verdict
- **Would I switch?** Not fully. I'd keep Tasquel for the weekly grocery list; it handles that better than Reminders.
- **Still using it after a week?** For groceries, yes. For appointments, I'd keep Reminders until I've seen an alert arrive with Mark Done and snooze working from the lock screen.
- **What would send me back:**
  - Losing all future piano lessons by deleting one week. I only caught it because I looked.
  - No sharing with my partner.
  - No Siri.

## 9. Test file
/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/project/TasquelUITests/SwitcherTests.swift

## 10. Over the weeks
- **Sat Dec 12:**
  - Expected: my list as I left it, and the Dentist flagged.
  - Found: the Family card showed "Dentist" with an orange timer, so late; Trash out was still there; the grocery list was untouched (04a).
- **Mon Dec 14:**
  - Expected: overdue Dentist in front of me, piano and trash ready, groceries ready.
  - Found: the Last Week sheet popped up with "0 done · 1 left behind" and the Dentist under Left with Bring (07a). Piano was Tue 4:30 PM and trash Sun 8:00 PM, both with bells (07d). Groceries had all 10 unticked, in order (07e).
  - Last week kept the Dentist unticked, with no "late" mark (07f). The missed Sunday trash wasn't mentioned anywhere.
- **Thu Dec 24:**
  - No Last Week sheet this time, since nothing was left behind.
  - The cake read "ran out Wed" in orange, and piano "Tue · late" (09d). The drop-down said "2 due this week": the cake "ran out", and the trash on Sunday (10a).

## 11. Collisions
1. **A delete in one week undid the repeat in every later week.**
   - What I did: deleted this week's piano to skip it.
   - What I expected: next week untouched.
   - What happened: Dec 28 and Jan 4 lost the piano (09e then 09l, 09m), and I had to retype it.
   - Sure it's the app: high.
2. **A carried list dropped its ticked items, and Uncheck All scrambled the order.**
   - Next week's carried list held only the 4 unticked items (05c).
   - After Uncheck All this week, next week got all 10, but with the returned 6 at the end (05g).
   - Making the list Repeating restored the order (06d).
   - Sure it's the app: high.
3. **Repeating's "checks kept" mirrors this week's ticks into next week's list live.** Ticking coffee this week ticked it next week (06f/06g). It's consistent with the hint, but it contradicts the tour's "repeating tasks come back unchecked", and if I forget Uncheck All, next week starts ticked. Medium.
4. **Settings and the tasks disagree.** With Time Alerts off, every task still shows its bell and "At the time" (08l, 08m). High.
5. **Smart Add's "Added to next week" moved the screen, so my next task landed in the wrong week.** The cake went into next week's Errands, not this week's (02b, 02f). The placeholder did say "· Next Week", and I didn't tap Back to This Week. Medium.
6. **Set Date silently changed the cake from Carry Over to One-Time** and moved it two weeks out, so it vanished from this week and next (02r; options before "Carry Over", after "One-Time"). Medium-high.
7. **A search result in another week moves the week but hides the task** in its closed card (10d, 10m), unlike a this-week result (10f). Medium-high.
8. **Closing the card folds the grocery list** to "Groceries  6 of 10" (04e). The close changes how the list looks the next time I open it. It's expected by design, but it surprised me in the store.
