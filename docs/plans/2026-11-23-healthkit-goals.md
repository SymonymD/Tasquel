# Apple Health and Goals: A Look

**Status:** A look only (2026-11-23). Nothing built. Not for 1.2 (freeze Nov 30). A 1.3 candidate.
**Asked by the user, 2026-11-23:** "how apple healthkit integration would look. it might help inform how we approach goals without it, as well as make later integration easier."
**Who asked for it before:** two of six testers in the goals study (2026-11-22), Rosa and Dev (Streaks), as "Health / Strava import", each calling it nice to have. Dev wanted runs and water. The study put it under big infrastructure.

## The short version

- **One source per goal.** A goal is counted by you (+, −, a typed amount: as now), or **from Health**: its bar fills with what Health has for that week, and + and − are hidden. Never both, so nothing is counted twice: a run you log in Health and also tap + for.
- **Read only.** Tasquel never writes to Health. Tapping + to make a fake workout or mindful session would put made-up data in someone's health record.
- **Goals without Health don't need to change.** The rule above means Health is added beside today's goals, not under them. The few things worth doing earlier are small (below).
- **Size:** about 3–5 days for five sources, with tests, Help and review notes. Plus the privacy policy, which has to change anyway for 1.2.

## What Health has that fits a weekly goal

| Tasquel goal | Health source | Example words |
|---|---|---|
| Time | Workouts of a kind (running, walking, cycling, swimming, yoga, strength, HIIT, hiking, any), their minutes | "Yoga 1h 30m a week", "Jog 3hrs this week" |
| Time | Exercise minutes (the Watch's green ring) | "Exercise 150 min a week" |
| Time | Mindful minutes | "Meditate 10 min daily" |
| Quantity | Workouts of a kind, how many | "Gym 3x a week", "Swim Mondays and Thursdays" |
| Quantity | Steps | "Walk 70,000 steps a week" |
| Custom (km, mi) | Distance: walking + running, cycling, swimming | "Run 20 km a week" |
| Custom (glasses, cups, oz, ml) | Water | "Drink 8 glasses of water a day" |
| Time | Sleep (later: a night's hours don't add up into a week the way people think of it) | "Sleep 8 hours a night" |

Start with the first five rows. Water needs a glass size (8 fl oz / 237 ml, changeable), and sleep needs its own thinking.

## How it would look

**In the goal editor.** One more row under Days: **Count From Health: Off ▾**. Its menu lists only the sources that fit the goal's unit: a Time goal offers workouts, exercise minutes and mindful minutes; a km goal offers distances. Picking one the first time shows Apple's Health permission sheet, asking to read that one type (asked then, never at launch, as the calendar does).

**On the goal.** The bar and count as now ("1h 10m / 3h"), with a small heart before the count, and VoiceOver saying "from Health". No + or −. Tapping the count says "Counted from Health: your running workouts this week" with a way to Health. It checks itself off when it's reached, as now.

**Smart Add.** The editor that now opens after Smart Add makes a goal (built 2026-11-23) is where it goes. When the words name an activity ("jog", "run", "yoga", "meditate", "steps", "water"), the row suggests the source: **Count From Health: Running?** One tap turns it on. It's never on without that tap.

**Updated when.** When the app opens or comes back, and when a card opens. Health has no "your data changed" signal for a closed app without an extra entitlement. That can come later, with a widget.

**Past weeks.** A week's last number is kept with the week, so Last Week's met / not met and the history stay right after the week ends, even if Health's data or the permission changes.

**Repeating goals.** The source goes with the goal into next week's copy, like its target and step.

**No access.** iOS never tells an app that reading was refused: Health just returns nothing. So with nothing found, the goal says "Nothing from Health this week" and Help explains where to check (Health ▸ Sharing ▸ Apps ▸ Tasquel). It doesn't claim access was denied.

## What it tells us about goals without Health

1. **Keep progress one number per goal per week.** With one source per goal, a goal never has to mix manual taps and Health. No list of entries is needed. If per-day counts come later (Dev's "per-day counts"), a day's Health total should be able to stand in for that day's taps.
2. **Know a few units by name.** Custom units are free text today ("km", "kilometers", "glasses"). Mapping to Health needs to know that "km", "kilometers" and "k" are one unit, and "glasses", "cups", "oz" and "ml" another. Teaching Smart Add and the editor these few spellings also helps now: one goal's "5 km" and another's "5 kilometers" would read alike. Small, and the one piece worth doing before Health.
3. **The activity stays in the name.** Smart Add already keeps "Run", "Yoga", "Meditate" as the title. A short word list (run/jog, walk, bike/cycle/ride, swim, yoga, lift/gym/strength, hike, meditate, steps, water) is all the suggestion needs. Nothing new to store now.
4. **Weeks already line up.** Health would be asked for the app's own week (the Sunday or Monday start in Settings), through the one place that already works the week out.
5. **The editor has room for one row.** Keep the Days row's layout open to a row under it.
6. **Keep the goal's numbers out of any future sync.** If Sync Across Devices comes (it's in the feature survey), numbers read from Health must stay on the device (App Review guideline 5.1.3: no health data in iCloud).

## Goals from scratch, with Health in mind

The user asked (2026-11-23): redesigned from scratch with Health in mind, what changes besides a Count From Health line, and do Target, Step and the 5 | 7 Days conflict with it?

**The short answer:** Target is fine. Step is only a way to count by hand, so a Health goal just doesn't show it. **Days is the real conflict.** Today it only divides the Target into taps for the Auto step. For Health it would have to mean "the number of days to hit a day's amount", which is a different goal.

**People mean two goals, and Tasquel stores one.** "150 minutes this week" is a weekly total. "Meditate 10 minutes a day" and "10,000 steps a day, 5 days a week" are a day's amount, on some days. Today both are kept as a weekly total: "10 min daily" is 70 minutes, stepped by 10. By hand that works, because you tap +10 each day. From Health it doesn't: one 70-minute session on Sunday would meet "10 min daily", and 70,000 steps over the week would meet "10,000 a day" with five 2,000-step days in it.

**The user's direction (2026-11-23, later that evening):** the week stays the point, so
make-up days count: "I have 49 pullups as a goal for the week, working out to 7 a day. some
days I don't feel up to it, and make up for it the next day with 2 sets of 7." Dots suit a
habit on set days ("meditate on mon, wed, fri"). Smart Add can tell "7 pull-ups a day" means
dots, "but the user would need to be able to switch it over to the 49 for the week." And
"lose the 5/7 toggle and just use 7 to make space for it."

So, from scratch:

1. **Week | Day, in the editor where Days 5 | 7 is now.** Week is the default, as today's goals are.
   - **Week:** the bar, a total for the week, made up on any day.
   - **Day:** seven dots, a day's amount on each.
   - Switching changes the Target by the days: 7 a day is 49 for the week, and back. The progress stays, since it's kept by day (below). So "7 pull-ups a day" can be Day from Smart Add and one tap from 49 for the week. The editor Smart Add now opens is where that tap is.
2. **The 5 | 7 toggle goes.** Week's Auto step is Target ÷ 7, made friendly, as for every goal without Days today.
3. **A Day goal's days are its plan.** All seven by default, or the days the words name ("Mon, Wed, Fri"), tapped on the dots in the editor.
   - Any day you do it counts, planned or not: Tuesday instead of Monday still fills Tuesday's dot.
   - It's met when as many dots are filled as days are planned. That keeps the week's give in a Day goal too.
   - "Meditate on Mon, Wed, Fri" is 3 days, planned M, W and F. "Gym 3x a week" is 3 days, none planned.
4. **Progress is kept per day, for both.**
   - + and a typed amount go to today, and − comes off today.
   - A Day goal's dot can be fixed for a day gone by.
   - A Week goal shows the sum, so switching loses nothing.
   - Health fills in the same days later.
   - This is the change underneath: the saved file's one progress number per goal becomes an amount per day. An old week's number reads as an amount with no day, so its total stays right.
5. **Units become a short list:** Count, Time, Distance (km, mi), Water (glasses, ml, oz) and Steps, plus Custom for anything else (pages, $, songs). Only listed units can come from Health. Custom is always counted by hand.
6. **The editor's rows, with Health:**
   - **Counted:** By Hand, or From Health ▸ a source.
   - **Target** and its unit.
   - **Week | Day**, and the days for Day.
   - **Step:** By Hand only.
7. **Smart Add is nearly ready.** Its rules already tell the two apart: `dailyAmount` finds a day's amount and its days ("10 min daily", "on weekdays"), and `sessionAmount` finds sessions ("3 times 45 min"). Both are then flattened into a weekly total. With Day goals, "a day" and named days make Day goals, and the rest stays Week.
8. **Still one source per goal.** Someone who forgot their watch adds the workout in Health (the Fitness app lets you), and Tasquel can say where.

**Order of work.** Day goals by hand first, then Health on top of them (about 3–4 days, less than above, since the days are already there). **Update, same night:** the user wanted goals right for 1.2, so Week | Day, the dots and per-day progress were built then (points 1–4 and 7; units and Health wait).

## Building it (when it's time)

- **The same shape as the calendar:** a `HealthProviding` protocol, a HealthKit version and a fake for tests and screenshots (`-demoHealth`, like the demo calendar). The store asks it for a week's total per source. Apple-only, isolated and optional (Android has Health Connect, with the same kinds of records).
- **Queries:** a week's cumulative sum for steps, distance and exercise minutes. Workouts of an activity type, their durations added up or counted. Mindful sessions, their lengths added up.
- **Saved file:** one optional field on a goal, its Health source. Old files read as before, like 1.2's new fields.
- **Behind one access check** (`FeatureAccess`, as the calendar), in case it becomes part of the paid version.
- **App Store:** the HealthKit capability, the reading permission text ("Tasquel reads the workouts, steps and mindful minutes you choose, to fill in your goals. They stay on your device."), the privacy policy's health section, a line in the App Store description, and review notes. Guideline 2.5.1 asks that the app show it uses Health (the heart on the goal does).
- **Tests:** the fake provider for week totals, week edges, no access and past weeks. UI tests for picking a source, the bar filling, and + going away.

## Not doing

- Writing to Health.
- Strava or other services: that's a network sign-in, and the app makes no network calls besides the link-name lookup.
- Turning Health on for a goal without a tap.
