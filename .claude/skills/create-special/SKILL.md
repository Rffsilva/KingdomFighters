---
name: create-special
description: Create a new Special (the LB / RB / LT moves, paid with Mana) for Kingdom Fighters, with frame data, Mana cost, cast shape, poise, projectiles, movement or invulnerability, arm motion, Training Room Character tab entry, tests and docs. Builds it from an archetype (Barbarian, Wizard, Ranger, Cleric, Gladiator, Crusader, Druid, Assassin, Scholar, Monk), picking its Skill type, stat requirements by tier and flavor. Use this whenever the user wants to add, design or prototype a Special (e.g. "a Druid Special where roots grab the enemy"), spell, special move, ability or technique (a fireball, a teleport strike, a charge, a reversal), even if they describe it in fighting-game or action-RPG terms rather than calling it a "Special". For a Super gauge move (1 to 3 bars, on RT) use create-super instead.
---

# New Special

A Special is an `ActionData` with `is_special = true`. It costs **Mana** (since 2026-12-03; no Stamina; only a control Special, one that Stuns, Roots, Knocks back 80 px or more or Interrupts, also has a short cooldown), deals Special damage (which builds the Super gauge), is cast on button release, and sits on LB, RB or LT (three Specials in a kit; each class pool holds 12 Specials, see `docs/content/skill-cut.md`). You'll turn an idea ("an ice spike that pops up in front of you") into frame data that sits next to Fireball, Lightning Dash and Dragon Punch, and build it so the user can try it in the Training Room.

Follow the shared workflow in `docs/content/workflow.md` and the archetype rules in `docs/content/skill-archetypes.md`. Read them first, along with `docs/content/balance.md`, `docs/content/data-reference.md` and the Specials section of `docs/design/skills.md`. Chart it first with the **create-skill** skill (the Skill star chart and budget from `docs/design/skill-design-guide.md`), and record its values in `docs/content/skill-charts.md`. This file covers what is specific to Specials.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new Special must be hooked into.

## Special rules
- **Archetype, type and requirements**: follow [docs/content/skill-archetypes.md](../../../docs/content/skill-archetypes.md). Pick the archetype (the one the user named, or inferred from the idea), the Skill's type (`required_class`: Melee 1, Magic 2, Holy 3, Ranged 4 from the archetype's weapon types, or Neutral 0 with its own `own_scaling` from the archetype's stats), and its **base requirement** (`requires_strength`, `requires_intelligence`, `requires_dexterity`, `requires_spirit`, a quarter of the old tier numbers, at least 3; the rest of its power comes from its Skill tree nodes, paid from the shared Skill budget, never from tiers). Follow-ups (`next_action`) keep the type. Attacks (Melee, Ranged) set `damage_percent` of the held weapon's damage; spells (Magic, Holy) and Neutral Skills set `damage`.
- `is_special = true` and a `mana_cost` (20 to 40; a stronger Special costs more). Run `python3 tools/gen_mana_costs.py` after `tools/gen_skill_pools.py`: it writes the cost and, for control Specials only, `cooldown_ticks` (8 s Stun, 6 s the others). Intelligence only makes the Mana bar bigger; Combo and Unique hits and time refill it.
- **Cast shape** (`cast_shape`: INSTANT, CAST or CHANNEL): spells, incantations and ranged projectile or area Skills are casts whose SF is the cast time, a standing multi-hit Skill is a channel, mobility and melee stay instant; set by `tools/gen_cast_shapes.py` (add the Special's rule there if it needs one). A Skill fires on release; a hit on a casting fighter can interrupt it only for the one Interrupt Special per archetype (`interrupts`).
- `poise` is **light, medium or heavy** (0–2). Never super or ultimate.
- `gatling_slot = 0`: Specials aren't in the chain. They are cast from the button, not chained.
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
- Higher damage or poise costs more Mana (and a longer cast time for a CAST; cast times run 0.4 to 1.5 s, `CAST_TIME_PERCENT` in `tools/gen_cast_shapes.py`; a pooled CAST Special's tree gets Patient cast and Snap cast from `tools/gen_skill_trees.py`).

Say in the proposal how the Special follows a Combo hit; a Special is not a cancel of the Combo's heavy any more, it is cast on release. If it is meant to link, check its SF (plus a projectile's travel time) against the hitstun of the hit before it.

## Art
- Add the id to `attack_motions` in `art/human/rig.tres`, picking a motion from its `motions` library: casts `cast`, pushes and beams `beam`, bursts `burst`, slams `slam`, rising attacks `uppercut`, raised-hand calls `raise`, heals `pray`, dashes `dash`, lunges `lunge`, spins `spin`, bow shots `bow_shot` / `bow_down`, multi-hits `barrage`, grabs `grab`. If none fits, add a new entry to `motions` (data, no code).
- **The picture is where it hits**: an effect is placed and sized by the hit (`HitShape`, the stage helpers `hit_center` / `hit_radius` / `hit_spot`), never by a constant; after adding or changing a Skill, its stage or its hitbox, run the `hit-look-audit` skill and commit `data/hit_look_audit.json` (`tests/test_hit_look.gd` fails on a missing, flagged or stale row).
- **Give it a look of its own** in `art/style/effects.tres`: its element in `elements` (every stage), and the shape of its projectile (`projectile_shapes`) or area (`area_shapes`) from the lists in `docs/design/art-style.md` (Skill effects), picked for what the Skill is (a thrown axe is an `axe`, a magic circle a `rune`), not reused from a Skill that only shares its numbers. Pick an arm motion in `attack_motions` (`art/human/rig.tres`) that acts it out. If no shape fits, propose a new one (art only). `tests/test_effect_looks.gd` checks it. Shapes that share a drawing stay alike: every crack in the floor goes through `_draw_floor_crack` in `arena_view.gd`, and the glow and floor light come from `EffectGlow` by themselves (see the `art-bible` skill, Effects). A new shape that looks like an existing one reuses its helper.

## Tests to add
Base them on the existing Special tests (`test_fireball_*`, `test_lightning_dash_*`, `test_dragon_punch_*`):
- It takes its Mana, refuses to start when Mana is short, and Combo and Unique hits refill Mana (tests/test_mana.gd shows the pattern); a control Special also starts its cooldown.
- It does what makes it special: a projectile flies its range and hits with its poise, a dash ends where it should, the invulnerable frames dodge an attack, the push distance, the follow-up.
- Any combo claim from the proposal (it links into a light, it combos after a heavy).

## Finish
Follow workflow steps 6–10:
- Add the Special to the Training Room catalog's `specials`, so it can be put on LB, RB or LT.
- Add it to the Specials table in `skills.md`, to the class pool spec (`tools/skill_pools/<archetype>.py`, `gen_skill_pools.py`: 12 Specials a class, so a new one replaces a cut one, `docs/content/skill-cut.md`) and give it a Skill tree (`python3 tools/gen_skill_trees.py`, `data/skill_trees.json`; it earns Skill experience from the damage it deals).
- Add a decisions-log entry.
- Add it to the mapped Skills table in `docs/design/soft-classes/archetypes.md` (type, archetype, requirement).
- Open the PR and merge it once checks pass (project instructions).
- Offer to give it to the Brigand or another enemy. The AI only uses Specials it has logic for, so check `scripts/sim/enemy_ai.gd` and say what it would need.

- A Special is rung 3 of the impact ladder: check its landing with [impact-pass](../impact-pass/SKILL.md).
