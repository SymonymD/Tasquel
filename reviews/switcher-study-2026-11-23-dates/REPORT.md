# Switcher study: 4 people type days and dates into Tasquel 1.2

**Date:** Monday, 2026-11-23 · **Build:** `release-1.2` at 778b1e8, plus the uncommitted 1.2 work as installed on the phone at 10:36. That includes this morning's "next Thursday" and "in two weeks" fixes (`RelativeDate`).

**Aims:**
- See how people from four other apps put tasks on days and dates in their own words, mostly through Smart Add.
- Find which phrasings fail.
- Answer the open question: what should "<task> next week" do?

## How it was run
- **The testers.** There were 4 AI testers, each with a persona, an old app, and about 10 goals, built around phrases they really type.
  - Each typed 10–13 given phrases plus a few of their own.
  - Each reported a table: what they typed, what they meant, and what Tasquel made of it.
  - Before typing "next week" and "next Monday", each wrote down what they expected.
- **The setup.**
  - Each tester had their own iPhone 17 Pro simulator (iOS 26.3) and fresh throwaway data.
  - Smart Add ran rules-only (`-smartAddRules`): the simulator has no Apple Intelligence. A phone's model may read more of the phrases below (short day names and typos especially), so the phrase results are a floor. The rules still run after the model on a phone.
- **The day.** The app's today was Wednesday, Dec 2, 2026, so some days had gone by and some were ahead.
  - The clock hook brought each tester back later: Ruth on Dec 7, 14 and 19; Dana on Dec 3, 7 and 16; Luis on Dec 4, 7 and 11; Mei on Dec 7, 14 and 16.
- **What skewed it.** The Mac's load average was 100–295, with another session's simulator also booted, so runs were slow and a few timed out.
- **What the testers saw.** They learned only from screenshots and the accessibility tree: no source, docs or tests.
- **How claims were checked.** Every bug claim was checked against the code, the screenshots, a dump of what the rules make of every phrase (`phrases.txt`), or a scratch unit test (`tests/ZZStudyChecks.swift`). The details are in `verification-notes.md`.

| Tester | Persona | Coming from | Tour / Help |
|---|---|---|---|
| Ruth | 69, retired teacher, types with one finger | Apple Reminders, mostly by Siri | Watched the tour slowly; Help once (Q&A) |
| Dana | 34, nonprofit operations | Todoist (6 years), dense Quick Add shorthand | Skipped the tour; Help once, after three failures |
| Luis | 47, landscaper | Google Calendar + a pocket notepad, lowercase shorthand | Swiped through the tour; Help once, late |
| Mei | 26, grad student | Things 3 (When vs Deadline) | Read the tour; Help once (took two tries to find) |

- **Full reports:** `personas/`.
- **Tests:** `tests/`.
- **Key screenshots:** `evidence/<name>/`, each with its accessibility tree.

## The headline
**None of the four would switch. Each would keep Tasquel at most for weekly routines and the Monday review.**

Two things sent them back:
- **Dated tasks still vanish.** A dated task disappears the day after its date, and on a phone opened every day it never appears in Last Week's "ran out" either. Three of four saw a task vanish. The fourth was spared only because her clock skipped the days in between.
- **Smart Add misses how people actually write days.** It misses short day names, "the 15th", typos and "every other". Every tester renamed and re-dayed many of their tasks by hand.

| Tester | Keeps it for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Ruth | maybe the week's Dates list | appointments, anything at a time | "the first missed appointment: no alert, or a task that quietly landed in the wrong week" |
| Dana | a weekly routine card with goals | work deadlines | "it doesn't understand dates the way Quick Add does… and a deadline I missed simply vanished" |
| Luis | the Shop list and the weekly mowing route (50/50) | jobs on days, times | "fixing every day by hand; an unfinished dated job (an invoice!) quietly dropping off; no times" |
| Mei | routines (laundry, office hours, reading group) | deadlines | "the abstract disappearing the day after it was due" |

## "Next week": the open question
Each tester wrote down their expectation before typing:
- **(a)** a task in next week, any day;
- **(b)** today's weekday next week;
- **(c)** stays in front of you this week until next week ends, which is how it's built now;
- **(d)** something else.

