---
name: create-skill
description: Design a new Skill for Kingdom Fighters (a Special, Super or Ultimate) with the Skill design guide's star chart, scoring its Damage, Cast time, Range, Area, Hitstun, CC, Displacement, Utility (and Poise for Specials), checking its budget against its category and its archetype's other Skills, recording the values, then building it with create-special, create-super or create-ultimate. Use this whenever the user wants to add, design or balance any Skill, chart or score an existing Skill, or asks how diverse or balanced an archetype's Skills are, even if they just describe a move ("a Druid move where roots grab the enemy").
---

# New Skill (star chart first)

Every Skill is designed with the **Skill star chart** from [docs/design/skill-design-guide.md](../../../docs/design/skill-design-guide.md). This skill is the entry point for any Skill: it charts the idea, checks its budget and its archetype's balance, and records the values. The build itself (frame data, data files, art, Training Room entry, tests, docs, PR) follows the category's own skill: **create-special** (X / B / Y, Mana), **create-super** (1 bar) or **create-ultimate** (3 bars).

Read first: the design guide, [docs/content/skill-charts.md](../../../docs/content/skill-charts.md) (every charted Skill), [docs/content/skill-archetypes.md](../../../docs/content/skill-archetypes.md), and the category skill's `SKILL.md`.

## 1. Category and archetype
- The category is the one the user names. If they don't, infer it (a Mana move: Special; a flashy 1-bar move: Super; a game-changing 3-bar move: Ultimate) and say which.
- Pick the archetype, type and tier as [skill-archetypes.md](../../../docs/content/skill-archetypes.md) says.

## 2. Chart the idea
Score every axis from 0 to 10 (**Proposed** scale), reading the numbers you propose (or the Skill's data, for an existing one) against the other Skills of the **same category**:

| Axis | Read it from |
|---|---|
| Damage | `damage` (spells, Neutral) or `damage_percent` (attacks), all hits and follow-ups together |
| Cast time | fast `startup` and little `recovery`: the faster and safer to recover, the higher |
| Range | how far it travels: projectile range (`speed × lifetime / 60` px), `move_distance`, `reach` |
| Area | how big its hitbox is: `half_width`, `area_radius`, projectile `radius` |
| Hitstun | `hitstun` (combo potential) and how safe it is on block (`blockstun` vs `recovery`) |
| CC | `hit_status` (Slow, Root, damage over time) and how strong and long it is |
| Displacement | `push_distance` (push back or pull in) on the targets it hits |
| Utility | everything else: invulnerable frames, `heal`, `self_buff` / `contact_buff`, `pass_through`, `rehit_interval` multi-hits, `next_action` follow-ups |
| Poise (**Specials only**) | light 1, medium 3, heavy 5 (**Proposed**; medium 3 is the guide's example). Supers and Ultimates have their own poise levels, so they don't score it |

The **budget** is the sum. Some axes are judgment calls: estimate, and say in one line why for any score that isn't obvious from the numbers.

## 3. Check the budget
- **Within the category**: compare the budget with the other Skills of the same category in `skill-charts.md`. Supers should all sit around the same budget, and Ultimates too (they don't cost Mana; the Super gauge is their cost). A Special's budget can vary, but it pays for it: more budget means more Mana and Stamina and a higher requirement tier. Flag a Skill well above or below its peers and say what to trade (e.g. less Range for more Area).
- **Within the archetype**: list the archetype's Skills of the same category with the new one, and their scores per axis. Each archetype should cover the axes evenly within each category: point out an axis it already leans on heavily (three long-range projectiles) or never touches, and whether the new Skill helps or hurts that balance.

## 4. Propose
Add to the category skill's proposal:
- The star chart table (each axis, Poise for Specials, the budget), next to the closest Skill of the same category.
- The budget check and the archetype check from step 3, one line each.
Then wait for the user's OK as the category skill says (new frame data always waits).

## 5. Build and record
- Build it with the category skill (create-special, create-super or create-ultimate), steps and tests included.
- Add the Skill's row to its category table in [skill-charts.md](../../../docs/content/skill-charts.md), and update the row if the user changes its numbers.
- The PR lists the chart values with the frame data.

## Charting existing Skills
To chart or review Skills that are already built (no new content): score each one from its data files as in step 2, write the rows in `skill-charts.md`, and report per archetype and category the budgets and which axes are over- or under-covered. Changing a Skill's numbers to rebalance it is a design change: propose it first.
