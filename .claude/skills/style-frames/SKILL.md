---
name: style-frames
description: Tries a candidate look for Kingdom Fighters without changing the game - on a throwaway worktree, change the look's levers (renderer, palettes, area painters, animation rig), regenerate, shoot the same look book scenes, and lay the candidates side by side with the baseline for Ricardo to pick. Use when a new direction for the art, an area or the animation is being chosen, or Ricardo asks "what if it looked like X".
---

# Style frames

A style frame is the game shot in a look it doesn't have yet, so Ricardo can choose by seeing, not by reading. They are made by changing the same levers a real restyle would change ([art-bible](../art-bible/SKILL.md), "Where the look is set"), so the winning frame is also the start of the real work. A frame is never merged as it is.

## 1. Pick what to try
2 to 4 candidates, each one sentence ("thick ink outlines and hatched shadows", "3/4 floor with tall walls and baked light"), each aimed at the problems in the art bible. Pick 3 to 5 look book scenes that show the problem (for the areas: `crypt_combat`, `scrapmoor_camp`, `scrapmoor_open`, `courtyard_well`; for the animation: `anim_hammer`, `anim_poses`). Write the candidates down before building any of them.

## 2. Build each candidate on a throwaway worktree
```
git worktree add ../kf-frame-<name> origin/main
cd ../kf-frame-<name> && godot --headless --path . --import
```
Change only the levers; keep the hack small and fast. Examples:
- Renderer: `tools/lowpoly/mesh.py` (`LIGHT`, the facet jitter, the shadow and highlight tint, an outline pass), then regenerate what the scenes show (`python3 tools/gen_lowpoly_art.py <sets>`, `python3 tools/gen_terrain_art.py`).
- Areas: the painter's floor, wall, light and dressing code (`dungeon_painter.gd`, `world_painter.gd`), and its palette resource.
- Animation: `character_painter.gd` (body turn, lean, step, squash) and the motions in `art/human/rig.tres`.
- Renderer without editing a file: `KF_MESH='{"AMBIENT": 0.3, "OUTLINE": 1.4, "RIM": 0.5}' python3 tools/gen_lowpoly_art.py base <sets> weapons` overrides any number at the top of `mesh.py` for that run (`RIM` is a back light for a rim, off by default). The renders are deterministic, so `git checkout -- art/` puts everything back. Four presets' sets plus base and weapons take about 4 minutes.
A candidate that needs new models for one frame is too big: fake it with what the levers give and say so on the sheet.

## 3. Shoot and lay out
```
python3 tools/look_book.py shoot /mnt/project-files/art-revamp/frames/<name> --only crypt_combat,scrapmoor_camp,...
python3 tools/look_book.py compare /mnt/project-files/art-revamp/look-book/baseline-dbc0a096 /mnt/project-files/art-revamp/frames/<name> /mnt/project-files/art-revamp/frames/<name>-vs-baseline
```
For animation, add a short clip when a strip can't show it: `tools/art_shots.gd moves` frames played in order (save the frames, join them with ffmpeg into a GIF or MP4).

## 4. Ask
Post one sheet per candidate plus one line each on what it changes and what it would cost to roll out (levers only, or new models too). Put the pick on a decision card (`request_decision`) with a recommendation. Keep the worktrees until the pick is made, then delete them; the picked candidate's diff is the start of the vertical slice, rebuilt properly on the thread's branch.
