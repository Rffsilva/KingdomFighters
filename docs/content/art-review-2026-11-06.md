# Art review, 2026-11-06 (main b3a40918)

Shot (pictures in project files art-revamp/review-2026-11-06): 22 look-book scenes (`/mnt/project-files/art-revamp/look-book/review-b3a40918/`), 4 clips (`/mnt/project-files/art-revamp/videos/review-b3a40918/`), audit numbers, `art_audit sprites --check` (0 problems, art/ 81 of 160 MB). Cloud xvfb renders, so colors and speed differ a little from his GPU.

**Looked at in full:** sheets of all areas and animation, plus full size: scrapmoor_camp, versus, warcamp_combat, courtyard_well, and frame sheets of fx_skills and crypt_fight. **Not covered (gaps):** each weapon class in all 5 facings, per-shape effect shots, races/bosses/familiars at size, icons and menus at phone size, motion judged frame by frame in the videos. Do these next.

## Audit vs baseline
Flat share fell everywhere the revamp touched: Scrapmoor 0.72-0.82 -> 0.40-0.48, dungeons 0.37-0.53 -> 0.29-0.50, gate hall 0.28 -> 0.16, courtyard 0.11-0.15. Not touched: **versus 0.58 flat, grid 0.44** (unchanged) and crypt_start 0.50. Dungeon `grid` went UP (Crypt .25 -> .37, Graveyard .25 -> .39, Warcamp .37 -> .46): the taller flagstones repeat visibly. Scrapmoor saturation is 0.52 vs 0.17-0.25 in the dungeons and 0.30 in the courtyard.

## Findings, ranked (most visible first), with the lever
1. **Scrapmoor is too saturated and the fighters blend into it.** Mean sat 0.52 (rule: world calmer than fighters). Olive goblins on bright green; the grass is still a tiled triangle pattern at 1x. Lever: `data/world/regions/scrapmoor.tres` palette, `terrain.py GROUND_TILES` contrast, `world_painter.gd` tint.
2. **Versus arena is untouched by the revamp**: flat dark brick grid, a pentagram, nothing else, no walls, no light, no vignette. It is also where the fx clips run, so every effect video shows this floor. Lever: `arena_view.gd` floor, reuse the dungeon flagstone/wall/shade path from `dungeon_painter.gd`.
3. **Dungeon floors read as repeating tiles** (grid .37-.46) and all six themes share the same flagstone with a tint; themes differ by color only. Lever: `terrain.py` floor variants (more per-tile variation, per-theme stone: bone/moss for Graveyard, packed earth for Warcamp, rock for Caverns, basalt for Forge) and `dungeon_look` palettes.
4. **Warcamp spike fences** draw as dense rows of thin yellow ticks that look like a barcode and fight the floor for attention. Lever: `dungeon_painter.gd` spike/fence draw, `dungeon_dressing.gd`.
5. **Courtyard mixes top-down ground with front-facing houses**, and the minimap sits over a training dummy and the yard. Lever: `courtyard_painter.gd` (building shadow and base, so they sit on the ground), HUD minimap placement.
6. **Scrapmoor props and landmarks are still flat outlined shapes** (pond, tents, carts, Beacon Mast), and a camp has few buildings: open ground still feels empty between camps. Already listed open in the art bible. Lever: `props.py` models, `world_painter.gd`.
7. **Effects over a plain floor**: glows and pools work, but the sleeping/idle Wizard-looking figures in Scrapmoor camp (purple with blue spikes) are unclear; nothing says "sleeping soldier". Lever: `world_alive.gd` camp idles.
8. **Open items from the bible, unchanged**: first Combo hit windup low in diagonal facings, `mace_strike` windup, KO fixed only for hammers/axes/clubs/stars (check other weapon classes in `anim_poses`: KO column shows weapons mostly attached, fine), walk has 4 leg frames. Lever: `rig.tres`, `character_painter.gd`.
9. **HUD over bright ground**: the quest text and minimap overlay compete with the scene in courtyard and warcamp (a gold banner over the fight). Lever: `create-ui` HUD layout, not art.

## Where the skills were unclear
- art-review step 2 says `look_video.py record` with no label hint on time: it takes about 3.5 minutes in the cloud for 4 clips. Say so.
- Godot is not installed in a fresh cloud session; the skills point at CLAUDE.md, which only says "download 4.7.1". Put the one-line install command in look-book.
- `art-pipeline` (portable skill) is not in the repo, so a reviewer can't check what it says. Say where it lives.
- No rule for reading cloud xvfb colors vs his GPU; saturation judgments (finding 1) need his machine to confirm.
- art-audit gives targets only for flat; give a grid and sat target per area so findings 1 and 3 are checkable.
- Rule 7 and the "floor things" rule have no check script; a grep or audit for hard-coded `Color(` in painters would catch rule violations.

## Fixed after the review (same day)
Findings 1 (Scrapmoor palette), 2 (Versus floor), 3 (per-theme floor stones), 4 (fence bars), 5 (courtyard contact shadows; the minimap and quest line overlap is HUD layout, left) are fixed in this PR. The coverage gaps: the Barbarian's Combo/Heavy/dodge in the SE facing and a lineup of every race and all 24 Fighters were shot and look right (the SE dodge crouch hides the head behind the held hammer: facing the camera, accepted); per-shape effect stills could not be made reliably, because `art_shots.gd arena special=<id>` only loads top-level `data/specials/<id>.tres` and a Skill cast by a preset that lacks its weapon type or stats never fires. Icons and menus at phone size were not shot. Both are on docs/todo.md.
