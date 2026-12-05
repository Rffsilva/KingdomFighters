#!/bin/bash
# Re-records the Godot golden traces for every scenario (or the ones matching $1): next/test/golden/<name>.json
cd "$(dirname "$0")/../.."
mkdir -p next/test/golden
ls next/test/scenarios/*.json | grep "${1:-.}" | xargs -P 4 -I{} sh -c 'n=$(basename {} .json); godot --headless --path . --script res://tools/sim_trace.gd -- {} next/test/golden/$n.json > /tmp/golden_$n.log 2>&1; if grep -q "SCRIPT ERROR\|ERROR:" /tmp/golden_$n.log; then echo FAIL $n; fi'
