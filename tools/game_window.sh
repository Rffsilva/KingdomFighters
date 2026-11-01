#!/usr/bin/env bash
# Drives the real Kingdom Fighters window on a Mac: start it, press keys, take
# screenshots of just its window. Needs Accessibility and Screen Recording on
# for the app running this shell. Keys go to the front app, so this brings the
# game forward (it interrupts whoever is using the Mac). For checks that don't
# need the live window, tools/play_script.gd is better: no focus, no
# permissions, same result every run.
#   tools/game_window.sh start [res://scenes/training_room.tscn]
#   tools/game_window.sh keys j j hold:d:0.5 wait:0.2 l    (a key, hold:<key>:<seconds>, wait:<seconds>)
#   tools/game_window.sh shot out.png
#   tools/game_window.sh stop
set -e
cd "$(dirname "$0")/.."
pid() { pgrep -f "godot --path . res://" | head -1; }
case "$1" in
  start)
    if [ -n "$(pid)" ]; then echo "already running (pid $(pid))"; exit 0; fi
    nohup godot --path . "${2:-res://scenes/training_room.tscn}" > /tmp/kf_game.log 2>&1 &
    sleep 4; echo "started (pid $(pid)), log /tmp/kf_game.log" ;;
  keys)
    p=$(pid); [ -n "$p" ] || { echo "game not running"; exit 1; }
    shift
    script="tell application \"System Events\"
set frontmost of (first process whose unix id is $p) to true
delay 0.3"
    for k in "$@"; do
      case "$k" in
        hold:*) IFS=: read -r _ key secs <<< "$k"
          script="$script
key down \"$key\"
delay $secs
key up \"$key\"" ;;
        wait:*) script="$script
delay ${k#wait:}" ;;
        *) script="$script
keystroke \"$k\"
delay 0.05" ;;
      esac
    done
    osascript -e "$script
end tell" ;;
  shot)
    p=$(pid); [ -n "$p" ] || { echo "game not running"; exit 1; }
    # A region capture takes whatever is on top, so the game comes forward first.
    bounds=$(osascript -e "tell application \"System Events\" to tell (first process whose unix id is $p)
set frontmost to true
delay 0.3
get {position, size} of window 1
end tell")
    IFS=', ' read -r x y w h <<< "$bounds"
    screencapture -x -R "$x,$y,$w,$h" "${2:-game.png}" && echo "${2:-game.png}" ;;
  stop)
    p=$(pid); [ -n "$p" ] && kill "$p" && echo "stopped" || echo "not running" ;;
  *) sed -n 2,13p "$0"; exit 1 ;;
esac
