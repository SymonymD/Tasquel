# Rosa's switcher study: Cozi Family Organizer to Tasquel 1.3

Evidence folder: `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Rosa/shots/` (each shot is a `.png` with a matching `.txt` hierarchy). The `STUDY` log lines quoted below come from each run's `run.log`. I ran 28 tests in about 60 minutes and changed no app code.

## 1. First impressions (first minute)
Evidence: 00-first-launch, 00-tour-1…4, 00-main.

The tour says "Your weekly task planner that keeps you on track", then shows "Three Kinds of Task", "You Decide What Happens Next" (One-Time / Carry Over / Repeating), "Organized by Category" and "Your Calendar, Alongside" with a "Turn On Calendar Events" button. The main screen shows "Week of Dec 14", a strip of day pills, and five cards (Errands, Work, Fitness, Study, Appointments) with Settings, ‹ 📅 › and Edit at the bottom.

My first reaction: *"This is a to-do list sorted by week, not a family calendar. Cozi opens on my month with Mateo in blue and Sofi in pink. Here there are no people, no colors and no month. The cards feel like Cozi's To-Do lists. Carry Over / One-Time is new to me."*

## 2. Per goal

**Goal 1, set up places. Done with trouble (the trouble was mostly my test code).**
- Steps: Edit, then the "+" (labelled "Add Category"), then "Create New Category", then the "Category name" field, then "Add Category". It confirms with "Added House · add another, or tap ✓".
- Deleting uses the red minus, which opens a popover: "Delete Fitness? This removes the category and its tasks from this week and later weeks… its tasks won't return." I confirmed with "Delete Category".
- Kids and House both got a plain folder icon. There was no color choice, which I missed from Cozi.
- Evidence: 01c-edit, 02a-add-category, 03b-typed-kids, 04c-after-done, 05a-delete-Fitness, 05c-main.

**Goal 2, handoff and bags. The handoff was done easily; the bags were done with trouble, and "the night before" isn't possible.**
- **Handoff.** I opened Kids, tapped "Add task", typed "Kids go to Dad's 2nd and 4th Friday of every month at 6 PM" and tapped the sparkles ("Smart Add").
  - The note said: "Added Kids go to Dad's Friday · carry over · Fri, Dec 25, every month on the second and fourth Friday". The chip shows "Next Fri 6:00PM 🔔" (06c).
  - **My one test passed: it knows which Fridays.**
  - Misleading bits:
    - On Wednesday Dec 16, "Next Fri" read to me as Dec 18. It actually means Dec 25.
    - The title lost words ("Kids go to Dad's Friday").
    - The date popover's heading is "Until" (07a), which makes no sense for an appointment.
    - It became "Carry Over", not "Repeating" (07c).
    - It also sits in *this* week's card.
  - Which dates come next: the popover says only "Fri, Dec 25, then every 2nd & 4th Friday". The drop-down's "Later" tab says "Fri, Dec 25 · in 9 days" (13b). Only the Go to Week calendar shows later dates.
- **Bags, first try.** I typed "Pack the kids' bags the night before each handoff". It became a plain carry-over task with no date (07d).
- **Bags, second try.** I typed "…every month on the Thursday before the 2nd and 4th Friday at 7 PM".
  - It became "Pack the kids' bags every month on the Friday", One-Time, on **Fri** Dec 25, at 7 PM.
  - A popup said "Added to next week. A one-time task goes into the week of its date." (08c, 09b).
- **Fixing it by hand.** In the date popover I tapped Thu Dec 24. The Repeat changed by itself to "Every Month (on the 2nd & 4th Thursday)". The other choices were Every Year / 4th Thursday / on the 24th / Every 2 Weeks / Never (09d). I tapped Set, then renamed the task by tapping its title (10b, 11a).
  - Nothing lets "the night before" follow the Friday.
  - In January 2027 this is wrong: bags are Jan 14 and 28, handoffs are Jan 8 and 22 (14b; dumps 14w3, 14w4).

**Goal 3, orthodontist, chores and swim. Done with trouble.**
- **Orthodontist.** I typed "Mateo orthodontist every 6 weeks, next one Tuesday January 5 at 3:30 PM".
  - It became "Mateo orthodontist , next one" (stray comma and words), carry over, Tue Jan 5, 3:30 PM, every 6 weeks.
  - A popup asked 'Hide "Mateo orthodontist , next one" Until… [1 Week Before] [Don't Hide]' (11c).
  - I renamed it. It sits in this week's Appointments card from Dec 16 on.
