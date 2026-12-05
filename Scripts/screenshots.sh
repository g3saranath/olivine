#!/usr/bin/env bash
# Regenerates the README images in docs/images from the app's own SwiftUI views.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=docs/images
RAW="$(mktemp -d)"
trap 'rm -rf "$RAW"' EXIT

swift build --product Olivine
"$(swift build --show-bin-path)/Olivine" --render-faces "$RAW"

rm -rf "$OUT"
mkdir -p "$OUT"

# Interface renders stay PNG so text stays crisp; the illustrated face sheets become JPEG to keep the repo light.
png() { sips --resampleWidth "$3" "$1" --out "$2" >/dev/null; }
jpg() { sips -s format jpeg -s formatOptions 82 --resampleWidth "$3" "$1" --out "$2" >/dev/null; }

png "$RAW/panel-dark.png" "$OUT/panel-dark.png" 1600
png "$RAW/panel-light.png" "$OUT/panel-light.png" 1600
png "$RAW/island.png" "$OUT/island.png" 1400
jpg "$RAW/faces-dark.png" "$OUT/faces-dark.jpg" 1400
jpg "$RAW/faces-light.png" "$OUT/faces-light.jpg" 1400
sips -s format png Support/AppIcon.icns --out "$RAW/icon.png" >/dev/null
png "$RAW/icon.png" "$OUT/icon.png" 256

echo "Wrote $(find "$OUT" -type f | wc -l | tr -d ' ') images ($(du -sh "$OUT" | cut -f1)) to $OUT"
