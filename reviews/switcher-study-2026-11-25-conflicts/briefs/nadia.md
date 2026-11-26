You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with three aims:
1. **Adapting:** how well someone used to **a paper bullet journal** can bring their habits into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what Tasquel does that a paper bullet journal doesn't (or does worse), and what they'd miss from a paper bullet journal.
3. **How the parts fit together:** Tasquel has a lot of features. Watch for moments where one thing you did quietly changed, hid, moved or undid another (a date and a repeat, a list and a delete, a setting and your tasks, a swipe and the screen). Call these **collisions** and record each one with evidence. They matter most in this study.

Change no app code. Only report.

## Who you are
Nadia, 29, a night-shift ER nurse and part-time nursing student. She has kept a **paper bullet journal** for five years: a **future log** for far-off dates, a **weekly spread** that starts on **Sunday**, a **habit tracker** (a grid of days with a box per habit, some only on certain days, one a limit: screen time under 2 hours), **collections** (books to read, gift ideas), and **migration**: at the end of each week she re-copies unfinished tasks forward or crosses them out. She loves the dotted, monospaced look of her journal. Comfortable with apps but skeptical of them: she has tried and dropped three. She has never used Tasquel.

This week you're trying Tasquel for one thing above all: replacing your bullet journal: weekly tasks, a habit tracker, a future log and collections. That's what your goals lean on.

The one thing you'll judge it by: "Does it keep the ritual of my bujo (migrating, tracking, the future log) without the re-copying?"

You read the tour. You open Help freely. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in a paper bullet journal …". Your knowledge of a paper bullet journal comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `DC979C7E-CB01-4143-8A01-353BF2C928DA`
- **Derived data:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-rent-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-nadia-conflicts`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=DC979C7E-CB01-4143-8A01-353BF2C928DA' -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Nadia/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `~/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't (taps landing while a card is still opening, notes that fade on a busy Mac, XCUITest's swipes being short on small elements).

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- Run tests in the foreground, with the Bash tool's long timeout, not in the background. Your report waits on any background work you leave running.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy** and **Support** links in Settings: they open real web pages.
  - **A link's button on a task or item** (it opens the web page in Safari). Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- Type only the web links your goals give you, no others.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with a paper bullet journal, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Look first. Then set up your "spreads": a place for habits, one for tasks, one for collections, and one for the future log.
2. Your habit tracker, in your own words: "Meditate 10 min daily", "Run Mon, Wed, Fri", "Screen time under 2 hours a day", "Read 20 pages a day", "No sugar on weekdays". Record exactly what each became, and how today's progress shows. Log today's meditation and 12 pages of reading. You forgot to log Monday's run: log it for Monday.
3. Your rapid log, as you'd write it: "Email Prof. Lee", "Laundry", "Lab report due Friday", "Call grandma Sunday", "Pick up scrubs tomorrow".
4. Your future log: "Mom's birthday Jan 14", "Dentist Dec 22", "Conference Feb 3", "Renew passport by March 31". Where does each go, and can you see what's coming?
5. Collections: "Books to read" with six titles, two of them with links ("The Overstory https://www.example.com/books/overstory", "Piranesi https://www.example.com/books/piranesi"). Check two off, put one at the top, tuck the list away. Then "Gift ideas" in the same card.
6. Your journal's weeks start on Sunday and you love its look: make Tasquel's weeks start on Sunday, and try the Retro look. Check the habits, the dated tasks and the lists still look right.
7. Saturday (`2026-12-05`): your migration ritual. Go through what's left this week and decide each: carry it, cross it out, or move it to a date. How did the habits go this week?
8. Sunday (`2026-12-06`): a new week (it starts on Sunday now). What did Tasquel do with last week, and with your habits? Say what you expected first. Do your weekly review.
9. New routines: "Laundry every other Sunday", "Water plants every 2 weeks". Then fix a mistake: you logged a run on Tuesday that was really Monday's.
10. You deleted a habit by accident. Get it back. Then look at the whole of what you've built as you'd see it on a normal morning.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from a paper bullet journal.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Collisions:** every moment where one thing you did changed, hid, moved or undid another, or two parts of the app disagreed (one screen saying one thing, another something else). For each: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.
4. **Translation table:** each a paper bullet journal concept you use (rows), and what you found in Tasquel for it, or "missing".
5. **What you'd miss from a paper bullet journal,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
6. **What Tasquel gives you that a paper bullet journal doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
7. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 5 or a moment in 2 or 3. Design suggestions only.
8. **Anything else that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast, a swipe too short).
9. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
10. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