- **Chores.** "Sofi feed the cat every Monday, Wednesday and Friday" became a **Goal**, Repeating, "Mon, Wed, Fri" with day dots, showing "**0/2 days**" (11d).
  - Because I added it on a Wednesday, Monday doesn't count, so I was confused why it says 2 rather than 3.
  - My test typed this one into Appointments (a popup was in the way; my fault). I moved it with Task options, then "Move", then a "Move to" list of House / Kids / Work / Errands (12c).
- **Bed** became the same kind of goal.
- **Swim** became "Swim lessons · repeating", Sat 9:00 AM with a bell (12h).

**Goal 4, see several weeks. Done with trouble.**
- Try 1: the day strip's drop-down (Dates / Goals / Once / Carry / Later). "Later" lists only the next date of each task (13b).
- Try 2: the › arrow, week by week (13e-week-plus1…6). The closed Kids card shows "Kids go to Dad's Friday" in **every** week, including weeks with no handoff (Dec 28, Jan 11). So the cards can't tell me which weekends the kids are away. The orthodontist also shows in every week until Jan 5.
- Try 3: the calendar button ("Go to Week"). This is the closest thing to Cozi's month.
  - It circles the dated days: Dec 24 and 25; Jan 5, 8, 14, 22, 28; Feb 11, 12, 16, 25, 26 (14b, 13d).
  - Every circle is the same purple, with no titles and no colors, and it's a picker that jumps to a week.
  - Its accessibility values do name them ("Tasks' dates: January 5, Appointments; January 8, Kids").
- From the circles I worked out the kids are away Dec 25, Jan 8 and Jan 22. I also noticed the bags fall *after* the handoffs in January.

**Goal 5, drop Christmas, then undo. Needed Help; the undo wasn't possible after its countdown ran out.**
- Try 1: swiping left on the handoff shows only a red trash button (15a).
- Try 2: the date popover has only Cancel / Remove date / Set / Repeat / Reminder (17a).
- Try 3: long-press found nothing.
- **Help ▸ Search "skip"** answered it: "…on a Repeating task, Skip beside the trash takes it out of this week only." (19a).
- So I changed Task options to "Repeating" (20b) and swiped in the week of Dec 21. "Skip Kids go to Dad's Friday This Week" appeared, then "Kids go to Dad's Friday, skipping this week · 4 [Undo] [Confirm]" (20e).
- On this busy Mac the 4-second countdown ran out before my Undo tap (the test log has "no undo after skip"). A person might catch it, but "my ex calls back while I'm doing it" won't fit in 4 seconds.
- Afterwards I found no way to un-skip.
- Re-picking Dec 25 in this week's date popover leaves "Set" disabled, because that copy still says Dec 25 (22b, 22c).
- Outcome on Dec 28: Christmas was dropped, January's handoffs were kept, and my undo never happened. See collision 1.

**Goal 6, Saturday Dec 19. Done with trouble.**
- Only today's and later dots (and Wednesday) are tappable. **Monday is greyed and can't be tapped**, because I added the chores on Wednesday, so I can't record that Sofi did Monday.
- I tapped the Friday dots and swim's circle (23a).
- Open card: F is filled, W is an empty outline, M is faint; it says "1/2 days". I can just about tell she skipped Wednesday.
- Closed card: it says "Sofi make her… off today", which doesn't show what she did (23b, 22i).

**Goal 7, saved names and accidental delete. Done easily.**
- Add Category, then Saved Categories, then "Edit". Each row has a trash button. Tapping it opened "Remove Study? It won't be offered in Add Category any more. Categories already in your weeks stay." and I confirmed with "Remove Saved Category" (24a). Study is gone from the list (24b).
- I swiped swim, tapped the trash and got 'Deleted "Swim lessons" Undo'. Undo brought it back, still checked (24e, 24f).

**Goal 8, Monday Dec 28. Done easily; details are in section 10.**

**Goal 9, school play. Done easily.**
- I typed "Sofi's school play Thursday January 21 at 6 PM" in Kids and tapped the sparkles. It said "Added to the week of Jan 18, 2027" (25h).
- Taps: open the card (1), Add Task (2), sparkles (3), popup OK (4), plus typing.
- Cozi, as I remember it (it may have changed): + on the calendar, title, date picker, time, who, Save, about 6–8 taps. Tasquel is faster.

