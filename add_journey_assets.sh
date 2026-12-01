#!/bin/bash
# Copies the My Journey PNGs exported from Figma ("XCODE EXPORT · My Journey") into
# MyApp/WYLDDiscover.xcassets/Journey/. Usage (from the project folder):
#   ./add_journey_assets.sh "/path/to/exported/folder"
set -e
SRC="${1:?give the folder the PNGs were exported to}"
CAT="$(cd "$(dirname "$0")" && pwd)/MyApp/WYLDDiscover.xcassets/Journey"
mkdir -p "$CAT"
printf '{\n  "info" : { "author" : "xcode", "version" : 1 },\n  "properties" : { "provides-namespace" : true }\n}\n' > "$CAT/Contents.json"
NAMES="pass-scheduled-visapur-fort pass-scheduled-rajmachi-fort pass-stack-visapur-fort pass-stack-rajmachi-fort
pass-saved-plus-valley pass-saved-kumbhe-waterfall pass-saved-harishchandragad
ticket-front-lohagad-fort ticket-front-kaas-plateau ticket-front-devkund-waterfall ticket-front-andharban ticket-front-visapur-fort
ticket-back-visapur-fort stamp-1-karvi-in-bloom stamp-2-thrush stamp-3-blue-mormon stamp-4-bladderwort stamp-5-smithia
stamp-6-pond-heron stamp-7-crimson-rose stamp-8-locked recap-opening-art recap-area-map recap-fort-glyph
map-atlas map-directions-visapur map-active-visapur
trek-camera-sample review-find-karvi review-find-whistling-thrush review-find-blue-mormon review-find-seasonal-falls"
n=0; t=0
for name in $NAMES; do
  t=$((t+1))
  f=$(find "$SRC" -maxdepth 3 -type f \( -name "$name.png" -o -name "$name@*x.png" -o -name "$name.jpg" \) | head -1)
  if [ -z "$f" ]; then echo "missing: $name"; continue; fi
  d="$CAT/$name.imageset"; rm -rf "$d"; mkdir -p "$d"
  ext="${f##*.}"; cp "$f" "$d/$name.$ext"
  printf '{\n  "images" : [ { "filename" : "%s", "idiom" : "universal" } ],\n  "info" : { "author" : "xcode", "version" : 1 }\n}\n' "$name.$ext" > "$d/Contents.json"
  n=$((n+1))
done
echo "My Journey assets: $n of $t copied into WYLDDiscover.xcassets/Journey/"
