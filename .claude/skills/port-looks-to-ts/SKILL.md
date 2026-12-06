---
name: port-looks-to-ts
description: Port or extend the view side of Kingdom Fighters in the PixiJS client (next/src/client, next/src/view): icons, Skill and effect looks, sound cues, body animation, race looks. Use when a painter, SoundDirector, EffectLooks, rig.tres or icon rule changes in Godot, or a look in the new client does not match the Godot game.
---

# View-side port (icons, effects, sound, animation)

The view never touches the sim. Everything reads the sim after a step and returns plain data for the client; art-side data is exported JSON, not code.

1. **Data.** `npm run data` (in `next/`, Godot 4.7.1) exports `res://data`, `res://art/style` (effects, kingdom, races) and `res://art/human` (rig). Vector3 fields arrive as strings `"(x, y, z)"` (`parseV3`), colors as `{"$color": "#rrggbbaa"}`. `client/view_data.ts` installs looks, rig, sound map, races and `data/boss_builds.json` at boot.
2. **Icons** (`client/icons.ts`, `recolor.ts`, `palette.ts`): names by id (`icons/weapons/<id>`, `icons/armor/<folder>`); a Skill is its effect-shape glyph (`glyphKey`) recolored by element (`ELEMENT_COLORS` = ArtStyle element_colors) with corner marks. A new element or glyph rule in `skill_icons.gd` / `effect_looks.gd` means the same edit here.
3. **Sound** (`client/sound_director.ts`, `audio.ts`): hand port of SoundMap, ImpactWeight.rung and SoundDirector. The SnapshotBuilder emits `cue` events after every step. A change to `sound_director.gd` or `sound_map.gd` is made in both; `test/sound_cues.test.ts` fails when a cue names a sound `audio/sfx.bank` lacks. Music is LOW by default (Master 50%, music 45%, -10 dB trim, loudness curve = slider squared).
4. **Effects** (`client/effect_shapes.ts`, `effects.ts`): projectile shapes, area / strike / melee looks drawn from vectors in element colors, sized by the impact rung (`LADDER` = impact_weight.gd tables). The builder emits `skillfx` at a Skill's first active frame.
5. **Body language** (`view/fighter_motion.ts`, `client/arm_geometry.ts`, `client/character.ts`): `_animate`, `_pose`, `_twist_target` and `_arm_geometry` ported from `character_painter.gd` onto the rig numbers; state per fighter (springs, knock) lives in the `MotionBuilder`. Races draw their own folder (`look.ts`, `unit_bodies.ts`: update the list when a boss body folder is added; `test/look.test.ts` checks it).
6. **Check.** `npx tsc --noEmit`, `npx vitest run test/sound_cues.test.ts test/snapshot.test.ts test/look.test.ts`, then look: `npm run dev`, `play.html?class=wizard_staff&foes=5&level=20&race=troll&view=300` in headless Chromium (swiftshader) and read the screenshot. Not ported yet: chains (flail, whip), bow string and arrow, books, kicks, dodge ghosts, rim light, glows, sparks, bones piles (docs/todo.md).
