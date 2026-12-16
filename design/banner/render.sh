#!/bin/bash
# Renders the README banner and the link-preview image from banner.html with headless Chrome (macOS path below).
#   FONTS=/path/to/woff2/folder ART=/path/to/background.png bash design/banner/render.sh
# FONTS needs Outfit-Variable.woff2 and Vazirmatn-Variable.woff2 (both SIL Open Font License).
set -eu
cd "$(dirname "$0")"; OUT=$(cd ../../assets/readme && pwd)
CHROME=${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp banner.html "$W/"; cp "${ART:?}" "$W/art.png"; cp "${FONTS:?}/Outfit-Variable.woff2" "$FONTS/Vazirmatn-Variable.woff2" "$W/"
shot() { # name width height query
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 --allow-file-access-from-files \
    --user-data-dir="$W/p" --virtual-time-budget=4000 --window-size="$2,$3" --screenshot="$W/$1.png" "file://$W/banner.html?$4" >/dev/null 2>&1
  sips -s format jpeg -s formatOptions 86 "$W/$1.png" --out "$OUT/$1.jpg" >/dev/null; }
for l in en fa ru zh; do shot "banner-$l" 1200 600 "lang=$l"; done
shot social-preview 1280 640 "lang=en&social=1"
ls -la "$OUT"
