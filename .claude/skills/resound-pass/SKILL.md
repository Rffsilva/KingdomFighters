---
name: resound-pass
description: The steps for moving one lever or family of Kingdom Fighters' sound (a building block, hits, swings, one element's flavor, defense sounds, cries, statuses, UI, jingles, one music track, the mix or the volumes) into the chosen direction - change the lever, regenerate, audit and make before and after listening files, run the sound tests, update the docs and the sound bible, one PR per lever. Use for every sound rollout step once a direction is picked, and for any fix from a sound review.
---

# Resound pass

Once Ricardo has picked a direction ([sound-frames](../sound-frames/SKILL.md)), the game moves to it one lever at a time. Each pass is one PR of the same shape, so he can hear each in a minute.

Mastering and small speakers: `python3 tools/sound_audit.py speaker` and `python3 tools/audio/music_stats.py` (correlation, seams) after any change to the master chain (`music_lib.master_eq`, `widen`, `gen_audio.SFX_SR`).

Suggested order (most heard first): volumes and the Master slider; the building blocks (body, crunch, resonator) and hits; swings and defense (block, parry, armor, Barrier); cries; Skills by element (`flavor`, `weighty`, cast, shot, strike, area, ground); statuses and the rest of combat; wind up cues; UI and jingles; music track by track (the most played first: courtyard, Scrapmoor, the dungeons, boss, then the rest); ambience; the silent systems.

## 1. Before
- Read [sound-bible](../sound-bible/SKILL.md) and [create-sound](../create-sound/SKILL.md), and the Audio section of [docs/dependency-map.md](../../../docs/dependency-map.md).
- Keep the old sound: `cp audio/sfx.bank /tmp/claude-0/before.bank`, `python3 tools/sound_audit.py sfx --all --json /tmp/claude-0/before.json` (and `music --json` for a track).

## 2. Change
The lever first (the building block, `flavor` branch, recipe, `polish`, voice, track function, mix constant), then individual recipes that still stand out. Keep gameplay untouched: sound never changes timing or the sim. Keep every sound name (the map, the data and the tests find sounds by name); a sound no longer played is removed from the recipes, the gallery and `sound-list.md`, never left behind.

## 3. Regenerate and check
- `python3 tools/gen_audio.py --sfx` or `--music <track>`; commit `audio/` and `docs/content/sound-list.md`.
- `python3 tools/sound_audit.py sfx --json after.json`, then `diff before.json after.json`: the family's flags go away, body up, centroid and pitch down, chip share down (`recipes`). Music: `music`, `mix` (every track after a shared lever changed: beds, voices, percussion, master) and `music_stats.py` (loudness at the target, seams under 0.1).
- Tests: `tests/test_sound.gd` (every element, shape and race has its sounds; `test_combat_levels` keeps a swing under a hit and the feedback within 6 dB), plus anything the pass touched (Settings, `test_menu_nav` for a new slider). Then `tools/run_tests.sh` before merging.

## 4. Show and ship
- Listening file, before then after: `python3 tools/sound_audit.py audition /mnt/project-files/sound-review/passes/<lever>.mp3 --bank /tmp/claude-0/before.bank --bank audio/sfx.bank --names "<the family>"`; attach it to the reply and link it in the PR.
- Update [sound-bible](../sound-bible/SKILL.md) ("the current sound": move the family to its new state), [docs/design/audio.md](../../../docs/design/audio.md) and [docs/todo.md](../../../docs/todo.md).
- One PR per lever; merge on green (continuous development). Ricardo's ears on real speakers go on the hand-check list in the reply: the one file to play and what to listen for.
