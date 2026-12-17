# Logic test 2026-12-16: the new task field's rules (on cad118d + uncommitted work)

Focus: what changed since cad118d (notes: /mnt/project-files/notes/new-task-field-changes-2026-12-16.md; diff: changes-since-cad118d.diff).

## Features in play
- N1 Goals take no time (`takesTime`, `usedTime`); days tasks keep theirs.
- N2 The goal rule for an amount with no when (`ActionWords`: first-word verb + effort amount; `goalByWhen`).
- N3 A day gone by on a new non-Repeating task: next week's date, stays here, carries over, no pop-up; `setTaskDay` on a dated task keeps the day's date.
- N4 A list's name is a List (`namesAList`).
- N5 Weeknights / week days / weekends at a time (`weekdayWords`), days tasks set up midweek (`goalOpenWeekdays`).
- N6 The new task field: Return runs Smart Add when the rules read anything unless Checkbox is picked; the panel's Add Task adds the rules' reading (`rulesOnly`); picks last one task; the panel's plan days.
Older features they touch: type changes, mode changes, Reminder switch, snoozes, Custom… alerts, Date Reminders, Move to…, Skip, week-start switch, Last Week's goals, deadlines, bills, Hide Until, Just this week cards, relaunch.

## Invariants
The harness's 1–36 (LogicTestHarness → … → LogicTestDec14Harness; `checkToday`), unchanged. Invariant 12 already reads `usedTime` (goals take no time).

## Suspected collisions
- T1 A goal's hidden time (saved, typed or from ✨'s finishSmartAdd, which sets `timeOfDay` on any type) comes back unseen when the goal becomes a checkbox or list; its pending snooze/Custom… alert.
- T2 A days task with a time × its goal settings changed into an amount (time hidden) and back; Reminder switch, snooze and Custom… alert across the change.
- T3 Weeknights set up midweek × rollover, Sunday weeks, Skip, Last Week's Goals ("2 of 5 days").
- T4 The verb+effort rule × dates and deadlines, bills, prices and time spans, list names, a model's answer, Just this week cards.
- T5 A day gone by on a new task × a picked mode (One-Time), Hide Until, Date Reminders and alerts, a week-start change, goals (still next week with the pop-up).
- T6 One line through Return, ✨ and the panel's Add Task: do they agree?
- T7 `setTaskDay` on a dated task × Every Week, a goal, Repeating, a day gone by.
- T8 Panel plan days × weeknight words.

## Testers
| Tester | Persona | Targets |
|---|---|---|
| Marisol | teacher, CFP student, runner; Chicago, Mar 3 → Apr 18 2100 (DST Mar 14) | T1 T2 T3 T7 T8 |
| Kofi | freelance designer, bills and clients; New York, Oct 29 → Dec 5 2100 (DST Nov 7, Thanksgiving Nov 25) | T4 T5 T6 (T1 via ✨) |
