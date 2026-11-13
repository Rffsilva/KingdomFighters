---
name: mac-testing
description: How to test Kingdom Fighters on Ricardo's Mac, where Godot 4.7.2 is installed (/opt/homebrew/bin/godot): headless tests, running the real game, screenshots, and what to state in a "done" claim. Use whenever you finish a change and are about to say it works, fixed or tested, and whenever Ricardo asks you to play-test, check or try something.
---

# Testing on Ricardo's Mac

Ricardo's Mac has Godot. A claim that something works, is fixed or passes is only as good as where it was checked, so **test on the Mac whenever the work touches the game, and say in the claim what ran there**.

## Rules
- Use a `git worktree` of `origin/main` (or of the thread's branch) so his working tree and uncommitted files stay untouched. Run `godot --headless --path . --import` first in a fresh worktree. Remove the worktree when done.
- **Headless tests**: run each relevant `tests/test_*.gd` with `HOME=$(mktemp -d)` (clean user data). macOS has no `timeout`; use `perl -e 'alarm N; exec @ARGV'`. A script error exits 0, so grep the log for `SCRIPT ERROR` and failure text.
- **Visible changes** (menus, courtyard, HUD, animation, hit areas): run the real game and look, in this order of preference:
  1. **Scripted play** (`tools/play_script.gd`): write a steps file (keys by tick, `set` / `call` on the scene, `shot`, `log fighters`; the format is at the top of the script, an example in `tools/play/`) and run `godot --path . --script res://tools/play_script.gd -- <steps> <out dir>`. Keys go through Godot's own input, so no focus or macOS permission is needed and the same steps give the same result. It opens a window while it plays (not `--headless`). The `log fighters` lines name each fighter's action and phase, so a check can be read as text as well as from the shots. A `perf <ticks> <label>` step prints the frames drawn, draw calls and the CPU the game used over those ticks (the `performance-pass` skill; scripts in `tools/play/perf/`).
  2. **The live window** (`tools/game_window.sh start | keys | shot | stop`): real key presses through System Events and a capture of the game's window. It needs Accessibility and Screen Recording for the app running the shell (both on, 2026-11-01), and it brings the game to the front, so it interrupts Ricardo if he is using the Mac.
  3. Menu screenshots without play: `icon_shots.gd`, `art_shots.gd` (see `docs/commands.md`).
  Computer use (`request_access` for Godot) is refused in Remote Control and scheduled sessions; don't wait on it, use 1 or 2.
- **A cloud thread asking the Mac to test**: send the Mac session a steps file for `tools/play_script.gd` (pasted, or a path on the thread's branch) and say what to look for; the Mac session runs it on a worktree of that branch and sends back the shots and the `log` lines.
- Controller-only checks (focus, pad navigation) need the pad rules of the `controller-menus` skill; use `tools/menu_audit.gd` and `tests/test_menu_nav.gd` when the window cannot be driven.

## What the claim says
End finished work with one line per kind of check: `Mac headless: <tests run, result>`, `Mac game run: <what was opened and seen, or "not run, why">`. Never write "tested" for something that only ran in CI or was only read. Report a check you could not run as not run.