**Goal 10, Friday Jan 22. Done with trouble; details are in section 10.**

**Help:**
- I opened Help twice.
- The Q&A had no answer for skipping (18a).
- Searching "skip" answered it (19a), but it didn't tell me my Carry Over task had to become Repeating first.

## 3. Translation table
| Cozi | Tasquel |
|---|---|
| Shared family calendar | Missing. Help: "Tasquel doesn't share or sync them" |
| A color per family member | Category cards (Kids/House/Work) with an icon only; no colors |
| "Monthly on the 2nd Friday" | Date, then Repeat "Every Month (on the 2nd & 4th Friday)" (Smart Add reads it) |
| Month view | Go to Week calendar: circles only, no titles, it's a picker |
| Weekly agenda | The week page, the drop-down "Dates", the "Last Week" sheet |
| Sunday agenda email | Missing |
| Event time and reminder | Time with a bell; "Alert, At the time" |
| Skip one occurrence | Swipe ▸ Skip, only in Repeating mode; 4-second undo |
| "Night before" another event | Missing |
| Chores | Goal with day dots (better than Cozi) |
| To-Do list | A card's tasks, Carry Over |
| Shopping list | List type / Errands card (not tested) |
| Undo a delete | "Deleted … Undo" toast |

## 4. What I'd miss from Cozi, ranked
1. **Skipping one date and taking it back reliably.** Dealbreaker: custody swaps happen monthly, and here the screens disagreed and the undo vanished in 4 s.
2. **A real month view with names and colors.** Annoying, close to a dealbreaker.
3. **A color per kid.** Annoying.
4. **Events tied to another ("night before the handoff").** Annoying.
5. **Sharing with family.** Annoying, since I'm the only one who keeps it up.
6. **Appointments that don't turn into "late" to-dos.** Annoying.
7. **The Sunday agenda email.** Nice to have.

## 5. What Tasquel gives me that Cozi doesn't, ranked
1. **Typing it the way I'd say it.** One line got "2nd and 4th Friday at 6 PM" right.
2. **Chores per day with dots.** Better than Cozi's to-dos for Sofi.
3. **The "Last Week" sheet** of what got done, what carried over and what was left behind.
4. **Quick adding** (4 taps).
5. **Unfinished to-dos carrying over by themselves.**

That's useful, but it's a chores and to-do app, not my family calendar.

## 6. Ideas for the next update
- **Skip any date in a repeat, in any mode** (ties to 4.1 and goal 5):
  - offer "Skip Dec 25 only" in the swipe and in the date popover;
  - show the skipped date struck through in the calendar;
  - offer "Bring back" there, so the undo doesn't depend on a 4-second countdown.
- **Turn Go to Week into a month view** (4.2, goal 4): titles or colored dots per card, tap a day to see its items.
- **Card colors** (4.3).
- **"Day before ___" dates linked to another task** (4.4, goal 2): so the bags follow the handoff and drop when it's skipped.
- **One copy per appointment series** (4.6, goal 10): a missed date shouldn't stay as a second "late" copy, or let me mark it "happened".
- **Dated Carry Over tasks only in their own week** (goal 4): or label the extra weeks "carried", so the cards agree with the calendar.
- **Wording** (goal 2): "Fri Dec 25" instead of "Next Fri"; "On" instead of "Until"; Smart Add keeping clean titles.
- **Goals added midweek** (goal 6): count the whole week (3 days), or let me tick days that have passed.

## 7. Anything that looked broken or wrong
- **The edit mode "+" is unreachable by accessibility.** "Done Editing"'s frame {{246.3,788},{135.7,52}} covers "Add Category"'s {{246.3,788},{52,52}}, so the + is not hittable, though a coordinate tap works. It happened in every run and was still true after a 1.5 s wait. A possible VoiceOver bug; medium confidence.
- **The skip and this week's copy disagree** (collision 1). High confidence it's the app.
- **A duplicate orthodontist copy on Jan 22.** The accessibility value literally says "duplicate" (27a). High confidence.
- **"Last Week" ignored two of the three weeks I was away** (26a). High confidence.
- **Smart Add garbled titles**: "Mateo orthodontist , next one" and "Pack the kids' bags every month on the Friday". Medium confidence: the simulator uses a simpler stand-in parser.
- **Probably not the app:**
  - "TSofi" (a stray T) while an alert was closing: my typing.
  - The final shot 26i is in Edit mode: my test tapped it.
  - "time passed" on Jan 22's 6 PM handoff: the Mac's real clock read 7:56 PM.
