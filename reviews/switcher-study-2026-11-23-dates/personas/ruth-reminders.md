## Ruth's switcher study: Tasquel for someone used to Apple Reminders, focused on putting tasks on days and dates in your own words

Ruth is 69. She has used Apple Reminders for years, mostly through Siri, and types with one finger.

**Main result:** of the 19 sentences she typed, Smart Add got 3 fully right, 9 partly, and 7 not at all. Two app behaviours made it worse:
- After adding one task, the screen jumped to next week. The next 6 phrases went into the wrong week without her noticing.
- The calendar opened from next week's view greys out this week's days, so one wrong day could not be moved back.

**Caveat:** this ran on the simulator, which has no Apple Intelligence. Smart Add used the app's simpler stand-in, so it may understand more on a real phone.

Evidence is in `<scratchpad>/switcher-study-2026-11-23-dates/Ruth/shots/` as `<name>.png` plus `<name>.txt` (the accessibility tree).

### 1. First impressions (first minute)
- **What I thought it was:** "A page of little folders (Errands, Work, Fitness, Study, Appointments), like my Reminders lists. But everything belongs to a week: 'Week of Nov 30'. The row of numbers under it (30, 1, **2nd**, 3, 4, 5, 6) is the days, with today circled in green." (`01b-main-screen`)
- **The 5-page tour, watched slowly** (`01a-tour-page1`…`page5`):
  - It talks about "one-time, carry over, repeating". I'd never use those words.
  - Page 2 says I can "type it in your own words, like 'Gym 3x per week', and tap the sparkles". That's the closest thing to how I talk to Siri.
  - Page 3 says "New tasks start as one-time". Remember that, because it isn't what happened.
  - Page 5 is about calendar events. I left it off.
- **Familiar:** lists of things to do, and ticking them off.
- **Foreign:**
  - There's no "Today" or "Scheduled" list.
  - Nothing mentions Siri, a microphone, or getting a reminder at a time.
  - I didn't understand that each week is its own page.

### 2. The phrase table
**How I added them:** every row used the card's "Add Task" field, then the sparkles button ("Smart Add"). The tour pointed me to it. Help says Return "adds exactly what you typed", so I didn't use Return.
- Today was Wednesday Dec 2. I put 1, 2 and 16 in Health and the rest in Home.
- After every add, a note appears ("Added … · one-time") with Undo. The new-task picker beside the field said "Checkbox, Carry Over" the whole time.
- In the table, a day like "Thu" is the little label shown under the task's name.

