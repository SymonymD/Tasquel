#!/bin/bash
# App Store screenshots: boots an iPhone 17 Pro Max and an iPad Pro 13" simulator, sets
# a clean status bar, and runs ScreenshotTests, taking each picture with
# `xcrun simctl io <device> screenshot` when the test asks (see ScreenshotTests.swift).
# Saves to screenshots/iphone/ and screenshots/ipad/ and checks the sizes.
# Usage: scripts/app-store-screenshots.sh [iphone|ipad|both] [main|seasonal|website]
#   main (default): 1.2's ten shots, 01-10. seasonal: four in the Seasonal look, seasonal-1
#   to 4, one 1.1 feature a season (testSeasonalScreenshots), which asks the host to switch
#   light/dark; not in 1.2's ten (the App Store takes ten a device). website: the nine-screen
#   flow for symonymdesign.com/tasquel's carousel (testWebsiteFlowScreenshots), iPhone only,
#   into screenshots/Website_Flow_1.3/, with 804x1747 JPEGs beside the PNGs (the site's size).
set -euo pipefail
cd "$(dirname "$0")/.."

IPHONE=${IPHONE_UDID:-5CF3C145-BC49-46B4-8B3E-9B5C88478E02}   # iPhone 17 Pro Max, iOS 26.3
IPAD=${IPAD_UDID:-A9E34CBB-8A8E-44FD-B910-6BDB59E8C6CC}       # iPad Pro 13-inch (M5), iOS 26.3
DERIVED=${DERIVED_DATA:-/private/tmp/claude-501/tasquel-shots}
# The demo's today: Wednesday of this Monday-start week, whatever day the shots are taken,
# so the day strip shows past days, today and days to come. DEMO_TODAY=yyyy-MM-dd overrides.
offset=$(( 3 - $(date +%u) ))
[[ $offset -ge 0 ]] && offset="+$offset"
DEMO_TODAY=${DEMO_TODAY:-$(date -v"${offset}d" +%Y-%m-%d)}
echo "Demo today: $DEMO_TODAY"

# iPad's status bar shows the real date next to the time, and simctl can't change it, so it
# would disagree with the demo's today: paint it out with the bar's own colour, row by row,
# leaving "9:41 AM" (iPhone shows only the time). Needs Pillow, like the framing script.
erase_ipad_date() {
    python3 - "$@" <<'PY'
import sys
from PIL import Image
for path in sys.argv[1:]:
    im = Image.open(path).convert("RGB")
    px = im.load()
    for y in range(0, 64):
        fill = px[440, y]
        for x in range(164, 436):
            px[x, y] = fill
    im.save(path)
PY
}

capture() {
    local name=$1 udid=$2 want=$3
    local out="screenshots/${SHOTS_NAME:-$name}" signal
    signal=$(mktemp -d)
    mkdir -p "$out"
    xcrun simctl boot "$udid" 2>/dev/null || true
    xcrun simctl bootstatus "$udid" -b >/dev/null
    xcrun simctl ui "$udid" appearance light
    xcrun simctl status_bar "$udid" override --time 9:41 --batteryLevel 100 --batteryState charged \
        --cellularBars 4 --wifiBars 3

    TEST_RUNNER_SHOT_DIR="$signal" TEST_RUNNER_DEMO_TODAY="$DEMO_TODAY" xcodebuild -project Tasquel.xcodeproj -scheme Tasquel \
        -destination "id=$udid" -derivedDataPath "$DERIVED" -parallel-testing-enabled NO \
        -only-testing:"TasquelUITests/ScreenshotTests/$TEST" test > "$signal/xcodebuild.log" 2>&1 &
    local test_pid=$!

    while kill -0 "$test_pid" 2>/dev/null; do
        if [[ -f "$signal/appearance" ]]; then
            xcrun simctl ui "$udid" appearance "$(cat "$signal/appearance")"
            rm "$signal/appearance"
        fi
        if [[ -f "$signal/ready" ]]; then
            local shot
            shot=$(cat "$signal/ready")
            xcrun simctl io "$udid" screenshot --type=png "$out/$shot.png" >/dev/null 2>&1
            echo "  $name/$shot.png"
            rm "$signal/ready"
        fi
        sleep 0.2
    done
    if ! wait "$test_pid"; then
        grep -E "error:|failed" "$signal/xcodebuild.log" | head -20
        echo "ScreenshotTests failed on $name (log: $signal/xcodebuild.log)" >&2
        return 1
    fi

    for file in "$out"/*.png; do
        local size
        size="$(sips -g pixelWidth -g pixelHeight "$file" | awk '/pixel/ {print $2}' | paste -sd x -)"
        [[ "$size" == "$want" ]] && echo "  ok $size $(basename "$file")" \
            || { echo "  WRONG SIZE $size (want $want): $file" >&2; return 1; }
    done
}

which=${1:-both}
case ${2:-main} in
    main) TEST=testAppStoreScreenshots ;;
    seasonal) TEST=testSeasonalScreenshots ;;
    website) TEST=testWebsiteFlowScreenshots; SHOTS_NAME=Website_Flow_1.3 ;;
    *) echo "usage: $0 [iphone|ipad|both] [main|seasonal|website]" >&2; exit 2 ;;
esac
[[ $which == ipad ]] || capture iphone "$IPHONE" 1320x2868
[[ $which == iphone ]] || { capture ipad "$IPAD" 2064x2752 && erase_ipad_date screenshots/ipad/[0-9]*.png; }
if [[ ${SHOTS_NAME:-} == Website_Flow_1.3 ]]; then
    for file in screenshots/Website_Flow_1.3/*.png; do
        sips -z 1747 804 -s format jpeg -s formatOptions 85 "$file" --out "${file%.png}.jpg" >/dev/null
        echo "  $(basename "${file%.png}.jpg") 804x1747"
    done
fi