- **Unverified:** "House" didn't show in the Saved Categories list (24b). The list may scroll.

## 8. Verdict
It knew the Fridays. That was my one test, and it passed.

But on its screens I couldn't trust whether Christmas was on or off. I can't see my month with names and colors, and the bags drift off the handoff. I'd keep Cozi for the family calendar and might use Tasquel for Sofi's chores and my to-dos. After a week I'd still use it for chores. The Christmas swap confusion and no month at a glance would send me back.

## 9. Test file
`/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Rosa/project/TasquelUITests/SwitcherTests.swift`

## 10. Over the weeks
- **Saturday Dec 19.**
  - Expected: the chores and swim ready to tick.
  - Found: swim "Today 9:00 AM"; chores at 0/2 days; this week still saying "Next Fri 6:00PM" for Dec 25 even though I'd skipped it (22f, 23a).
- **Monday Dec 28.**
  - Expected: Christmas gone and Jan 8 showing.
  - Found: a "Last Week" sheet came up by itself: "Since the Week of Dec 14 · 2 goals partway · 2 of 4 days hit · 1 done · 1 carried over · 1 left behind". Under Left Behind: "Pack the kids' bags · was Dec 24 · back Jan 14" with a [Bring] button (25a).
  - The handoff now says "Friday, January 8" and is Repeating (25c). The week of Dec 21 has no handoff (25f).
  - "Later" lists: orthodontist Jan 5 in 8 days; handoff Jan 8 in 11 days; bags Jan 14 in 2 weeks (25e).
  - The week brought swim, the chores (now 0/3 days), the handoff, and the orthodontist, which has been sitting there since Dec 16.
- **Friday Jan 22, after three weeks away.**
  - Expected: today's handoff at 6 PM; Jan 8's either gone or marked; the orthodontist moved to Feb 16; the play in the past.
  - Found:
    - "Last Week · Since the Week of Dec 28 · 0 of 6 days hit · 1 carried over · 1 left behind". It covers only Dec 28's week; Jan 4 and Jan 11 are never mentioned (26a, 26b-*).
    - The handoff is "Today 6:00 PM" (26d).
    - **Jan 8's handoff left no trace**: it isn't in the week of Jan 4 when I look back (27b), and it isn't in Last Week. That matters for a custody record.
    - The orthodontist shows **twice** in Appointments: "late, due Tuesday, January 5" and "Feb 16, every 6 weeks" (27a, 26c). The drop-down says "Tue, Jan 5 · late".
    - The school play: "was Thu 6:00PM", One-Time (26d).

## 11. Collisions
1. **A skip in next week against this week's copy, and the calendar.** High confidence it's the app.
   - What I did: in the week of Dec 21, I set the handoff to Repeating and skipped it.
   - What I expected: Dec 25 gone everywhere.
   - What happened: the Dec 21 page and Go to Week dropped Dec 25. But this week's card on Dec 16 and Dec 19 still showed "Next Fri 6:00PM", "Carry Over" and "expires in … on Friday, December 25", and search said "1 found · Kids · This week". Re-setting Dec 25 was impossible because "Set" was disabled. On Dec 28 the task turned out Repeating and dated Jan 8.
   - Evidence: 20e, 21a, 21b, 21c, 22b, 23a, and the `cal[20]` / `cal[23]` log lines.
2. **A skipped handoff leaves the bags in place.** The Dec 24 bags stayed and were later listed as Left Behind (25a). This is how it's designed (nothing links them), but it's a trap.
3. **The offered repeat "2nd & 4th Thursday" against "2nd & 4th Friday".** In January the bags land after the handoffs (14b). The app suggested that repeat itself.
4. **A dated Carry Over task appears in weeks it doesn't belong to.** The handoff shows in the Dec 28 and Jan 11 cards, but the calendar shows no handoff those weeks (13e-week-plus2, 13e-week-plus4, 14w2/14w4).
5. **Every 6 weeks combined with Carry Over gives a late duplicate** of the orthodontist (27a).
6. **A goal added midweek** counts 2 days, not 3, and the past day can't be ticked (11d, 22g).
7. **Three weeks away against the "Last Week" summary.** Only one week is counted, and the missed Jan 8 handoff isn't mentioned (26a, 27b).

Confidence that these are the app and not my test code: high for 1, 4, 5, 6 and 7; collisions 2 and 3 are design limits.
