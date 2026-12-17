#!/bin/bash
# Update check, 1.2 (16) -> 1.3: repeats the review's steps 1-4 from scratch.
#   ./update_check.sh [monday-retro|sunday-seasonal] [--no-build] [--data-only]
# 1. Data level (fast, no simulator): 1.2's own model + store code (old-project) compiled for
#    macOS lives weeks of use from Nov 30 (datalevel/old/OldMain.swift); 1.3's code (project)
#    loads those files (datalevel/new/NewMain.swift): CHECK/FAIL lines, what each version shows
#    on Dec 16, Dec 22, Jan 5, Jan 13, Feb 2 (viewdiff.py), the saved JSON field by field
#    (1.2's own Dec 16 launch vs 1.3's), 1.3's new things on old data, and 1.2 reading 1.3's files.
# 2. Simulator: installs 1.2, launches it once, puts that scenario's files in its container,
#    adds to them in 1.2's UI (ReviewUpdateSeed12, real data), copies the container
#    (data-before), installs 1.3 over it, runs ReviewUpdateAfter13 (real data, no links),
#    copies it again (data-after) and compares. Real data reads the real clock: the shots and
#    the after-tests expect Wed Dec 16 2026 (the data-level part pins its own clock).
set -u
SCEN=monday-retro; BUILD=1; SIM=1
for a in "$@"; do case "$a" in --no-build) BUILD=0;; --data-only) SIM=0;; *) SCEN="$a";; esac; done

U=7F9CF7B2-10AE-42D0-BD8A-025E709413FB
BID=com.symonym.Tasquel
UPD=/Volumes/T7/Scratch/applereview-2026-12-16/Update
OLD=$UPD/old-project; NEW=$UPD/project
OLDD=$UPD/old-derived; NEWD=$UPD/derived
SHOTS=$UPD/shots; D=$SHOTS/datalevel
RUN=$SHOTS/run-$SCEN; mkdir -p "$RUN"

echo "== 1. data level"
S=$OLD/Tasquel
{ echo "import SwiftUI"; sed -n '/^enum AppInfo/,/^}/p' $S/SettingsSheet.swift; sed -n '/^enum WhatsNew/,/^}/p' $S/WhatsNew.swift
  echo 'enum Season { case x; static var current: Season { .x }; var symbol: String { "leaf" } }'
  echo 'enum SwipeRowTouch { case none, closed, open }'
  sed -n '/^enum Thanksgiving/,/^}/p' $S/ThanksgivingTurkey.swift; } > $D/old/Stubs.swift
sed 's/ || status == .ephemeral//' $S/ExpiryNotifications.swift > $D/old/ExpiryNotificationsMac.swift
xcrun swiftc -O -parse-as-library -target arm64-apple-macos15 -D DEBUG -module-name Tasquel -o $D/old/olddriver \
  $S/Models.swift $S/ChecklistStore.swift $S/DemoData.swift $S/TypedDate.swift $S/ParsedTask.swift $D/old/ExpiryNotificationsMac.swift \
  $S/TaskLines.swift $S/TaskLink.swift $S/WeekOverview.swift $S/LinkNaming.swift $D/old/Stubs.swift $D/Common.swift $D/old/OldMain.swift || exit 1
S=$NEW/Tasquel
{ echo "import SwiftUI"; sed -n '/^enum AppInfo/,/^}/p' $S/SettingsSheet.swift; sed -n '/^enum WhatsNew/,/^}/p' $S/WhatsNew.swift
  echo 'enum Season { case x; static var current: Season { .x }; var symbol: String { "leaf" } }'
  sed -n '/^enum Thanksgiving/,/^}/p' $S/ThanksgivingTurkey.swift
  cat <<'SW'
enum SwipeRowTouch { case none, closed, open }
enum WeekDayStrip {
    static func ordinal(_ number: Int, locale: Locale = .current) -> String {
        let formatter = NumberFormatter(); formatter.locale = locale; formatter.numberStyle = .ordinal
        return formatter.string(from: number as NSNumber) ?? "\(number)"
    }
}
struct AddRowAccessoryContent {}
enum ExpiryPicker {
    static func summary(picked: DayKey?, wholeWeek: Bool, repeats: DateRepeat?, repeatWeek: Int? = nil, lateSince: DayKey?, calendar: Calendar) -> String { "" }
}
SW
} > $D/new/Stubs.swift
sed 's/ || status == .ephemeral//' $S/TaskNotifications.swift > $D/new/TaskNotificationsMac.swift
xcrun swiftc -O -parse-as-library -target arm64-apple-macos15 -D DEBUG -module-name Tasquel -o $D/new/newdriver \
  $S/Models.swift $S/ChecklistStore.swift $S/DemoData.swift $S/TypedDate.swift $S/ParsedTask.swift $D/new/TaskNotificationsMac.swift \
  $S/TaskLines.swift $S/TaskLink.swift $S/WeekOverview.swift $S/LinkNaming.swift $S/CancelLink.swift $S/ActionWords.swift \
  $D/new/Stubs.swift $D/Common.swift $D/new/NewMain.swift || exit 1
