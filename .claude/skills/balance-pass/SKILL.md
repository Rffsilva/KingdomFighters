---
name: balance-pass
description: The Kingdom Fighters balance procedure, only when Ricardo asks for a balance or tuning pass: the stored rules, which sims to run, and a before and after table. Never start it on your own. Use for "balance", "tune", "too strong / too weak", "numbers feel off".
---

# Balance pass

Balance work is always `on request` (see `docs/todo.md`): do nothing here unless Ricardo asked for it in words. Numbers you change are `Proposed` until he confirms.

## Rules to keep (decided so far)
- Player scaling about equals monster scaling, slightly less; about 4 stat points a level feed damage growth like a soldier's Health (`curve_ladder`, `tools/gen_gear_tiers.py`). No diminishing returns: a point is a point (pure schools +3.4% a point, hybrids 126% base and +2.5% a point on both stats, `roles-and-stats.md`).
- Specials and Supers deal x2.5 of their old numbers; Skill growth is the Skill tree's nodes, not Super modifiers.
- Stamina pays only the dodge, the Unique and Block; Specials cost Mana (20 to 40; Combo and Unique hits and time refill it, Intelligence only makes the bar bigger; control Specials also wait 6 to 8 s), dodge has two charges; threat is damage x poise damage (shield weapons x2); Spirit sets the Super gauge size.
- Party scaling: +30% Health and +25% poise per extra player (max 8); Online Survivors +60% horde and +50% shard cost per extra player.
- Poise is not changed by gear or gems. One damage type, one Health bar.
- Survivors: chest only after 5 minutes or a win; Race Fighters at 40%; loot table in `docs/design/survivors.md`.
- Fights: targets in `docs/content/balance.md`.

## Procedure
1. State the complaint as a number (kill time, damage taken, run length, drop rate). Read the system's design doc and `docs/content/balance.md`.
2. Baseline before changing anything: `godot --headless --path . --script res://tools/balance_sim.gd -- 40` (Versus rounds), `tools/weapon_sim.gd -- 10` (split with `part=1/4`, add with `weapon_sim_sum.py`), `tools/survivor_sim.gd`, `tools/dungeon_sim_check.gd`, `tools/skill_quest_rates.gd` for quest rates, and the chart scripts (`weapon_chart.py`, `skill_chart.py`, `race_chart.py --check`). For Skills and their capstones: `tools/skill_tree_sim.gd` per class, then `tools/skill_tree_balance.py` (the band and what it cannot see: [skill-tree-balance.md](../../../docs/content/skill-tree-balance.md)). Pick the ones that cover the complaint. Run on a machine with Godot.
3. Change one knob at a time, in data or the generator (`data-sync`), never a hard-coded number.
4. Rerun the same sims. Report a before and after table with the targets.
5. Update the doc's numbers and the Decisions Log, mark `Proposed`, run `pre-merge-check`, and put "ask Ricardo to confirm" in the reply with the one number to feel in play.
