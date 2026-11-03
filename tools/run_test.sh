#!/usr/bin/env bash
# Runs one headless test and fails when it exits non-zero OR its output holds a
# script error (Godot exits 0 after a SCRIPT ERROR / Parse Error in a test), or
# when it runs past TEST_TIMEOUT seconds (default 600; the slowest tests take
# about 4 minutes), so a hung test can't block a run.
# Usage: tools/run_test.sh tests/test_x.gd [godot binary]
t="$1"
godot="${2:-${GODOT:-godot}}"
limit="${TEST_TIMEOUT:-600}"
out=$(mktemp)
if command -v timeout >/dev/null 2>&1; then
  timeout -k 10 "$limit" "$godot" --headless --path . --script "res://$t" > "$out" 2>&1
elif command -v perl >/dev/null 2>&1; then
  # macOS has no timeout: perl's alarm kills the test (exit 142, SIGALRM).
  perl -e 'alarm shift; exec @ARGV' "$limit" "$godot" --headless --path . --script "res://$t" > "$out" 2>&1
else
  "$godot" --headless --path . --script "res://$t" > "$out" 2>&1
fi
code=$?
cat "$out"
if [ $code -eq 124 ] || [ $code -eq 137 ] || [ $code -eq 142 ]; then
  echo "FAILED: $t (timed out after ${limit}s)"; rm -f "$out"; exit 1
fi
if [ $code -ne 0 ]; then
  echo "FAILED: $t (exit $code)"; rm -f "$out"; exit 1
fi
if grep -E -q "SCRIPT ERROR|Parse Error" "$out"; then
  echo "FAILED: $t (script error in the output)"; rm -f "$out"; exit 1
fi
rm -f "$out"
