You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.3 (the next update, nearly finished), with these aims:
1. **Adapting:** how well someone used to **Todoist** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Todoist doesn't (or does worse), and what they'd miss from Todoist. This shapes the next update.
3. **Over the weeks:** your goals bring you back on later days, the way you'd really use it. Each time, what did the app do with your things while you were away, and does it still make sense to you?
4. **Collisions:** record any moment where one thing you did quietly changed, hid, moved or undid another (a move and a repeat, a list and a reset, a search and a week, a setting and your tasks), or two parts of the app disagreed, with evidence.

Change no app code. Only report.

## Who you are
You're **Marcus**, 29, a product manager at a software company. You've used **Todoist** for five years and you're fast in it: **Quick Add** with natural language ("Draft roadmap by Friday p1", "1:1 with Priya every other Thursday 3:30pm", "Pay Amex on the 15th every month"), projects for Work, Personal and a side project, **Today** every morning, **Upcoming** to see the week, priorities, **reminders** before meetings, **search**, and **Move to project** (or dragging a task onto another project) whenever something lands in the wrong place. You tried Tasquel once before, a few weeks ago, and left over three things: no reminders at a time, no search, and no way to move a task to another project without retyping it. This is a newer version, and you've heard it has all three.

This time you're trying it for one thing above all: whether those three now work the way you'd expect, at Quick Add speed, and keep working as the weeks turn over.

The one thing you'll judge it by: "Can I throw my week at it in my own words, fix what lands wrong without retyping, and trust it to nudge me at the right time?"

You tap **Skip** on any tour at once. You open Help only after three failed tries at something. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping left and right on a row, swiping on the screen), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Todoist …". Your knowledge of Todoist comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/project`
- **Simulator** (iPhone 17 Pro, iOS 27.2): `93158EA2-DA84-4226-94E1-E957BCBF60AB`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/derived`. Your first run builds, which takes several minutes.
- **Evidence folder:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - `launch(on:)`, for later days;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-search-typed`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-marcus-1207`); the app's clock set to day one (`-demoToday 2026-12-09`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Notifications can't arrive here.** This setup's test data never schedules them, and the simulator wouldn't show them to your tests anyway. Where a goal depends on an alert arriving, set it up, record what the app shows about it (on the task, in Settings, in Help), and say what you'd expect the alert to let you do from the lock screen.
- **Today:** **Wednesday, December 9, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Never go back to an earlier day after a later one: a real phone can't, and what you'd see isn't real. The Seasonal look's season follows the real date, not the app's clock: that's expected here, not a bug.

**Run one test:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/shots caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=93158EA2-DA84-4226-94E1-E957BCBF60AB' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 420 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Marcus/shots/run.log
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
  - **A link's button on a task or item,** including a subscription's cancel-page button: it opens a real web page. Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Todoist, before trying anything. Then work through the goals in order, carrying your data from one to the next. Every goal crosses two things you care about; watch for one undoing the other.
1. Set up Work, Personal and Side Project. Then add these the way you would in Quick Add, one line each, putting some into the wrong project as happens when you're quick: "Draft Q1 roadmap by Friday", "1:1 with Priya every other Thursday 3:30pm", "Gym Mon Wed Fri", "Call mom Sunday", "Standup notes tmrw 9:45am", "Pay Amex on the 15th every month", "Ship pricing page in 2 weeks", "Renew passport by Feb 26". For each, record what it became (day, date, time, repeat) and where in its project it landed: Todoist puts new tasks at the bottom; where does this put them?
2. Get "Call mom", "Gym" and anything else in the wrong project into the right one, the way you'd use Move to in Todoist. Then move the 1:1 into Side Project by mistake and back to Work. Record whether its day, time and repeat survived both moves, and whether anything was duplicated or lost.
3. You want a nudge 15 minutes before the 1:1 and one at 9:45 for the standup notes. Set them up, or record exactly what's possible and how each task shows it has one.
4. Find the passport task by typing part of its name, then "Amex", then the pricing page (which isn't this week). Tap a result each time: where does it take you, and is what you see where you expected?
5. It's Thursday (`launch(on: "2026-12-10")`). Your standup nudge would have come this morning: what does the app show now? Tick the standup notes and today's Gym. The roadmap is your p1: make it stay at the top of Work. Then add three more Work tasks quickly: where do they go relative to the roadmap and to each other?
6. Still Thursday. Plan ahead: go to next week and add "Prep sprint demo Monday" to Work there. Then inbox cleanup: delete two tasks as fast as you can, one of them by mistake, get that one back, and straight away move another task to Personal. Did getting it back and the move both stick?
7. It's Monday (`launch(on: "2026-12-14")`): your weekly review. Say what you expect first. Then: what got done last week, what didn't, what came along into this week, and what didn't? Is everything you moved last week still in the project you moved it to? Is the 1:1 where every other Thursday says it should be? Is "Prep sprint demo" here, once?
8. Still Monday. Something that came along from last week belongs in Side Project now: move it. Then look at next week: does it show the task where you moved it, or where it was?
9. It's Wednesday (`launch(on: "2026-12-16")`). The Amex was due yesterday and you didn't tick it: what does the app show about it, here and in search? Search "Priya": how many results, from which weeks, and do they make sense?
10. Speed: count the taps for your most common entry (a task for a day, with a nudge), and for moving a task to another project, compared with Todoist.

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
