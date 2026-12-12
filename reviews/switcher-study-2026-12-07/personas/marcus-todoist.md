## Marcus (Todoist, 5 years): switcher study report, Tasquel 1.3

Evidence folder: `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/shots/`. Each step has a `<name>.png` and `<name>.txt` (the accessibility tree), plus `s-*` shrunk copies. I made 21 runs over about 60 minutes, with the Mac's load average between 120 and 960 throughout. I never opened Help: nothing failed three tries in a row.

### 1. First impressions (00-first-launch, 00b-after-skip)
- The tour opened with "Welcome to Tasquel. Your weekly task planner that keeps you on track." I tapped Skip at once.
- The main screen showed:
  - "Week of Dec 7" with day pills (9th ringed green);
  - five cards: Errands, Work, Fitness, Study, Appointments, each saying "No tasks yet · Tap to add";
  - a bottom bar: gear, ‹ calendar ›, Edit.
- My read: it's a board of projects for one week at a time. There's no Inbox, no Today list and no global "+", so I have to pick a project before I type.
- **Familiar:** cards are projects.
- **Foreign:** the week is the page, and every task has an "After this week" fate.

### 2. Per goal

**Goal 1: set up projects and Quick Add. Done, with trouble.**
- **Projects:** Edit ▸ the "+" that comes out of Done ▸ "Create New Category". Typed "Personal", then "Side Project"; the sheet stays open and says "Added Personal · add another, or tap ✓" (01d-added-Personal, 01e).
- **The lines:** I typed six lines into Work with Return, and the two Personal ones there (02d-work-line1…6, 03b–03d). Nothing gets added at all unless you open a card first.

| Typed | What it became |
|---|---|
| Draft Q1 roadmap by Friday | "Draft Q1 roadmap", 📅 Fri, Carry Over ("expires in 2 days") |
| 1:1 with Priya every other Thursday 3:30pm | Perfect: Thu · every 2 weeks, 3:30 PM 🔔 (alert at the time), Carry Over |
| Gym Mon Wed Fri | **Not read at all**: a plain checkbox named "Gym Mon Wed Fri" (02d-work-line3) |
| Call mom Sunday | "Call mom", Sun, One-Time |
| Standup notes tmrw 9:45am | Thu 9:45 AM 🔔, One-Time |
| Ship pricing page in 2 weeks | "Dec 23 · in 2 weeks", Carry Over |
| Pay Amex on the 15th every month | Name unchanged, with an offer under it: "Tue, Dec 15, every month? Set Date ✕" |
| Renew passport by Feb 26 | Name unchanged, with an offer: "Due Fri, Feb 26? Set Date ✕" |

- **Order:** new tasks go to the **top**, newest first. Todoist puts them at the bottom. I was surprised, but I can live with it.
- **Smart Add button:** while typing, a ✨ "Smart Add" button appears (03a). Return reads some phrases and not others.
- **The two offered dates:** I tapped "Set Date" for Amex, and the app **jumped to next week**: "Moved to next week. A one-time task goes into the week of its date. OK / Back to This Week" (04a). Amex silently became "One-Time, every month".

**Goal 2: Move to. Done with trouble, on the 3rd try; it works well.**
- **The tries:**
  - (1) Tapping the name renames it (05c, "Save Name").
  - (2) A long press does nothing (05d).
  - (3) The task's type/mode capsule opens a popup with a **"Move"** button. It lists the cards under "Move to" (05e, 06b-callmom-picker).
  - Later I found that a swipe right shows a Move button too (05h).
- **Feedback:** a toast says "Moved 'Call mom' to Personal · Undo". Oddly, it has a trash icon (06b-callmom-after).
- **What moved:** Call mom and Gym went to Personal, the pricing page to Side Project. The 1:1 went to Side Project and back to Work.
- **What survived:** Thursday, every 2 weeks and 3:30 PM with its alert all survived both moves (07a, 07c). Nothing was duplicated or lost.
- **Position:** a moved task lands at the **top** of the card it goes to, so the 1:1's old position wasn't kept.

