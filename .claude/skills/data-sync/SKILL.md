---
name: data-sync
description: Use before and after touching a Kingdom Fighters generator or the data it writes (quests, Skill quests, Skill trees, cooldowns, cast shapes, transformations, trophy Skills, Uniques, weapon moves, gear tiers, pools): checks for drift between hand edits and generator output, and lists what must change together. Use whenever a data file under data/ or a tools/gen_* script is edited.
---

# Data sync

Much of `data/` is written by `tools/gen_*`. Hand edits and generators drift: `gen_uniques.py` would currently rewrite reach, width and movement on all 20 `data/weapons/*_unique.tres` (edit those by hand until it is resynced). A regeneration that silently overwrites a hand edit is the worst case.

## 1. Find the owner
Look the file up in [docs/dependency-map.md](../../../docs/dependency-map.md) section 18 (generators) and in the system's entry in `docs/status.md` (grep it). Main ones: `tools/gen_quests.py` (`data/quests.json`), `gen_skill_quests.gd` (`data/skill_quests.json`), `gen_super_modifiers.gd` (`data/super_modifiers.json`), `gen_transformations.gd` (`data/supers/forms/`), `gen_trophy_skills.gd` (`data/specials/trophies/`, `data/supers/trophies/`), `gen_uniques.py`, `gen_weapon_moves.py` (`data/weapon_moves/`), `gen_gear_tiers.py`, `gen_skill_pools.py` (from `tools/skill_pools/`), `gen_skill_trees.py` (`data/skill_trees.json`), `gen_cooldowns.py`, `gen_cast_shapes.py`, `gen_skill_swaps.py`, `gen_presets.py`, `gen_race_fighters.py`, `gen_attributes.py`. Docs that tools rewrite are never hand-edited.

## 2. Drift check
- Commit or stash your edits, run the generator into the working tree, and `git diff --stat`. An empty diff means the data and the generator agree. A non-empty diff on files you did not mean to change is **drift**: do not commit it. Either port the hand edit into the generator, or leave the generator and say the file is hand maintained (add the line to `docs/todo.md` as `ready`: "resync <generator>").
- Run it again after your change: the second run must change nothing (idempotent).
- Godot generators run with `godot --headless --path . --script res://tools/gen_x.gd`; after a new `class_name` run `--import` first.

## 3. Change together
- A **new quest goal or flag key** needs a stop in `QuestGuide`, a Glossary or plain sentence if players see it, and `tests/test_quests*.gd` / `test_guidance.gd`.
- A **new Skill, trophy or transformation**: run `add-anything`, plus `python3 tools/skill_purposes.py --check`, `skill_chart.py`, and the Skill book / quest data it joins (`SkillQuests`, then `python3 tools/gen_skill_trees.py`; a Special also `gen_cooldowns.py` and `gen_cast_shapes.py`). The tier upgrades and Super modifiers are replaced by the Skill trees.
- A **Skill removed or a Skill file added**: `python3 tools/skill_audit.py --check` (no Skill, projectile or buff file in `data/specials` or `data/supers` that nothing uses; `--dangling` for paths to missing files; `tests/test_skill_audit.gd` runs both).
- A **renamed save or stat key**: bump `CharacterSheet.STATS_VERSION` only if old saves must be dropped; add the migration and a test in `test_characters`, `test_vault*`.
- A **weapon move or Unique**: `tools/weapon_chart.py`, `tests/test_weapon_moves.gd`, `test_animation_hitbox` if frames change.
- New enum or id: every `match` that lists the old ones (grep the id), the sound map, icons.

## 4. Verify
Run the owning test (`pre-merge-check`) and `python3 tools/check_unused_tests.py`. State in the PR which generators were rerun and that the diff was clean.
