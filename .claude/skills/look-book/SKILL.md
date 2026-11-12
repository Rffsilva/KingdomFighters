---
name: look-book
description: Shoots the same fixed scenes of Kingdom Fighters (every area and dungeon theme, the Scrapmoor, the courtyard, and animation strips of the main weapon classes) with tools/look_book.py, makes before and after sheets, and shows them to Ricardo. Use whenever an art, animation, area or effect change needs judging, before and after it, and at the start of any art revamp step.
---

# Look book

**Token budget (2026-11-12):** shoot the whole book only in a review or restyle Ricardo asked for. For one change, shoot only the scenes it touches, read the `art-audit` numbers first, and look at one contact sheet scaled to 1280 px wide, 3 images at most.

An art change is judged by eye, and eyes need the same pictures every time. The look book is a fixed list of scenes (`SCENES` in `tools/look_book.py`), shot with the game's own shot scripts (`tools/*_shots.gd`), so a sheet from today and one from next week line up scene for scene. Read [art-bible](../art-bible/SKILL.md) for what the pictures should look like.

## 1. Shoot
```
python3 tools/look_book.py list                                   # the scenes
python3 tools/look_book.py shoot <out dir> [--group areas|animation] [--only a,b] [--jobs 3]
```
- **Cloud**: needs Godot 4.7.1 (download it from the GitHub release if `godot` is missing, see CLAUDE.md) and runs every scene under `xvfb-run` by itself, about a minute for all 22. Run `godot --headless --path . --import` first on a fresh checkout.
- **Ricardo's Mac or Windows** (the real look, his GPU): through Remote Control (see [mac-testing](../mac-testing/SKILL.md)), with `GODOT=` set to the binary. Use it for the final check of a step, not for every iteration.
- Out dir: `/mnt/project-files/art-revamp/look-book/<label>-<short sha>/` (`baseline-dbc0a096` is the look before the revamp). It holds `<scene>.png`, `sheet_areas.png`, `sheet_animation.png`, `index.md` and `logs/`. A FAIL line means the shot script broke: read its log, fix the scene or the script, never drop the scene.

## 2. Compare
```
python3 tools/look_book.py compare <before dir> <after dir> <out dir>
python3 tools/art_audit.py scenes <dir> --json <dir>/audit.json       # numbers per scene
python3 tools/art_audit.py diff <before>/audit.json <after>/audit.json
```
`compare` puts each scene before and after (side by side, animation strips stacked) and makes sheets of them. The audit numbers (`flat`, `grid`, see [art-audit](../art-audit/SKILL.md)) back up what the eye says.

## 2b. Videos (motion can't be judged from strips)
```
python3 tools/look_video.py list
python3 tools/look_video.py record <out dir> [--only crypt_fight,hammer_closeup]
python3 tools/look_video.py compare <before dir> <after dir> <out dir>   # before on top, after below
```
Each clip is a steps file in `tools/play/look/` played through `tools/play_script.gd` with Godot's Movie Maker (`--write-movie --fixed-fps 60`), so every frame is kept and a before and an after line up frame for frame. Record the before on the commit before the change (a worktree), the after on the branch. Put them in `/mnt/project-files/art-revamp/videos/<label>/` and attach the compare mp4s to the reply. On Ricardo's Windows desktop (Remote Control, `C:\Development`) it needs ffmpeg (`winget install Gyan.FFmpeg`) and runs in a real window; that's the final check. Never change a clip's steps; add a new clip. Clips so far: `crypt_fight`, `hammer_closeup`, `fx_skills` (each preset's Specials and Super) and `fx_ground` (earthquake, Earthsplitter, sea of flames, fire carpet). A clip can cast any Skill: `preset <file> special=<id> super=<id>` in a steps file swaps it into the first Special or the Super slot (stills: `tools/art_shots.gd arena ... special=<id> super=<id>`). When a frame sheet of a video lands between casts, show stills at the moments that matter instead.

## 3. Look, then show
Open the sheets and the scenes you changed at full size. Say what got better and what got worse, scene by scene; don't call a change good from the numbers alone. Attach the compare sheets (and any full-size scene that matters) to the reply, and say where they were shot (cloud xvfb or his machine). Ricardo judges the look; the shots are so he can do it in one glance.

## Adding a scene
Add a line to `SCENES` when a new area, theme, boss arena or kind of motion matters to the look. Never change an existing scene's settings: old look books would stop lining up. Add a new name instead (`crypt_combat_2`). A scene that needs a new shot mode belongs in the shot script it uses, with its usage comment updated.

Monsters: `--group monsters` shoots each race's Grunt, Champion and Elite; the `monsters` video clip has a Champion of each race walk up and attack ([monster-art](../monster-art/SKILL.md)).
