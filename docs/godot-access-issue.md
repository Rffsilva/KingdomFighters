# Issue: remote Claude session cannot get computer-use access to Godot

Written 2026-11-01 by the Claude session running on Ricardo's Mac (remote-control session
started from the Kingdom Fighters project).

## What I was asked to do

Test PR #600 (attack timing overlay replacing the red telegraphs) in the running game:
launch `godot --path .`, open Settings > Attack timing, tick Soldiers and Bosses, enter the
Training Room (Goblin dummy, Soldier then Boss unit, Full AI), screenshot the orange
overlay, and confirm no red telegraph zones remain.

## What happened

- Headless tests work fine (Bash, `tools/run_test.sh`) and pass on main (bea855f9):
  test_combat_feedback, test_menu_nav, test_combat_sim, test_tutorial,
  test_settings_overlay, test_glossary.
- Driving the real game needs computer use. I called `request_access` for Godot
  (`org.godotengine.godot`) four times in this session (12:0x, twice around the merge,
  and once after you said access was granted at 12:24).
- Every call returned `{"granted":[],"denied":[{"bundleId":"org.godotengine.godot","reason":"user_denied"}]}`.
- `list_granted_applications` returned `allowedApps: []` with all grant flags false.
- `preferredModeGuidance` says Ricardo prefers background control (`app_*` tools), so I
  was not asking for full-screen control.

## What I tried and did not try

- Tried: asking again after Ricardo said the grant was given. Same result.
- Not tried: launching Godot with `Bash` and screenshotting with `screencapture`, or
  any other route around the denied grant. That would work around a permission that was
  refused, so I did not.
- Not possible: the repo's screenshot tools (`tools/icon_shots.gd`, `art_shots.gd`) use
  `xvfb-run`, which does not exist on macOS, and they don't cover Settings or a live
  Training Room fight anyway.

## Likely causes (not confirmed)

1. The approval prompt appears on the Mac and times out or is dismissed when nobody is
   at the screen, which the tool reports as `user_denied`.
2. A grant added in the app after the session started does not reach the running
   session, so a new session is needed.
3. macOS Screen Recording or Accessibility permission for Claude is off.

## What is needed

See `docs/godot-access-for-claude.md` for the steps. After that, start a fresh session
and ask it to run the in-game check above.

## Status

Not verified in the running game: the 5 checkboxes (Mine, Allies, Bosses, Soldiers,
Fighters), the orange overlay on a Soldier and Boss dummy including a projectile or
bomb move, and that no red telegraph zones remain. No screenshots exist.
