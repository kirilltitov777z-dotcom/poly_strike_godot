#!/bin/sh
# One command on Puppy: download the ready Godot i386 binary and run it.
set -e
cd "$(dirname "$0")"
BIN=polystrike_godot
URL=https://github.com/kirilltitov777z-dotcom/poly_strike_godot/releases/latest/download/polystrike_godot

if [ ! -x "./$BIN" ]; then
    echo " downloading $BIN ..."
    curl -fsSL --max-time 300 -o "$BIN" "$URL"
    chmod +x "$BIN"
fi
echo " size: $(du -h "$BIN" | cut -f1)"
./"$BIN"
