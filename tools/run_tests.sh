#!/usr/bin/env bash
# Runs every tests/test_*.gd one after the other through run_test.sh (each with
# its own timeout, TEST_TIMEOUT seconds, default 600) and prints the failures at
# the end. Exits non-zero when any test failed or timed out.
# Usage: tools/run_tests.sh [godot binary]
failed=()
for t in tests/test_*.gd; do
  echo "== $t"
  bash tools/run_test.sh "$t" "$@" || failed+=("$t")
done
if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED TESTS: ${failed[*]}"; exit 1
fi
echo "All tests passed."