OUT=$D/out; rm -rf $OUT; mkdir -p $OUT
$D/old/olddriver $OUT || exit 1
$D/new/newdriver $OUT > $OUT/new-run.log 2>&1; grep -E "FAIL|INFO|DONE" $OUT/new-run.log
for s in monday-retro sunday-seasonal; do
  echo "-- $s: what 1.2 shows vs what 1.3 shows (task lines only in one, or changed)"
  python3 -I $D/viewdiff.py $OUT/$s/old-view.txt $OUT/$s/new-view.txt > $OUT/$s/viewdiff.txt; grep -c "^opened" $OUT/$s/viewdiff.txt
  grep "^opened 2026-12-16 2026-12-1[34]" -A2 $OUT/$s/viewdiff.txt
  echo "-- $s: saved files, 1.2's own Dec 16 launch vs 1.3's (ids re-made show as GONE+ADDED)"
  python3 -I $D/compare_json.py $OUT/$s/old-open-12-16 $OUT/$s/after-dec16
  echo "-- $s: 1.2 reading 1.3's files (after the update; after 1.3's new things)"
  $D/old/olddriver --read $OUT/$s/after-dec16 $OUT/$s/old-reads-after.txt
  $D/old/olddriver --read $OUT/$s/features $OUT/$s/old-reads-features.txt
done
for p in ~/Library/Preferences/TasquelUpdate13-*.plist; do rm -f "$p"; done  # the drivers' scratch defaults
[ $SIM = 1 ] || exit 0

echo "== 2. simulator ($SCEN)"
if [ $BUILD = 1 ]; then
  (cd $OLD && xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination "id=$U" -derivedDataPath $OLDD build-for-testing > $RUN/old-build.log 2>&1) || { echo "old build failed"; exit 1; }
  (cd $NEW && xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination "id=$U" -derivedDataPath $NEWD build-for-testing > $RUN/new-build.log 2>&1) || { echo "new build failed"; exit 1; }
fi
OLDRUN=$(ls $OLDD/Build/Products/*.xctestrun | head -1); NEWRUN=$(ls $NEWD/Build/Products/*.xctestrun | head -1)
xcrun simctl boot $U 2>/dev/null; xcrun simctl bootstatus $U > /dev/null
xcrun simctl uninstall $U $BID 2>/dev/null
xcrun simctl install $U $OLDD/Build/Products/Debug-iphonesimulator/Tasquel.app || exit 1
xcrun simctl launch $U $BID > /dev/null; sleep 8; xcrun simctl terminate $U $BID  # 1.2 writes lastLaunchedVersion
C=$(xcrun simctl get_app_container $U $BID data)
cp $OUT/$SCEN/before/checklist.json $OUT/$SCEN/before/settings.json "$C/Documents/"
mkdir -p $RUN/shots-before $RUN/shots-after
TEST_RUNNER_SHOT_DIR=$RUN/shots-before caffeinate -dims xcodebuild test-without-building -xctestrun "$OLDRUN" -destination "id=$U" \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 500 \
  -only-testing:TasquelUITests/ReviewUpdateSeed12/testSeedAndRecordBefore > $RUN/old-test.log 2>&1
grep -E "Test Case.*(passed|failed)|error:" $RUN/old-test.log
xcrun simctl terminate $U $BID 2>/dev/null
C=$(xcrun simctl get_app_container $U $BID data)
rm -rf $RUN/data-before; cp -R "$C" $RUN/data-before
echo "-- installing 1.3 over 1.2"
xcrun simctl install $U $NEWD/Build/Products/Debug-iphonesimulator/Tasquel.app || exit 1
for t in test1_FirstLaunchAfterUpdateKeepsEverything test2_RelaunchTwiceAndNoTaskGainsATime test3_RemindersDefaultsForTheUpdater test4_EditThenRelaunch test5_UncheckAllOnOldList; do
  TEST_RUNNER_SHOT_DIR=$RUN/shots-after caffeinate -dims xcodebuild test-without-building -xctestrun "$NEWRUN" -destination "id=$U" \
    -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 500 \
    -only-testing:TasquelUITests/ReviewUpdateAfter13/$t > $RUN/new-$t.log 2>&1
  grep -E "Test Case.*(passed|failed)|error:" $RUN/new-$t.log
  C=$(xcrun simctl get_app_container $U $BID data)
  if [ $t = test3_RemindersDefaultsForTheUpdater ]; then rm -rf $RUN/data-after-noedit; cp -R "$C" $RUN/data-after-noedit; fi
done
xcrun simctl terminate $U $BID 2>/dev/null
C=$(xcrun simctl get_app_container $U $BID data)
rm -rf $RUN/data-after; cp -R "$C" $RUN/data-after
echo "-- container: 1.2's files vs 1.3's after launches only (no edit)"
python3 -I $D/compare_json.py $RUN/data-before/Documents $RUN/data-after-noedit/Documents
echo "-- container: 1.2's files vs 1.3's after edits"
python3 -I $D/compare_json.py $RUN/data-before/Documents $RUN/data-after/Documents
echo "-- UserDefaults"
plutil -p "$RUN/data-before/Library/Preferences/$BID.plist" > $RUN/defaults-before.txt
plutil -p "$RUN/data-after/Library/Preferences/$BID.plist" > $RUN/defaults-after.txt
diff $RUN/defaults-before.txt $RUN/defaults-after.txt
rm -rf $SHOTS/data-before $SHOTS/data-after
cp -R $RUN/data-before $SHOTS/data-before; cp -R $RUN/data-after $SHOTS/data-after
