#!/bin/bash
# Stops the TV stream and gives the sound back to the Mac.
DIR="$(cd "$(dirname "$0")" && pwd)"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"   # Homebrew on Apple Silicon and Intel
SAS=SwitchAudioSource
PIDFILE="$DIR/server.pid"

if [ -f "$PIDFILE" ]; then
    kill "$(cat "$PIDFILE")" 2>/dev/null
    rm -f "$PIDFILE"
fi
sleep 1
# Leftover captures would block the next screen capture; make sure none survive.
pkill -9 -f "$DIR/hls/live.m3u8" 2>/dev/null
pkill -9 -f "sox -q -t coreaudio BlackHole 2ch" 2>/dev/null

previous=""
if [ -f "$DIR/onceki-ses-cikisi.txt" ]; then
    previous=$(cat "$DIR/onceki-ses-cikisi.txt")
fi
# Fall back to the first real output device if the saved one is gone or unknown.
if [ -z "$previous" ] || ! "$SAS" -t output -s "$previous" >/dev/null 2>&1; then
    fallback=$("$SAS" -a -t output | grep -v "BlackHole" | head -1)
    [ -n "$fallback" ] && "$SAS" -t output -s "$fallback" >/dev/null 2>&1
fi
rm -f "$DIR/hls/"*
exit 0
