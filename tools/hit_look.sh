#!/bin/bash
# Runs tools/hit_look_audit.gd under xvfb in parallel parts and prints the report.
# usage: tools/hit_look.sh <out dir> [parts, default 4] [audit args: ids=a,b group=might stage=look set=weapons shots=1 ...]
#   tools/hit_look.sh /tmp/hla 1 ids=morning_star_crush,axe_storm shots=1     a few Skills, with shots
#   tools/hit_look.sh /tmp/hla 4                                             every Skill (about 20 minutes)
# Then: python3 tools/hit_look_report.py <out dir> [--write] [--table t.md]
set -u
cd "$(dirname "$0")/.."
out="${1:?out dir}"; shift
parts="${1:-4}"; [ $# -gt 0 ] && shift
godot="${GODOT:-godot}"
rm -rf "$out"; mkdir -p "$out"
export LP_NUM_THREADS=1
pids=()
for ((i = 0; i < parts; i++)); do
	xvfb-run -a -s "-screen 0 1280x720x24" "$godot" --path . --rendering-driver opengl3 --audio-driver Dummy \
		--script res://tools/hit_look_audit.gd -- out="$out" part="$i/$parts" "$@" > "$out/log_$i.txt" 2>&1 &
	pids+=($!)
done
fail=0
for pid in "${pids[@]}"; do wait "$pid" || fail=1; done
if grep -l "SCRIPT ERROR\|Parse Error" "$out"/log_*.txt > /dev/null 2>&1; then
	echo "hit_look: script errors, see $out/log_*.txt"; fail=1
fi
python3 tools/hit_look_report.py "$out"
exit $fail
