# create-animation: built notes

Part of the [create-animation](SKILL.md) skill.

## Body moves, throws, hits and KO (built 2026-10-26)
- A motion with `"unarmed": true` (kicks, knees, shouts) hangs the main weapon low (rest hold `lowered`); a motion with `"releases": true` hides the weapon from AF to the end of the move when the weapon's own attack is the throw (a Skill that throws a conjured knife keeps the weapon in hand). New body moves and throws need the flag.
- A hit snaps the head back (`hit_head_snap`) and keeps the weapon's rest hold; a KO kneels (`ko_squash`, `ko_lean`) with the weapon lowered.
- A dangling weapon's `rest_scale` shortens its chain while carried. `tests/test_animation_rig.gd` checks the rig's data is consistent; run it after editing `rig.tres`.

## Guards and bows (built 2026-10-27)
- A parry, block and blockstun hold the weapon in its **guard hold** (`SpriteRig.guard_holds`, `guard_hold_of`; blade, cross, dagger, wand, bow), same keys as a rest hold. Add a family to `guard_hold_of` when the default one-handed (`blade`) or two-handed (`cross`) guard reads wrong.
- A bow's weapon.png has **no string** (`STRINGLESS` in `tools/lowpoly/weapons.py`, regenerate bows with it); the painter draws the string and the arrow. A bow motion needs `"draw": true`, its windup pose being the full draw of the drawing hand. A new bow needs its family in `off_hand_held`, and a string color in `bow_string_of` when it is not cream.

## Hitbox match (built 2026-10-28)
- A melee strike is drawn where its hitbox is: the **first active frame is the first strike pose** (a longer strike path sweeps through the rest by the last active frame), and `CharacterPainter._strike_lunge` steps the fighter in (render only, `SpriteRig.strike_lunge_*`) when the weapon art is shorter than the reach the rules fix (light 90 / medium 135 / heavy 180).
- `godot --headless --path . --script res://tools/animation_audit.gd` prints every attack that is drawn short of (SHORT), beyond (LONG) or late to (LATE) its hitbox; `tests/test_animation_hitbox.gd` fails on any (flags: SHORT, LONG, LATE, SIDE). Add `facings=1` for all 8 facings, `skills=1 [weapon=<id>] [projectiles=1]` for the melee Skills (hand, foot or head against the box; a projectile Skill against its spawn point). Run both after changing a motion, a weapon model or a reach. `art_shots.gd moves ... hitboxes=1 ticks=12,13,14,...` draws the sim's hitbox over a strip, one column per action tick.

- Whips and flails (dangling chains) are audited too (2026-11-01): the chain's drawn tip against the box. A lash grows to its attack's reach (`stretch_ref` in its `dangling` spec: the reach it draws at rest, `CharacterPainter._chain_stretch`), so a new whip or flail needs one. The audit does not hold a chain to LATE or SIDE (it cracks out).

## Held weapons in front, one size (built 2026-10-28)
- A plain weapon's arm is drawn **in front of the body** unless the fighter faces away from the camera (N, NE, NW), so a two-hander is never hidden behind the torso (`CharacterPainter._posed`).
- A weapon is squashed along its length by the aim's foreshortening, but never below `SpriteRig.weapon_min_scale` (0.8) and never stretched, so it keeps one size in every facing.
- Check: `art_shots.gd holds weapons=<id>,... preset=<name>` (a row per weapon, all 8 facings; `move=light at=6` for a swing). Before / after: `docs/screenshots/animation/holds_*.png`.

## Hit recoil, the impact bite, the walk lean and the hair trail (2026-11-10)

`CharacterPainter._animate` reads the sim's push (`FighterState.push_total`) and hitstun to knock a hit fighter's upper body the way it was pushed, on a spring (`SpriteRig.hit_knock`, `hit_knock_stiffness`, `hit_knock_damping`, `hit_knock_max`, `hit_knock_head`), heavier for a longer hitstun (`hit_weight_ticks`, `hit_weight_min`, `hit_weight_max`). The attacker leans further through its hit freeze (`impact_lean`), a walking fighter leans forward (`walk_lean`) and hair trails the head (`hair_trail`, `hair_trail_max`). Tune these numbers in the rig, never in code; `tests/test_scene_light.gd` keeps them in range. Check a change with `tools/look_video.py record` (`hammer_closeup` has a Combo, a hit taken and a block).

## The impact ladder in motion (2026-11-11, impact pass)
An attack commits the body by its size, the rung of `ImpactWeight.rung` (1 Combo hit, 2 ender and Unique, 3 Special, 4 Super, 5 big Super). The rig's tables have one entry per rung (rung 2 is the look from before; rung 1 stays near the guard; bosses keep their own numbers): `rung_twist`, `rung_dip`, `rung_lean`, `rung_step` (the coil, dip, lean and step), `rung_head_lead`, `rung_overshoot` and `rung_hold` (the follow-through and how long RF holds the end pose), `rung_freeze_push` and `rung_off_throw` (the free off arm reaches out in SF, `off_reach_pose`, and is thrown back in AF, `off_throw_pose`). **Through the hit freeze the strike pose is held**: arms, lean, dip and head snap to their targets (no spring) and the body drives on into the target. **A Super gathers** in its SF (`gather_*`: crouch, squash, arms drawn in toward `gather_pose`, a slow rise to the release), through the motion families, never per Skill. **The victim sells the blow** by the rung `ArenaView` passes to `CharacterPainter.note_hit` (`victim_*`; a blow that does not stagger still jolts, `unflinched_knock`; a boss only `boss_knock`); the head and torso never leave the neck and hips (`head_reach_max`, `body_reach_max`). Check with `art_shots.gd moves ... opponent=dummy` (the freeze plays; `who=1` draws the victim, `gap=` sets the distance) and `tests/test_impact_motion.gd`. **Casters plant** (2026-11-12): a rung 3+ move with no weapon reach that is not a Melee Skill (a projectile, an area or a buff: `CharacterPainter._is_cast`) takes `cast_step` of the step and its coil is capped at `cast_twist_max`, under the 22.5 degrees where the body turns to the next facing, so a caster never shows its back through a long cast. **A long AF** (`long_active_ticks` or more) holds the step `active_step_hold` ticks, then eases it back to `active_step_rest` by the last AF frame.

- Attack motion by rung (coil, hold, victim knock) is the impact ladder's motion lever: see [impact-pass](../impact-pass/SKILL.md).
