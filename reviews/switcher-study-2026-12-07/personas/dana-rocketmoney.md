# Switcher study report: Dana (Rocket Money user), Tasquel 1.3, 2026-12-07

Evidence folder: `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/shots/` (each screenshot has a `.txt` hierarchy beside it; shrunk copies are in `small/`).
Simulated days: Wed Dec 9 → Fri Dec 11 → Tue Dec 15 → Thu Dec 31.

**Test-code slips, so you can weigh what follows:**
- On Wednesday, after "Moved to next week", my test answered nothing and carried on in the Week of Dec 14. Every Set Date tap after that landed on next week's copies. A person could do this too, because the pop-up goes away by itself, but my test made it certain.
- The first Settings ▸ At pick landed on 4:00 PM. iOS writes "7:00 PM" with a narrow space, so my match missed it. Fixed on the next run.
- On Tuesday my test tapped the drop-down's checkbox, whose label is the task's name, and ticked Paramount by mistake. I unticked it on the next run (`13a-unticked`).

## 1. First impressions
I skimmed the five tour pages (`00-tour-1..5`). Tasquel is a weekly to-do list with category cards (Errands, Work, Fitness, Study, Appointments) and a week strip. Things "stay behind / carry over / come back every week".

- **What I thought it was:** nothing about money. It doesn't connect to a bank, find subscriptions, show amounts or keep a bills calendar. It's a planner. Rocket Money finds my subscriptions *for* me; here I'd have to type every one.
- **What felt familiar:** the week of dates, and the "Your Calendar, Alongside" page.
- **What felt foreign:** cards, and choosing "what happens next" for each task.
- **What I hoped:** my friend said a "cancel" task comes with the cancel page, so that's what I came to test.

## 2. Per goal

**Goal 1. Set up Money, Subscriptions, Home: done, with a little trouble.**
- Bottom-right **Edit** → a **+** appears beside "Done" → the "Add Category" sheet → "Create New Category" → "Category name" field → **Add Category**. I added all three in one sheet: "Added Home. Add another, or tap Done."
- The + wasn't hittable to XCUITest (its frame sits inside "Done Editing"), so I tapped it by coordinate.
- iOS's keyboard tip ("Speed up your typing…") covered the sheet.
- New cards all get a folder icon. I didn't change them.
- Evidence: `01b-edit`, `01f-create-new`, `01h-2-added-Home`, `01j-main-after-setup`.

**Goal 2. Jot the 8 lines: done; the outcome is mixed.** I typed each line and pressed Return. Lines with a date ran Smart Add and showed a note "Added … · carry over".

| Line | What it became | Way to the cancel page |
|---|---|---|
| "Cancel Paramount+ trial by Dec 15" | Offered "Due Tue, Dec 15?"; Set Date renamed it "Cancel Paramount+ trial", "Dec 15 · in 6 days". Options: "Carries over until Tue, Dec 15". | Yes: a purple card badge, "Open subscription page, Paramount+". Holding it shows "Copy Link / Edit Link / Remove Link"; Edit shows `www.paramountplus.com/account/` (`04g`, `04h`). |
| "Cancel LinkedIn Premium before it renews Dec 20" (put in **Home** by mistake) | Offered "**Until** Sun, Dec 20?" (not "Due"). Set Date → pop-up "**Moved to next week.** A one-time task goes into the week of its date." It became One-Time: "Until Sun, Dec 20, then it's left behind". It was gone from this week's Home (0/0). | Yes, "LinkedIn Premium" (`03b`, `03c`, `10z-1`). |
| "Peacock - cancel by Friday" | "Peacock - cancel", dated Fri at once (no offer); note "· until Fri, Dec 11". | Yes, Peacock. |
| "Cancel Crunchyroll before Jan 2" | "Due Sat, Jan 2?" → Jan 2, carry over. | **None**, and no "Add Cancel Link" offered either. |
| "Audible: stop before Dec 30" | "Due Wed, Dec 30?" → renamed "**Audible: stop**", which reads oddly. | **None**, no offer. Audible is a service the app knows (it later labelled my pasted link "subscription page, Audible"), but "Audible: stop" wasn't recognised. |
| "Cancel Planet Fitness membership" | Carry over, no date. | None, but the row offers "🔗 Add Cancel Link ✕". |
| "Netflix bill Dec 18" | "Fri, Dec 18, every month?" → "Netflix bill · Dec 18 · monthly". | n/a (a bill) |
| "Spotify renews on the 22nd" | "Tue, Dec 22, every month?" → "Spotify renews · Dec 22 · monthly". | n/a |

Evidence: `02c-0b-added`, `02d-*`, `03f/03g`, `04d`, `04e`.

