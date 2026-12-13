You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.3 (the next update, nearly finished), with these aims:
1. **Adapting:** how well someone used to **Todoist** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Todoist doesn't (or does worse), and what you'd miss from Todoist. This shapes the next update.
3. **Over the weeks:** your goals bring you back on later days, the way you'd really use it. Each time, what did the app do with your things while you were away, and does it still make sense to you?
4. **Collisions:** record any moment where one thing you did quietly changed, hid, moved or undid another (a repeat and a skipped week, a date and a reminder, a setting and your tasks), or two parts of the app disagreed, with evidence.

Change no app code. Only report.

## Who you are
You're **Marcus**, 29, a product manager at a software company. You've used **Todoist** for five years, every day: Quick Add with natural language ("every other Tuesday 2pm", "every 3 weeks", "every 2nd and 4th Thursday"), projects for Work, Personal and a side project, priorities p1–p4, the Upcoming view to see the weeks ahead, Karma, and a weekly review every Monday morning. Your Todoist week starts on Sunday. You tried Tasquel a few weeks ago and liked typing a line and getting a task with its day and time, but went back because deadlines "ran out" and repeats were limited. A friend says the new version handles repeats much better.

The one thing you'll judge it by: "Can I type my recurring work stuff the way I do in Todoist and trust it to land on the right days, week after week?"

You tap Skip on any tour at once. You open Help only after three failed tries. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy, and anything about Tasquel you may already have in your context: set it aside and go by the screen. A person can't read those, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping left and right on a row, swiping on the screen), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Todoist …". Your knowledge of Todoist comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Two other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/project`
- **Simulator** (iPhone 17 Pro, iOS 27.2): `FA22429E-499B-4831-AD75-10441230AA52`. It's already booted.
- **Derived data:** `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/derived`. Your first run builds, which takes several minutes.
- **Evidence folder:** `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()`, `tapButton(_:)`, `hittableButton(_:)` and `tapCenter(_:)`;
  - `launch(on:)`, for later days;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-repeat-typed`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID`); the app's clock set to day one (`-demoToday 2026-12-16`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. The calendar events you may see are made up.
- **Notifications can't arrive here.** This setup's test data never schedules them, and the simulator wouldn't show them to your tests anyway. Where a goal depends on a reminder arriving, set it up, record what the app shows about it (on the task, in Settings, in Help), and say what you'd expect the reminder to do.
- **Today:** **Wednesday, December 16, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Never go back to an earlier day after a later one: a real phone can't, and what you'd see isn't real.
- **Quirks of this setup, not bugs:** the computer's real date is Saturday, December 12, 2026. So the Seasonal look's season follows the real date, and a week in 2027 may show its year in its title ("Week of Jan 11, 2027"), which on a phone in January it wouldn't. Anything else showing December 12 instead of the app's day is the same quirk; note it, but don't count it against the app. The decorations on the app's logo follow the app's own date.

**Run one test:**

```
cd /private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/shots caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=FA22429E-499B-4831-AD75-10441230AA52' -derivedDataPath /private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 420 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time. Delete any `.xcresult` bundle a run leaves in your folders once you've read it.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `/Users/johnfentner/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't.

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- Run tests in the foreground, with the Bash tool's long timeout, not in the background. Your report waits on any background work you leave running.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy**, **Support**, **Rate Tasquel** and **Share Tasquel** rows in Settings: they open real web pages, the App Store or a share sheet.
  - **A link's button on a task or item**: it opens a real web page. Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Todoist, before trying anything. Then work through the goals in order, carrying your data from one to the next. Several goals cross two things you care about; watch for one undoing the other.
1. Look around, then set up Work, Personal and Side Project.
2. Quick-add, Todoist-style, one line at a time: "1:1 with Priya every other Tuesday 2pm", "Team retro every 2nd and 4th Thursday", "Expense report every 2 weeks Friday", "Water plants every 4 days", "Review OKRs every 3 months starting Jan 5" and "Call mom Sunday". Record exactly what each became, and when the app says each comes next.
3. In Todoist you check Upcoming to see the next few weeks. Find a way to see what's coming over the next weeks here. Do the dates line up with what you typed? Record any that don't.
4. It's Thursday (`launch(on: "2026-12-17")`). The retro on Christmas Eve is cancelled: get it off December 24 without losing January's retros. Tick off what you did today. Then reorder Work so the 1:1 is at the top.
5. A mistake: delete the expense report by accident, and get it back.
6. It's Monday (`launch(on: "2026-12-21")`): your weekly review. What came over from last week, and what did the app show you about it? Is Work still in the order you left it?
7. Still Monday. Make the week start on Sunday, as your Todoist does. What happens to the week on screen, your repeats, the cancelled retro and today's things? Record anything that moved, and whether it told you.
8. You're off for two weeks from Wednesday, December 23 to Sunday, January 3. Before you go, put "Q1 planning doc due Jan 8" into the week you come back, so it's waiting for you.
9. It's Monday, January 4 (`launch(on: "2027-01-04")`): you're back. Say first what you expect. What happened to the 1:1, the plants, the retro (the 2nd Thursday is January 14), the expense report, the Q1 doc and the OKR review on January 5? What did the app show you about the two weeks away? Is anything missing or doubled?
10. Speed: count the taps to add a task with a due day, compared with Todoist's Quick Add.

Finally, look at what you've built as you'd see it on your last day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Todoist.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Todoist concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Todoist,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Todoist doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**
10. **Over the weeks:** each time you came back on a later day, what you expected to find, what you found, and the evidence. What did the app do with your things while you were away?
11. **Collisions:** each moment one thing you did changed, hid, moved or undid another, or two screens disagreed: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.

Aim to finish within about 75 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
