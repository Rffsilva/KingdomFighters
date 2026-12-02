---
name: pre-merge-check
description: Run before merging any Kingdom Fighters PR that changes code or data: runs the tests that cover the change (and always the server tests for saves, stats or net code), catches dead test functions, and gives the one-line result for the PR. Use whenever you are about to merge, mark a PR ready, or say a change works.
---

# Pre-merge check

Merges to `main` run **no tests** (saves Actions minutes), so a red test stays unseen until the release gate. On 2026-11-04 five tests were red at once. This skill is the check that stands in for CI: run it on every PR that touches `scripts/`, `data/`, `tools/` or `tests/`. A docs-only PR skips it.

## 1. Find the tests
- `python3 tools/tests_for_changes.py` lists the tests that mention the changed files' class names or file names, the edited tests, and (for `scripts/server/`, `scripts/net/`, character sheets and stats, accounts) the server group: `test_game_server`, `test_accounts`, `test_kingdom_server`, `test_vault*`, `test_online_*`, `test_rollback`, `test_*_server`.
- Read [docs/dependency-map.md](../../../docs/dependency-map.md) for the changed system (quick lookup, then its section) and add the tests it names. The script is a heuristic: it cannot see a data file read through another system.
- A change to a combat rule needs a **new or edited test** in the closest file. Write it before merging.

## 2. Check the tests are real
- `python3 tools/check_unused_tests.py` fails when a `func _test_x` is never called from `_init()` (it would never run). A new test must be called.
- Tests clash on shared `user://` files: run with a clean user folder (`HOME=$(mktemp -d)` on Mac/Linux).
- After adding a `class_name` script run `godot --headless --path . --import` first.

## 3. Run them
- `tools/run_test.sh tests/test_x.gd > /tmp/test_x.log 2>&1; tail -5 /tmp/test_x.log` for each: log to a file and read the tail, never the whole output. The full suite belongs to the release, not to a PR. It fails on a non-zero exit, a `SCRIPT ERROR` or `Parse Error` (Godot exits 0 after one), and stops a broken test 10 seconds after the first error.
- Where: the Mac or Windows device (Godot is there; see `mac-testing`), or the cloud container if `godot` exists. If nothing can run Godot, **say so**: "not run, no Godot", never "tested".
- The slow tests (`test_animation_hitbox`, `test_late_bosses`, descent, combo chain, online_world, combat_sim, courtyard, online_survivors) take minutes: run them only when the change touches what they cover.
- Red: fix it, or if it is a stale test (a retired mechanic), update the test and say why in the PR. Never skip or delete a test to get green.

## Combat rule changes (gotchas of 2026-12-02)
- In the cloud, Godot 4.7.1 unpacks from the GitHub release zip to a folder outside the repo; `export GODOT=<binary>` in every shell call, since shell state does not last.
- `tools/tests_for_changes.py` names `test_hit_look` for any Skill or stage edit; it fails on a stale audit row, so re-run the hit look audit for the changed Skills (`stage=<look>` and `--write`) instead of adding to `KNOWN_FLAGGED`.
- Never copy an `ActionData` at run time: `StateCodec` rejects an action without a file (descent joins break). Stretch timing in the sim instead.
- `test_stun` checks the snapshot text's last fields; add new `FighterState` fields before them, not at the end.
- Take sim measurements after the last code change, and merge `origin/main` before opening the PR: other threads touch `data/specials/` often.

## 4. Say it
End the PR (and your reply) with one line: `Tests: <n> run, all green (<list or "server group + test_x">); not run: <what and why>`. Then merge as the project instructions say.
