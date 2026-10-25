# Content Workflow

The steps every content skill follows (the weapon class skills `create-bow`, `create-axe`, ..., plus `create-special`, `create-super`, `create-ultimate` and `create-armor` in `.claude/skills/`). Weapon class skills also follow [weapon-classes.md](weapon-classes.md); Skill skills follow [skill-archetypes.md](skill-archetypes.md), and start with `create-skill`, which charts the Skill on the star chart of the [Skill design guide](../design/skill-design-guide.md) and records its values in [skill-charts.md](skill-charts.md). Each skill adds its own type-specific steps on top. An archetype's pool Skills (see [skill-pools.md](skill-pools.md)) are specs in `tools/skill_pools/<archetype>.py`: change them there and run `python3 tools/gen_skill_pools.py`, then `python3 tools/skill_chart.py`. Field details are in [data-reference.md](data-reference.md), numbers in [balance.md](balance.md).

**The checklist of everything a new thing must be hooked into** (its icon, sound, look, text and Glossary entry, the other systems that share space with it, Online and save compatibility, tests, docs, the to-do list) is the `add-anything` skill (`.claude/skills/add-anything/SKILL.md`). Read it with step 1 to plan, and go through it again before step 10; its "By kind" section lists what is extra for each kind of content.

## 1. Understand the request
- Read the design doc for the content type and [balance.md](balance.md).
- The user usually gives a short description ("a spear with a long-reach thrust"). Fill in everything else yourself, starting from the closest existing content. Ask only about gaps that would change the design (e.g. one- or two-handed, which poise a Special has), not about numbers you can propose.
- If the user gives exact numbers, use them as given. Still point out anything that breaks a design rule or a combo rule.

## 2. Check it fits the data
Map every part of the idea onto existing fields (projectile, movement, invulnerability, re-hits, follow-ups, buffs, push).
- **Fits**: go on.
- **Needs a small addition** (a new field on an existing resource, a new arm motion, a new value in an existing rule): it's fine to add it. Add it in `scripts/sim/` with integer math only, keep it symmetric (any fighter can use it), add a test for the new rule, and mention it in the proposal.
- **Needs a new mechanic** (charge attacks, counter stances, grabs that hold, summons, transformations, teleports, time rewinds, multiple projectiles at once, dual wielding, enchants): **stop**. Tell the user what the idea needs, roughly how big the change is, and the closest version that fits today's data. Build only after they decide.

## 3. Propose before building
Show a short proposal and wait for the user's OK:
- One line on the concept and how it plays (what it's for, how it differs from what exists).
- A table with the frame data and every number that matters, next to the closest existing content for comparison.
- Any combo rule it takes part in, checked (e.g. "light hitstun 14 ≥ medium SF 10 + 2: the gatling combos").
- Any soft guardrail it goes past, and why.
- New code, if any (step 2).

A weapon that reuses its family's built move set is only numbers (base damage, scaling, weight): show the proposal and build straight away. New frame data (a Skill, a family's first move set) waits for the OK.

Numbers you came up with are **Proposed** until the user confirms them. If the user changes something, update the table and confirm again only if the change breaks a rule.

## 4. Build the data
- Copy the closest existing `.tres` and edit it (format in [data-reference.md](data-reference.md)). Ids are unique snake_case.
- Use integers only. Never hard-code a number in a script that should be data.
- **Damage**: attacks (weapon moves, Melee and Ranged Skills) set `damage_percent` of the weapon's damage (defaults: light 60, medium 100, heavy 150); spells (Magic and Holy Skills) and Neutral Skills set `damage`. A new weapon sets its base `damage`.

## 5. Art
- **Arm motion**: add the action id to `attack_motions` in `art/human/rig.tres`, picking a motion from its `motions` library or adding a new one there (motions are data: a wind-up pose, the strike poses, the off arm's pose and flags), and say so in the proposal.
- **Sprites**: every sprite is a low-poly model: armor in `tools/lowpoly/armor.py`, weapons in `tools/lowpoly/weapons.py`. Run `python3 tools/gen_lowpoly_art.py <set or weapon id>` and `godot --headless --path . --import`. Use the item's id as its art folder name. Check the other generated files didn't change (`git status art/`).
- **Look at it**: open the new PNGs (and, for armor, compose them over the matching `art/human/base/` part, e.g. with Pillow) to check they line up and read clearly before moving on.

## 5b. Sound
Nothing to build: a weapon attack or Skill gets its sound from its data (damage type and shape in `art/style/effects.tres`, weight from its poise), see [audio.md](../design/audio.md). `tests/test_sound.gd` fails if a new action has none. Listen to it in Settings → Sound test, and if it sounds wrong add an override in `data/audio/sound_map.tres` (or a new sound in `tools/audio/sfx_lib.py`, then `python3 tools/gen_audio.py`). A new damage type or effect shape needs its sounds in the library first.

## 6. Make it playable in the Training Room
New content must be selectable in the Training Room's **Character** tab (Esc → Character) so the user can try it in the browser build. The tab lists everything in `data/training_catalog.tres` (`TrainingCatalog`: `weapons`, `armor`, `specials`, `supers`, `ultimates`):
- Add the new content to the matching list in `data/training_catalog.tres` (an `ext_resource` line plus an entry in the array).
- `test_training_catalog_follows_design_rules` then checks it against the design rules automatically (weapon moves, Special costs, Super and Ultimate invulnerability, follow-ups, armor art).
- The player's default loadout (`data/fighters/player.tres`) stays as it is unless the user asks to change it.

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
plus every other `tests/test_*.gd` (CI runs them all).
All tests must pass before committing.

## 9. Docs
- Add the content to its design doc table (weapons and armor in [equipment-and-loot.md](../design/equipment-and-loot.md), Specials, Supers and Ultimates in [skills.md](../design/skills.md)), with its frame data and what it does.
- Content tied to something not in the game yet (a boss that drops it, a shop, a quest) is written in the docs only: say so to the user.
- Add a dated entry to the Decisions Log in [decisions.md](../decisions.md) (e.g. "2026-10-14: New weapon: Spear (two-handed, long reach, slow heavy).").
- Add the new content to its benchmark table in [balance.md](balance.md), so later content is compared against it too. If a new field or motion was added, update [data-reference.md](data-reference.md).
- If the Training Room changed, update [docs/tech.md](../tech.md). If the prototype summary in `CLAUDE.md` changes, update it too.

## 10. Ship
- Work on a new branch from the latest `main` (e.g. `content/<id>`), unless you're already on a branch made for this work. Commit, push, and open a PR that lists the content with its numbers.
- **Merging to `main` builds and tests the web game; it reaches GitHub Pages when `live` moves up to `main`.** The user asked for continuous development (2026-10-12): merge once checks pass, unless they said to wait.
- In the final message to the user: what was added, the numbers, how to try it (Esc → Character), anything it needed beyond data, and the offer from step 7.
