#!/usr/bin/env bash
# Re-renders armor sets or weapons, re-imports, and shoots a preset in its four gear tiers
# (5 facings with weapon set 1, then set 2), so a look change is seen as the game draws it.
# Usage: tools/gear_shot.sh <preset> <out.png> [set or weapon ids for gen_lowpoly_art.py ...]
#   tools/gear_shot.sh assassin /tmp/assassin.png cutpurse frostfang gloam_wraith
# Needs xvfb-run on a machine without a display (the cloud). Logs go to /tmp/gear_shot.log.
set -e
preset="$1"; out="$2"; shift 2
godot="${GODOT:-godot}"
cd "$(dirname "$0")/.."
if [ $# -gt 0 ]; then
  python3 tools/gen_lowpoly_art.py "$@" > /tmp/gear_shot.log 2>&1 || { tail -20 /tmp/gear_shot.log; exit 1; }
  "$godot" --headless --path . --import >> /tmp/gear_shot.log 2>&1
fi
run=""
if [ -z "$DISPLAY" ] && command -v xvfb-run > /dev/null; then run="xvfb-run -a"; fi
$run "$godot" --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- tiers only="$preset" out="$out" >> /tmp/gear_shot.log 2>&1
ls -la "$out"
