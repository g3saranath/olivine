#!/usr/bin/env bash
# Builds Olivine.app from the Swift package with Command Line Tools only.
#   Scripts/build-app.sh            build/Olivine.app (release)
#   Scripts/build-app.sh --open     build, then launch
#   Scripts/build-app.sh --install  build, copy to /Applications, then launch
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG=${CONFIG:-release}
swift build -c "$CONFIG" --product Olivine
BIN="$(swift build -c "$CONFIG" --show-bin-path)/Olivine"

APP=build/Olivine.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Olivine"
cp Support/Info.plist "$APP/Contents/Info.plist"
cp Support/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# Ad-hoc signature: enough to run locally. Distribution needs a Developer ID (see README).
codesign --force --sign - --timestamp=none "$APP"
echo "Built $APP"

case "${1:-}" in
  --open)
    pkill -x Olivine 2>/dev/null || true
    open "$APP"
    ;;
  --install)
    pkill -x Olivine 2>/dev/null || true
    rm -rf /Applications/Olivine.app
    cp -R "$APP" /Applications/Olivine.app
    open /Applications/Olivine.app
    echo "Installed /Applications/Olivine.app"
    ;;
esac
