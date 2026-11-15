---
name: create-special
description: Create a new Special (the X / B / Y moves that cost Mana and Stamina) for Kingdom Fighters, with frame data, Mana cost, poise, projectiles, movement or invulnerability, arm motion, Training Room Character tab entry, tests and docs. Builds it from an archetype (Barbarian, Wizard, Ranger, Cleric, Gladiator, Crusader, Druid, Assassin, Scholar, Monk), picking its Skill type, stat requirements by tier and flavor. Use this whenever the user wants to add, design or prototype a Special (e.g. "a Druid Special where roots grab the enemy"), spell, special move, ability or technique (a fireball, a teleport strike, a charge, a reversal), even if they describe it in fighting-game or action-RPG terms rather than calling it a "Special". For 1-bar or 3-bar moves use create-super or create-ultimate instead.
---

# New Special

A Special is an `ActionData` with `is_special = true`. It costs Mana and Stamina, deals Special damage (which builds the Super gauge but restores no Mana), and a heavy attack cancels into it on contact. You'll turn an idea ("an ice spike that pops up in front of you") into frame data that sits next to Fireball, Lightning Dash and Dragon Punch, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md` and the archetype rules in `docs/content/skill-archetypes.md`. Read them first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the Specials section of `docs/design/skills.md`. Chart it first with the **create-skill** skill (the Skill star chart and budget from `docs/design/skill-design-guide.md`), and record its values in `docs/content/skill-charts.md`. This file covers what is specific to Specials.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new Special must be hooked into.

## Special rules
- **Archetype, type and requirements**: follow [docs/content/skill-archetypes.md](../../../docs/content/skill-archetypes.md). Pick the archetype (the one the user named, or inferred from the idea), the Skill's type (`required_class`: Melee 1, Magic 2, Holy 3, Ranged 4 from the archetype's weapon types, or Neutral 0 with its own `own_scaling` from the archetype's stats), and its tier and stat requirements (`requires_strength`, `requires_intelligence`, `requires_dexterity`, `requires_spirit`). Specials are tiers I to IV. Follow-ups (`next_action`) keep the type. Attacks (Melee, Ranged) set `damage_percent` of the held weapon's damage; spells (Magic, Holy) and Neutral Skills set `damage`.
- `is_special = true`, a `mana_cost` (20–40) and a `stamina_cost` (10–20).
- `poise` is **light, medium or heavy** (0–2). Never super or ultimate.
- `gatling_slot = 0`: Specials aren't in the chain. They come after a heavy on contact, and continue the chain (its poise, the +20% Stamina).
- `super_cost = 0`, `is_gauge_move = false`, `cancels_anything = false`.
- Files go in `data/specials/<id>.tres`, with `data/specials/<id>_projectile.tres` if it fires one.

## What a Special can do with today's data
- **Fire a projectile** (`projectile`): single hit, or several hits as it travels (`max_hits`, `hit_interval`). A melee hitbox (`reach`, `half_width`) is optional: leave it at 0 for the projectile only, or give it one so it also hits up close (one attack hits a target once, melee or projectile, whichever first). Range = `speed × lifetime / 60` px.
- **Move** the user (`move_distance`, `move_start`, `move_frames`), forward or back, **through** enemies (`pass_through`) or stopping when it connects (`stop_on_contact`).
- **Invulnerable frames** (`invulnerable_from`, `invulnerable_frames`), e.g. a reversal invulnerable during its SF.
- **Hit several times** during AF (`rehit_interval`).
- **Chain into a follow-up** (`next_action`), which starts by itself, free, when it ends.
- **Push back or pull in** on flinch (`push_distance`, `push_frames`).
- **Buff the user on contact** (`contact_buff`).

Things like summons, teleports, status effects (freeze, poison, slow), buffs without contact, area attacks around the user, several projectiles at once, or charging are **new mechanics**: stop and explain (workflow step 2), offering the closest version that fits (e.g. "Teleport" as a fast pass-through dash with invulnerable AF).

## Balancing
Compare against the three existing Specials. Every strength is paid for somewhere:
- **Invulnerability** comes with a big RF (Dragon Punch: invulnerable 3 SF frames, RF 40, punishable even on hit).
- **Projectiles** are slow to start or weak (Fireball: SF 14, light poise, 10 damage).
- **Dashes through enemies** hit lightly, but can set up a link (Lightning Dash: hitstun 34 to turn and link a light).
- Higher damage or poise costs more Mana.

Check in the proposal that a **heavy → Special** cancel combos: the Special's SF (plus the time a projectile takes to reach a close target) stays under the Fists and Club heavies' hitstun (32 / 30). If the Special isn't meant to combo, say so.

## Art
- Add the id to `attack_motions` in `art/human/rig.tres`, picking a motion from its `motions` library: casts `cast`, pushes and beams `beam`, bursts `burst`, slams `slam`, rising attacks `uppercut`, raised-hand calls `raise`, heals `pray`, dashes `dash`, lunges `lunge`, spins `spin`, bow shots `bow_shot` / `bow_down`, multi-hits `barrage`, grabs `grab`. If none fits, add a new entry to `motions` (data, no code).
- **The picture is where it hits**: an effect is placed and sized by the hit (`HitShape`, the stage helpers `hit_center` / `hit_radius` / `hit_spot`), never by a constant; after adding or changing a Skill, its stage or its hitbox, run the `hit-look-audit` skill and commit `data/hit_look_audit.json` (`tests/test_hit_look.gd` fails on a missing, flagged or stale row).
- **Give it a look of its own** in `art/style/effects.tres`: its element in `elements` (every stage), and the shape of its projectile (`projectile_shapes`) or area (`area_shapes`) from the lists in `docs/design/art-style.md` (Skill effects), picked for what the Skill is (a thrown axe is an `axe`, a magic circle a `rune`), not reused from a Skill that only shares its numbers. Pick an arm motion in `attack_motions` (`art/human/rig.tres`) that acts it out. If no shape fits, propose a new one (art only). `tests/test_effect_looks.gd` checks it. Shapes that share a drawing stay alike: every crack in the floor goes through `_draw_floor_crack` in `arena_view.gd`, and the glow and floor light come from `EffectGlow` by themselves (see the `art-bible` skill, Effects). A new shape that looks like an existing one reuses its helper.

## Tests to add
Base them on the existing Special tests (`test_fireball_*`, `test_lightning_dash_*`, `test_dragon_punch_*`):
- It costs its Mana and Stamina, and can't start without them.
- It does what makes it special: a projectile flies its range and hits with its poise, a dash ends where it should, the invulnerable frames dodge an attack, the push distance, the follow-up.
- Any combo claim from the proposal (it links into a light, it combos after a heavy).

## Finish
Follow workflow steps 6–10:
- Add the Special to the Training Room catalog's `specials`, so it can be put on X, B or Y.
- Add it to the Specials table in `skills.md`.
- Add a decisions-log entry.
- Add it to the mapped Skills table in `docs/design/soft-classes/archetypes.md` (type, archetype, requirement).
- Open the PR and merge it once checks pass (project instructions).
- Offer to give it to the Brigand or another enemy. The AI only uses Specials it has logic for, so check `scripts/sim/enemy_ai.gd` and say what it would need.

- A Special is rung 3 of the impact ladder: check its landing with [impact-pass](../impact-pass/SKILL.md).
