#!/bin/bash
# Builds "TV Yayını.app" on the Desktop, pointing at this folder.
# Re-run after moving the folder or editing the AppleScript.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$HOME/Desktop/TV Yayını.app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# AppleScript string literal: escape backslashes and quotes in the path.
esc=$(printf '%s' "$DIR" | sed 's/\\/\\\\/g; s/"/\\"/g')
sed "s|__APP_DIR__|$esc|" "$DIR/TV Yayini.applescript" > "$TMP/app.applescript"

rm -rf "$APP"
osacompile -o "$APP" "$TMP/app.applescript"

# Replace the default script icon with the TV icon.
if [ -f "$DIR/simge.icns" ]; then
    cp "$DIR/simge.icns" "$APP/Contents/Resources/applet.icns"
    rm -f "$APP/Contents/Resources/Assets.car"
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$APP/Contents/Info.plist" 2>/dev/null || true
    codesign --force --deep -s - "$APP" 2>/dev/null
fi
touch "$APP"
echo "Hazır: $APP"
