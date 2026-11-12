# Making a Weapon of a Class

The rules every weapon class skill follows (`create-bow`, `create-axe`, ... in `.claude/skills/`, one per weapon family). Each class skill gives its family's facts (archetype, types, hands, base damage, scaling, weight, move set and the files it already has); this file says how to turn a request into a weapon. The general content steps are in [workflow.md](workflow.md); the design is in [weapons.md](../design/soft-classes/weapons.md) (source of truth: if it and a skill disagree, the doc wins and the skill should be fixed).

Before calling a weapon done, go through the `add-anything` skill (`.claude/skills/add-anything/SKILL.md`): its icon, sound, tiers, loot pool, presets and the other places a weapon must appear.

## What a weapon is
A weapon is **only** four things plus its weight (decided 2026-10-15). **No unique effects**: no boosts to spells or Skills, no extra Super gauge or Mana, no special rules. If the user asks for one, say it breaks that rule and ask whether to make an exception (a design decision, logged in [decisions.md](../decisions.md)).

1. **Types** (categories): Melee, Ranged, Magic, Holy. Set by the family, as the flags `melee`, `ranged`, `magic`, `holy` on `WeaponData`. Types only decide which Skills the weapon unlocks.
2. **Base damage** (`WeaponData.damage`): set by the family's types and hands (table below).
3. **Scaling**: one `StatScaling` (`WeaponData.scaling`), whatever the types (100 = +1% damage per effective stat point). It converts into the wielder's Power, which scales every attack and Skill (decided 2026-10-16).
4. **A move set**: light (RB), medium (LB), heavy (RT), defense (LT). **Every weapon of a family shares the same move set**, frame data, reach, pushback and movement included.

Plus **weight** (`WeaponData.weight`), for equip weight and the Carry Weight stat.

So a new weapon of a family differs from its siblings **only** in name, base damage, scaling and weight (and its look).

## Base damage
**Melee 20, Ranged 15, Holy 10, Magic 5; hybrids average their two; two-handed +20%.**

| Types | One-handed | Two-handed |
|---|---|---|
| Melee | 20 | 24 |
| Melee and Ranged | 17.5 → **18** | 21 |
| Ranged | 15 | 18 |
| Melee and Holy | 15 | 18 |
| Melee and Magic | 12.5 → **13** | 15 |
| Ranged and Holy | 12.5 → **13** | 15 |
| Holy | 10 | 12 |
| Ranged and Magic | 10 | 12 |
| Magic and Holy | 7.5 → **8** | 9 |
| Magic | 5 | 6 |

