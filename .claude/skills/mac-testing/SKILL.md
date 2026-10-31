---
name: mac-testing
description: How to test Kingdom Fighters on Ricardo's Mac, where Godot 4.7.2 is installed (/opt/homebrew/bin/godot): headless tests, running the real game, screenshots, and what to state in a "done" claim. Use whenever you finish a change and are about to say it works, fixed or tested, and whenever Ricardo asks you to play-test, check or try something.
---

# Testing on Ricardo's Mac

Ricardo's Mac has Godot. A claim that something works, is fixed or passes is only as good as where it was checked, so **test on the Mac whenever the work touches the game, and say in the claim what ran there**.

## Rules
- Use a `git worktree` of `origin/main` (or of the thread's branch) so his working tree and uncommitted files stay untouched. Run `godot --headless --path . --import` first in a fresh worktree. Remove the worktree when done.
- **Headless tests**: run each relevant `tests/test_*.gd` with `HOME=$(mktemp -d)` (clean user data). macOS has no `timeout`; use `perl -e 'alarm N; exec @ARGV'`. A script error exits 0, so grep the log for `SCRIPT ERROR` and failure text.
- **Visible changes** (menus, courtyard, HUD, animation, hit areas): run the real game with `godot --path .` and look. Screenshots without a window: the scripts in `tools/` (`icon_shots.gd`, `art_shots.gd`, see CLAUDE.md Commands). To drive the live window ask for Godot access with the computer-use `request_access`; if it is denied, say so and do not claim a pass.
- Controller-only checks (focus, pad navigation) need the pad rules of the `controller-menus` skill; use `tools/menu_audit.gd` and `tests/test_menu_nav.gd` when the window cannot be driven.

## What the claim says
End finished work with one line per kind of check: `Mac headless: <tests run, result>`, `Mac game run: <what was opened and seen, or "not run, why">`. Never write "tested" for something that only ran in CI or was only read. Report a check you could not run as not run.
