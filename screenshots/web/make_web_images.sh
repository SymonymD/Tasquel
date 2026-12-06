#!/bin/bash
# The website's screenshots (jbfentner.com/tasquel): the raw App Store shots, unframed, as
# JPEGs at the sizes the site uses (iPhone 804 wide, shown at 402; iPad 1032 wide, shown at
# 516). Run after scripts/app-store-screenshots.sh. Writes screenshots/web/iphone and ipad.
set -euo pipefail
cd "$(dirname "$0")/.."
for device in iphone ipad; do
    width=804
    [[ $device == ipad ]] && width=1032
    mkdir -p "web/$device"
    for shot in "$device"/[0-9][0-9]-*.png; do
        name=$(basename "$shot" .png)
        sips -s format jpeg -s formatOptions 82 --resampleWidth "$width" "$shot" --out "web/$device/$name.jpg" >/dev/null
        echo "web/$device/$name.jpg $(sips -g pixelWidth -g pixelHeight "web/$device/$name.jpg" | awk '/pixel/ {print $2}' | paste -sd x -)"
    done
done
