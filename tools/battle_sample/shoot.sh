#!/usr/bin/env bash
# SAMPLE ONLY (Battles B3): one shot of tools/battle_sample/battle_shots.gd under xvfb.
#   tools/battle_sample/shoot.sh <shot> out=<png> [key=value ...]   (size=WxH sets the window)
set -e
cd "$(dirname "$0")/../.."
size="1280x720"
for a in "$@"; do
	case "$a" in size=*) size="${a#size=}" ;; esac
done
timeout 300 xvfb-run -a -s "-screen 0 ${size}x24" godot --path . --rendering-driver opengl3 \
	--script res://tools/battle_sample/battle_shots.gd -- "$@" 2>&1 | grep -v "^ALSA\|^$" | grep -i "error\|saved\|parse\|invalid" | head -20
