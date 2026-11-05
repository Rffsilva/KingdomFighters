---
name: art-audit
description: Runs tools/art_audit.py on Kingdom Fighters art - sprite checks (every facing drawn, no empty layers, one canvas size per part, the web size budget) and per-scene numbers from a look book (flat fill share, tile repetition, saturation, value range) - and reads the results. Use before calling any sprite, area, effect or restyle change done, and to compare two look books by numbers.
---

# Art audit

Some art mistakes are easy to miss by eye and easy to catch by script: a facing never generated, a layer that came out empty, a canvas that changed size in one facing, the art folder growing past what the web build should carry. And the revamp's main complaint about the areas (they look like a paint drawing: big flat fills, a visible tile grid) can be put in numbers so a change can be tracked.

## Sprites
```
python3 tools/art_audit.py sprites [--check]
```
Walks `art/human`, `art/armor`, `art/weapons`. Reports: a part missing one of the 5 drawn facings (S SE E NE N; beards, jewelry and markings are front-only and skipped), a fully transparent PNG, a part whose canvas size differs between facings, and art/ over `ART_BUDGET_MB`. `--check` exits 1 on any problem; run it after regenerating art (`gen_lowpoly_art.py`, `gen_item_icons.py`, `gen_terrain_art.py`). A new kind of layer that is legitimately partial goes in `FRONT_ONLY` with a comment, never a blanket skip.

## Scenes
```
python3 tools/art_audit.py scenes <look book dir> [--json out.json]
python3 tools/art_audit.py diff before.json after.json
```
Per area shot (HUD bands left out):
- **flat**: share of 8x8 blocks with almost no detail. The baseline Scrapmoor is 0.72 to 0.82, the dungeons 0.37 to 0.53, the courtyard 0.16 to 0.19. Ground that reads as a place, not a paint fill, sits near the courtyard's numbers.
- **grid**: strongest repeat at a 16 to 64 px period. The dungeons' square tiles show here (0.25 to 0.40). Lower is less "tiled floor".
- **sat**, **val**, **val_spread**: mean saturation, mean value and the 5 to 95% value range. The art rule is a darker, less saturated world than the fighters; a ground with `sat` above the fighters' loses them.
- **colors**: distinct colors after quantizing. Very low means flat fills.

These are guides, not targets to game: a scene can hit good numbers and still look wrong. Report them next to the look book pictures ([look-book](../look-book/SKILL.md)), never instead of them.

## Readability check (by eye, each time)
In the look book's fight scenes, at 1x: can you find the player in under a second? Do enemies, telegraphs and projectiles stand off the ground? Is the HUD readable over the brightest ground? Write the answer in the reply.