| # | What I typed | What I meant | What Tasquel made of it | Right? | Evidence |
|---|---|---|---|---|---|
| 1 | Remind me to call the pharmacy on Wednesday | Next Wednesday, Dec 9 (today *is* Wednesday; otherwise I'd say "today") | "Call the pharmacy" · Checkbox, One-Time · **Today** · this week · note "Added Call the pharmacy · one-time" | partly | 02e-p01-added |
| 2 | Doctor appointment on the 14th at 10:30 | Mon Dec 14, an alert at 10:30 | Name kept whole: "Doctor appointment on the 14th at 10:30" · Checkbox, Carry Over · no date · this week | **no** | 02e-p02-added |
| 3 | Bridge club every other Thursday | Every 2 weeks on Thursday, from Dec 3 | Name kept whole · Checkbox, One-Time · "Thu" (Dec 3) · this week | partly | 02f-p03-added |
| 4 | Take out the recycling every Monday night | Every Monday | "Take out the recycling night" · Checkbox, Repeating · "Mon" · put in **next week**, and the screen jumped there. Pop-up "Added to next week / Monday had already gone by this week. [OK] [Back to This Week]" · note "…· repeating · here, as Monday had gone by" | partly (repeat right; "Monday" taken out of the name, leaving "night") | 02f-p04-added |
| 5 | Grandson's birthday December 19th | Sat Dec 19, every year | Name kept whole · Checkbox, Carry Over · no date · offer "Sat, Dec 19, every year? [Set Date]" · **week of Dec 7**, because the screen was still on next week | partly (the offer was right, but I didn't spot it in time) | 02f-p05-added |
| 6 | Water the poinsettia every three days | Every 3 days | Name kept whole · Checkbox, **One-Time** · no day · week of Dec 7 | **no** | 02f-p06-added |
| 7 | Pay the electric bill by the 20th | Due Sun Dec 20 | Name kept whole · Checkbox, Carry Over · no date · week of Dec 7 | **no** | 02f-p07-added |
| 8 | Church bake sale next Saturday | Sat Dec 12 | "Church bake sale" · Checkbox, Carry Over · "Sat" (Dec 12), "expires in 10 days" · week of Dec 7 · note "…· until Sat, Dec 12" | yes (as a deadline, not "on" that day) | 02f-p08-added |
| 9 | Get the car serviced in a month | Around Jan 2 | "Get the car serviced" · Checkbox, Carry Over · "Jan 2", "expires in 31 days" · note "…· until Sat, Jan 2" | partly (it sits in my list for a month) | 02f-p09-added |
| 10 | Call my sister the day after tomorrow | Fri Dec 4 | "Call my sister the day after" · Checkbox, One-Time · "Thu", and because it landed in week of Dec 7 that's Thu Dec 10 | **no** | 02f-p10-added |
| 11 | Hair cut appointment Friday at 2 | Fri Dec 4, 2 pm | Name kept whole · Checkbox, One-Time · "Fri" (Dec 4) · this week · time ignored | partly | 02h-p11-added |
| 12 | Remind me to send the Christmas cards on December 10th | On Thu Dec 10 | "Send the Christmas cards December 10th" · Carry Over · no date · offer "Until Thu, Dec 10? [Set Date]" | partly (offers "Until", not "on") | 02h-p12-added |
| 13 | Call the plumber on wensday | Wed Dec 9 | "Call the plumber on **Wednesday**": spelling fixed, but Carry Over with **no day** | **no** | 02h-p13-typed/-added |
| 14 | Buy stamps tomorow | Thu Dec 3 | "Buy stamps **tomorrow**": spelling fixed, Carry Over, **no day** | **no** | 02h-p14-added |
| 15 | Library books due thurs day | Thu Dec 3 | "Library books due thurs day" · Carry Over · no day | **no** | 02h-p15-added |
| 16 | Remind me to pick up my prescription tomorrow at 3pm | Thu Dec 3, 3 pm | "Pick up my prescription tomorrow at 3pm" · Checkbox, One-Time · "Thu" · time ignored, words left in the name | partly | 02h-p16-added |
| 17 | Book the hair appointment next week | (see section 3) | Carry Over · this week · green "Dec 13" · "expires in 11 days" · note "…· carry over · until the week of Dec 7 ends" | partly | 03a-added |
| 18 | Book the hair appointment next Monday | (see section 3) | Carry Over · this week · green "Dec 7" · orange "**Duplicate**" tag on both hair tasks · note "…· until Mon, Dec 7 · already in this card" | partly | 03b-added |
| 19 | Call my sister Friday (the speed test, goal 8) | Fri Dec 4 | "Call my sister" · One-Time · "Fri" · this week | yes | 08a-sister-friday-added |

Row 13's field really showed "wensday" before Smart Add (`02h-p13-typed`), so the spelling fix came from the app, not the keyboard.

### 3. "Next week"
| Phrase | My expectation (written first) | What happened | How I feel |
|---|---|---|---|
| "next week" | **(a)** a task in next week, any day | **(c)**: it's in front of me **this** week, carry over, until next week ends, with "Dec 13" beside it | Seeing it early is fine for *booking* something. But "Dec 13" reads as if the appointment is on Sunday the 13th. |
| "next Monday" | **(d)** on Monday Dec 7 | In front of me now with "Dec 7", gone after Monday. The orange "Duplicate" made me think I'd done something wrong. | Close enough. |

**What I'd want:**
- "next week" should show up next week, or ask me "Next week, or start now?".
- Say "by Sun, Dec 13" rather than a bare "Dec 13".
- Don't call two tasks with different dates duplicates.

### 4. Goal by goal
**Goal 1, Home and Health: done easily, about 8 taps.**
- Path: Edit → "+" (Add Category) → "Create New Category" → typed "Home" → "Add Category". It said "Added Home · add another, or tap ✓". I typed "Health" → "Add Category" → ✓.
- The new cards have a plain folder icon.
- Evidence: 01c-edit-mode, 01d-add-category-sheet, 01f-typed-Health, 01h-main-with-home-health.

**Goal 2, adding: done with trouble.**
- Most of my words weren't understood (table above).
- After phrase 4 the screen jumped to "Week of Dec 7". I dismissed the pop-up by tapping back into the field, and phrases 5–10 went into next week. I didn't notice; only the title and the day numbers had changed.

**Goal 3:** covered in section 3.

**Goal 4, fixing: done with trouble and needed Help; three things weren't possible.**
- **What I looked for first:** the day label under the name ("Change day of …"), because it showed the day. It opens the same panel as the icons at the end of the row:
  - TYPE: Checkbox / Goal / List
  - AFTER THIS WEEK: One-Time / Carry Over / Repeating
  - DAY: Any M T W T F S S, plus a calendar icon ("Add a date")