**Goal 3: nudges. Done easily, once found.**
- The popup's time chip opens a time wheel and an Alert menu: None / At the time / 5 min before / 15 min before / 30 min before / 1 hour before (08a, 09a). I set the 1:1 to "Alert at 3:15 PM" (09b).
- The standup already had "Alert at 9:45 AM, At the time" from the typed words (09f).
- **What the row shows:** only "3:30 PM 🔔". The 15-minute offset is invisible unless you open it (09d).
- **Settings ▸ Reminders:** Time Alerts on, Expiration Reminders on, Remind "1 Day Before", At "9:00 AM" (09h).
- **What worries me:** the 1:1 will presumably also get a 9 AM "expires tomorrow" reminder. "Expires" is the wrong word for a meeting.
- **From the lock screen** I'd expect Mark Done and Snooze. The Settings footer mentions Mark Done.

**Goal 4: search. Done on the 2nd try; tapping a result is unreliable.**
- **Finding it:** (1) pulling down on the cards did nothing (10b). (2) The chevron after the day pills opens a drop-down with a magnifier (10c). The field says "Tasks and list items", with "Find a task in any week by its name, or by an item in a list."
- **"passp":** "1 found · Renew passport · Personal · This week". Tapping it opened Personal with the row shown (11a).
- **"Amex":** "Personal · Next week". The tap went to next week and showed Personal (11b). Personal was already open, though.
- **"pricing":** "Side Project · This week". Tapped while on next week, it went back to this week with **every card closed** and the task not shown (11c, reproduced in 12b-pricing-from-next-week-later).
- **The same search from this week:** it worked (12a).

**Goal 5: Thursday. Done, with trouble over Gym.**
- **The standup:** it still shows "Today 9:45 AM 🔔" in green. Nothing says the nudge fired or that the time has passed (13b). Ticking it was fine (13c).
- **Gym:** I wanted Mon/Wed/Fri. The Day row is single-choice: tapping M then W left only W (13e). Gym became a Wednesday task, and ticking it finished Gym for the week (13g).
- **The roadmap:** the card's pencil ("Edit Work") shows a pin per task, labelled "Pin Draft Q1 roadmap to the top" (13h). The roadmap then shows 📌 and stays first (14b).
- **Three quick adds** went under the pin, newest first: dry cleaning, Email legal, Review OKRs (14d).

**Goal 6: plan ahead, then clean up. Done.**
- **Planning:** in next week, the field says "Add Task · Next Week". "Prep sprint demo Monday" became Mon, One-Time (14g, 14h).
- **First cleanup attempt:** my test logged the screen too slowly and missed the 5-second Undo, so "Email legal" was lost. That was my test, not the app (14k).
- **Second attempt, at human speed:**
  - delete Book offsite;
  - delete Email legal (the mistake);
  - "Undo delete";
  - move "Buy birthday gift for Sam" to Personal.
- **Result:** both stuck (15d–15h). Next week dropped the deleted and moved copies and showed the restored one (15a, 15i).

**Goal 7: Monday review. Done; the content upset me.**
- **What I expected:** done, overdue and carried items, the 1:1 not this week, the sprint demo once.
- **What I found:** "Last Week" opened by itself with "2 done · 5 carried over · 3 left behind" and the groups Done / Goals / Carried / Left (16a, 17c-*).
  - **Left Behind:** "Draft Q1 roadmap · ran out Dec 11", "1:1 with Priya · ran out Dec 10 · back Dec 24", "Call mom". Each has **Bring**.
  - **My p1 roadmap had vanished from Work**, even though it was pinned.
  - **Bring** returned it pinned but without its date (17e).
- **Moves:** everything I moved stayed where I put it.
- **The 1:1** appears on Thu Dec 24, in the week of Dec 21 (17h).
- **"Prep sprint demo"** is here once, marked "Today" (16d).

**Goal 8: move a carried task. Done easily.**
- I moved "Email legal re DPA" to Side Project. The next week shows it in Side Project (17j).

