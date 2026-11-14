---
name: depth-pass
description: The depth cues that keep Kingdom Fighters from reading as flat 2D - one light, soft cast shadows, lit and shaded sides, ambient occlusion, terrain relief, clustered dressing, things that overlap the fighters, light sources with pools - and how to give any new area, prop, building or NPC all of them through the shared Depth helper. Use when adding or reviewing anything that stands in a scene, and whenever Ricardo says something looks flat or 2D.
---

# Depth pass

Ricardo, 2026-11-07: "Environments and NPCs still feel very 2D." The fighters are lit 3D renders; anything around them drawn as a flat shape with no shadow, no light side and no height reads as a painting under toys. This skill is the checklist every scene and every new thing in it must pass. Read [art-bible](../art-bible/SKILL.md) first.

## The one light
- The fighters' models are lit from the upper left and in front (`tools/lowpoly/mesh.py` `LIGHT`). Everything else uses the same light: `ArtStyle.shadow_dir` (where shadows fall, screen pixels per pixel of height: to the right and a little toward the camera, so a shadow peeks out beside its caster), `shadow_alpha`, `lit_side`, `shade_side` in `art/style/kingdom.tres`.
- Never hard-code a shadow offset or a shade color in a painter. Call `Depth` (`scripts/game/depth.gd`).

## The cues, and the call for each
| Cue | What it looks like | Call |
|---|---|---|
| Cast shadow | Soft dark blob at the foot plus a tapered shadow along the light, as long as the thing is tall | `Depth.cast(canvas, style, feet, half_width, height, strength)` |
| Box shadow | A building, wall or block's footprint swept along the light, in 2 to 3 soft layers | `Depth.swept(corners, reach)` |
| Lit and shaded sides | Lit left edge, shaded right part, darker toward the floor | `Depth.shade_face(canvas, style, face_rect)` after drawing the face |
| Ambient occlusion | A dark band where a block meets the floor | `Depth.occlusion_floor` / `occlusion_up` |
| Posts and poles | Lit left half, shaded right half | `Depth.shade_post` |
| Terrain relief | Slopes facing the light are lighter, the others darker, smoothly across cells | `WorldPainter.hill_light` / `_draw_hill_light` (Scrapmoor), the relief tiles in `tools/lowpoly/terrain.py` |
| Ground height | The ground is seen at the camera's angle, not from straight above: a drop toward the camera shows a front face (a riser), a drop away from it a lit lip and a soft dark band, either a shadow along the light | `Depth.ledge` / `ledge_line`; tiled floors `Depth.steps`; open land `Depth.cell_ledges` (terraces along a height field's contours, kept per cell); tiles rendered leaning to the camera (`tilted` in `tools/gen_terrain_art.py`) |
| Clustered dressing | Tufts, stones and junk in clumps, never sprinkled evenly, each with its own shadow | `WorldPainter._draw_clutter` (`CLUTTER`), dungeon dressing near walls |
| Overlap | Tall things stand in front of fighters at the right y (sorted props), walls turn see-through over a fighter | the area's `props()` (y-sorted by `ArenaView`), `DungeonPainter._hides_a_fighter` |
| Light sources | Every glow on the floor has a visible source (torch, brazier, lantern) and a warm pool under it | `DungeonDressing.draw_lights`, `ArenaView._draw_pillar_light`, courtyard `_draw_lamp` |
| Volume on people | NPCs are low-poly figures, not vector shapes | [create-npc](../create-npc/SKILL.md) |

## Checklist for a new scene or a new thing in one
1. Does it cast a shadow along the one light? Shadows are drawn before the caster, in screen space (no transform set).
2. Does every face toward the camera have a lit side, a shaded side and a dark foot?
3. Is the ground under it more than one flat color (relief tiles, hills, patches)?
3b. Does the ground have height (ground depth, 2026-11-10)? A room's floor sinks or rises in a step (`DungeonPainter._build_levels`), open land is cut into terraces (`WorldPainter._draw_terraces`), higher ground ends in a bank over water and mud (`BANK_HEIGHT`), a god's arena is a mound of rings (`ARENA_RINGS`), a paved field lies in shelves (`survivors.gd` `shelf_at`). All of it is **view only**: the sim's floor is flat and nobody's feet move, so a step stays between 6 and 18 px (`tests/test_ground_depth.gd`), comes from the map alone (never from the frame or a random call) and keeps clear of doors, roads, camps and landmarks.
4. Is dressing clumped, seeded by something fixed (the cell, the spot), so nothing wiggles?
5. Does at least one tall thing overlap the fighters somewhere in the scene?
6. Does every pool of light have its source on screen?
7. Shoot it with [look-book](../look-book/SKILL.md) before and after and look at the shadows at full size: on a dark floor a shadow needs more strength to read.

