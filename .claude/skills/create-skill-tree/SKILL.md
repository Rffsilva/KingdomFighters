---
name: create-skill-tree
description: Hand-design or change a Skill tree (4 plain nodes and 3 capstones, pick one, each capstone tied to a class play style) - the data in tools/data/skill_trees_hand.json, the fx keys, a new capstone mechanic in the sim, tests and docs. Use whenever a class's Skill trees are designed in, a capstone or node is added or changed, or a Skill tree effect needs a new rule.
---

# Create a Skill tree

Ricardo's rule (2026-12-04): every tree is designed by hand. Plain nodes are small (wider, cheaper, shorter cooldown); **capstones change how the Skill works, pick one**. A Skill is a function its fighter has; its capstones are the play styles that function serves. Design: [skill-upgrades.md](../../../docs/design/skill-upgrades.md) "Hand-designed trees with capstones"; the designs for all ten classes, the hybrid path and the Supers: the audit doc linked from [the spec](../../../docs/content/skill-tree-capstones-spec.md).

## Steps
1. **Design first, in words**: the class's three play styles (a hybrid: first parent, second parent, fused), then per Skill 4 plain nodes and 3 capstones. Honest costs: more reach or targets costs Mana, no cast bar adds a cooldown, added control adds the control cooldown. No twitch timing, plain words, seconds never frames. Class uniques stay where they belong (Mark: Ranger and Monk; heals: Spirit; `tests/test_class_identity.gd`). Show Ricardo before building.
2. **Data**: add the tree to `tools/data/skill_trees_hand.json` (`trees["res://data/specials/<id>.tres"].nodes`: `id, name, text, fx, parent, ranks`; a capstone has `capstone: true`, `style`, `parent: ""`, `ranks: 1`) and the class's `styles`. Run `python3 tools/gen_skill_trees.py` and commit `data/skill_trees.json`.
3. **Effects**: use the fx keys that exist (the spec lists them; `SkillUpgrades.apply_fx`, `_apply_heal_fx`, `_apply_zone_fx`). A new mechanic is a new exported field on ActionData / ProjectileData / BuffData, set only in `SkillUpgrades` on the baked copy (so replicas rebuild it from `baked_fx`) and read in `scripts/sim/` (integer math, numbers in `SimConfig`, state copyable by `StateUtil`, `StateCodec` where a neighbour is).
4. **Tests**: one assertion per new key (`tests/test_capstones_heal.gd`, `tests/test_capstones_zones.gd`), then `test_skill_upgrades.gd`, `test_skill_tree_screen.gd`, `test_cast_nodes.gd`, `test_class_identity.gd`.
5. **Look**: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/skill_tree_shots.gd -- out.png class=<class> skill=<n> capstone=<id>`.

## Gotchas
- A capstone opens at `capstone_points` (6) points. **Default build** (Ricardo, 2026-12-04): every tree names a `default_capstone`; the default build (`SkillUpgrades.default_picks`) takes it by itself at the seventh point, so a Skill the player never opens still gets a capstone. The player's own capstone wins over it; the tree screen marks it "Default" and lets any of the three be taken in its place. Pick the one that is pure upside solo: no new button habit, no added cost. Set it as `default_capstone` on the tree in `tools/data/skill_trees_hand.json` (the generator refuses a tree without one).
- A hand tree replaces the Skill's generated cast nodes: give a CAST Skill its cast choice as a capstone (instant with a cooldown, or a longer cast that hits harder).
- `charges` only does something on a Skill with a cooldown.
- In sim tests turn `health_regen` off (it swamps heal deltas); `infinite_specials` resets cooldowns every tick; test `damage > 0`, not `damage_percent` (it defaults above 0).
- A hold-to-channel capstone gives AI and auto combat nothing: do not make it the only way a Skill works.
