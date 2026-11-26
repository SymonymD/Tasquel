# Sleep Quality on the Day Dots: A Look

**Status:** a look only (2026-11-25, rewritten the same evening). Nothing built. A 1.3 candidate, beside Apple Health (`2026-11-23-healthkit-goals.md`).
**Asked by the user, 2026-11-25:** "I'd like to look at using day dots for sleep tracking, probably for 1.3." Then, on the first look (hours a night): "The sleep on day dots would be a gauge of sleep quality, not duration. My own sleep data will give me an estimate of how well I slept, and in many cases it says "good" and I'll be exhausted all day. Eventually I'd like to be able to compare my subjective score to the data's estimate."

## The short version

Every day, rate how you slept: how rested you feel, on five steps. Each night is a dot, filled by its rating. Later, the data's estimate goes beside your rating for the same night, and the week says how often the two agree.

It isn't an hours goal: the watch already counts hours. What matters here is the gap between "good" on the watch and exhausted all day. ("Sleep 8 hours a night" stays an ordinary Day goal of time, which works now.)

## Defaults (change any)

1. **A rating, not an amount:** five steps with words: **Exhausted, Tired, OK, Rested, Great** (1–5). A 1–10 scale is finer than people tell apart from day to day, and five words are one tap.
2. **A night belongs to the morning it ends on:** today's dot is last night. Rate it any time that day, and change it until the day is over. Being exhausted all day often shows only by the afternoon, so the rating isn't a first-thing-in-the-morning chore. Earlier days of the week: tap their dot.
3. **Rating:** a tap on a dot (today's, or a day gone by) shows the five steps in place of − and +, as a picked day does now. A tap on a step saves it. No typing. A tap on the same step again clears it.
4. **The dots:** each filled by its rating (a fifth per step), the step's first letter inside. The line under them says it in words: "Last night: Tired". Retro: the step's digit in a square.
5. **A goal or a log:** a Day goal of a new kind, **Rating**. With no aim (the default) it's a log: no checkbox, no "met", just the week's dots. An aim is optional: "Rested or better on 5 nights" (a step and a number of days), counted like a Day goal's days.
6. **Smart Add:** "rate my sleep", "sleep quality", "how did I sleep", "how rested" make one: Rating, Every Day, Repeating.
7. **Closed card:** "Tired last night". **Last Week:** "Sleep · mostly OK · Rested or better 3 of 7". The middle step stands in for an average, since a rating's average ("3.1") means little.

## The data's estimate, and the comparison

**Apple's Sleep Score can't be read by apps.** watchOS 26 gives each night a score out of 100 and a word, but HealthKit has no API for it: an Apple engineer said so on the developer forums, suggesting Feedback to the HealthKit team ([thread](https://developer.apple.com/forums/thread/800403); undated, so check again when 1.3 starts). Other trackers keep their scores in their own apps. Health has their raw sleep at most.

So, in steps:

1. **First version, typed:** turned on in the goal's editor ("Compare with: the data"). A second row of the same five steps, "The data said:", one tap a day. A watch's own words or score go to the nearest step. Off by default, since it doubles the taps.
2. **With Health (the Health plan):** the night's sleep from Sleep Analysis, read only, beside the rating: "6h 50m asleep · woke 3 times". It isn't a score, but it's what the scores are made of, and it costs no taps. If Apple opens the Sleep Score to apps, it fills "The data said" by itself.
3. **The comparison:**
   - **Each night:** your step fills the dot, and the data's is a small mark on its ring. Two or more steps apart, the dot gets an orange edge.
   - **The line under the dots:** "Felt worse than the data on 3 nights".
   - **Last Week:** "You and the data agreed on 4 of 7 nights; you felt worse on 3". Agreeing means the same step or one apart.
   - **Later than 1.3:** a month at a glance, for seeing whether "good" nights and tired days line up over time.

## How it fits what's there

- A Rating goal is a Day goal whose day's amount is **set, not added**: `goalDayProgress[weekday]` holds the step (1–5), `goalUnitKind` is `.rating` (a new kind), and an aim is `goalTarget` (the step) with `goalDays`. The data's steps are `goalDataRatings` (seven, Sunday first, like `goalDayProgress`).
- The dots, the picked day, the days of the first week (`goalOpenWeekdays`), copies starting each week empty, Last Week's Goals: all as Day goals have them.
- VoiceOver: "Monday, Tired; the data said Rested".

## What it takes

| Part | Size |
|---|---|
| The Rating kind: a day's step set, not added; the dots; its words; Retro | medium |
| A tap on a dot shows the five steps (for ratings; others keep − and +) | small |
| Smart Add's words | small |
| An optional aim (days at a step or better), Last Week, the drop-down | small |
| Compare: the data's step per night, the mark, the agreement lines | small to medium |
| With Health: Sleep Analysis's night beside it | about a day on top of the Health plan's 3–5 |

Without Health, about 2–3 days with tests and Help.

## Others it fits

The Rating kind isn't only for sleep. Five steps a day, as dots, is how people track:
- **mood or energy**;
- **pain or a symptom**, kept for a doctor's visit: migraines, a bad back, allergies;
- **focus**, or how a practice session went.

So it's built as a general Rating kind, with sleep the first use and the only one with "Compare with the data".

## Not in it

- Hours slept as the goal (the first look).
- Bedtime ("in bed by 11"): a time of day, a different kind of goal.
- Naps.
- Why a night went badly (caffeine, a late screen, alcohol): tags on a night would be the next step for "why am I exhausted?", later.