## Where it is applied (2026-11-07, ground height 2026-11-10)
Ground height: dungeon rooms and wall plinths (`dungeon_painter.gd`), every land's terraces and banks and every god arena's rings (`world_painter.gd`), the Survivor field (`survivors.gd`), the plain arena's platform (`ArenaView._draw_floor`), the courtyard's kerbs and yard daises (`courtyard_painter.gd`). Fighters (`ArenaView._draw_fighter`), courtyard NPCs, trees, pines, lamps, banner poles and every `_block` (`courtyard_painter.gd`), Scrapmoor props (`WorldPainter._shadow`, `_box`), goblin folk (`world_alive.gd`), dungeon walls (`DungeonPainter._draw_wall_casts`, darker caps `CAP_DARK`), the plain arena's pillars and braziers (`ArenaView._arena_pillars`, Versus and the Training Room).

## Ground height: what was learned (2026-11-10)
- A far or side edge is a soft dark band plus a faint lip, never a hard line: a thin dark line on the ground reads as a crack, a bright rectangle as a selection box.
- Contours through square paving read as scratches. Paved floors step along the tile grid (`Depth.steps`); only earth and grass follow a contour (`Depth.cell_ledges`).
- In an arena the ground must fall **away** from the middle (a mound): the party comes from the south, so only then do the risers face the camera. A bowl shows nothing but lips.
- The floor and ground tiles lean to the camera in the generator (`TILT`), fading out at the tile's border so tiles still meet; a stone's edge must be mitred (`stone_slab`) or the corners show as ticks. Re-rendering keeps the file count and size.
- A stone by stone edge (the courtyard's squares) gets its kerb stone by stone too: every half side of a stone with turf beyond it is a `Depth.ledge` (`CourtyardPainter._draw_kerbs`), and a path counts as paving so it runs up without a step. A smooth ring under a ragged edge never lines up.
- What lies on the floor has to know the levels: a rug shrinks to one level and decals keep off the tiles beside a step (`DungeonDressing.fit_to_levels`). Anything new laid flat on a stepped floor needs the same.
- The plain arena's lane is a platform (`ArenaView.PLATFORM_*`), each gate yard's staging circle a dais of its own slabs (`CourtyardPainter.DAIS_*`). Every floor is done; what is left is Ricardo's look at the heights (docs/todo.md).

## When Ricardo says something looks flat
Generalize (his rule): find which cue above is missing, fix it in the shared call, then check every other user of that call and every scene in the look book.

## Skill effects (2026-11-13)
Ricardo on the staged Skills: "Some things look very 2d also perspectives can be a bit weird. This is a 3 d game please make skills all 3d or at least 3d emulating." A Skill's effect is built from the depth kit `scripts/game/stages/stage_solids.gd` (guide: `scripts/game/stages/README.md`, "Depth kit"; standard: `arcane_sp_blackhole3d_stage.gd`, `faith_sp_bell3d_stage.gd`).
- The camera looks down: a circle lying flat is an ellipse, a round thing is a body of revolution (`solid_lathe`), you see the top of things.
- No icon in the air. An emblem becomes a low-poly object with a floor shadow, a mark on the floor with thickness, or goes.
- Keep the silhouette and give it volume (thickness, two or three tone planes, a lit rim, a cast shadow). A lump of balls is not a bull: the first pass lost impact that way and a joining pass had to restore it.
- Light (lightning, flames, glow) stays bright: layer it and give it a pool on the floor, never grey it.
- What surrounds a fighter has a far half behind and a near half in front; overhead things clear the head and the health bars.
- An animal comes from the creature kit `scripts/game/stages/stage_creatures.gd` (`StageCreatures.quadruped`, `bird`, `serpent`), never drawn by hand: big (a Super's at least 1.2 fighter heights), few, staggered in depth, running through the target.
- What stays on the field (a familiar, a companion, orbiting pieces, a lingering spirit) is smaller than a fighter with a faint glow; only its arrival may be big (Ricardo, 2026-11-14: "Careful with familiar sizes so that they don't spam the screen"; sizes in `scripts/game/stages/README.md`, Familiar sizes). A last check after any round reads all eight frames for faults only: nothing shows, covers the fighters or bars, spams, glitch, wrong subject.
- A shot the sim lands in a few ticks is flown by the view (`flight` helpers in the parts files), so the player sees it in the air, at the hit and after.
- Look rounds (2026-11-14): shoot every Skill, a reviewer per group judges sheets against four bars, a fixer works the list, then compare before against now and repair what got worse. The fixer checks a claim on all eight frames first; say which size to keep when asking to clear the health bars.

