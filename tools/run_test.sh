#!/usr/bin/env bash
# Runs one headless test and fails when it exits non-zero OR its output holds a
# script error (Godot exits 0 after a SCRIPT ERROR / Parse Error in a test).
# Usage: tools/run_test.sh tests/test_x.gd [godot binary]
t="$1"
godot="${2:-${GODOT:-godot}}"
out=$(mktemp)
"$godot" --headless --path . --script "res://$t" > "$out" 2>&1
code=$?
cat "$out"
if [ $code -ne 0 ]; then
  echo "FAILED: $t (exit $code)"; rm -f "$out"; exit 1
fi
if grep -E -q "SCRIPT ERROR|Parse Error" "$out"; then
  echo "FAILED: $t (script error in the output)"; rm -f "$out"; exit 1
fi
rm -f "$out"
