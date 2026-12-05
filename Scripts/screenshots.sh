#!/usr/bin/env bash
# Regenerates the README images in docs/images: renders of the real app views, plus the HTML design mockups.
#   Scripts/screenshots.sh            app renders, and mockups from mockups/renders (rendered first if missing)
#   Scripts/screenshots.sh --mockups  re-render the mockups too (needs Google Chrome)
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=docs/images
RAW="$(mktemp -d)"
trap 'rm -rf "$RAW"' EXIT

swift build --product Olivine
"$(swift build --show-bin-path)/Olivine" --render-faces "$RAW"
if [[ "${1:-}" == "--mockups" ]] || ! ls mockups/renders/[0-9]*.png >/dev/null 2>&1; then
  mockups/render.sh
fi

rm -rf "$OUT"
mkdir -p "$OUT/mockups"

# Interface renders stay PNG so text stays crisp; illustrated sheets and mockups become JPEG to keep the repo light.
png() { sips --resampleWidth "$3" "$1" --out "$2" >/dev/null; }
jpg() { sips -s format jpeg -s formatOptions 82 --resampleWidth "$3" "$1" --out "$2" >/dev/null; }

png "$RAW/panel-dark.png" "$OUT/panel-dark.png" 1600
png "$RAW/panel-light.png" "$OUT/panel-light.png" 1600
png "$RAW/island.png" "$OUT/island.png" 1400
jpg "$RAW/faces-dark.png" "$OUT/faces-dark.jpg" 1400
jpg "$RAW/faces-light.png" "$OUT/faces-light.jpg" 1400
sips -s format png Support/AppIcon.icns --out "$RAW/icon.png" >/dev/null
png "$RAW/icon.png" "$OUT/icon.png" 256
for file in mockups/renders/[0-9]*.png; do
  jpg "$file" "$OUT/mockups/$(basename "${file%.png}").jpg" 1600
done

echo "Wrote $(find "$OUT" -type f | wc -l | tr -d ' ') images ($(du -sh "$OUT" | cut -f1)) to $OUT"
