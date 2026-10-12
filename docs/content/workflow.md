# Content Workflow

The steps every content skill follows (`new-weapon`, `new-skill`, `new-armor`, `new-super`, `new-ultimate` in `.claude/skills/`). Each skill adds its own type-specific steps on top. Field details are in [data-reference.md](data-reference.md), numbers in [balance.md](balance.md).

## 1. Understand the request
- Read the design doc for the content type and [balance.md](balance.md).
- The user usually gives a short description ("a spear with a long-reach thrust"). Fill in everything else yourself, starting from the closest existing content. Ask only about gaps that would change the design (e.g. one- or two-handed, which poise a Skill has), not about numbers you can propose.
- If the user gives exact numbers, use them as given. Still point out anything that breaks a design rule or a combo rule.

## 2. Check it fits the data
Map every part of the idea onto existing fields (projectile, movement, invulnerability, re-hits, follow-ups, buffs, push).
- **Fits**: go on.
- **Needs a small addition** (a new field on an existing resource, a new arm motion, a new value in an existing rule): it's fine to add it. Add it in `scripts/sim/` with integer math only, keep it symmetric (any fighter can use it), add a test for the new rule, and mention it in the proposal.
- **Needs a new mechanic** (blocks, charge attacks, counter stances, grabs that hold, summons, transformations, teleports, time rewinds, multiple projectiles at once, dual wielding, enchants): **stop**. Tell the user what the idea needs, roughly how big the change is, and the closest version that fits today's data. Build only after they decide.

## 3. Propose before building
Show a short proposal and wait for the user's OK:
- One line on the concept and how it plays (what it's for, how it differs from what exists).
- A table with the frame data and every number that matters, next to the closest existing content for comparison.
- Any combo rule it takes part in, checked (e.g. "light hitstun 14 ≥ medium SF 10 + 2: the gatling combos").
- Any soft guardrail it goes past, and why.
- New code, if any (step 2).

Numbers you came up with are **Proposed** until the user confirms them. If the user changes something, update the table and confirm again only if the change breaks a rule.

## 4. Build the data
- Copy the closest existing `.tres` and edit it (format in [data-reference.md](data-reference.md)). Ids are unique snake_case.
- Use integers only. Never hard-code a number in a script that should be data.

## 5. Art
- **Arm motion**: add the action id to `attack_motions` in `art/human/rig.tres`, picking the closest motion. Add a new motion to `scripts/game/character_painter.gd` only if none fits, and say so in the proposal.
- **Sprites** (weapons and armor): add placeholder art to `tools/gen_placeholder_art.py` (a `draw_<thing>()` function and its `save()` lines) in the same simple style, then run `python3 tools/gen_placeholder_art.py` and `godot --headless --path . --import`. Use the item's id as its art folder name. Check the other generated files didn't change (`git status art/`).

## 6. Make it playable in the Training Room
New content must be selectable in the Training Room's **Loadout** tab so the user can try it in the browser build.

**If the Loadout tab doesn't exist yet**, build it first (once, then every later skill only registers into it):
- `scripts/game/training_catalog.gd`: `class_name TrainingCatalog extends Resource` with `weapons: Array[WeaponData]`, `armor: Array[ArmorData]`, `skills: Array[ActionData]`, `supers: Array[ActionData]`, `ultimates: Array[ActionData]`. Run `godot --headless --path . --import` after adding it.
- `data/training_catalog.tres`: lists all existing content (Club; the 4 leather pieces; Fireball, Lightning Dash, Dragon Punch; Super Fireball, Barrage; Rage Grab).
- A **Loadout** tab in `scripts/game/training_menu.gd`, between Training and Controls, with one choice per slot: Weapon (Fists = none, then the catalog weapons), Helm, Gloves, Chest, Pants (None, then the catalog pieces for that slot), Skill X, Skill B, Skill Y, Super 1, Super 2, Ultimate (None, then the catalog entries). Defaults come from `data/fighters/player.tres`. A change resets the round.
- `scripts/game/training_room.gd` keeps the chosen loadout and applies it to the player's duplicated `FighterStats` in `reset()`. The Loadout tab's armor choices replace the "Leather armor on the player" toggle (remove the toggle and `player_armored`).
- A test in `tests/test_combat_sim.gd` that loads `data/training_catalog.tres` and checks every entry against the design rules in [balance.md](balance.md): each weapon has all 4 moves with the right kinds and gatling slots; Skills have `is_skill`, Mana cost and no gatling slot; Supers cost 1 bar, no Stamina, SUPER poise, invulnerable from 0 for `startup` frames; Ultimates cost 3 bars, ULTIMATE poise, `cancels_anything`, invulnerable for `startup + active` frames; follow-ups (`next_action`) are `is_special`.
- Update the Training Room section of [docs/tech.md](../tech.md).

**Then** add the new content to `data/training_catalog.tres`.

The player's default loadout (`data/fighters/player.tres`) stays as it is unless the user asks to change it.

## 7. Enemies (offer, don't do)
After building, offer to give the content to the Brigand (`data/fighters/brigand.tres`) or another AI fighter, and to tune its AI profile (`data/ai/`) if the AI would misuse it. Only do it if the user says yes.

## 8. Tests
In `tests/test_combat_sim.gd`, add a test for anything the content does that a test doesn't already cover: its own behavior (it hits at its reach, its projectile flies its range, it's invulnerable when it should be, its push, its buff), plus its combo claims (the new weapon's full gatling is a true combo; the Ultimate's follow-up connects). Base new tests on the existing ones for the closest content. Register each new test in the list in `_init()`.

Run everything:
```
godot --headless --path . --import
godot --headless --path . --script res://tests/test_combat_sim.gd
godot --headless --path . --script res://tests/test_input_bindings.gd
```
All tests must pass before committing.

## 9. Docs
- Add the content to its design doc table (weapons and armor in [equipment-and-loot.md](../design/equipment-and-loot.md), Skills, Supers and Ultimates in [abilities.md](../design/abilities.md)), with its frame data and what it does.
- Add a dated entry to the Decisions Log in [decisions.md](../decisions.md) (e.g. "2026-10-14: New weapon: Spear (two-handed, long reach, slow heavy).").
- If balance benchmarks changed, update [balance.md](balance.md). If a new field or motion was added, update [data-reference.md](data-reference.md).
- If the Training Room changed, update [docs/tech.md](../tech.md). If the prototype summary in `CLAUDE.md` changes, update it too.

## 10. Ship
- Work on a new branch from the latest `main` (e.g. `content/<id>`), commit, push, and open a **draft PR** that lists the content with its numbers.
- **Merging to `main` deploys to GitHub Pages.** Merge only when the user says so.
- In the final message to the user: what was added, the numbers, how to try it (Esc → Loadout), anything it needed beyond data, and the offer from step 7.