| | Ruth | Dana | Luis | Mei | Tally |
|---|---|---|---|---|---|
| "…next week", expected | (a) | (d) dated Mon Dec 7 | (a) | (a) | **a: 3 · b: 0 · c: 0 · d: 1** |
| …after seeing (c) | fine for booking, but "Dec 13 reads as if the appointment is on Sunday" | "actually sensible, it stays in front of me", but the "Dec 13" chip "reads like a due date I never gave" | "I can't start the patio this week, so it's clutter now. At least it won't get lost." | "I like it better than what I expected, because it can't hide." | 3 accept or prefer it, 1 against |
| "…next Monday", expected | (d) on Mon Dec 7 | (d) dated Dec 7, out of sight until then | (d) in next week's card, on Monday | (d) to *do* on Monday | **all four: on that Monday** |
| …after seeing it (carry over until Mon, from today) | "Close enough" | wanted it out of sight until Monday | wanted it in next week | "acceptable, but it is 'due Monday', not 'do Monday'" | 2 accept it, 2 want it out of this week |

**What this says about your two options:**
- **Nobody expected (b), today's weekday next week.** No one even mentioned it.
- **Three of four expected (a), a task in next week.** But after seeing (c), three of four were fine with it or preferred it, because it can't hide. Hiding is the fear that runs through this whole study.
- **The real complaint about (c) is the chip.** "Dec 13" reads as a Sunday date nobody typed (Ruth, Dana), and that week's Dates list leaves it out (Mei).

**Recommendation:** keep (c) for "next week", and show it as **"Next week"** (or "by Sun, Dec 13") instead of a bare "Dec 13". List it in that week's Dates.
- If you'd rather follow the expectations, make (a) a **Carry Over** task in next week's card, not One-Time. As One-Time it would be gone, unfinished, after next week.
- "Next Monday" can stay as built. Two testers wanted it out of sight until Monday, but both of them also called vanishing tasks their dealbreaker.

## What Smart Add understood
Of about 76 phrases (leaving out the next-week pair), roughly 15 came out right, 30 partly, and 31 wrong:

| Tester | Right | Partly | Wrong |
|---|---|---|---|
| Ruth | 3 | 9 | 7 |
| Dana | 3 | 7 | 10 |
| Luis | 4 | 6 | 10 |
| Mei | 5 | 8 | 4 |

A row came out "partly" right when the day was right but the mode or name wasn't, or when the date was offered rather than set.

**Read right:**
- "next Fri", "next Saturday", "next week", "next monday";
- "in 3 weeks", "in a month", "in two weeks";
- "the 2nd Tuesday of December";
- full day names after "on", "due" or "by" ("on Wednesday", "due Thursday");
- "every thurs", "tonight", "someday", "every weekday" (as a goal of 5);
- written dates ("Dec 15", "12/9", "by 12/31"), offered with Set Date.

**Missed, by how many testers met it:**

| Pattern | Examples | Testers |
|---|---|---|
| Day of the month with no month | "on the 14th", "by the 20th", "by the 15th", "before the 10th" | all 4 |
| Every other week, every N days | "every other Thursday", "every 2nd Friday", "every three days", "every other mon" | all 4 (absent) |
| Times | "at 10:30", "3pm", "sat 8am", "Friday at 3pm" (left in the name) | all 4 (absent) |
| Short day names without on/every/this | "thurs", "fri", "sat", "mon", "wed", "Thu", "Call board chair Thu" | Dana, Luis, Ruth ("thurs day") |
| Abbreviations | "tmrw", "eow", "nxt wk", "wknd", "2wks" | Dana, Luis |
| Spans | "this weekend", "end of month", "in a few days", "day after tomorrow" | Mei, Dana, Ruth |
| Typos | "wensday", "tomorow": spelled right in the name, but no day set | Ruth |
| Leftovers in names | "…recycling night", "Payroll every 2nd", "Order lab mice by end of", "Call my sister the day after" | Ruth, Dana, Mei |

**Return never reads dates.** Dana, Luis and Mei each tried Return expecting it to (Marcus did on Nov 22).