**Goal 3. Add the missing pages: done, but only one of the three was guided.**
- **Planet Fitness, 3 steps:** tap "Add Cancel Link" → a line "Paste the Cancel Page's Link" takes the keyboard → paste → Return. It shows as "Open link, planetfitness.com", a plain link icon, not the card badge (`05a-1`, `05a-3`).
- **Crunchyroll and Audible, nothing offered.**
  - Tapping the name opened a rename with **no** link line (`05b-crunchy-1-rename`). I also looked in the options popup: no Link row.
  - Pasting the address at the end of the name and pressing Return worked: Crunchyroll became "Open link, crunchyroll.com" and Audible "Open subscription page, Audible" (`05b-crunchy-3-after`, `05c-audible-3-after`).
  - I found that by guessing; Help (below) only covers Add Cancel Link.
- **Help, opened once (goal 4):** Tasks ▸ "Cancel Links": "for about 50 common services… For another service, the task offers Add Cancel Link". It answered Planet Fitness, but not why Crunchyroll and Audible offered nothing.

**Goal 4. A 7 PM nudge the evening before Paramount: needed Help, and only possible as a setting for every task.**
- **On the task:** Options → "Time" → wheels plus "Alert": None, At the time, 5/15/30 min, 1 hour before. "Alert at 7:00 PM" — but there's **no day choice**. Help ▸ Dates says the alert comes "on the task's day, or its date", so that's Dec 15, the day it ends, not the evening before (`07a`, `07b`, `07e`: "Dec 15 · in 6 days / 7:00 PM 🔔").
- **What works: Settings ▸ Reminders.** "Expiration Reminders" with "Remind: 1 Day Before" and "At:" (6 AM–9 PM). I set it to 7:00 PM (`08i-at-7pm`). That gives "…expires tomorrow" at 7 PM Dec 14, but **for every dated task**, bills included.
- **Help, Settings ▸ How to Use Tasquel ▸ Dates ▸ "A Time and an Alert": answered.** "Tap the notification to go to the task, or press and hold it: Mark Done checks a checkbox off, and Remind Me in 1 Hour or Remind Me Tomorrow…".
- **From the lock screen I'd expect** Mark Done, a snooze, and a tap that opens the task. I'd want the tap to open the cancel page itself. Rocket Money's alert leads to the subscription's page, with cancel options right there (my memory; this may be out of date).

**Goal 5 (Fri Dec 11). Mostly done, with trouble.**
- **Peacock:** ticked in one tap (`09c`).
- **LinkedIn:** this week's Home was empty (`09d`), so I searched.
  - Search lives in the drop-down under the day strip (magnifier) and found "Cancel LinkedIn Premium before it renews · Home · Next week" (`09e-…-2-results`).
  - **Tapping the result went to the Week of Dec 14 but did not open Home or show the task** (`09f`, and again after 3 s, `10y`). I opened Home myself.
  - Options → "Move" → a "Move to" list of cards → Subscriptions → "Moved … to Subscriptions · Undo" (`10z-2`, `10z-4`). **The cancel link came with it** (card badge on the closed card).
- **Search "trial":** "1 found: Cancel Paramount+ trial · Subscriptions · This week". The tap again changed the week but left the card closed (`09k-…-2-results`, `09l`).

**Goal 6. Money to-dos: done easily.**
- **"Pay credit card on the 20th every month":** offered "Sun, Dec 20, every month?" → "Pay credit card · Dec 20 · monthly", Carry Over. Hint: "Sun, Dec 20, then every month".
- **"Call State Farm about the car insurance quote":** plain Carry Over, no date.
- **"Pay babysitter $60 Saturday":** "Pay babysitter $60", One-Time, "Sat". The options say "This week only". The $60 stayed in the name; it didn't become a goal.
- Evidence: `10b`, `10d`, `10f`.

**Goal 7 (Tue Dec 15). Done with trouble, and it exposed the biggest problem (section 11).**
- **What showed:**
  - "Last Week" opened by itself.
  - On the main screen, **Paramount is hidden under "+2 more"** on the closed Subscriptions card (`11b`). Nothing on the main screen says "ends today".
  - The day strip's drop-down ▸ Dates lists "Cancel Paramount+ trial · Subscriptions · today" first (`11i`). The row reads "Today" (`11h`).
- **Taps to the cancel page:** close Last Week (1) → day strip (2) → Paramount row (3; this one *does* open the card and scroll to the row, `13d`) → link (4). Without the drop-down: close (1) → card (2) → scroll → link (3). Rocket Money is about the same or fewer from its alert.
- **Remind me tonight:** Options → Time → 9 PM, "Alert at 9:00 PM" → Set. The row shows "Today 9:00 PM 🔔" (`13e`, `13g`). Easy, once I knew where Time was.

