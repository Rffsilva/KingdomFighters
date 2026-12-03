---
name: add-anything
description: The checklist for adding anything new to Kingdom Fighters (a weapon, armor, Skill, archetype, gem, status, buff, race, NPC, menu, dungeon theme, drop, sound, setting, tutorial lesson...): its icon, sound, look, text, Glossary entry, the other systems that share space with it, Online and save compatibility, tests, docs and the to-do list. Use this whenever you build or change something the player can see, hold, fight or choose, alongside the matching create-* skill (or alone when none fits), and before you call the work done, even if the user only asked for "a new X".
---

# Add anything

A new thing is never just its own data. The game has many systems that list, draw, sound, sell, save, sync and explain things, and most of them find a new thing **only if someone remembers to hook it in**. This is the checklist of what to remember. Run it at the start (to plan) and at the end (to check), next to the `create-*` skill for the kind of thing ([docs/content/workflow.md](../../../docs/content/workflow.md) is the build order; this is the "did we touch everything" pass).

## How to use it
1. **Name the kind** of the thing (the headings in "By kind" below; a thing can be two kinds, e.g. a gem with a status effect). If it has no create-* skill, read the design doc of its system first (the table in `CLAUDE.md`).
2. **Find the neighbours**: take the closest existing thing of its kind and `grep -rn "<its id>"` over `scripts/ data/ art/ tools/ tests/ docs/` (and its class name, if it has one). Every file that lists it is a place the new thing probably belongs too. This finds hooks no checklist knows about.
3. **Go through "Always", then "By kind"**. Each line ends one of three ways: *done* (say where), *not applicable* (say why in a few words), or *deferred*: not built now, so it goes on the to-do list (step 14), never silently dropped.
4. **Many hooks are enforced by tests** (icons, sounds, race voices, the training catalog, Skill pools). Run every `tests/test_*.gd` early: a failure there is the checklist telling you what is missing. The lines below say which test.
5. **Report the result** in the last reply as one short list: what was covered, what is n/a, what was deferred.

## Always

**Design and data**
1. **Read its design doc** and the decisions log for what is already decided. If the thing needs a new mechanic or new frame data, [workflow.md](../../../docs/content/workflow.md) steps 2 and 3 apply: propose and wait.
2. **Data, not code**: tunable numbers are variables in `data/` (`.tres`); the id is unique snake_case; nothing in the code names the new thing. Use the `Add` (flat) and `Increase` (percentage) words exactly.
3. **Sim rules** (anything in `scripts/sim/`): integer math only, deterministic (no floats, no engine time or random), symmetric (any fighter can use it, players count as Normal-rank enemies). New sim state must be copyable by `StateUtil` (ints, bools, Vector2i, resources, arrays of those) and survive `tests/test_rollback.gd`'s save/load.

