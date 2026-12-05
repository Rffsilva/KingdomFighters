#!/bin/bash
# Records the runner and Kingdom golden traces into next/test/golden/*.json.gz (the TypeScript parity tests read them).
#   tools/golden/record.sh [dungeon kingdom sheet ...]   (no names: all)
cd "$(dirname "$0")/../.." || exit 1
names=("$@")
[ ${#names[@]} -eq 0 ] && names=(dungeon kingdom dungeon_run world modes sheet vault gear quests survivor courtyard)
mkdir -p next/test/golden
for n in "${names[@]}"; do
  godot --headless --path . --script "res://tools/golden/trace_$n.gd" -- "/tmp/golden_$n.json" 2>&1 | grep -E "ERROR|SCRIPT" 
  gzip -9nc "/tmp/golden_$n.json" > "next/test/golden/$n.json.gz"
done
ls -la next/test/golden
