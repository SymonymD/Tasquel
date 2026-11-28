#!/bin/bash
# Update check, 1.1.1 (14) -> 1.2: repeats the review's steps 1-4 from scratch.
#   ./update_check.sh [monday-retro|sunday-seasonal] [--no-build] [--data-only]
# 1. Data level (fast, no simulator): 1.1.1's own model + store code (old-project) compiled for
#    macOS creates weeks of use (OldMain.swift); 1.2's code (project) loads those files, checks
#    what should hold and dumps what each version shows (NewMain.swift). Diffs the two views
#    and the saved JSON field by field.
# 2. Simulator: installs 1.1.1, puts that scenario's files in its container, adds to them in
#    1.1.1's UI (ReviewUpdateSeed111, real data), copies the container (data-before), installs
#    1.2 over it, runs ReviewUpdateAfter (real data, no links), copies it again (data-after) and
#    compares.
set -u
SCEN=monday-retro; BUILD=1; SIM=1
for a in "$@"; do case "$a" in --no-build) BUILD=0;; --data-only) SIM=0;; *) SCEN="$a";; esac; done

U=928AE850-6ABC-4B7A-B9A3-7BC27AFF2B59
BID=com.symonym.Tasquel
UPD=/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update
OLD=$UPD/old-project; NEW=$UPD/project
OLDD=$UPD/old-derived; NEWD=$UPD/derived
SHOTS=$UPD/shots; D=$SHOTS/datalevel
RUN=$SHOTS/run-$SCEN; mkdir -p "$RUN"

echo "== 1. data level"
for v in old new; do
  src=$([ $v = old ] && echo $OLD || echo $NEW)/Tasquel
  { echo "import SwiftUI"; sed -n '/^enum AppInfo/,/^}/p' $src/SettingsSheet.swift; sed -n '/^enum WhatsNew/,/^}/p' $src/WhatsNew.swift
    echo 'enum Season { case x; static var current: Season { .x }; var symbol: String { "leaf" } }'
    sed -n '/^enum Thanksgiving/,/^}/p' $src/ThanksgivingTurkey.swift
    [ $v = new ] && echo 'enum SwipeRowTouch { case none, closed, open }'; } > $D/$v/Stubs.swift
done
sed 's/ || status == .ephemeral//' $NEW/Tasquel/ExpiryNotifications.swift > $D/ExpiryNotificationsMac.swift
S=$OLD/Tasquel
xcrun swiftc -O -parse-as-library -target arm64-apple-macos15 -D DEBUG -module-name Tasquel -o $D/old/olddriver \
  $S/Models.swift $S/ChecklistStore.swift $S/DemoData.swift $S/TypedDate.swift $S/ParsedTask.swift \
  $D/ExpiryNotificationsMac.swift $D/old/Stubs.swift $D/Common.swift $D/old/OldMain.swift || exit 1
S=$NEW/Tasquel
xcrun swiftc -O -parse-as-library -target arm64-apple-macos15 -D DEBUG -module-name Tasquel -o $D/new/newdriver \
  $S/Models.swift $S/ChecklistStore.swift $S/DemoData.swift $S/TypedDate.swift $S/ParsedTask.swift \
  $D/ExpiryNotificationsMac.swift $S/TaskLines.swift $S/TaskLink.swift $S/WeekOverview.swift $S/LinkNaming.swift \
  $D/new/Stubs.swift $D/Common.swift $D/new/NewMain.swift || exit 1
OUT=$D/out-$(date +%H%M%S); mkdir -p $OUT
$D/old/olddriver $OUT || exit 1
$D/new/newdriver $OUT | tee $OUT/new-run.log | grep -E "FAIL|INFO|DONE"
for s in monday-retro sunday-seasonal; do
  echo "-- $s: what 1.1.1 shows vs what 1.2 shows (Nov 26, Nov 30, Dec 8; step and day-order changes filtered out)"
  python3 -I $D/normalize.py $OUT/$s/old-view.txt > $OUT/$s/o.txt
  python3 -I $D/normalize.py $OUT/$s/new-view.txt > $OUT/$s/n.txt
  diff $OUT/$s/o.txt $OUT/$s/n.txt | grep -v "saved weeks\|preview$\|saved$" | grep "^[<>]"
  echo "-- $s: unfiltered goal steps (1.1.1 < > 1.2)"
  diff $OUT/$s/old-view.txt $OUT/$s/new-view.txt | grep "stepUsed" | sort -u | head -8
  echo "-- $s: saved files, 1.1.1's vs 1.2's first launch"
  python3 -I $D/compare_json.py $OUT/$s/before $OUT/$s/after-nov26
