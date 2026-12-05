#!/usr/bin/env bash
# Renders every Olivine mockup to a 2x PNG with headless Chrome.
set -euo pipefail

cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
OUT="$PWD/renders"
PROFILE="$(mktemp -d)"
trap 'rm -rf "$PROFILE"' EXIT
mkdir -p "$OUT"

render() {
  local name="$1" page="$2" query="$3" width="$4" height="$5"
  # ONLY=faces ./render.sh re-renders just the matching mockups.
  [[ -n "${ONLY:-}" && "$name" != *"$ONLY"* ]] && return 0
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --no-first-run \
    --allow-file-access-from-files --user-data-dir="$PROFILE" \
    --force-device-scale-factor=2 --window-size="$width,$height" \
    --virtual-time-budget=3000 --screenshot="$OUT/$name.png" \
    "file://$PWD/src/$page?$query" >/dev/null 2>&1
  echo "rendered $name.png"
}

render 01-desktop-dark-focus desktop.html "theme=dark&state=focus&popover=1" 1600 1000
render 02-desktop-light-break desktop.html "theme=light&state=break&hover=1&notify=1" 1600 1000
render 03-twists-dark twists.html "theme=dark" 1600 1110
render 04-twists-light twists.html "theme=light" 1600 1110
render 05-session-flow-dark session.html "theme=dark" 1600 1120
render 06-session-flow-light session.html "theme=light" 1600 1120
render 07-widgets-family widgets.html "theme=dark" 1800 900
render 08-faces-dark faces.html "theme=dark" 1800 1570
render 09-faces-light faces.html "theme=light" 1800 1570
render 10-hero-dark-focus hero.html "theme=dark&state=focus" 1600 1000
render 11-hero-light-break hero.html "theme=light&state=break" 1600 1000
render 12-face-picker-dark picker.html "theme=dark" 1800 1130
render 13-face-picker-light picker.html "theme=light" 1800 1130