- The calendar is headed "**Until**" and says "Pick the task's last day" (04e-add-a-date). That worried me, because I wanted *on*.
- **Help (the only time I opened it): Settings ▸ How to Use Tasquel ▸ Q&A.**
  - "Is a date a deadline?" answers it: "A date is a task's last day… A One-Time task goes into the week of its date."
  - It was answered, but I had to read it three times (04g-help-1…12).
  - "Can I type a task in my own words? With Apple Intelligence on…": I don't know whether mine is on.

Taps for each fix (not counting opening the card):

| Fix | Taps | Notes | Evidence |
|---|---|---|---|
| Pharmacy → Dec 9 | 5 | Change day, calendar, 9, Set, then "OK" on "Moved to next week · A one-time task goes into the week of its date." | 04h-* |
| Doctor → One-Time, Dec 14, renamed "Doctor appointment 10:30" | 7 + retyping | Tap name, retype, options, One-Time, calendar, 14, Set, pop-up | 04i-* |
| Bridge every other Thursday | not possible | Repeat offers only Never / Every Month / Every Year (04i-repeat-menu). I settled for weekly Repeating (3 taps). | 04j-* |
| Stamps → Thursday | 3 | | 04k |
| Plumber → One-Time, Dec 9 | 7 | | 04l-* |
| Electric bill → Dec 20 | 5 | | 04o-* |
| Birthday → Dec 19, Every Year | 7 | The Smart Add offer would have been 1 tap. | 04p-* |
| Sister → Fri Dec 4 | not possible | Seen from next week, Nov 30–Dec 6 are greyed out ("Friday, December 4", Disabled; 04n-sister-picked). I typed "Call my sister Friday" again this week; the wrong one stays in next week. | 04n-*, 05c |
| Poinsettia every 3 days | not possible | | |

**Goal 5, see my week: needed Help, then easy.**
- Help's "What's due this week? Tap the days under the week's name" led me to the drop-down.
- "Dates" shows "6 due this week, soonest first", each with its card and day ("Home · tomorrow"). Swiping it shows next week: "8 due that week".
- Evidence: 05b-week-dropdown, 05c-dropdown-next-week.

**Goal 6, a mistake: done easily.**
- I gave "Library books" Dec 31 by mistake (5 taps). Fixing it was "Change date" → 3 → Set (3 taps). (06a-*, 06b-*)
- I took the date off "Get the car serviced" with options → "Any day" → Done (3 taps). The calendar also has "Remove date". (06c-*)

**Goal 7, coming back: mostly done.**
- **Mon Dec 7:**
  - A "Last Week" sheet opened by itself: "0 done · 4 carried over · 4 left behind", listing Hair cut, "Library books… ran out Dec 3" and Call my sister, each with "Bring" (07a-dec07-opened).
  - Dates for this week shows "Church bake sale · Home · Saturday", which is where I expected it (07d-dec07-dates).
- **Mon Dec 14:**
  - Last Week opened again: Poinsettia, "Church bake sale · ran out Dec 12", Call my sister the day after.
  - "Doctor appointment 10:30 · Health · today": yes.
  - "Pay the electric bill · Home · Sunday": yes, still in front of me (07b-dec14-dates).
- **Sat Dec 19:**
  - "Grandson's birthday · Home · today · every year": yes.
  - The bill shows "tomorrow".
  - The unticked doctor appointment has gone: Health says "No tasks yet" (07c-dec19-dates). Reminders would keep it as overdue.

**Goal 8, speed:** "Call my sister Friday" took 3 taps (open card, Add Task, sparkles) plus typing (08a). With Siri in Reminders it's 0 taps, and about 2 in the Reminders app.

### 5. Translation table
| Apple Reminders | Tasquel |
|---|---|
| Lists | Category cards |
| Telling Siri | Smart Add typing. I found no Siri in the tour, the Help I read, or Settings. |
| Due date ("on") | A date, which means "last day"/"Until". One-Time puts the task in its date's week. |
| Alert at a time | **Missing.** Settings only has "Expiration Reminders… 9 AM the day before a task's date". |
| Repeat weekly / monthly / yearly | Repeating = weekly. Every Month and Every Year sit under the date's Repeat menu. |
| Repeat every 2 weeks / every 3 days | **Missing** |
| Today / Scheduled | The week drop-down's "Dates" list |
| Overdue | "late" in the Dates list. One-Time tasks disappear the day after their date and show up in Last Week as "ran out". |
| Swipe to delete | **Not found.** Swiping a task row changed the week instead (04q-sister-swiped). |
| Subtasks | "+" (Add sub-task) |