**Goal 8 (Tuesday). Look ahead: done; Audible: done.**
- **Drop-down groups:** Dates / Goals / Once / Carry / Later.
  - **Dates:** this week's Paramount (today), Netflix (Fri), credit card (Sun), LinkedIn (Sun).
  - **Later:** "5 coming up, soonest first": Spotify Tue Dec 22, Audible Wed Dec 30, Crunchyroll Sat Jan 2, Netflix Mon Jan 18, credit card Wed Jan 20 (`12g-later`).
- **Against Rocket Money's upcoming list:** the dates line up, but you need two tabs, there are **no amounts**, and no month total.
- **Audible, "actually keep it":** I renamed it to "Audible: keep it (decided Dec 15)" and ticked it (`12i`, `12k`). Clean enough; the note is kept in Last Week's Done.

**Goal 9 (Thu Dec 31, two weeks away).**
- **What I expected:** the unticked cancel tasks still in front of me, red, with their links.
- **What I found:** Last Week, "Since the Week of Dec 14 · 1 done · 6 carried over · 2 left behind". Left behind: "Cancel LinkedIn Premium before it renews · ran out Dec 20" and "Cancel Paramount+ trial · ran out Dec 15", each with "Bring" (`14a`, `14b-rollup-Left`). In the cards they're simply gone.
- **The bills** stayed in the cards, marked late (`14d-all-open-4`):
  - Netflix bill: "Dec 18 · late"
  - Spotify renews: "Dec 22 · late"
  - Pay credit card: "Dec 20 · late"
- **Next dates** in Later: Jan 18, 20, 22.
- **Crunchyroll:** "Sat", still there, but **without the link I added** (see section 11).
- **Did anything slip by without a word?** The two cancel deadlines weren't silent: there's the roll-up and, on a phone, the 7 PM "expires tomorrow" reminders. But after the deadline they *drop out of my list*. An unpaid bill stays "late"; a missed cancel just "ran out". For me that's backwards: a missed cancel means I'm now paying, and it matters more.

**Goal 10.** See sections 3–5 and 8.