**Goal 9: Wednesday. Done.**
- **Amex:** "Pay Amex · Tue · late" in orange, valued "late, due Tuesday, December 15". It is now Carry Over (18c), and the drop-down's Dates group says "Personal · Tuesday · late" (18d).
- **Search "Amex":** 2 found, "This week" and "Week of Jan 11, 2027" (next month's already exists; 18e).
- **Search "Priya":** 2 found, "Work · Next week" and "Work · Last week". That made sense.
  - Tapping "Next week" changed the week but **opened no card** (18f-search-priya-after-tap).
  - I didn't notice the header said "Week of Dec 21", so my next add ("Call dentist Friday 2pm") landed on **Fri Dec 25** (18g).

**Goal 10: speed. Done.**

| Action | Tasquel | Todoist (from memory, may be out of date) |
|---|---|---|
| A task for a day with a nudge at its time | Open card + "+" + type + Return = **3 taps**. "2pm" sets "Fri 2:00 PM 🔔" by itself (19a) | Quick Add + type + submit = 2 taps |
| The same, 15 minutes before | Add options, time chip, Alert, "15 min before", Set, Done = **9 taps** | Reminders are a paid feature with a default offset |
| Move a task to another project | Capsule + Move + card = **3 taps**, or swipe right + Move + card | Open task + project + pick = 3 taps; or drag |

- **Gym, third attempt:** ✨ Smart Add on "Gym Mon Wed Fri" made a repeating Day goal, "1 a day on Mon, Wed, Fri, 0/2 days", with its editor open (19b, 19c). It's useful, but it is not what Return did with the same words.

### 3. Translation table
| Todoist | Tasquel |
|---|---|
| Inbox | missing (you must pick a card) |
| Projects | Categories / cards |
| Quick Add (global) | Per-card Add Task; Return or ✨ Smart Add |
| Natural-language dates | Return reads some; written dates are only offered ("Set Date"); ✨ reads more |
| Priority p1–p4 | missing. Pin (in the card's edit mode) is the substitute |
| Today | the day pills plus the drop-down's Dates group ("due this week, soonest first") |
| Upcoming | drop-down Dates and Later, plus the Go to week calendar |
| Reminders | per-task time plus alert (at the time … 1 hour before); Expiration Reminders at 9 AM the day before |
| Recurring | "every 2 weeks", monthly and weekly dates; several weekdays only as a ✨ goal |
| Search | drop-down ▸ magnifier |
| Move to project | popup "Move", or swipe right ▸ Move |
| Drag onto a project | missing |
| Overdue | a bill shows as "late"; a dated deadline "runs out" to Left Behind |
| Completed / activity | the Last Week roll-up |
| Labels / filters / sections | missing |
| Sub-tasks | sub-tasks and lists |

### 4. What I'd miss from Todoist, ranked
1. Overdue tasks staying in front of me. My pinned p1 "by Friday" vanished on Monday. **Dealbreaker.**
2. A global Quick Add that can choose the project (#Work). **Annoying.**
3. One consistent parser. Return and ✨ disagree, and written dates are offered rather than set. **Annoying.**
4. Priorities. **Annoying.**
5. A search tap that always lands on the task. **Annoying.**
6. An Inbox. **Annoying.**
7. Seeing the reminder offset on the row, and a default offset. **Nice to have.**
8. Dragging a task onto another project. **Nice to have.**
9. Labels and filters. **Nice to have.**

### 5. What Tasquel gives me that Todoist doesn't, ranked
1. **The Last Week review.** Done / Carried / Left Behind with Bring and Drop is a real PM ritual; I liked it.
2. **Planning a later week that keeps up.** Next week followed every delete, move and undo I made.
3. **Late bills.** Amex stays "late" until paid, with next month's already queued.
4. **Day goals with dots** for habits like Gym.

That's modest. Todoist's Upcoming plus its weekly review covers most of this.

### 6. Ideas for the next update
1. A deadline ("by Friday") should carry over as overdue, as bills do. At least, a pinned task should never run out, and Bring should keep its date (§4.1; goal 7).
2. A search result tap should always open the card and light the row in any week, with a clear way back (§4.5; goal 9).
3. Make Return and ✨ read the same words. "Mon Wed Fri" on a checkbox should repeat on those days, and the Day row should allow several days. Set typed dates straight away with Undo, rather than offering them (§4.3; goals 1 and 5).
4. Set Date shouldn't drag the screen to next week. Stay put and say "Moved to Dec 14 week" (collision 1).
5. Show "🔔 15m" on the row, and add a default offset in Settings (§4.7).
6. Global Quick Add with "#Card" (§4.2).
7. Use "due" instead of "expires" for dated tasks; skip the expiration reminder when a task has its own time alert (goal 3).
8. The Move toast should use a move icon, not a trash can.

### 7. What looked broken or wrong
| Finding | Evidence | How sure it's the app |
|---|---|---|
| A search tap on a task in another week changes the week but opens no card (both directions, card closed) | 12b-*, 18f-search-priya-after-tap; 12a works within a week | High |
| In Edit mode, the Add Category "+" is never hittable: "Done Editing"'s accessibility frame (246,788 135×52) covers it, so VoiceOver may hit the wrong one | test01 log | Medium; a coordinate tap worked |
| The Move toast shows a trash icon | 06b-callmom-after, 15f | High; cosmetic |
| The goal editor's day toggles run past the card's right edge; the last "S" is clipped | 19c | Medium |
| Settings shows "What's New in 1.2" in this 1.3 build | 09i log | Low; may be intentional |
| Next week's copy of the late bill reads "Tue · late … Dec 15 · late" before that week starts | 20a | Medium |
| After the standup's 9:45 time passes, the row looks the same; nothing tells me the alert went | 13b | Design point |

### 8. Verdict
- Not yet.
- Move, search and time nudges now exist, and the 1:1 line was parsed perfectly.
- What I'd watch for after a week: whether my p1 deadline vanishes again. The day it went to "Left Behind" is the day I'd return to Todoist.
- If deadlines carried over as overdue and search reliably landed on the task, I'd give it a month for the weekly review alone.

### 9. Test file
`/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/project/TasquelUITests/SwitcherTests.swift` (test00–test20)

### 10. Over the weeks
| Day | What I expected | What I found | Evidence |
|---|---|---|---|
| Thu Dec 10 | Some sign that the standup nudge had fired | Standup "Today 9:45 AM 🔔", unchanged; 1:1 "Today · every 2 weeks"; roadmap "expires tomorrow" | 13a, 13b |
| Mon Dec 14 | A review; overdue items still with me | Review opened by itself. Roadmap ran out (despite the pin), 1:1 left behind ("back Dec 24"), Call mom left behind, Gym gone (ticked once). Moves held; passport once; sprint demo once | 16a, 16d–f, 17c-* |
| Wed Dec 16 | Amex shown as overdue | Amex "Tue · late" and switched to Carry Over; Prep sprint demo "Monday · late" | 18c, 18d |

While I was away, the app sorted each task by its mode. Carry-overs came along, One-Time tasks and dated tasks whose day passed were left behind, the bill went late, and the next 1:1 was placed on Dec 24.

### 11. Collisions
1. **Set Date then Set Date, two weeks disagreeing.** Setting Amex's date jumped the screen to next week. My next tap, Set Date on the passport in the same card, landed on next week's copy. This week's passport still asked "Due Fri, Feb 26?", so the two weeks disagreed until I set it again (04a, 05a, 06a). Medium confidence: a person might tap OK first, but the card below stayed live.
2. **Set Date changed the mode.** Amex went from Carry Over to One-Time and left this week without saying so (03d vs 04a).
3. **Pin versus a date running out.** My pinned p1 ran out and was dropped on Monday. Bring restored it without its date (14b, 17c-LeftBehind, 17e). High confidence.
4. **A search jump moves where the next task goes.** After a result tap opened no card, my next add went into that week: the dentist landed on Christmas Day (18f, 18g). The missing card is high confidence; that the add followed is realistic, though my script didn't check the header.
5. **The Day row replaced, then the tick ended Gym.** Tapping M then W left only Wednesday; ticking ended Gym for the whole week, and Monday's week has no Gym (13e, 13g, 17c-Done). High confidence.
6. **Return and ✨ read the same words differently.** "Gym Mon Wed Fri" was a plain checkbox with Return and a Mon/Wed/Fri Day goal with ✨ (02d-work-line3 vs 19b). High confidence.
7. **A move back to Work put the 1:1 at the top**, not where it was (07c). Low impact.
8. **Delete, Undo and Move in quick succession didn't collide.** All held, and next week followed (15g–15i).