## What Tasquel gives them that their apps don't
1. **The Last Week review, with Bring** (all four): Dana's #1 ("a real weekly review I currently do by hand"), Ruth's, Luis's and Mei's #3.
2. **The week's Dates list, "N due this week, soonest first", with each task's card** (Ruth #1, Mei #1, Luis #4; Dana found it easy). Ruth: "I'd use this." Mei: "Genuinely useful."
3. **Smart Add saying what it did,** with Undo and a Set Date offer (Ruth #2, Mei #2, Dana #5). Ruth: "I can check what it understood."
4. **Unfinished work carrying over by itself** (Luis #1, "My notepad can't do that"; Dana #3, "without overdue guilt").
5. **Weekly goals and "late" flags** (Dana #2; Luis #2; Mei #4–5).

**What this means for 1.2:** they value the same things as the testers on Nov 14 and Nov 22: a week at a glance and a weekly review. Every one of them judged Tasquel first on whether dates are trustworthy. Fixing how dates hide and what Smart Add reads deepens that role; none of them asked for it to become a calendar.

## Since the last study (Nov 22: Marcus from Todoist, Jordan from Reminders)
- **"Ran out" in Last Week was built from that study's #1 recommendation, and it works only part of the time.**
  - The day after its date, a task is deleted from the current week. Last Week then has nothing to show for it next Monday, unless the app wasn't opened between the date and the week's end.
  - Ruth's "Library books… ran out Dec 3" and Luis's "invoice – ran out Dec 5" showed only because their clocks jumped over those days.
  - Dana (Dec 16), Luis (Dec 11) and Mei (Dec 16) opened the day after, and their tasks were simply gone. On a phone opened daily, that's almost every time.
  - So the dealbreaker from Nov 22 is still a dealbreaker for three of four.
- **"Next Thursday", "in N weeks" and "next week" worked for everyone who typed them** (this morning's fixes).
- **"Day · Next Week" in the Day row** didn't stop Ruth typing six tasks into next week after an "Added to next week" pop-up. She never opened the Day row.
- **Asked again:**
  - Return reading dates (3 of 4);
  - moving a task back a week (Ruth);
  - an Upcoming beyond next week (Dana, Mei);
  - one word for a date ("Until", "last day", "expires", "ran out": Dana).

## Bugs found and confirmed
| # | Bug | New in 1.2? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **A dated task is deleted the day after its date, and never reaches Last Week** when the app is opened in between (a scratch unit test confirms it: after Friday's open it's in no saved week, and Monday's roll-up is empty) | the deletion no; Last Week's "ran out", built for it, yes | Dana, Luis, Mei (Ruth spared by a clock jump) | `ChecklistStore.removeExpiredTasks` ChecklistStore.swift:1236 (cutoff :1225); `weekRollUp` WeekOverview.swift:153 | Keep it in its card, past its date, as "ran out Tue" (like a day's "late") until the week ends, then Left Behind as now. One rule for days and dates. Or, smallest: keep it in the data, hidden, so Last Week finds it. |
| 2 | The tour says "New tasks start as one-time"; the add row and Help say Carry Over | yes | Ruth, Mei | OnboardingSheet.swift:133 | "New tasks carry over until they're done" |
| 3 | "Order lab mice by end of next week" became "Order lab mice by end of" | yes | Mei | `RelativeDate.lead` TypedDate.swift:276 | Take "(by) (the) end of" with the date |
| 4 | Typos are corrected in the name after the rules ran, so "on wensday" and "tomorow" get no day | no | Ruth | `parse` AppleIntelligenceTaskParser.swift:51 | Correct the words first, then read them |
| 5 | The spelling backstop "corrects" shorthand: "sqft" became "sift" | no | Luis | `corrected` AppleIntelligenceTaskParser.swift:93 | Leave words without vowels, and short all-lowercase abbreviations, alone |
| 6 | A weekday read as a goal's unit: "seed 5000 sqft lot 7 tues" became a goal of 7 "tues" | no | Luis | `unitAmount` ParsedTask.swift:365 | Never a day name as a unit |
| 7 | "every Tue and Thu" became a goal of 2 on Tuesday, sent to next week (skipping tomorrow's Thursday) | no | Mei | `weekdayNamed` ParsedTask.swift:683 | Count short names in a list of days too, as full names are |
| 8 | "Call Mom this weekend": "this weekend" is taken out of the name, and no day is set | no | Mei | ParsedTask.swift:707 and :840 | This weekend → Saturday |
| 9 | "the day after tomorrow" is read as tomorrow, and "the day after" is left in the name. "Tomorrow", typed while viewing next week, is next week's Thursday | no | Ruth | `relativeDay` ParsedTask.swift:281 | Read "tomorrow" and "the day after tomorrow" as dates from today |
| 10 | Words left over in names: "every Monday night" became "…night"; "every 2nd Friday" became "every 2nd" | no | Ruth, Dana | `cleanTitle` ParsedTask.swift:813 | Take the day's "night/morning" with it; leave the name whole when a schedule isn't read |
| 11 | VoiceOver says "expires today" for a date that has gone by (in a past week) | no | Dana | `expiryDescription` TaskRowCard.swift:1278 | "ran out on Dec 11" |

**Smaller, confirmed but cosmetic:**
- Last Week has a "Done" tab and a "Done" close button (Luis; LastWeekSheet.swift:302, :48).
- "Grade quizzes by Sunday night" keeps its whole name (Mei).

**Checked and not bugs:**
- Editing next week's copy left this week's alone (Ruth). Copies follow the week before, not after, and Help says so.
- "Duplicate" on two tasks with different dates (Ruth, Dana, Luis, Mei). Duplicates are marked by name and day; a date isn't a day.
- The Weekly pill switched Payroll out of Repeating (Dana). It's an on/off toggle labelled "Repeat Weekly".
- A one-time "Office hours" missing from Left Behind (Mei). The card has a repeating "Office hours" this week, and Last Week leaves out names already here.
- "7 carried over" became "6" (Mei). The abstract was deleted mid-week (bug 1).
- "invoice 12/5" got no offer while viewing next week (Luis). Dec 5 is before that week.

## By design, but people tripped on it
| What happened | Rule | Testers |
|---|---|---|
| A swipe on a task row (meant as delete) changed the week; Luis typed 8 tasks and Mei 4 into next week without noticing | The whole screen swipes weeks; delete is in the card's edit mode | **all 4** |
| After "Added to next week", the screen stayed on next week and the next adds went there (Ruth: 6 tasks, Dec 10's "tomorrow") | A task whose day has gone by goes to next week, and the screen follows | Ruth, Dana, Mei |
| A weekday made the task One-Time while the add row said "Carry Over"; "Grant report due Friday" was then left behind | Words that name a day say a mode (One-Time); Carry Over is only the default. "Due/by" makes a *date* a deadline, but not a weekday | Ruth, Dana, Mei |
| "Dec 15", "12/9" and "December 19th" were only offered; the offer went with the next add | Written dates are offered with Set Date | Ruth, Dana (Luis and Mei used it) |
| "Next week" showed a "Dec 13" chip, and the task was missing from that week's Dates | A whole-week date shows the week's last day; Dates leaves whole-week dates out | Ruth, Dana, Mei |
| Last week's unfinished Thursday task says "Thursday" or "tomorrow" in the new week, never late | "Late" counts only inside the task's own week | Luis, Mei |
| "Conference deadline Jan 8" became One-Time and moved to January, out of sight | A date weeks off, without by/due/until, is when to do it; "deadline" isn't one of the words | Mei |
| From next week's view, this week's days were greyed out in the calendar | A task can't be dated before its own week; there's no way to move one back | Ruth |
| "pick up 3 yds topsoil" became a goal of 3 yds | An amount with a unit is a goal | Luis |
| Return added "Send board packet Thu" as typed | Only the sparkles read words | Dana, Luis, Mei |

## Switching friction in onboarding and setup
- **Setting up cards was easy for all four:** 4–8 taps each. Luis and Mei liked "Added Home · add another, or tap ✓".
- **The tour taught Smart Add** (Ruth, Luis and Mei found the sparkles from it). It also taught the wrong default mode (bug 2).
- **Nobody found swipe-to-delete, because there isn't one.** All four swiped first, and two only learned the week had changed from the title.
- **Help answered the date questions, with bad news:** "A date is a task's last day… the day after, it's gone" (Ruth read it three times; Dana and Mei quoted it). Dana noticed Help also promises "late ones on top", which dated tasks never get.
- **Questions they arrived with:**
  - Where's Today, Upcoming, the Inbox (Dana, Mei)?
  - Is Siri there (Ruth)?
  - Can a job span days (Luis)?
  - Can a task have a do-day and a due date (Mei)?

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| A missed date stays in front of you, late, until done | Dana, Mei, Luis ("if I miss the Last Week sheet") | Ruth | 4 |
| Shorthand and dates read reliably (days, "the 15th", typos) | Dana, Luis, Ruth ("no fiddling") | Mei | 4 |
| Every other week / every N days | | Ruth, Dana, Luis, Mei | 4 |
| Times, and an alert at that time | Ruth | Dana, Luis, Mei | 4 |
| Upcoming across weeks | | Dana, Mei, Luis (a day grid) | 3 |
| Swipe to delete | | Ruth, Luis, Dana | 3 |
| Siri | Ruth | | 1 |
| A do-day and a due date on one task | | Mei (close to a dealbreaker) | 1 |
| Inbox / add from anywhere | | Dana | 1 |
| Multi-day jobs | | Luis | 1 |
| A Someday out of sight | | Mei | 1 |

## Recommendations for 1.2
Ordered by testers affected × how well it fits the app's role.

**A. Small changes that remove day-one distrust** (each touches one rule or one piece of text)
1. **A date gone by is late, like a day** (bug 1). Keep the task in its card past its date, "ran out Tue" in the late orange, until the week ends; then Last Week's Left Behind, as now. It replaces mid-week deletion with the rule days already follow, and it's what 1.2's "ran out" was meant to give. (Dana, Luis, Mei; Marcus and Jordan on Nov 22)
2. **Read short day names** where a full name is read now: at the end, after by, due, until or for ("pay crew fri", "Call board chair Thu", "dry cleaning sat"). Also read "tmrw", and "this weekend"/"wknd" as Saturday. (Luis, Dana, Ruth, Mei)
3. **Read a day of the month alone**, "the 14th", "by the 20th", "before the 10th", as the next such date: offered like "Dec 15", or set as a deadline with by/before. (all 4)
4. **"Due" or "by" before a weekday is a deadline**, carrying over until that day, as "due next Fri" and "by 12/15" already are. Add "deadline" to the deadline words. (Dana, Mei, Ruth)
5. **"Next week" shows "Next week", not "Dec 13",** and whole-week dates are listed in their week's Dates (see "Next week" above). (Ruth, Dana, Mei)
6. **The parser fixes** (bugs 3–10): typos before rules, no "corrections" of shorthand, no weekday units, short day lists, this weekend, the day after tomorrow, and leftovers in names. (Ruth, Luis, Mei, Dana)
7. **The tour's wording** (bug 2). (Ruth, Mei)

**B. Features that deepen the app's role**
1. **Every two weeks.** Make Weekly a choice of Every Week / Every 2 Weeks (it already sits by the day), and read "every other Tuesday" into it. All four asked, and it's a weekly app's own rhythm. (all 4)
2. **Say plainly when the screen isn't on this week while adding.** For example, the add row's placeholder says "Add Task · Next Week", or the header gets a tag. All three wrong-week runs came from not noticing the week had changed (by a swipe or a hand-over). (Ruth, Luis, Mei)
3. **Return reads dates** when the words hold a day or a date, or at least offers Smart Add. (Dana, Luis, Mei; Marcus)
4. **An Upcoming line beyond next week** ("Later: 3"), as recommended on Nov 22. (Dana, Mei)
5. **Move a task to another week,** including back to this one. (Ruth; Jordan on Nov 22)
6. **Keep a time as text** where it's typed ("Dentist 2pm"), so nothing typed is lost. A time alert is C.

**C. Big infrastructure: decide on strategy, not on this study.**
- Alerts at a time (Ruth's dealbreaker), Siri (Ruth), a do-day plus a due date (Mei), an Inbox (Dana) and multi-day jobs (Luis).
- Each pulls Tasquel toward a calendar or a GTD app.

## Limits of this study
- **The testers are AI personas following goal lists, not people.** Their knowledge of Todoist, Reminders, Google Calendar and Things comes from training and may be out of date. Dana and Mei said so where unsure.
- **Smart Add ran rules-only.** A phone's model may read short day names, typos and some spans that failed here, so read the phrase table as a floor. Bug 1 doesn't depend on Smart Add; it's confirmed by a unit test.
- **One day and one device.**
  - The study started on Wednesday, Dec 2. Later days came only by the clock hook: three visits each, not daily use.
  - Daily use is exactly the case that hides the "ran out" list (bug 1).
  - Only an iPhone 17 Pro was used.
- **Notifications** (the 9 AM reminder) weren't seen arriving.
- **The Mac was heavily loaded,** so some runs took twice as long. No timing claims were made from it.

## What happened next (2026-11-23)
The user chose every recommended option, and all of it was built that afternoon:
- **Ran out:** a date gone by stays in its card ("📅 ran out Thu", in the late orange) until the week ends, and Last Week then lists it. It's one rule now: a task leaves a week once its date is before the week's first day.
- **"Next week":** kept as built. The chip says "Next week" (or "This week", or "Week of Dec 14"), and that week's Dates lists the task.
- **Bugs 2–11:** all fixed.
- **Smart Add reads more:**
  - short day names, "tmrw", "this weekend" and "the day after tomorrow";
  - "due Friday" and "by Thursday" as deadlines;
  - "the 20th", offered like a written date;
  - "deadline" as a deadline word;
  - typos corrected before the days are read.
- **Every 2 Weeks:** a date repeat. The Weekly control is now a menu (Every Week, Every 2 Weeks, Off), and Smart Add reads "every other Tuesday", "every 2nd Friday", "biweekly" and "fortnightly".
- **Not-this-week cue:** on a later week, the add row says "Add Task · Next Week".
- **Return** runs Smart Add when a line holds a day or a date.

`SmartAddDatePhraseTests` holds the study's phrases.
