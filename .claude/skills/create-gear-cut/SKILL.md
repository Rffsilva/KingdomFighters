---
name: create-gear-cut
description: Add or change a gear cut (a class play style stamped on class armor), its two stat lines, its 2 and 4 piece set bonus, a boss unique's cut, or one of the twelve gear attributes, with the data, the sim rule, the menus, tests and docs. Use whenever a class's set bonuses are designed in, a cut's lines or numbers change, a unique is given a play style, or an attribute is added, retired or retuned.
---

# Create a gear cut (or change the twelve attributes)

Design: [docs/design/equipment-and-loot.md](../../../docs/design/equipment-and-loot.md) (Cuts and set bonuses; Rarity and attributes). Decided by Ricardo 2026-12-04; numbers Proposed. The designed but unbuilt bonuses and unique reworks are in the gear review doc named in `docs/todo.md` (Itemization).

## Rules that never change
- A cut's id **is** the play style id in `data/skill_trees.json` (`styles`); never invent one. Three cuts per class, exactly one `default`.
- Nine lines only: damage, healing, guard, threat, health, mana, haste, control, summons. A cut gives a main and a small line. A new line is a design decision for Ricardo.
- Two pieces give a **plain number**; four give **one small rule**. Same rule for every fighter (PvP symmetry), integer math, every number in the data.
- Upgrade levels and the Chaos gamble are not part of this: Ricardo kept them as they are.
- Attribute codes never move: a kind is retired with `retired_into` (a tombstone), never deleted; an heir keeps the face (weapon or armor) and the size. `Effect` enum values are only added at the end.

## A set bonus
1. `tools/data/cuts.json`: add `two` and `four` to the cut. A plain line bonus is `{"line": "control", "percent": 15, "text": "..."}`; a rule is `{"rule": "<id>", "values": [...], "text": "... {0} ..."}`. Texts in plain words: seconds, percent, no frames.
2. `python3 tools/gen_cuts.py` writes `data/loot/cut_table.tres`.
3. A new rule id needs its code in `scripts/sim/gear_cuts.gd` and its call in `CombatSim` next to the Cleric's (`heal_mana_discount`, `heal_overflow_barrier`, `incantation_damage`, `hit_heals_ally`, `zone_guard`). Reuse a capstone's mechanic from `SkillUpgrades` where the bonus feeds one. New sim state must be copyable by `StateUtil`.
4. Tests: a case per bonus in `tests/test_cuts.gd` (2 pieces, 4 pieces, mixed tiers, a fighter without the cut unchanged).
5. Nothing to do in the menus: `CutView` reads the table (Armory card, compare card, Character panel, Recut tab).

## A unique's cut
`tools/gen_boss_uniques.py` writes `cut` on a unique **armor** piece (a weapon carries none); it counts as a piece of that cut and cannot be recut. Reworking the effect itself is `create-boss`'s unique step.

## An attribute
`tools/gen_attributes.py` holds every kind: its values, face, `lean_lines` (which cut lines it leans to) and, for a tombstone, `retired_into`. Regenerate, then `tests/test_attributes.gd` and `tests/test_attribute_rework.gd` (every code must load as a live kind). Update the Glossary's attribute rows.

## Gotchas
- `tools/gen_gear_tiers.py` and `tools/gen_boss_uniques.py` also rewrite `data/training_catalog.tres` and a few unrelated uniques: `git checkout` those files back after a run.
- Lines read `FighterStats.active_armor()`: a piece short of its requirement gives nothing.
- Every class has its set bonuses built (2026-12-04). A class's rules live in `scripts/sim/<class>_rules.gd` or `cut_rules_<class>.gd` with one-line hooks in `combat_sim.gd`; rule ids, functions and `FighterState` fields are class-prefixed; reworked unique effects are in `scripts/sim/unique_rules.gd`. After editing `tools/data/cuts.json` run `tools/gen_cuts.py`. One test file a class: `tests/test_cut_sets_<class>.gd`.
- A worktree needs `.godot` copied in and `godot --headless --path . --import` after a new `class_name`.
- Finish with `add-anything` (Glossary, saves and Online, tests, docs) and the tests `tools/tests_for_changes.py` names.
