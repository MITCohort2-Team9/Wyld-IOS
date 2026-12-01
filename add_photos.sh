#!/bin/bash
# Copies photos exported from Figma ("XCODE EXPORT · Discover photos") into the asset catalog:
#   16 trek photos  visapur-fort-1 … devkund-waterfall-4   → Photos/
#   12 find photos  find-visapur-fort-1 … find-devkund-waterfall-3 → Finds/
# Usage (from the project folder): ./add_photos.sh "/path/to/exported/folder"
set -e
SRC="${1:-$HOME/Downloads}"
CAT="$(cd "$(dirname "$0")" && pwd)/MyApp/WYLDDiscover.xcassets"
copy() { # name group
  local name="$1" group="$2" f=""
  for ext in jpg jpeg png JPG JPEG PNG; do [ -f "$SRC/$name.$ext" ] && f="$SRC/$name.$ext" && break; done
  if [ -z "$f" ]; then f=$(find "$SRC" -maxdepth 3 -type f \( -name "$name.jpg" -o -name "$name.jpeg" -o -name "$name.png" \) | head -1); fi
  if [ -z "$f" ]; then echo "missing: $name"; return 1; fi
  local ext="${f##*.}" dest="$CAT/$group/$name.imageset"
  mkdir -p "$dest"
  rm -f "$dest"/*.jpg "$dest"/*.jpeg "$dest"/*.png "$dest"/*.JPG "$dest"/*.PNG
  cp "$f" "$dest/$name.$ext"
  printf '{\n  "images" : [ { "filename" : "%s", "idiom" : "universal" } ],\n  "info" : { "author" : "xcode", "version" : 1 }\n}\n' "$name.$ext" > "$dest/Contents.json"
}
[ -f "$CAT/Finds/Contents.json" ] || { mkdir -p "$CAT/Finds"; printf '{\n  "info" : { "author" : "xcode", "version" : 1 },\n  "properties" : { "provides-namespace" : true }\n}\n' > "$CAT/Finds/Contents.json"; }
n=0; m=0
for p in visapur-fort kaas-plateau plus-valley devkund-waterfall; do
  for i in 1 2 3 4; do copy "$p-$i" Photos && n=$((n+1)) || true; done
  for i in 1 2 3; do copy "find-$p-$i" Finds && m=$((m+1)) || true; done
done
echo "Trek photos: $n of 16 · Find photos: $m of 12"