**What the player perceives**
4. **Icon**: every item has one, found by its id, made from data or the model, framed by the game (rarity, tier, +level, sockets), never baked. Kind by kind the generator differs, see "By kind" and [docs/design/item-icons.md](../../../docs/design/item-icons.md). `tests/test_item_icons.gd` and `tests/test_skill_icons.gd` fail without one. Check that the name stays one hover or focus away and that no icon replaces the numbers that decide a choice.
5. **Sound**: a weapon attack or Skill is sounded by its data ([audio.md](../../../docs/design/audio.md), `SoundMap`); `tests/test_sound.gd` fails if one is missing. A new element, effect shape or race needs its sounds in `tools/audio/sfx_lib.py` first, then `python3 tools/gen_audio.py` (commit `audio/`). Anything new that happens (an NPC's menu, a pickup, a UI step, a status, a reward, a boss mechanic) deserves a sound or a stated reason for silence. A new sound or track follows [sound-bible](../sound-bible/SKILL.md) (dark, heavy, no chip voices) and [create-sound](../create-sound/SKILL.md), and passes `python3 tools/sound_audit.py`. A new land, region or bed needs its signature and its space (`music_lib.LAND_TRACKS`, `data/audio/spaces.json`; create-sound says how). Sound is view-side: the sim only reports events.
6. **Look**: colors from `ArtStyle` (`art/style/kingdom.tres`), never hard-coded; effect looks in `art/style/effects.tres`; low-poly models in `tools/lowpoly/` through `tools/gen_lowpoly_art.py` ([art-style.md](../../../docs/design/art-style.md)). Open the generated PNGs and look at them. Check the other generated files did not change (`git status art/`).
7. **Words**: a name, a one-line description and a tooltip where the player meets it. Use the project terms (Skills, Specials, Supers, Super gauge, Add vs Increase; Ultimates, Mana, Stamina and parry are retired words). If it is a mechanic or a number the player must understand, it gets a **Glossary** entry (`scripts/game/glossary.gd`, numbers read from the data so the text stays true; `tests/test_glossary.gd`). Mechanics that need a lesson go in the Tutorial ([tutorial.md](../../../docs/design/tutorial.md), `data/tutorial/`).
8. **Controls**: usable with gamepad, keyboard **and** touch. A menu is a **grid** (`MenuNav`, [controls.md](../../../docs/design/controls.md#menu-navigation-built-2026-10-25)): same columns in every row, side by side windows are zones, check it with `tools/menu_audit.gd` and add the screen to `tests/test_menu_nav.gd`; it works with the stick steps, finger-drag scrolling (`scroll_support.gd`) and the mouse. The `controller-menus` skill has the rules for pad-first menus (default focus, B one level, Start / Close leaves, hints). Bindings are in `input_bindings.gd`, and the Settings controls page and `docs/design/controls.md` list any new one.

**Where it lives in the game**
9. **Every system that shares space with it** (use the neighbours from step 2 of "How to use it"). The usual suspects: the Training Room catalog (`data/training_catalog.tres`) and its presets (`data/presets/`), the Characters screen and the courtyard's gear chest, the Gemsmith and the Celestial Blacksmith, the level-up offers and Skill pools, enemies and soldier gear, loot and chest tables (`data/loot/`), dungeon themes, the Gatekeeper, the main menu, the HUD, the Info screen. Ask of each: should this new thing appear here, be sold here, be counted here?
10. **Everyone sees the same thing**: the **Duel Pit** Online (rollback netcode; Versus and Online Versus were removed 2026-12-03; a desync check fails if the sim reads anything not in its state), the **Online courtyard** (the room the host's browser runs; characters are sent as text by `CharacterSheet.to_code`) and **co-op** (dungeons, the Deep, Survivors, the Open World, sieges), which plays on `OwnerSession` (the owner decides: each machine its own fighter and the hits it takes, the host the monsters, soldiers, hazards' timing and the end; `?kf_net=rollback` is the `PartySession` fallback): a new party-visible thing needs the game's `owner_*` calls to carry its shared state (the world state or a note), a hazard that can hurt a player must also exist on the guest so the victim's machine decides, and its test runs on the fake bad link (`tests/test_owner_*.gd`, `OwnerModes`, `OwnerFloor`; probe `tools/owner_modes_probe.gd`); and the dedicated server ([online.md](../../../docs/design/online.md), [server.md](../../../docs/design/server.md)). If it cannot work online yet, say so and add it to the to-do list.
11. **Saves**: old saves must still load. Check `CharacterSheet` (and `to_code` / `from_code`), the character roster, the account store and the account chest (`user://account.json`, `AccountStore`), settings and tutorial progress. A renamed or removed id needs a migration or a fallback; a new field needs a default.

**Proof and paperwork**
12. **Tests**: a test for every new rule (`tests/`, the closest existing test as the model, registered in `_init()`), plus whatever the listed tests demand. Run `godot --headless --path . --import` first after a new `class_name`, then every `tests/test_*.gd`. All pass before you commit.
13. **Docs**: its design doc (table or section, marked built with the date), a dated line appended to `docs/decisions/<year>-<month>.md` (`docs-sync`), the benchmark table in [balance.md](../../../docs/content/balance.md) for weapons, armor and Skills, [data-reference.md](../../../docs/content/data-reference.md) for a new field, [tech.md](../../../docs/tech.md) if the Training Room or tools changed, and the summary in `CLAUDE.md` if the change is big enough to touch it. Regenerate the charts that list it (`tools/skill_chart.py`, `weapon_chart.py`, `race_chart.py`, `gen_skill_pools.py`).
14. **To-do list**: everything cut, stubbed or left for later is an entry in [docs/todo.md](../../../docs/todo.md) with its status and what it waits for. Run **todo-on-close** before closing: it also republishes the skills page if a skill changed.
14b. **Dependency map**: [docs/dependency-map.md](../../../docs/dependency-map.md) lists what must change when each system changes. Read the sections of the systems your thing touches at the start (it is the fastest way to find the neighbours of step 2 of "How to use it"), and at the end add the new thing's links there (new folder, generator, test, save field, or a system that now reads it). A hook you had to discover by grep that the map did not list is a missing line: add it.
15. **Balance only on request**: never tune or run a balance pass unasked. Say what looks off and, if useful, add an `on request` to-do entry.
16. **Ship**: branch, PR, merge once checks pass (project instructions; merging deploys the web build). The last reply says how to try it in the game and ends with the covered / n/a / deferred list.

- **Anything that hits and draws an effect**: the picture is where it hits and as big as what it hits; run the `hit-look-audit` skill and commit `data/hit_look_audit.json`.

## By kind
Only the touchpoints beyond "Always". Each kind's `create-*` skill, where there is one, holds the build steps.

**Weapon** (`create-<family>`): `WeaponData` with types, one scaling, weight; tiered weapons share the family's moves (`WeaponData.family`). Icon: `tools/gen_item_icons.py weapons` (`art/icons/weapons/<id>.png`). Arm motion in `art/human/rig.tres`; a bow is drawn in the off hand for art only (`off_hand_held`); a shield weapon sets `shield`, `shield_look` and a Block `defense` (see the Shield variant of `create-hammer`). Training catalog, presets of the archetype that uses it, gear tiers (`tools/gen_gear_tiers.py`) and the gear pool (`data/loot/gear_pool.tres`). Soldier weapons carry `soldier_unit` and stay out of the catalog. `tools/weapon_chart.py` and `weapon-classes.md`. Test: `test_every_weapon_attack_reaches_its_range`, `test_sound`, `test_item_icons`.

**Armor** (`create-armor`): `ArmorData` slot, type, requirement, defense or Barrier, weight; art folder = id; hair hidden by helms (`hair_hidden_by` in `rig.tres`). Icon: `gen_item_icons.py armor`. Tiers, the gear pool, soldier gear (`soldier_gear`), the Defense readout, the gear chest's carry capacity.

**Skill: Special or Super** (`create-skill` first, then `create-special` / `create-super`): chart it on the star chart and record it in `skill-charts.md`. Glyph: `SkillIcons` finds it from its effect look (or its buff, motion or weapon type), a new effect shape needs a glyph in `tools/lowpoly/skill_glyphs.py` and an `EffectLooks` entry. Sound by element and shape. Archetype pools are specs in `tools/skill_pools/<archetype>.py` (`gen_skill_pools.py`, then the chart script; `test_skill_pools`), a Skill tree and its Skill experience (`tools/gen_skill_trees.py`, `data/skill_trees.json`), the cooldown (`tools/gen_cooldowns.py`) and cast shape (`tools/gen_cast_shapes.py`) of a Special, the cut list (`docs/content/skill-cut.md`: a class holds 12 Specials and 5 Supers), the gear chest's Skills tab, the fight HUD's Skill bar, Training Room drop-downs, the Glossary if it brings a new status or buff, a Tutorial lesson if it teaches a new idea.

**Archetype**: `data/archetypes/<id>.tres`, a Training Room preset (`data/presets/`), a `tests/test_<archetype>.gd` like the others, 4 weapon/armor tiers, a Skill pool (12 Specials and 5 Supers, `tools/gen_skill_pools.py`), a starting kit (`tools/gen_starter_kits.py`), its armor type. Its icon is its starting main-hand weapon, so no extra art. The creator's archetype page, the Kingdom slots badge, the Gatekeeper's party.

**Gem or jewel**: a row in `tools/gen_attributes.py` and `python3 tools/gen_attributes.py` (writes `data/attributes/attribute_table.tres`, prices included); symbol and color in `tools/lowpoly/loot_glyphs.py` and `gen_item_icons.py gems` (3 sizes); the sim reads it through `GearAttributes`; the Gemsmith and the Glossary's Gems section read the table. Jewels: `data/loot/jewel_table.tres` and the Celestial Blacksmith. Check combining (3 small to 1 medium), the chest rolls (`ChestRoller`) and the account chest's size. Tests: `test_attributes`, `test_gear_levels`, `test_loot`, `test_chest`.

**Status effect or buff**: `data/statuses/<id>.tres` or a buff effect (`data/buff_tiers.tres`, 3 tiers); element, `EffectLooks.status_types`, a status glyph (`gen_item_icons.py status`; buffs: `BuffIcons`); the fight HUD's chip; the Glossary's status or buff section (`{s:<id>}` tokens); sounds; immunity and rank rules (root immunity, the shorter durations on higher ranks); soldiers and unit types that ignore it.

**Damage type or effect shape**: its colors in `ArtStyle` and `effects.tres`; sounds in `sfx_lib.py` (`test_every_element_has_sounds`, `test_every_effect_shape_has_a_sound`); a skill glyph; the Glossary's damage section; defenses that should resist it.

**Race or unit type**: `data/races/`, `data/units/`, the 8 multipliers inside the budget (`python3 tools/race_chart.py --check`); a look in `art/style/races.tres` (`RaceLook`) and a head in `tools/lowpoly/`; a **voice** (`sfx_lib.py` and `voiced_races` in `data/audio/sound_map.tres`, `test_races_have_voices`); soldier gear per rank; the Training Room dummy's pickers; the dungeon theme that needs it; the Glossary.

**NPC, courtyard building or Kingdom feature**: the layout (`data/kingdom/courtyard.tres`, `CourtyardLayout`, walls in `SimConfig.walls`), its painter, its door or counter and menu, a spot where the Online courtyard shows it too (or a to-do entry), the Esc menu, the Kingdom-mode HUD, the walk-up prompt on all three inputs. `tests/test_courtyard.gd`, `test_online_world.gd`.

**Menu or screen**: the main menu emblem (`tools/lowpoly/menu_glyphs.py`, `art/icons/menu/`), tiles rather than text where it lists items ([item-icons.md](../../../docs/design/item-icons.md)), controls on the three inputs, a screenshot with `tools/icon_shots.gd` (or the equivalent) in the PR, the Info screen if it explains itself.

**Dungeon theme, room kind, trap or gate** (`create-dungeon`): the theme's race, levels 1 to 4, previews and samples (`test_samples`), the generator kept deterministic (`DungeonRng`), `DungeonRunner` and `dungeon_painter.gd`, the Gatekeeper's list, loot and XP numbers, the preview tool's colors.

**Loot, drop or currency**: `data/loot_config.tres`, `data/loot/` tables, its pickup on the floor and its icon (loot glyphs), the account chest and the overflow sale, XP rules if it rewards, the Online room.

**Sound or music** ([create-sound](../create-sound/SKILL.md)): a recipe in `tools/audio/` and `python3 tools/gen_audio.py`, `sound_map.tres` only for overrides, the Settings Sound test, the sound list (`docs/content/sound-list.md`), commit `audio/`. A boss, land or anything tonal over music: the tune's rules (stings, `SoundScore`, `gen_audio.py --theme`, `tools/audio/theme_check.py`).

**Tutorial lesson**: `data/tutorial/lessons/` and `course.tres`, a demo for **Show me**, the card names the player's own buttons, `tests/test_tutorial.gd`.

**Setting or control**: the Settings page, defaults and saved value, the three input methods, the touch layout, the gamepad presets, `test_input_bindings`.

**Stat or rule in `StatRules`**: every number stays a variable, the readouts (character sheet, Defense readout), the Glossary, the Skill requirement display, soldier scaling and `tests/test_combat_sim.gd`.

## Keeping this checklist true
If you add a system that other new things must hook into, or a test that fails for missing content, add a line here and to the matching kind, in the same PR.

- Attack, Skill, Super, boss move or hit effect: its rung and the impact ladder's levers, see [impact-pass](../impact-pass/SKILL.md).