## 3. Translation table
| Rocket Money | Tasquel |
|---|---|
| Subscriptions found automatically from accounts | missing (type each one) |
| Cancel options for a service | built-in cancel page on a "cancel …" task for ~50 services; Add Cancel Link for others; paste-into-name otherwise |
| Concierge cancels it for you | missing |
| Alert before renewal/trial end | Settings ▸ Expiration Reminders (one time and lead for every task); per-task Time alert on the date only |
| Act from the alert | Mark Done / Remind Me in 1 Hour / Tomorrow (per Help; couldn't see it arrive here) |
| Upcoming bills calendar | drop-down "Dates" (this week) + "Later"; Go-to-week calendar; no amounts |
| Bill amount / monthly total | missing ("$60" is just text) |
| Recurring bill | date "every month" (Smart Add offers it); carries over "late" until ticked |
| Notes / to-dos around money | yes, that's what it's for |

## 4. What I'd miss from Rocket Money (ranked)
1. Automatic detection of subscriptions and renewals: *dealbreaker* for replacing it (fine as a companion).
2. Amounts and a monthly total in the upcoming list: *annoying.*
3. Cancel concierge: *nice to have.*
4. A per-subscription alert lead time I choose (Tasquel's is one setting for every task): *annoying.*
5. Price-change and renewal detection: *nice to have.*

## 5. What Tasquel gives me that Rocket Money doesn't (ranked)
1. A cancel page on the task itself, from my own words ("Cancel Paramount+ trial by Dec 15" just worked). Genuinely nice; I'd value it.
2. My own money to-dos (call State Farm, pay the babysitter) beside the subscriptions, with carry over.
3. Monthly bills that stay "late" until I tick them, plus a Last Week roll-up.
4. Snooze and Mark Done from the alert (by Help).

Honestly, the value is in items 1 and 2. The rest is a good to-do app.

## 6. Ideas for the next update
- **A missed cancel-by date shouldn't "run out".** Keep it in the card, "late", like an unpaid bill, until ticked. The task's job doesn't end at the deadline. (Goal 9; section 11 B.)
- **Treat "before it renews <date>" and "stop before <date>" as deadlines.** Don't make Set Date turn a cancel task One-Time and move it into next week. LinkedIn became "Until …, then it's left behind". (Goal 2.)
- **Offer "Add Cancel Link" on every "cancel / stop / quit <service>" task**, Crunchyroll and "Audible: stop" included. Show a link line in the rename for any task. (Goal 3.)
- **A per-task "remind me the evening before" option** in the task's Time page, with a day choice. Let the notification's tap open the cancel page. (Goal 4.)
- **Surface "ends today" on the main screen.** Put today's tasks first on a closed card instead of hiding them under "+2 more". (Goal 7.)
- **After "Moved to next week", go back to this week by default**, or make the week change unmissable. (Section 11 A.)
- **Make a search result's tap open the card and light the row**, as the Dates rows do. (Goal 5.)
- **Amounts on bill and subscription tasks, with a monthly total in Later.** (Item 2 in section 4.)

## 7. Anything that looked broken or wrong
- **Search result tap opens the right week but not the card or row.** Twice (`09f`, `10y`, `09l`). A Dates row tap in the same drop-down does open it (`13d`). Fairly sure it's the app: plain taps, with a 3 s wait.
- **Edits made after an accidental next-week edit never reach the next week** (section 11 A): Crunchyroll's and Audible's links and Paramount's 7 PM time were gone in the Week of Dec 14. Sure it's the app's behaviour; my test caused the trigger.
- **Wording:**
  - VoiceOver and Settings say a cancel task "expires" ("expires today"), and Help says the reminder is "…expires tomorrow". For "Cancel Paramount+ trial" that reads as if the *trial* is fine to let expire.
  - "Spotify renews" became a monthly bill marked "late" on Dec 31, though it's an automatic renewal, not a payment I make.
- **The drop-down's checkbox and its row button both carry the task's name.** XCUITest (and likely VoiceOver) can tick a task while meaning to open it. This was my slip, but the labels invite it (`12b`).
- The Add Category + sits inside Done's frame (not hittable to XCUITest), and iOS's keyboard tip covered a sheet. Both minor; the tip is iOS's.

## 8. Verdict
- I'd keep Rocket Money for finding subscriptions and amounts. I'd *try* Tasquel for my money to-dos, and the cancel pages are a real reason to open it.
- But after a week I'd lose trust: links I added and the alert time I set vanished from the next week, and my two cancel deadlines dropped off my list once they passed.
- **What would send me back:** a missed trial I paid for because the task "ran out". Today I'd use it for a week or two, not switch.

## 9. Test file
`/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/project/TasquelUITests/SwitcherTests.swift` (`test00`–`test14`).

## 10. Over the weeks
- **Fri Dec 11:**
  - *Expected:* everything where I left it.
  - *Found:* this week as left, and Peacock "Today" (`09a`, `09b`). LinkedIn wasn't in Home (moved to next week on Wednesday by Set Date).
- **Tue Dec 15:**
  - *Expected:* Paramount front and centre, with my 7 PM alert and the links I added.
  - *Found:* Last Week opened ("1 done · 8 carried over · 1 left behind": babysitter). Paramount said "Today", but its 7 PM time was gone, and Crunchyroll and Audible had lost their links (`11h` against `09c`). LinkedIn sat in Subscriptions (after my move) as One-Time until Sun.
- **Thu Dec 31:**
  - *Expected:* unticked cancel tasks still there, overdue.
  - *Found:* LinkedIn and Paramount only in Last Week's Left Behind, "ran out" with Bring. Bills carried "late", their next dates in Later. Crunchyroll still without the link. Audible kept in Done (`14a`, `14b-*`, `14d-*`, `14f-later`).

## 11. Collisions
- **A. Set Date on one task moved the whole screen to next week; later edits on this week never reached next week.**
  - *What I did:* Set Date on LinkedIn ("Until Sun, Dec 20?") on Wednesday.
  - *What happened:*
    1. The pop-up "Moved to next week" appeared and went away by itself. The screen stayed on Week of Dec 14 (`03c`).
    2. My next Set Date taps landed on next week's copies (`03e-*`, all "Week of Dec 14"). Back on this week the offers were still unset (`04b`), so I set them again.
    3. Later that day I added links to Crunchyroll and Audible and a 7 PM time to Paramount, all in this week (`05c`, `07e`, `09c`).
  - *Expected:* next week's copies carry those over.
  - *Result:* on Tuesday they had none of them (`11h`, `11e`: "Add a time"; `14d-all-open-4`: Crunchyroll without its link). Planet Fitness, whose next-week copy I hadn't touched, kept its link.
  - *How sure:* sure the loss is the app's behaviour. The trigger was my test not tapping "Back to This Week", which a person could also miss.
- **B. Date rule vs cancel task.**
  - Set Date turned the Carry Over LinkedIn task One-Time and moved it to next week: "Until Sun, Dec 20, then it's left behind" (`10z-1`).
  - Paramount, "Carries over until Tue, Dec 15", ran out after its day.
  - Both left the cards while unticked, whereas the bills stayed "late" (`14a`, `14d-all-open-4`).
  - *How sure:* sure.
- **C. Search vs week.** A search tap changes the week but doesn't open the card, so it looks like it did nothing. The Dates tab's tap does open it (`09f`, `10y`, `13d`). *How sure:* fairly sure.
- **D. One Settings time for every reminder.** Setting "At 7:00 PM" for my Paramount nudge also moves every other task's reminder, bills included, to 7 PM (`08i`). Not a bug, but one choice decides all of them.
