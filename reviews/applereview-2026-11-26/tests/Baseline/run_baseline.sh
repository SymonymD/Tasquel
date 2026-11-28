#!/bin/bash
# Re-runs the 2026-11-15 review's iPhone UI tests (and its corrected Nov 10 regression tests) on 1.2.
B="/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Baseline"
SIM=C4D2BDCB-C0BC-4ADE-BD32-64AF959E8F9F
cd "$B/project" || exit 1
COMMON=(-project Tasquel.xcodeproj -scheme Tasquel -destination "id=$SIM" -derivedDataPath "$B/derived"
        -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 240)
echo "== build-for-testing $(date +%H:%M)"
xcodebuild "${COMMON[@]}" build-for-testing > "$B/shots/build.log" 2>&1
echo "build exit $?"
grep -E "error:" "$B/shots/build.log" | sort -u | head -20
echo "== UI tests $(date +%H:%M)"
ONLY=()
for c in $(grep -h "^final class Review[A-Za-z]*Tests\?[A-Za-z]*:" "$B/project/TasquelUITests"/Review*.swift | sed -E 's/final class ([A-Za-z]+).*/\1/' | sort -u); do ONLY+=(-only-testing:TasquelUITests/$c); done
echo "${#ONLY[@]} classes"
xcodebuild "${COMMON[@]}" "${ONLY[@]}" test-without-building > "$B/shots/ui.log" 2>&1
grep -E "Test Case .*(passed|failed)|Executed [0-9]+ tests" "$B/shots/ui.log" | sed 's/^Test Case //' | tail -150
echo "== done $(date +%H:%M)"
