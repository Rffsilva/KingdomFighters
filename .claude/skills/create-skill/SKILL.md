---
name: create-skill
description: Design a new Skill for Kingdom Fighters (a Special or a Super of 1 to 3 bars) with the Skill design guide's star chart, scoring its Damage, Cast time, Range, Area, Hitstun, Duration, Displacement, Utility (CC, buffs and heals; and Poise for Specials), checking its budget against its category and its archetype's other Skills, recording the values, then building it with create-special or create-super. Use this whenever the user wants to add, design or balance any Skill, chart or score an existing Skill, or asks how diverse or balanced an archetype's Skills are, even if they just describe a move ("a Druid move where roots grab the enemy").
---

# New Skill (star chart first)

Every Skill is designed with the **Skill star chart** from [docs/design/skill-design-guide.md](../../../docs/design/skill-design-guide.md). This skill is the entry point for any Skill: it charts the idea, checks its budget and its archetype's balance, and records the values. The build itself (frame data, data files, art, Training Room entry, tests, docs, PR) follows the category's own skill: **create-special** (X / B / Y, Mana), **create-super** (1 bar) or **create-ultimate** (3 bars).

Read first: the design guide, [docs/content/skill-charts.md](../../../docs/content/skill-charts.md) (every charted Skill), [docs/content/skill-archetypes.md](../../../docs/content/skill-archetypes.md), and the category skill's `SKILL.md`.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the glyph, sound, pool, offers, HUD and text a new Skill must be hooked into.

## 1. Category and archetype
- The category is the one the user names. If they don't, infer it (a move paid with Mana: Special; a flashy gauge move: Super, 1 bar, or 2 or 3 for a game-changing one; Ultimates are retired) and say which.
- Pick the archetype, type and tier as [skill-archetypes.md](../../../docs/content/skill-archetypes.md) says.

## 2. Chart the idea
Score every axis from 0 to 10 with `tools/skill_chart.py`, so every Skill is scored the same way:
- Once the data exists: `python3 tools/skill_chart.py data/specials/<id>.tres` prints its scores, raw values and budget.
- Before the data exists (the proposal), score the proposed numbers by hand with the same breakpoints (the `BREAKPOINTS`, `CAST_FRAMES` and `POISE_POINTS` at the top of the script), then confirm with the script once the `.tres` is written.

What each axis reads (details in the script):

| Axis | Read from |
|---|---|
| Damage | every hit's damage, follow-ups and damage over time: `damage` (spells, Neutral) or `damage_percent` of a 15-damage reference weapon (attacks) |
| Cast time | SF + the last follow-up's RF: the faster, the higher |
| Range | projectile range (`speed × lifetime / 60` + spawn distance), or `move_distance` + `reach` |
| Area | hitbox width: 2 × `half_width`, 2 × `area_radius`, 2 × projectile `radius` |
| Hitstun | `hitstun` |
| Duration | seconds a planted projectile (speed 0) lives, or a rehit channel's active frames, past 15 frames |
| Displacement | `push_distance` (push back or pull in) |
| Utility | `hit_status` (CC: Root 5, Slow 1 per 10%, damage over time 2, times its seconds, x 1.5), invulnerable frames, `heal`, `self_buff` / `contact_buff`, `pass_through` |
| Poise (**Specials only**) | light 0, medium 3, heavy 6 (the user). Supers have their own poise level, so they don't score it |

The **budget** is the sum. If a score misreads the Skill (a judgment call the formula can't see), say why and add it to `SCORE_OVERRIDES` in the script.

## 3. Check the budget
- **Within the category**: compare the budget with the other Skills of the same category in `skill-charts.md`. Supers of the same bar count should all sit around the same budget (the Super gauge is their cost). A Special's budget can vary, but it pays for it: more budget means a longer cooldown and a longer cast time. The class pool is fixed at 12 Specials and 5 Supers (`docs/content/skill-cut.md`), so a new Skill replaces one. Flag a Skill well above or below its peers and say what to trade (e.g. less Range for more Area).
- **Mana cost** (Specials, back since 2026-12-03: 20 for the cheapest to 40 for the strongest, `tools/gen_mana_costs.py`; control Specials also wait 6 to 8 s): a bigger budget costs more. **Cast time is a scored axis and a lever**: `tools/skill_chart.py` scores a CAST Special on its cast bar, and its tree's Patient cast and Snap cast move that score (docs/design/skill-design-guide.md, "Cast time as a lever"). A CAST Special's cast time is its SF (`tools/gen_cast_shapes.py`). Its **base requirement** is a quarter of the old tier requirement (at least 3); more power comes from its Skill tree nodes, paid from the shared Skill budget.
- **Utility (CC part)**: pick the status from the archetype's own (the "Archetypes using it" column of the status table in [combat.md](../../../docs/design/combat.md#status-effects)); a new status is a new mechanic.
- **Within the archetype**: list the archetype's Skills of the same category with the new one, and their scores per axis. Each archetype should cover the axes evenly within each category (its average star is under "Archetype averages" in `skill-charts.md`): point out an axis it already leans on heavily (three long-range projectiles) or never touches, and whether the new Skill helps or hurts that balance.

## 4. Propose
Add to the category skill's proposal:
- The star chart table (each axis, Poise for Specials, the budget), next to the closest Skill of the same category.
- The budget check and the archetype check from step 3, one line each.
Then wait for the user's OK as the category skill says (new frame data always waits).

## 5. Build and record
- Build it with the category skill (create-special or create-super), steps and tests included.
- Once it's in a preset or the Training Room catalog, run `python3 tools/skill_chart.py` to add its row to [skill-charts.md](../../../docs/content/skill-charts.md); run it again whenever its numbers change. Then run `python3 tools/skill_purposes.py` and check the Skill's purpose is the one you meant ([skill-purposes](../../../docs/design/skill-purposes.md)); say the purpose in the proposal.
- The PR lists the chart values with the frame data.

## Charting existing Skills
To chart or review Skills that are already built (no new content): run `python3 tools/skill_chart.py` (add `--json <file>` for every raw value), and report per archetype and category the budgets and which axes are over- or under-covered. Changing a Skill's numbers to rebalance it is a design change: propose it first.

- A Skill's weight on screen, in motion and in the ears comes from its rung, never from a number of its own: see [impact-pass](../impact-pass/SKILL.md).