done
rm -f ~/Library/Preferences/TasquelUpdate-*.plist  # the drivers' scratch defaults
[ $SIM = 1 ] || exit 0

echo "== 2. simulator ($SCEN)"
if [ $BUILD = 1 ]; then
  (cd $OLD && xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination "id=$U" -derivedDataPath $OLDD build-for-testing > $RUN/old-build.log 2>&1) || { echo "old build failed"; exit 1; }
  (cd $NEW && xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination "id=$U" -derivedDataPath $NEWD build-for-testing > $RUN/new-build.log 2>&1) || { echo "new build failed"; exit 1; }
fi
OLDRUN=$(ls $OLDD/Build/Products/*.xctestrun | head -1); NEWRUN=$(ls $NEWD/Build/Products/*.xctestrun | head -1)
xcrun simctl boot $U 2>/dev/null
xcrun simctl uninstall $U $BID 2>/dev/null
xcrun simctl install $U $OLDD/Build/Products/Debug-iphonesimulator/Tasquel.app || exit 1
xcrun simctl launch $U $BID > /dev/null; sleep 6; xcrun simctl terminate $U $BID
C=$(xcrun simctl get_app_container $U $BID data)
cp $D/out-*/$SCEN/before/checklist.json $D/out-*/$SCEN/before/settings.json "$C/Documents/" 2>/dev/null
cp $OUT/$SCEN/before/checklist.json $OUT/$SCEN/before/settings.json "$C/Documents/"
mkdir -p $RUN/shots-before $RUN/shots-after
TEST_RUNNER_SHOT_DIR=$RUN/shots-before caffeinate -dims xcodebuild test-without-building -xctestrun "$OLDRUN" -destination "id=$U" \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 400 \
  -only-testing:TasquelUITests/ReviewUpdateSeed111/testSeedAndRecordBefore > $RUN/old-test.log 2>&1
grep -E "Test Case|error:" $RUN/old-test.log
xcrun simctl terminate $U $BID 2>/dev/null
rm -rf $RUN/data-before.prev; [ -d $RUN/data-before ] && mv $RUN/data-before $RUN/data-before.prev
C=$(xcrun simctl get_app_container $U $BID data)  # a reinstall moves the container
cp -R "$C" $RUN/data-before
echo "-- installing 1.2 over 1.1.1"
xcrun simctl install $U $NEWD/Build/Products/Debug-iphonesimulator/Tasquel.app || exit 1
for t in test1_FirstLaunchAfterUpdateKeepsEverything test2_RelaunchTwice test3_OldDaysFiveGoalKeepsItsStep test4_EditThenRelaunch; do
  TEST_RUNNER_SHOT_DIR=$RUN/shots-after caffeinate -dims xcodebuild test-without-building -xctestrun "$NEWRUN" -destination "id=$U" \
    -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 400 \
    -only-testing:TasquelUITests/ReviewUpdateAfter/$t > $RUN/new-$t.log 2>&1
  grep -E "Test Case.*(passed|failed)|error:" $RUN/new-$t.log
  C=$(xcrun simctl get_app_container $U $BID data)
  if [ $t = test2_RelaunchTwice ]; then rm -rf $RUN/data-after-noedit; cp -R "$C" $RUN/data-after-noedit; fi
done
xcrun simctl terminate $U $BID 2>/dev/null
rm -rf $RUN/data-after.prev; [ -d $RUN/data-after ] && mv $RUN/data-after $RUN/data-after.prev
C=$(xcrun simctl get_app_container $U $BID data)
cp -R "$C" $RUN/data-after
echo "-- container: 1.1.1's files vs 1.2's after launches only (no edit)"
python3 -I $D/compare_json.py $RUN/data-before/Documents $RUN/data-after-noedit/Documents
echo "-- container: 1.1.1's files vs 1.2's after an edit"
python3 -I $D/compare_json.py $RUN/data-before/Documents $RUN/data-after/Documents
echo "-- UserDefaults"
plutil -p "$RUN/data-before/Library/Preferences/$BID.plist" > $RUN/defaults-before.txt
plutil -p "$RUN/data-after/Library/Preferences/$BID.plist" > $RUN/defaults-after.txt
diff $RUN/defaults-before.txt $RUN/defaults-after.txt
# The brief's names for the two snapshots.
rm -rf $SHOTS/data-before $SHOTS/data-after
cp -R $RUN/data-before $SHOTS/data-before; cp -R $RUN/data-after $SHOTS/data-after
