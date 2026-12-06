# Less clutter in a card (1.3)

The user, 2026-12-04: Tasquel is their external memory ("store this idea/thing I have to do somewhere where I won't forget it, and have it be easily accessible"), not a day planner. What falls short is cognitive overload when a card opens: "some massive grocery list when there are other things in the errands card", and new things landing at the bottom.

## Goals

- A card opens showing its tasks, not a wall of list items.
- What you just added is at the top, where you look first.

Not goals: a task sort setting; changing a list's items (Add Item stays at the list's bottom); changing how weeks copy tasks.

## Approaches

- **A. New tasks land on top** (picked by the user): Add Task moves to the top of the card, and a task you add goes first among the unpinned ones. Drag still moves anything anywhere. Cards keep their order today; new tasks sit above it. No new data.
- B. A Sort Tasks setting (Newest First by default, Oldest First, Manual), like Sort Cards. Needs a per-task "added on" date carried by its copies; drag only in Manual. Not picked: bigger, touches sync and copies, in a release that can't be patched for weeks.

## Design

1. **Closing a card folds its lists.** Closing a card by its arrow, Close All or pulling down folds every list in it. The fold rule is the same as tapping the chevron: it's saved, later weeks' untouched copies follow, it isn't an edit, and it keeps a delete's Undo. When the card opens again, Groceries reads "Groceries 2 of 5" and one tap opens it. Not when Edit tucks the cards away for a moment: they reopen as they were. Only lists fold; a task's sub-tasks stay shown.
2. **Add Task at the top.** The add row sits at the top of an open card, above the pinned tasks.
3. **New tasks go on top.** A task you add (typed, Smart Add, pasted lines) goes first among the unpinned ones, so pinned tasks stay above it. Pasted lines keep their own order as a block. While you're typing, new tasks stay just under the field and move into place afterwards, as they do now just above it. The Smart Add and Duplicate notes sit under the field.
4. **The same rule for tasks you bring to a card:** Move to…, Bring from Last Week, bringing a task back from a past week, and a task that went to next week because its day had passed all land on top. Copies the week makes itself (carried, repeating, synced) keep their source's order.

5. **What you're typing in grows** (the user, the same evening: "make things easier to see/read when the user's focus is on them", as an open card's text grows). While a field has the keyboard, its words are about 15% larger again: the same step a card takes when it opens (`expandedCardScale`, 1.15). That covers Add Task, Add Item, a sub-task's field and a task's or item's rename. The add row's Smart Add and type/mode buttons grow with it. It eases back when the typing ends. My calls: the step size, which fields, and the animation; Reduce Motion changes it without the ease. At accessibility sizes it's capped wherever a row would overflow the card.

Capture away from the app (the user: "if something comes to mind and I'm not using Tasquel, I'm discussing it in Claude, which is... ubiquitous") is for the 1.3 scope talk, not this doc.

## Left to the builder

- When the fold is applied, so the closing card doesn't visibly jump.
- How the add row's move and its scrolling behave with the keyboard.
- Updating Help, the tour's drawings and CLAUDE.md. The App Store screenshots are re-shot at release.
- Tests: a closed and reopened card shows its lists folded; a new task is first among the unpinned ones; pasted lines keep their order; a moved task lands on top.
