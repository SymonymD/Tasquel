# Every Month on a weekday ("the 2nd Thursday"), and "first week of the month"

2026-12-09. Approach A, picked by the user. The builder check's two questions answered 2026-12-10, then the first answer replaced the same morning by the user's Hide Until (see The user's answers). Goes into 1.3. Not committed.

## Why

The user, 2026-12-09: "If a user types any combination of '...first week of month' or '...second thursday of month' or whatever, smart add should be able to figure out the future weeks and dates of the task, probably defaulting to repeating." The example is a monthly haircut.

Today Every Month repeats only by date number (`DateRepeat.monthly`, `dateRepeatDay`), and Smart Add mangles the words. "cut hair first saturday of every month" becomes "cut hair first Saturday of", dated today and repeating on the 9th. "cut hair every first saturday" becomes "Cut hair every first", on Saturday, with no repeat.

"Defaulting to repeating" here means the task comes back by itself each month. The weekly Repeating mode would bring a haircut back every week.

## Goals

1. A date can repeat every month on its weekday in the month: the first, second, third, fourth or last Saturday.
2. Smart Add reads that from typed words. The task gets the next such date and the repeat, and its name is the words without the phrase ("cut hair").
3. Smart Add reads "first / second / third / fourth / last week of the month" as a date that repeats Every Month by date (the existing kind):
   - **A bill** (`TypedDate.isBill`) with no day named, said with "first week", is due on the **1st**. The user: rent "should assume that 'rent' is due on the 1st", but "a bill may not have a date of the 1st", so a day the words name wins.
   - **Anything else** is due at the **end of the week named**: the 7th, 14th, 21st or 28th, or the month's last day for "last week". The user agreed: "first week usually means sometime that first week, except for a bill."
4. The date calendar's Repeat menu offers both monthly kinds for the date picked, as Google Calendar does: "Every Month (on the 12th)" and "Every Month (on the 2nd Saturday)".
5. These tasks show from the week before their date, as Every Month tasks already do. `DateRepeat.comesBack` gives date − 7 days, which always falls in the week before the date's week, whatever the week start. So rent due on a Monday the 1st shows from the Monday before. The user asked for this.
6. **Hide Until** (the user, 2026-12-10: "offer the user an option for when the monthly/annual tasks appear … 'hide until [1 week before][1 month before][show always]' with the reminder setting, then if they choose a 'hide until' option other than 'show always' a quick 'moving' animation"). Each task whose date repeats Every Month (either kind) or Every Year has its own choice of when its dates appear: 1 Week Before, 1 Month Before (Every Year only), or Show Always.
7. **Smart Add asks** (the user: "Can't smart add provide the same 'hide until' prompt?"; the sketch approved 2026-12-10, "works, i think, for now"): a task that gets such a repeat is added where it was typed, and its line asks "Hide until: [1 Week Before] [Show Always]", as Smart Add offers a typed date.

## Non-goals

- Every N months, quarterly, or a custom repeat screen (approach B).
- A fifth weekday. Not every month has one, so "last" stands in for it in the menu. Smart Add doesn't read "fifth Friday of the month" as a repeat: those words go through the rules as today.
- "every 2nd Friday" with no month words keeps meaning every two weeks, as today (`RelativeDate`'s `everyOther` rules).
- The weekly Repeating mode for any of these.

## Anti-goals (a failure even if it works)

- A haircut or rent coming back every week (the weekly Repeating mode).
- A task leaving the screen that the user didn't send away: only picking a Hide Until option moves one.
- An existing Every Month task changing its dates: the 12th stays the 12th.
- A saved file that no longer loads, in this build or in 1.2.
- A Repeat menu that pushes Reminder off the calendar's row, or adds a line to the popover. With the keyboard up, the popover has about 400pt.

## Approaches

- **A, a new monthly repeat by weekday beside Every Month by date (picked).** It's the smallest change that's right every month. The rest of the app reaches next dates through one function, so most features follow without being touched.
- **B, a general repeat rule** (every N months, on a weekday or a date). It would rebuild how repeats are saved and need a Custom screen. Not needed for what was asked.
- **C, Smart Add alone, setting Every Month on the date number.** Ruled out: it's wrong from the second month on (the 2nd Saturday is Dec 12, then Jan 9).

## Design

### Data

- `DateRepeat` gets a new case for "every month on its weekday", with its own raw value. Which week is stored on the task in a new optional field: 1 to 4, or −1 for the last. The weekday is the date's own, which every next date keeps.
- 1.2 reads an unknown `dateRepeat` as none, so there such a task is a plain dated task with no repeat. It still loads. The new field is ignored there.
- The new field goes everywhere `dateRepeat` and `dateRepeatDay` go:
  - copies (`takeExpiry`, `carriedCopy`, following copies, `resetRecurringTask`);
  - `setDateRepeat` on later copies;
  - next dates (`placeNextDates`);
  - what clears it (no date, a whole week, a ran-out task brought back).
- **Next date:** the same week and weekday next month, from `RelativeDate.weekdayOfMonth`. Every month has four of each weekday and a last one, so a next date always exists.
  - Places that work out a next date themselves must go through one function that knows the kind. Today two use `dateRepeatDay ?? date.day` directly: `WeekOverview.swift:249` and `ChecklistStore.swift:2104`. The builder finds every caller of `next(after:` and every reader of `dateRepeatDay`.
- **When it comes back:** by its Hide Until (below); by default a week before its date, as Every Month.
- **Bills:** a task with the new kind counts as an Every Month bill for `staysUntilPaid` and `markUnpaidBills`. Unpaid, it's late and carries over until checked off.
- **Follows with no other changes:**
  - reminders, including the next one's ahead;
  - next dates shown in later weeks (`withNextDates`);
  - the Weeks calendar's rings;
  - Later in the drop-down;
  - Last Week's "back Jan 9".

  Each of these needs a test to confirm it.

### The calendar's Repeat menu (`ExpiryPicker.repeatAndReminderRow`)

- **For a date picked** (not a week), the menu lists:
  - Never
  - Every 2 Weeks
  - Every Month (on the 12th)
  - Every Month (on the 2nd Saturday)
  - Every Month (on the last Saturday), only when the date is also its month's last such weekday. Dec 26, 2026 is both the 4th and the last Saturday, so it gets both. Dec 24 is the 4th Thursday but not the last (Dec 31 is), so it gets only "4th".
  - Every Year
- **Defaults from the date:** days 1–7 are the 1st, 8–14 the 2nd, 15–21 the 3rd, 22–28 the 4th. Days 29–31 are the last, and so is a 22–28 date picked from the "last" item.
- **Picking another date with a weekday repeat chosen** keeps the kind; its week follows the new date. "Last" stays last when the new date is also its month's last such weekday; otherwise it becomes that date's own week.
- **Size:** the closed menu stays on one line beside Reminder on an iPhone SE at the default text size. Its closed label may be shorter than the item, such as "Every 2nd Sat" or "Every last Fri". The open menu can use the full words.
- **The summary** under the month says "Sat, Dec 12, then the 2nd Saturday of every month".
- **Elsewhere:**
  - the options popup's hint says the same;
  - the Date cell's VoiceOver label adds "every month on the second Saturday";
  - the row's date mark reads "Dec 12 · every 2nd Sat";
  - VoiceOver hears "date repeats every month on the second Saturday".

### Smart Add (`TypedDate`, `RelativeDate`, `TaskTextHints`)

- **Read as a weekday repeat**, with an ordinal from first–fourth, 1st–4th or last, and a weekday full or short:
  - "<ordinal> <weekday> of every / each / the month"
  - "every <ordinal> <weekday> of the month"
  - "<ordinal> <weekday> monthly / every month / each month"
  - "monthly on the <ordinal> <weekday>"
  - The task gets the next such date on or after today (today's own if today is one), the new repeat with its week, and the words without the phrase as its name.
- **The mode** follows today's rules for a date said in the words: Carry Over unless a mode is picked or said.
- **Where it goes:** where it was typed, carrying over until its date (decision (a), 2026-12-09), and its line asks Hide Until (below). One-Time picked or said: its date's week, as today, and no question.
- **Read as Every Month by date:** "first / second / third / fourth / last week of every / each / the month" and "the first week monthly". The day follows Goals 3; a day of the month named in the words wins. A bill is a deadline as today. Anything else is too, since a Carry Over task's date is a deadline (2026-12-08): it's late after the 7th until checked off.
- **"every 2nd Friday"** with no month words stays Every 2 Weeks. With month words it's the 2nd Friday of the month.
- **"every first / third / fourth / last <weekday>"** with no month words ("cut hair every first saturday", "every last friday") is the weekday repeat too, since only a month has a first Saturday. Only 2nd / second, with no month words, keeps meaning every two weeks. These rules run before the every-other rules (`TypedDate.swift`, `everyOther`).
- **Not read:** a bare "on the first thursday" with no "every" or month words (left to the rules as today), and two weekdays a month ("every first and third monday", a non-goal).
- **Same reading on Return:** these phrases count as a day or date for `TaskTextHints.holdsDayOrDate`, so Return reads them as Smart Add does.
- **Never an amount:** an ordinal is never an amount (`hasAmount`); keep it that way for "2nd" and "4th" here, so the model's goal or list never takes them (`dropInvented`).
- **Typos:** handled as today ("thrusday" through `correctingTypos`).

### Hide Until (Goals 6 and 7)

**The choice.** A new optional field on the task, saved, beside `dateRepeat`:
- **1 Week Before:** each date comes in the week holding the date − 7 days (always the week before the date's week). The default for Every Month, both kinds: today's `DateRepeat.comesBack`.
- **1 Month Before:** a month before. Every Year only, and its default: today's `comesBack`.
- **Show Always:** each next date comes in as soon as the one before has gone by, into the current week, carrying over until its date: the task is always on the list.
- **None saved** (never chosen, or tasks from before 1.3) reads as the kind's default, so nothing changes for them. 1.2 ignores the field.
- **Every 2 Weeks** has no choice: it keeps coming back in its own week.
- It goes where `dateRepeat` goes: copies (`takeExpiry`, `carriedCopy`, following copies, `resetRecurringTask`), `setDateRepeat` on later copies, and it's cleared with the repeat. Every place that works out when a next date comes back reads it instead of `comesBack` alone: `placeNextDates`, `withNextDates` (later weeks' faded next ones), the drop-down's Later, `nextDateHeads` and reminders, Last Week's "back …" date. The builder finds every caller of `comesBack(before:)`.

**The question on the task's line.** Shown under the name, as the typed date's offer is (`offeredDate`), and hidden where that one is (past weeks, the card's edit mode, a later week's copy):

```
○ Cut hair                    📅 Jan 2 · every 1st Sat
  Hide until:  [1 Week Before]  [Show Always]
```
- Every Year adds [1 Month Before] before Show Always.
- **When it asks:** a task newly given Every Month or Every Year, from Smart Add, Return reading the words, the add row's calendar, or the task's own calendar. A task given a date offer with a repeat ("Sat, May 14, every year?") asks once Set Date is tapped, one line at a time.
- **Kept until answered**, on the task, saved (a flag like `offeredDate`), whatever else is added meanwhile. Copies don't take it.
- **Unanswered:** the task stays where it is until its date, and later dates come back by the kind's default.
- **Show Always:** the line goes and the task stays.

**The move.** Picking 1 Week Before or 1 Month Before saves the choice. If the week it now comes back in is after the task's week, the task moves there: added to that week's card of its name as the user's own (as a One-Time date's week does, `moveToItsDatesWeek`), and here its row slides quickly toward the trailing edge and closes up, about a third of a second. No pop-up and no countdown: the user chose it. Reduce Motion: the row fades. Where that week has no card of its name (a Just this week card), it stays and carries over until its date. If the week is this one or gone by, it stays and only the line goes.

**In the calendar.** The Repeat menu gets a "Hide Until" section under the repeats, for Every Month and Every Year, with the task's choice checked (the kind's default while none is saved): changing it there moves the task the same way once Set is tapped. The closed menu's label doesn't change, so the row still fits beside Reminder on an SE.

### Help

- Help ▸ Dates says a date can repeat on its weekday ("the 2nd Saturday of every month"), and how to type it.
- What's New waits for the user's pending wording pass.

## Tests (built test first, per the project)

- **Unit, the rule:**
  - next date for 1st–4th and last, across months and a year end;
  - February in a leap year and not;
  - a month with five Saturdays;
  - when it comes back.
- **Unit, the store:**
  - the next one is placed as a one-time and as a carry-over task;
  - a week-start change keeps it;
  - copies keep it;
  - reminders, the calendar's rings and Last Week's "back …" date;
  - an unpaid bill;
  - a saved file encodes and decodes, and one from 1.2 still decodes.
- **Unit, Hide Until:** next dates come back a week before, a month before, or at once (Show Always), for both monthly kinds and Every Year; none saved reads as the default, and a 1.2 file decodes; copies keep it; later weeks' faded next ones, Later, reminders and Last Week follow it; picking a hide option moves a task whose come-back week is later, keeps one whose week isn't, and keeps it in a Just this week card; the question is set by Smart Add, Return, both calendars and Set Date on an offer with a repeat, and not for Every 2 Weeks or One-Time.
- **Smart Add phrases** through `PhrasingCorpusTests` (today fixed), with:
  - "cut hair first saturday of every month"
  - "book club 2nd thursday of the month"
  - "last friday of each month"
  - "every 2nd friday" (still every two weeks)
  - "pay rent first week of the month" (the 1st)
  - "cut hair first week of the month" (the 7th)
  - "pay rent on the 5th first week of the month" (the 5th)
  - "Fruit of the Month box" (no repeat)
- **UI:**
  - the Repeat menu offers and keeps the weekday item;
  - the row shows "· every 2nd Sat";
  - the menu fits beside Reminder on an SE;
  - the Hide Until line after Smart Add; 1 Week Before slides the row away and the task is in its week; Show Always leaves it; the Hide Until section in the Repeat menu.

## Calls left to the builder

The new field's name and raw value, the regex structure, how the menu is built (Picker or Menu), and the closed label's exact short words within the rules above.

## My calls (Claude's, for the user to check)

- A bill said with "second / third / fourth / last week" is due at the end of that week, like anything else. Only "first week" makes a bill due on the 1st.
- "Fifth" isn't read as a repeat.
- "every first / third / fourth / last <weekday>" without month words is monthly (the builder check asked).
- "Last" is offered in the menu only when the date is its month's last such weekday.
- Every 2 Weeks gets no Hide Until; Every Month gets 1 Week Before and Show Always (1 Month Before would be nearly Show Always for it); Every Year all three.
- The question asks whenever a task newly gets Every Month or Every Year, from any of the four places, so there's one way it's set; the menu's section is for changing it later.
- Unanswered, the first one stays (it's already on the list) and later ones use the default.
- The move is the One-Time date's move, so the task arrives as the user's own in that week's card.

## The user's answers (2026-12-10)

- **The first one:** first (b), the week before its date like the later ones, with a countdown bar in the pop-up (the user's idea). Then replaced: "offer the user an option for when the monthly/annual tasks appear; instead of the countdown/'moving to' on the popup, 'hide until [1 week before][1 month before][show always]' with the reminder setting, then if they choose a 'hide until' option other than 'show always' a quick 'moving' animation", and "Can't smart add provide the same 'hide until' prompt?" The line's sketch: "smart add logic works, i think, for now." 
- **Release:** 1.3. "This will be the last update until developer account is transitioned to symonym design, and I want to get the logic right before the new year's resolution crowd gets their hands on it." A `/logic-test` of 1.3 follows the build.
