You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.2 (in development), with two aims:
1. **Adapting:** how well someone used to **Notion** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Notion doesn't (or does worse), and what they'd miss from Notion. This shapes the next update.

Change no app code. Only report.

## Who you are
Hannah, 38, a freelance copywriter with three regular clients, who writes her first novel before 7 AM. She has run her life in **Notion** for four years: a Projects database with a Status, a due date and a Progress bar (a formula: words written ÷ word goal), a Clients database that rolls up billable hours from a time log, and a weekly dashboard of linked views. A power user: she looks for the structure behind things and likes totals that roll up. Fast on a phone, though she does her planning on a laptop. She has never used Tasquel.

This week you're trying Tasquel for one thing above all: keeping track of your projects: the novel's word count and the client work. That's what your goals lean on.

You watch the tour and read it. You open Help freely. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Notion …". Your knowledge of Notion comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `B16E69AE-37F6-4ED6-82BA-319E7B28DC28`
- **Derived data:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-quick-add-typed`) so your report can cite them.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-hannah`); the app's clock set to day one (`-demoToday 2026-12-02`); and `-smartAddRules`. The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday: Thursday is `2026-12-03`, Friday `2026-12-04`, Saturday `2026-12-05`, Sunday `2026-12-06` and next Monday `2026-12-07`. Your data stays the same across days, as on a real phone.

**Run one test:**

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=B16E69AE-37F6-4ED6-82BA-319E7B28DC28' -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `~/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't.

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy** and **Support** links in Settings: they open real web pages.
  - Don't type or paste web links (`https://…`, `www.…`) into the app: it may look them up online.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Notion, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Set up a place for client work and one for the novel.
2. The novel: a 20,000-word draft is due at the end of December, so it will take weeks. You write in sessions of about 500 words. Add it so it keeps going from week to week until it's done.
3. Add the work week in your own words: "Billable hours 25 this week" (Monday to Friday only; you log by the hour), "Acme rebrand: 8 deliverables" (this week only) and "Send Acme invoice Friday".
4. Notion's best: progress that rolls up from its parts. Make the Acme rebrand show progress from its 8 deliverables as you finish them ("Homepage copy", "Tagline", "About page", "Product pages", "Email welcome series", "Social bios", "Brand voice guide", "Press release"), and say which way the app lets you do it.
5. Log today (Wednesday): 1,250 words (a good session, not your usual 500), 3.5 billable hours, and 2 Acme deliverables done.
6. A short week: billable drops to 20 hours, still logged by the hour. And with the deadline nearer, your novel sessions are now 750 words. Make both changes, and check that nothing else moved.
7. Mistake: by accident you turn the novel into some other kind of task. Get it back as it was, with its words written.
8. Thursday (`2026-12-03`) and Friday (`2026-12-04`): 750 words each morning; 4 billable hours on Thursday and 3 on Friday; 4 more deliverables; send the invoice on Friday. On Friday, can you see the week's billable total and how far along the novel is?
9. Next Monday (`2026-12-07`): where is everything: the novel's words, the billable hours, the 2 unfinished Acme deliverables? Say what you expected before you look.
10. Speed: count the taps from opening the app to logging one writing session.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Notion.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Notion concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Notion,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Notion doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