- `WeaponData.damage` is a whole number, so the half values round **up** (**Proposed**, Claude's default; say so in the proposal). The two-handed +20% isn't applied by the sim: it's already in the table, so set the two-handed number directly.
- The prototype's built weapons still have their old base damages (e.g. Hunting Bow 10, Club 12, Wand 9) until a retune. A new weapon uses the table. In the proposal, compare its damage per move with the family's built weapon and note the gap, since the new one will hit harder or softer than its sibling until the retune.

## Scaling
- **Pure families**: the family's stat at 100, plus the secondary weight the family's built weapon already has (e.g. Wands: Magic Int 100, Dex 20; Bows: Ranged Dex 100, Spd 30). The class skill lists the default.
- **Hybrid families**: every type scales with **both** stats equally, **60 and 60** (an Axe: Melee Str 60, Dex 60; Ranged Str 60, Dex 60).
- Two-handed weapons get +20% on all their scalings from the sim (`StatRules.two_handed_scaling_percent`): don't add it to the weights.
- The class skill notes families that sit above or below the default (Colossal Weapons scale higher, Seals have the highest Holy scaling, Ceremonial Whips the lowest).

## Weight
The class skill gives the family's default weight (**Proposed** where no weapon of the family is built yet). Built for comparison: Wand 1, Catalyst 2, Hunting Bow 3, Staff 4, Club, Round Shield and Sacred Mace 5, Spear and War Hammer 6, Greatmaul 14.

## Reading a request
The user describes a weapon in plain words, e.g. "a bow with higher scaling with Dexterity but heavier weight and slightly lower base damage, called the Bow of Skills". Turn it into numbers:

1. **Family**: the class skill that triggered. If the request fits no family (a sword that isn't a Spellblade, a whip that isn't Holy), say which family is closest and ask; a new family is a design decision.
2. **Name and id**: the name as given, in Title Case; the id in snake_case (`bow_of_skills`). The id is the data folder and the art folder. Ids are unique: check `data/weapons/`.
3. **Start from the family defaults** (base damage, scaling, weight), then apply each change the user asked for. **Proposed** reading of the words (Claude's default, say it in the proposal):

| Words | Change from the family default |
|---|---|
| "slightly", "a bit", "a little" | 10% |
| no qualifier ("higher", "heavier", "lower") | 20% |
| "much", "a lot", "far" | 40% |
| "the highest" / "the lowest" in its family | above / below every sibling, by at least 10% |
| an exact number | that number |

   - Round to whole numbers (weights of a scaling round to the nearest 5).
   - "Higher scaling with Dexterity" raises only that stat's weight. "Higher scaling" with no stat raises every weight.
   - A stat the family doesn't scale with ("a bow that scales with Strength") adds that weight at 20 (no qualifier). Say it makes the weapon lean toward a hybrid.
4. **Exceptions are fine when asked for.** A base damage off the table or a weight off the default breaks "every weapon of a family has the same base damage"; the user asked, so build it as asked and note the exception in the proposal and the docs.
5. **Something only the move set could give** ("a faster bow", "a spear with longer reach", "a hammer that sets things on fire") would change the family's shared move set or add a unique effect. Say so, and offer the options: change the whole family's move set (every sibling changes too), or build it as a separate family (a design decision).
6. **Ask only about what you can't infer.** Numbers are proposed, not asked.

## The move set
- **If the family has a built move set** (the class skill names its files), the new weapon **reuses the same `ActionData` files**: its `light_attack`, `medium_attack`, `heavy_attack` and `defense` point at `res://data/weapons/<family weapon>/light.tres` and so on. No new actions, so arm motions (`attack_motions` in `art/human/rig.tres`), effect looks (`elements` and `projectile_shapes` in `art/style/effects.tres`) and the enemy AI already work for it.
  - When the built move set doesn't match the family's decided move set (the class skill says so), reuse it anyway and tell the user the family's decided move set isn't built yet; offer to build it for the whole family as its own step.
- **If no weapon of the family is built yet**, this weapon builds the family's move set from the class skill's description (decided parts as given, **Proposed** parts as defaults):
  - Put the moves in `data/weapons/<weapon id>/` (`light.tres`, `medium.tres`, `heavy.tres`, `parry.tres` or `guard.tres`, plus projectiles), with ids `<weapon id>_light` and so on. Later weapons of the family reuse them.
  - Start from the closest built weapon the class skill names and follow the rules below. Propose the frame data in a table next to it (workflow step 3) and wait for the OK.
  - Add the new action ids to `attack_motions` in `art/human/rig.tres` (copy the closest motions into new ones in `motions` so the family moves its own way), to `elements` in `art/style/effects.tres`, and to `projectile_shapes` (`arrow` for an arrow or bolt) or `area_shapes` there if a move fires a projectile or hits an area ([art-style.md](../design/art-style.md#skill-effects)).
  - Add the family's move table to the Weapons section of [equipment-and-loot.md](../design/equipment-and-loot.md), and a column to the weapon table in [balance.md](balance.md).
  - **Weapon Master pictures** (2026-11-12): start each purpose line of its enders and Uniques in `tools/gen_weapon_moves.py` with its job word (`reach:`, `crowd:` ..., `MoveDiagram.JOBS`), then render its poses with `python3 tools/gen_move_poses.py <family>`, reimport and commit `art/icons/moves/`; `tests/test_weapon_master_window.gd` fails until it has them (the `create-icon` skill's "Move diagrams and poses").

### Move set rules
- **Always 4 moves**: light, medium and heavy attacks plus a defense. Weapons **parry** (`kind` 1); shields **block** (`kind` 3, `is_shield = true`, with `block_stamina_drain_per_second`, `block_arc`, `guard_cancel_frames` and a `guard_counter`; see the Round Shield).
- **Gatling slots** light 1, medium 2, heavy 3. **Poise** light 0, medium 1, heavy 2. **Only the light** sets a proximity lock range (`auto_face_range`, 40 to 60); the medium, heavy and Skills use the light's. Every attack sets `dodge_cancel_on_hit`.
- **Damage percents** (`damage_percent`): light 60, medium 100, heavy 150; the defense 0.
- **Which scaling each attack uses** (`scaling_type`): leave it empty to use the weapon's first type (Melee, Ranged, Magic, Holy order); set it when an attack is of another type (a Spear's thorn burst is Magic, a Halberd's throw is Ranged).
- **Projectiles**: every attack has a melee hitbox, so a weapon attack that fires one has one reaching the attack's full range (90, 135 or 180, no step-in) and can still gatling; the projectile has its own hitbox and doesn't start a gatling. One attack hits a target once (melee or projectile, whichever first).
- **One-handed weapons** can go in either hand. Dual wielded, the off hand gives the medium and the defense, so a one-handed medium and parry must also work next to any main hand. **Check the off-hand combos** (main light hitstun ≥ off-hand medium SF + 2, off-hand medium hitstun ≥ main heavy SF + 2) and list which pairs combo.
- **Gatling combos**: light hitstun ≥ medium SF + 2, medium hitstun ≥ heavy SF + 2. The heavy's hitstun should cover the Specials' SF (heavy → Special cancel) and a melee Super's SF.
- **Range** (2026-10-17): every melee attack reaches **light 90 px, medium 135, heavy 180** (1, 1.5 and 2 body lengths) from the body's front. Set `reach` to where the weapon art's tip gets (never past the range); if that's short of the range, add a step-in for the rest: `move_distance` = range − reach, `move_start` 0, `move_frames` = SF, `stop_in_range = true`. An attack that fires a projectile sets `reach` to the range with no step; an area attack sets `area_radius` to 114 (1 body length + 24, whatever the button: it hits all around). Measure the art tip in the game (Training Room hitboxes on). See [balance.md](balance.md#attack-range-2026-10-17).
- **Identity**: fast and short (daggers) means low SF and RF, short reach; long reach (spears, halberds, whips) is paid for with SF or damage; heavy and slow (colossal, hammers) means big SF, RF, hitstop and push.

## Files to touch
For a weapon reusing its family's move set:
1. `data/weapons/<id>/<id>.tres`: a `WeaponData` (copy the family's built weapon) with `id`, `display_name`, `damage`, `weight`, `two_handed`, `is_shield`, the scalings as sub-resources, and the four moves pointing at the family's files.
2. **Art**: a builder in `tools/lowpoly/weapons.py` (a low-poly model hanging down from the grip at the origin: `shaft()`, `bands()`, `blade()`, `box()`, `sphere()`, `tube()`, a variant of the family's builder so siblings look related but distinct) and its entry in `WEAPONS` (canvas size in screen px). Run `python3 tools/gen_lowpoly_art.py <id>` and `godot --headless --path . --import`, check that only the new files changed (`git status art/`), and look at it with `tools/art_shots.gd`.
3. **Rig**: if the family is held in the off hand like a bow, add the id to `off_hand_held` in `art/human/rig.tres`.
4. **Training Room**: add the weapon to `weapons` in `data/training_catalog.tres` (an `ext_resource` line and an array entry). `test_training_catalog_follows_design_rules` then checks its moves, gatlings, shield combos and art.
5. **Tests** in `tests/test_combat_sim.gd` (register each in `_init()`):
   - Its stats: types, base damage, the scaling weights, weight, hands, and that its moves are the family's (`light_attack == <family weapon>.light_attack`, ...).
   - Its damage: the light's damage at 0 stats (`attack_damage`) and with stats (the scaling the user asked for, e.g. a Dexterity 20 bow deals more than the family weapon would at the same stats).
   - For a new family's move set, also: its full gatling is a true combo (based on `test_full_gatling_is_a_true_combo`), and anything unusual (reach, projectile range, movement, pull-in, area).
6. **Docs**:
   - The weapon table in [equipment-and-loot.md](../design/equipment-and-loot.md#weapon-types) (types, damage, scaling, weight), and a line under its family in [weapons.md](../design/soft-classes/weapons.md) ("Built: Bow of Skills").
   - [balance.md](balance.md)'s weapon scaling and weight table.
   - A dated entry in [decisions.md](../decisions.md), with any exception from the family rules.

Then run every test (workflow step 8), and ship (workflow step 10). This project merges its own PRs (project instructions), so merge once checks pass unless the user said otherwise.

## Things not built yet
- **Stat requirements to wield** are decided but not built: don't add fields for them. Mention the requirement you'd propose (the family's stats, growing with base damage and weight) in the docs as **Proposed**.
- **The two-handed +20% base damage** isn't in the sim: it's baked into the table numbers.
