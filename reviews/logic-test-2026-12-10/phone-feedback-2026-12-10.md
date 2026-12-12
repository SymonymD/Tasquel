# Phone feedback, 2026-12-10 evening (after the late logic test's fixes)
User's answers (AskUserQuestion, 20:45): every N days = REPEAT (new kind: every N days/weeks/months);
Just this week = REMOVE switch, existing set cards still end on schedule; soccer = DOTS TO TICK, no editor.
Stated defaults (no objection): 
A Hide Until = iOS alert, no Cancel, 1 Week Before / 1 Month Before (yearly) / Don't Hide; line buttons go; asks again next open; "Show Always" -> "Don't Hide" everywhere. Decision 7 moot.
B No Set Date: found dates set at once (Set Date's rules); saved offers set at next launch if not gone by, else dropped. Run phrasing corpus for misreads.
C Hide Until slide: wind-up left then off right (anticipation).
D Card's edit button closes a task's open editing: goal editor = Cancel, typed amount dropped.
E "monthly" with no day starts a month on (user's report = yes).
F every N days/weeks/months repeats; never a goal.
G Remove Just this week switch (Add Category toggle + card chip/note); set cards still end.
H Days task: planned-day dots outlined, tap fills/empties, no editor on add, "Tue, Thu · 4:30 PM".
Still pending from before: decision 11 (scouts 2nd & 4th monday), iPad 4-col spike, review folder in repo.
Memory: APP TESTING card saved (parent memory).

## Progress
- E done (monthly a month on), F done in model/Smart Add/calendar menu (everyDays/everyMonths, number in dateRepeatWeek). Tests: PhoneFeedbackEveryNTests (12). Updated SmartAddDatePhraseTests (monthly a month on; every 3/10 days repeat).
- B done: takeTypedDate (ParsedTask), finishSmartAdd + harness set typed date at once; setSavedOffers at load; offer line removed from row; TypedDate.monthThenDay ('test 2 january 9'). Tests PhoneFeedbackDatesTests (5); 7 old tests updated (Conflicts offeredDateStays, HideUntil typedRepeatAsksAtOnce, LogicTest12 #4, NewTaskDatesStay x2, PhrasingTestFix x3). Suite 945 green.
- A (alert in ContentView, hideUntilQuestion, hideUntilRows), C (easeInBack 0.45), D (edit mode closes editor), G (switch/chip gone, Help), H (isDaysTask, toggleGoalDay, row) coded; What's New 'Repeats Your Way'. UI tests rewritten: MonthlyWeekdayUITests, ThisWeekOnlyUITests, ReviewFixesUITests#4; new PhoneFeedbackUITests.
- Night of 2026-12-10 (finished): phrasing corpus (110 + 27 extra lines, /Volumes/T7/Scratch/tools/phrases.json) found 4 misreads, fixed (monthThenDay reads "room 12 dec 20"; "b4"/"before"/"around" and empty brackets leave the name; PhoneFeedbackDateWordsTests). Days task: Smart Add's note says "· repeating · Tue, Thu · 4:30 PM"; its mark's VoiceOver value "Tuesday, Thursday, 4:30 PM" (Weekday.list short:). Hide Until slide checked on a recording: the add note now hides in place as the row slides (hidesAddNote EnvironmentAction in CategoryCard), rows close up once. Old UI tests updated for no Set Date (SmartAdd x3, ConflictsStudy testDatesTypedInARowAreSet, Promo, Screenshot). CLAUDE.md updated for A–H, E, F.
- Unit 954 + 1 known issue. UI on iOS 26.3: 20/20 for the touched classes. Phone build installed 22:11, phone locked: stack check NOT done.
