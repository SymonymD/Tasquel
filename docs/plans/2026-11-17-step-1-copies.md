# 1.2 step 1: one rule for copies across weeks

Written 2026-11-17 while the user was at work ("Start the cleanup"). Design first, then tests of today's behavior, then the change. Part of `2026-11-17-release-1.2.md`.

## Today

Each week keeps its own copies of the cards and tasks. A copy remembers the task it was made from: `carriedFrom` for a carry-over copy, `repeatsFrom` for a repeating one. No code sets both, so a task has at most one source. Seven places answer "does this week already have this task?", and they answer it four different ways:

| Where | Counts as already there |
|---|---|
| `syncCarryOverTasks`, adding | a task linked to it or to its source, in any card; or any task of its exact title in its card |
| `syncRecurringTasks`, adding | a task linked to it or to its source, in any card (no title) |
| `syncRecurringTasks`, adding a missing card | nothing is checked |
| `bringIntoCurrentWeek` | a copy of a copy, any number of weeks on (`copyChecker`); or any task of its exact title in its card |
| both syncs, adopting old unlinked copies | exact title and mode, untouched, in the card |
| `extendedDismissals`, `copyChecker`/`undismissCopies`, `expiryReminders` | each walks the links on its own (all weeks, the weeks after, or up to the first task) |

What that does today (probe tests, 2026-11-17):
- **"Gym" Monday and "Gym" Wednesday** as carry-overs (the plan the duplicate mark allows): if next week was saved before Wednesday's was added, Wednesday's never reaches next week. Monday's copy has the same title.
- **A repeating "Gym" typed into next week first,** then added this week: next week ends up with two repeating "Gym"s.
- **A one-time "Call mom" typed into next week** blocks this week's carry-over "Call mom" from carrying. If it's not done next week, it's gone.
- **Bringing back a task from a card renamed since** re-adds a card under the old name, next to the renamed one.
- **Bringing back a list as Repeating** when this week has a one-time list of that name says "Already in this week", and nothing repeats.

Category renames reach this week and every later week, so a saved later week never has a card under another name than this week. Only past weeks keep old names, so the renamed-card question is only the bring-back's.

## The rule

**A task's line:** a task, the task it was copied from, that one's source, and so on, back to the first. Two tasks are in one line when they go back to the same first task.

**A week already has a task when:**
1. one of its tasks is in the task's line, in any card. This covers a copy of a copy weeks on, renamed or edited or not, and a copy linked to the source's own source; or
2. otherwise, the task's card there has a task with **the same name** (capitals and extra spaces aside, as the Duplicate mark compares), **the same day**, and **the mode it would arrive with**, that **isn't a copy of another task** of the week it comes from.

Rule 2 keeps a task that was typed again by hand from coming twice. The day and mode are what make it safe:
- the day keeps "Gym" Monday and "Gym" Wednesday two tasks, as the Duplicate mark already does;
- the mode means the task that's there does what the copy would have done. A one-time task by hand never stops a carry-over or a repeating task, which used to vanish the week after;
- "not another task's copy" means a second "Gym" in a card gets a copy of its own (found in review).

**A task's card in another week:** the card of the same name; if there's none, the card holding a copy of one of its card's tasks, which is the card it was renamed to; if neither, there's no card.

## What uses it

New `TaskLines.swift`:
- `TaskLines`: each task's source and its line. It's worked out only when first asked, oldest week first.
- `WeekCopies`: sync's fast path, a copy linked straight to its source. In the usual case the lines are never worked out.
- `Week.copy(of:comingAs:card:from:lines:)`: the rule.
- `Week.cardIndex`: the card rule.
- `ChecklistTask.copiedFrom` and `isNamesake`.

- **Sync** (`syncTasks`, replacing `syncCarryOverTasks` and `syncRecurringTasks`, with the same callers and flags). For each card of the week before, it finds the card by the card rule, then does four passes:
  1. **Adopt** an untouched unlinked task matched by rule 2. These are copies made before copies remembered their source; a carry-over must also have nothing checked.
  2. **Follow or remove** untouched copies. The source is the copy's own source in the week before, else that week's task in its line, in the card.
  3. **Add** what's missing by the rule. Dismissals stay as they were.
  4. **Order** like the week before.

  All copies are followed or removed before any are added, for both modes. Before, a task whose mode changed counted for one mode just before the other mode removed it.

  **A copy that won't follow** stays as the user's own when its task now comes in another mode than the copy came in (its link says which): one the user changed, or started (checked, items checked, repeating progress). It's unlinked and marked `isUserEdited`, and the task comes in its new mode beside it. Without that, rule 1 would count the copy as the task, and a task made Repeating would stop repeating after it. The old code did this for some of these cases by accident, because a repeating add looked only at `repeatsFrom` links.

  **A copy linked past its source** (the week in between was saved later) follows the source week's task in its line, in its own mode first. 1.1.1 could leave a week holding a checked carry-over copy and a repeating copy of one task.
