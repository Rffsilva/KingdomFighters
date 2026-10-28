---
name: create-buckler
description: Create a new Buckler for Kingdom Fighters (Ranger, Precision; Ranged; one-handed, an off hand that only blocks) from a plain description, including its scaling, weight, the Bucklers' shared block, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a buckler, a small round shield or any light off hand that blocks fast, even with loose wording like "faster block" or "heavier".
---

# Create a Buckler

Turns a request like "create a buckler with higher scaling and heavier weight called X" into a finished weapon of the **Bucklers** family (it replaced the Crossbows in the combat rework, stage 4).

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first, then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The off hand rules are in [docs/design/combat-rework.md](../../../docs/design/combat-rework.md#hands-main-hand-and-off-hand); if they changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)).

## The Bucklers family

| | |
|---|---|
| Archetype | Ranger (Precision) |
| Kind | Off hand (`WeaponData.off_hand_kind = BUCKLER`, `is_shield`): it blocks and has no attacks |
| Effect | The block comes out faster with Precision (`StatRules.off_hand_effect`), scaled by the piece's tier weight and upgrade level |
| Scaling (default) | Precision 100 |
| Weight (default) | 3 (**Proposed**) |

## Family files

The block is `data/weapons/wasp_buckler/guard.tres`, shared by every Buckler; the tiers are `poacher_buckler`, `wasp_buckler`, `falconer_buckler` and `stormfeather_buckler`, written by `tools/gen_gear_tiers.py`. A buckler is only numbers (scaling, weight, requirement) and a look: model in `tools/lowpoly/weapons.py` or `tier_weapons.py` (`_buckler`), rendered with `python3 tools/gen_lowpoly_art.py weapons` and `python3 tools/gen_item_icons.py <id>`.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md).
2. Propose a table of scaling, weight and requirement next to the family's built weapons, then build straight away.
3. Build the `WeaponData` (reusing `guard.tres`), the art and icon, the catalog entry, the tests and the docs.
4. Run every test, commit, push, open the PR, and merge it once checks pass.