### 6. What I'd miss from Reminders
1. A reminder at the time, like 10:30 for the doctor. **Dealbreaker.**
2. Just saying it to Siri. **Dealbreaker** for daily use.
3. Typed days and dates understood every time, including "the 14th", "by the 20th", misspellings, and "day after tomorrow". **Dealbreaker:** it fails my "no fiddling" test.
4. "Every other Thursday" and "every three days". **Annoying.**
5. An overdue appointment staying until I tick it. **Annoying.**
6. Swipe to delete. **Annoying.**

### 7. What Tasquel gives me that Reminders doesn't
1. The week drop-down: everything due this week with its card and "late", and swipe for next week. I'd use this.
2. The note after every add ("Added … · one-time · until Sat, Dec 12", with Undo) and the "Set Date" offers. I can check what it understood.
3. The Last Week sheet with "Bring", for the things I forgot.
4. Pop-ups that explain themselves ("A one-time task goes into the week of its date.").

Honestly, for someone who lives on appointments, these are modest gains.

### 8. Ideas for the next update
1. **Understand more of how people say dates:**
   - "the 14th", "by the 20th", "December 19th", "day after tomorrow" (rows 2, 5, 7, 10)
   - misspelled days, since the app already fixes the spelling (rows 13–15)
   - "every other Thursday" and "every N days", at least as an offer (rows 3, 6)
2. **Remove the date and time words from the name every time** (rows 3, 4, 11, 16).
3. **Treat "on <date>" or "appointment" as One-Time on that date, and "by" as a deadline** (rows 2, 12).
4. **Keep times and remind at that time** (rows 2, 11, 16).
5. **After a "Moved to next week" pop-up, keep adding into this week**, or put a clear banner on the screen (goal 2, rows 5–10).
6. **Allow this week's dates in the calendar when viewing next week** (goal 4, sister).
7. **When a task carried into next week is edited there, change it in this week too.** I fixed the doctor appointment while next week was showing, and this week's Health card on Dec 2 still showed the unfixed "Doctor appointment on th…" (04i-doctor-renamed vs 05b-week-dropdown).
8. **Ask when it's ambiguous:** "Today or next Wednesday?" (row 1). For "next week", say "starts next week" (row 17).
9. **Offer a reminder time and Siri**, kept optional so the app still works on Android.

### 9. Things that looked broken or wrong
1. **Smart Add ignores the mode I picked.** The picker said Carry Over, but tasks with a day came out One-Time, and so did the poinsettia, which had no day (02e-p01, 02f-p06). *Sure it's the app:* the labels come from the accessibility tree.
2. **The tour contradicts the app.** The tour says "New tasks start as one-time", but the picker shows Carry Over and Help says "New tasks carry over" (01a-tour-page3 vs 02c-add-task-open, 04g-help). *Sure.*
3. **This week's dates are disabled in the calendar while viewing next week** (04n-sister-picked). *Sure.*
4. **The screen jumps to next week after an add or a change**, so later adds land in the wrong week (02f-p04 onward; 04h-pharmacy-set). *Sure the jump is the app.* My test closed the pop-up by tapping into the field, which a hurried person would also do.
5. **Spelling is fixed but no day is set** ("Wednesday", "tomorrow"; 02h-p13/14). *Fairly sure.* It may be the simulator's stand-in parser.
6. **Editing next week's copy of a carried task left this week's copy unchanged** (doctor appointment, see idea 7). *Fairly sure.*
7. **Swiping left on a task row changed the week instead of offering delete** (04q). *Medium:* XCUITest swipes are fast.
8. **"Duplicate" tag on two tasks with different dates** (03b). Minor.

These were my test's mistakes, not the app's:
- A tap on a row hidden under the floating bottom bar did nothing. I re-ran with scrolling.
- A rename failed in test16 for the same reason.

### 10. Verdict
I wouldn't switch.
- About half of what I typed needed fixing, and some fixes weren't possible.
- Nothing reminds me at 10:30.
- I can't say it out loud.

I might still open the week list after a week, because seeing everything due by day with its card is nice. But I'd keep Reminders for appointments.

What would send me back: the first missed appointment. Either no alert, or a task that quietly landed in the wrong week.

### 11. Test file
`<scratchpad>/switcher-study-2026-11-23-dates/Ruth/project/TasquelUITests/SwitcherTests.swift`

It holds tests 00–19; some were exploration runs that hit the problems above.
