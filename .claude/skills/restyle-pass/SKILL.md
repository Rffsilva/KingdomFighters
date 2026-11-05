---
name: restyle-pass
description: The steps for moving one family of Kingdom Fighters art (fighter animation, one area or dungeon theme, terrain and props, effects, icons, UI, weapons, armor, races, bosses) into the chosen look once a direction is picked - change the levers, regenerate, shoot before and after, audit, fix outliers, update the docs and art bible, one PR per family. Use for every art revamp rollout step after the style frames are picked.
---

# Restyle pass

Once Ricardo has picked a look ([style-frames](../style-frames/SKILL.md)) and seen the vertical slice, the rest of the game moves to it one family at a time. Each family is one PR of the same shape, so he can skim each in a minute. Order (Ricardo, 2026-11-05): **animation and areas first, characters later.**

## 1. Before
- Read [art-bible](../art-bible/SKILL.md) (the chosen look, the levers) and the family's `create-*` skill ([create-animation](../create-animation/SKILL.md), [create-sprite](../create-sprite/SKILL.md), [create-icon](../create-icon/SKILL.md), [create-ui](../create-ui/SKILL.md)).
- Read the family's section of [docs/dependency-map.md](../../../docs/dependency-map.md): what else draws or reads this art (icons rendered from models, the Glossary's pictures, shots in tests).
- Shoot the "before" look book for the scenes that show the family ([look-book](../look-book/SKILL.md)), unless the last pass's "after" is current.

## 2. Change
Lever first (the renderer, palette, painter or rig that owns the family), then individual models or motions that still stand out. Keep gameplay untouched: hitboxes, frame data, sizes in the sim, walls in `SimConfig.walls`, layouts. A change that moves a wall or a prop someone can bump into is not art: stop and ask.

## 3. Regenerate and check
- Regenerate everything the lever reaches (`gen_lowpoly_art.py`, `gen_terrain_art.py`, `gen_item_icons.py`, `gen_familiar_art.py`) and commit the PNGs.
- `python3 tools/art_audit.py sprites --check`; `scenes` on the after look book, `diff` against the before.
- Run the tests the family touches (art and painter tests, `test_item_icons`, `test_courtyard`, `test_effect_looks`, `test_world_scene`, the animation hitbox test for animation) and `tools/run_tests.sh` before merging.
- Phone size for anything in a menu or HUD ([ui-shots](../ui-shots/SKILL.md)).

## 4. Show and ship
- `look_book.py compare` before and after; attach the sheets to the reply and the PR (paths in `/mnt/project-files/art-revamp/passes/<family>/`).
- Update [art-bible](../art-bible/SKILL.md) ("the current look and its known problems": move the family to its new look), art-style.md, and docs/todo.md for anything left.
- One PR per family; merge on green (continuous development). Ricardo's eyes on real hardware go on the hand-check list in the reply, with the one thing to look at.
