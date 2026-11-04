#!/usr/bin/env bash
# Runs one headless test and fails when it exits non-zero OR its output holds a
# script error (Godot exits 0 after a SCRIPT ERROR / Parse Error in a test), or
# when it runs past TEST_TIMEOUT seconds (default 600; the slowest tests take
# about 3 minutes), so a hung test can't block a run.
# A script error fails the test anyway, and a broken script often leaves the
# test waiting forever (it never reaches quit()), so once one shows up the test
# gets ERROR_GRACE more seconds (default 10) to finish, then it is stopped
# instead of waiting out the whole timeout.
# Usage: tools/run_test.sh tests/test_x.gd [godot binary]
t="$1"
godot="${2:-${GODOT:-godot}}"
limit="${TEST_TIMEOUT:-600}"
grace="${ERROR_GRACE:-10}"
out=$(mktemp)
"$godot" --headless --path . --script "res://$t" > "$out" 2>&1 &
pid=$!
start=$SECONDS
error_at=-1
reason=""
while kill -0 "$pid" 2>/dev/null; do
  sleep 1
  if [ $error_at -lt 0 ] && grep -E -q "SCRIPT ERROR|Parse Error" "$out"; then
    error_at=$SECONDS
  fi
  if [ $error_at -ge 0 ] && [ $((SECONDS - error_at)) -ge "$grace" ]; then
    reason="stopped ${grace}s after a script error"; break
  fi
  if [ $((SECONDS - start)) -ge "$limit" ]; then
    reason="timed out after ${limit}s"; break
  fi
done
if [ -n "$reason" ]; then
  kill "$pid" 2>/dev/null; sleep 2; kill -9 "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  cat "$out"
  echo "FAILED: $t ($reason)"; rm -f "$out"; exit 1
fi
wait "$pid"
code=$?
cat "$out"
if [ $code -ne 0 ]; then
  echo "FAILED: $t (exit $code)"; rm -f "$out"; exit 1
fi
if grep -E -q "SCRIPT ERROR|Parse Error" "$out"; then
  echo "FAILED: $t (script error in the output)"; rm -f "$out"; exit 1
fi
rm -f "$out"