- **A missing card added to a later week** comes with only the repeating tasks that the week doesn't already have.
- **`bringIntoCurrentWeek`:** the same rule finds what's already here; the card rule finds the card.
- **`extendedDismissals`, `copyChecker` / `undismissCopies`, `expiryReminders`:** all use `TaskLines`. Reminder IDs stay the same, since a reminder's line is still its first task.
- **Left as they are, for different questions:**
  - `taskAndUntouchedCopies` (fold, pin) asks *who follows* a task: only untouched copies, week by week, which matches sync's following;
  - `reuseIDs` asks which preview task was which;
  - `deleteTask` / `deleteCategory` record dismissals.

  They read the source through `copiedFrom`.

## What changes for the user

Everything else stays the same. These are deliberate, each with a test:
1. "Gym" Monday and "Gym" Wednesday both carry into a saved next week.
2. A repeating task typed into next week first isn't added a second time.
3. A task typed by hand in another mode (a one-time "Call mom") no longer stops a carry-over or repeating copy. Both show, marked Duplicate. Names now compare as the Duplicate mark does: "call  Mom" is "Call mom".
4. Bringing back into a renamed card goes into that card ("Errands" renamed "Shopping": into Shopping), instead of re-adding Errands.
5. Bringing back as Repeating, when this week has a one-time task of that name, adds the repeating one (marked Duplicate) instead of "Already in this week".

6. A copy you changed or started next week, whose task you then switch from Repeating to Carry Over, stays as yours, and the carry-over comes beside it. Before, it blocked the carry-over when it had the task's name, and then kept repeating.
7. Two carry-over tasks of one name and day both carry into a saved next week. Before, the second was blocked by the first's name.
8. With old or damaged data only, a card next week lacks by name is found through its tasks' copies, so nothing is added twice. It can't happen through the app: renames reach every later week.

**Decided 2026-11-18:** keep 3 and 5, with choices for the duplicates they can make: the Duplicate mark offers Keep Both or Delete This One, and bringing a task back beside one of its name in another mode asks Keep Both or Make That One <mode> (the user's idea). Was: to confirm with the user, 3 and 5. The other reading of the rule is "same name, any mode". That keeps today's "Already in this week" for 5. The cost is a repeating or carry-over task that stops for good when a one-time task of its name sits in a later week.

## Order of work

1. Characterization tests (new `CopyRuleTests.swift`) for what each place does today. Each runs against today's code, plus tests for 1–5 that fail today.
2. `TaskLines`; switch `expiryReminders`, `extendedDismissals` and `copyChecker` to it (no behavior change). Tests.
3. The rule and `syncTasks`. Tests.
4. `bringIntoCurrentWeek`. Tests.
5. Full unit tests, then the UI tests (parallel testing off). CLAUDE.md, Help (if any wording changes) and this plan updated.

## Done (2026-11-17, while the user was at work)

- **Tests:** `TasquelTests/CopyRuleTests.swift`, 31 tests. 16 pin down today's behavior; all of them pass on the old code (run against a checkout of 11ed923) and on the new. 10 are the "Changed:" ones, which fail on the old code and pass on the new. 5 test `TaskLines` itself. All 354 unit tests pass.
- **Your real data:** the phone backup of 2026-11-16 was loaded into the old and the new code, on this Mac only. It was checked today, then a week on, then three weeks on:
  - every saved week;
  - weeks −2 to +10 as viewed;
  - 12 previews, the reminders and the calendar marks.

  The output was identical: 3,289 lines, with about 1,700 carried and 1,300 repeating copies among them. It was run again after the review fixes, with the same result.
- **Speed** (a year of data, 3,000 tasks, Release build, simulator):

  | | Before | After |
  |---|---|---|
  | Week change there and back | 2.2 ms | 1.9 ms |
  | Preview of a new later week | 0.41 ms | 0.20 ms |
  | Reminders | 0.68 ms | 0.13 ms |

  A first version that built the lines on every call was 4× slower. It's now lazy, with a fast path for copies linked straight to their source. The probes are in `SYMONYM/Tasquel/dev-tools/step1-perf/`, outside the repo.
- **Review:** a reviewer agent read the diff against the old code. It found:
  - a changed copy blocking a task's new mode (fixed: rule 6 above);
  - a second same-named task matching the first one's copy (fixed: rule 2's last clause);
  - a mode-blind fallback (fixed);
  - legacy-only adoption differences (data from before Oct 19, when copies weren't linked yet).

  Each fix has a test.
- **Help:** "Can I bring back a task from a past week?" now says "or the card it was renamed to".
- **Also found, for step 2 (from reading the code, not measured):** `syncSavedWeek` passes `&weeks[wi]` to sync. Writing through it should run `weeks`' `didSet`, which empties `previewCache` on every visit even when nothing changed, so the previews beside the week would be rebuilt each time. It's left alone here: the previews also depend on the day, which a fix would have to keep.
- **Not done yet:** the phone install (the phone wasn't reachable) and the commit (the user's call).
