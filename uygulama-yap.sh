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

# osacompile leaves out CFBundleIdentifier; without it macOS keys the screen
# recording and microphone grants to the binary, so a rebuild silently voids
# them. A fixed id lets the prompts come back and `tccutil reset` find the app.
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string local.tv-yayini" "$APP/Contents/Info.plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.tv-yayini" "$APP/Contents/Info.plist"

# Replace the default script icon with the TV icon.
if [ -f "$DIR/simge.icns" ]; then
    cp "$DIR/simge.icns" "$APP/Contents/Resources/applet.icns"
    rm -f "$APP/Contents/Resources/Assets.car"
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$APP/Contents/Info.plist" 2>/dev/null || true
fi
codesign --force --deep -s - "$APP" 2>/dev/null
touch "$APP"
echo "Hazır: $APP"
