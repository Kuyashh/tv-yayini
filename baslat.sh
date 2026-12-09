#!/bin/bash
# Starts the TV stream and prints the address the TV should open.
# Safe to run twice: a running stream is left as is.
# Usage: baslat.sh [kirp|sigdir|ger]   (how the 16:10 screen fits the 16:9 TV)
DIR="$(cd "$(dirname "$0")" && pwd)"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"   # Homebrew on Apple Silicon and Intel
SAS=SwitchAudioSource
PIDFILE="$DIR/server.pid"

ip=$(ipconfig getifaddr en0 || ipconfig getifaddr en1)

if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    echo "$ip"
    exit 0
fi

# Remember the current output so durdur.sh can put it back.
current=$("$SAS" -c -t output)
if [ "$current" != "BlackHole 2ch" ]; then
    echo "$current" > "$DIR/onceki-ses-cikisi.txt"
fi
"$SAS" -t output -s "BlackHole 2ch" >/dev/null

TV_GORUNTU="${1:-kirp}" nohup /usr/bin/python3 -I "$DIR/server.py" > "$DIR/yayin.log" 2>&1 &
pid=$!
echo "$pid" > "$PIDFILE"
# Screen capture stops when the display sleeps; keep the Mac awake while streaming.
nohup /usr/bin/caffeinate -d -i -w "$pid" >/dev/null 2>&1 &

echo "$ip"
