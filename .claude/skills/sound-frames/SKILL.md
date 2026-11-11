---
name: sound-frames
description: Tries a candidate sound or music direction for Kingdom Fighters without changing the game - on a throwaway worktree, change the sound's levers (building blocks, flavor, voices, polish, music voices and a track), render a small slice (a set of hits, a parry, a cry, a UI click, a jingle, a minute of one track), and lay the candidates side by side with the current sound as listening files for Ricardo to pick. Use when a new direction for the sound or music is being chosen, or Ricardo asks "what if it sounded like X".
---

# Sound frames

The sound version of style frames: Ricardo chooses by hearing, not by reading. Frames change the same levers a real pass would ([sound-bible](../sound-bible/SKILL.md), "Where the sound is set"), so the winning frame is the start of the real work. A frame is never merged as it is.

## 1. Pick what to try
2 or 3 candidates, one sentence each ("Dark Souls: steel resonators, damp flesh thuds, low choir, slow strings"; "Diablo: gritty saturated thumps, cave drones, a lone guitar"; "Bloodborne: harsh, bigger room, organ and violins"), each aimed at the bible's known problems. Write them down before building any.

The slice (same in every candidate, so they compare): `hit_blunt_l/m/h`, `hit_slash_h`, `hit_fire_h`, `hit_holy_h`, `swing_blunt_h`, `block_ok`, `parry_ok_plain`, `parry_perfect`, `armor_clang`, `ko`, `pain_human`, `death_goblin`, `cast_arcane`, `area_quake`, `ui_select`, `jingle_victory`; and one track (the one most played: `courtyard`, or the Scrapmoor's), 60 seconds.

## 2. Build each candidate on a throwaway worktree
```
git worktree add ../kf-sound-<name> origin/main
cd ../kf-sound-<name>
cp audio/sfx.bank /tmp/claude-0/current.bank
```
Change the levers in `tools/audio/` (a new building block in `sfx_lib.py`, the `hit` / `flavor` / `parry_ok` / `voice` / `ui` recipes, `polish` in `sfx32.py`, voices in `synth32.py`, the track's function in `music_lib.py`). Render: `python3 tools/gen_audio.py --sfx` (about a minute) and `python3 tools/gen_audio.py --music <track>`.

## 3. Lay out
```
python3 tools/sound_audit.py audition /mnt/project-files/sound-review/frames/<name>.mp3 --bank /tmp/claude-0/current.bank --bank audio/sfx.bank --names "<the slice>"
ffmpeg -loglevel error -y -t 60 -i audio/music/<track>.ogg /mnt/project-files/sound-review/frames/<name>-<track>.mp3
python3 tools/sound_audit.py sfx --json /mnt/project-files/sound-review/frames/<name>.json
python3 tools/sound_audit.py music
python3 tools/sound_audit.py mix <the tracks of the frame>
```
Each file plays the current sound (A) then the candidate (B) for every sound in the slice.

## 4. Ask
Post the files (attached) with one line each on what it changes and what it costs to roll out (levers only, or every recipe). Put the pick on a decision card (`request_decision`) with a recommendation. Keep the worktrees until the pick is made, then delete them; the picked candidate's diff is the start of the first [resound-pass](../resound-pass/SKILL.md), rebuilt properly on the thread's branch.
