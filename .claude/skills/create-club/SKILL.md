---
name: create-club
description: Create a new Club for Kingdom Fighters (Druid, Strength / Intelligence; Melee and Magic; one-handed) from a plain description, including its base damage, scaling, weight, the Clubs' shared move set, art, Training Room entry, tests and docs. Use this whenever the user wants to add, make or design a club, a cudgel, a gnarled branch, a druid's club or a one-handed wooden bludgeon, even with loose wording like "higher scaling", "heavier" or "slightly lower damage".
---

# Create a Club

Turns a request like "create a club with higher scaling, heavier weight and slightly lower base damage called X" into a finished weapon of the **Clubs** family.

Read [docs/content/weapon-classes.md](../../../docs/content/weapon-classes.md) first: it has the rules every weapon class follows (what a weapon is, base damage, scaling, how to read the user's words, the files to touch, tests and docs). Then follow [docs/content/workflow.md](../../../docs/content/workflow.md) (propose, build, test, ship). The family's design is under its archetype in [docs/design/soft-classes/weapons.md](../../../docs/design/soft-classes/weapons.md#the-families); if it changed since this skill was written, the doc wins.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new weapon must be hooked into.

## The Clubs family

| | |
|---|---|
| Archetype | Druid (Strength / Intelligence) |
| Types | Melee and Magic |
| Hands | One-handed |
| Base damage | 13 (12.5 rounded up) |
| Scaling (default) | Melee: Str 60, Int 60. Magic: Str 60, Int 60 |
| Weight (default) | 5 (like the Club) |

A hybrid: every type scales with both stats equally, so it needs both. A user's "more X scaling" raises X in every type.

## Move set (shared by every Club)

- **Proposed**: today's Club swings for the light and medium; heavy a swing whose impact makes roots burst from the ground in front of it (Magic); LT a parry.

**Built**: The Club's moves (Club Light, Club Medium, Club Heavy, Club Parry) are the family's move set. Its heavy is a plain swing, not yet the Proposed root burst, and the built Club is still Melee only (base 12, Melee Str 100). A new Club follows the family rule (Melee and Magic, 60 / 60); say the built Club would gain the Magic type in the retune.
A new Club reuses them: point its four moves at `res://data/weapons/club/` (copy `data/weapons/club/club.tres` and change only id, name, damage, weight, hands if needed and the scalings). No new actions, motions or AI work.

## Steps

1. Read the request: name and id, then each change from the family defaults (the word table in weapon-classes.md: "slightly" 10%, plain 20%, "much" 40%).
2. Propose: a table of types, base damage, every scaling weight and the weight, next to the family defaults and the family's built weapon (if any), with each change and any exception from the family rules. If the family's move set is built, the weapon is only numbers: show the proposal and build straight away (the user can change a number later). If this weapon builds the family's move set, add its frame data and combo checks and wait for the OK.
3. Build the `WeaponData` (and the move set if it's the family's first), the art, the Training Room catalog entry, the tests and the docs, as weapon-classes.md lists.
4. Run every test, commit, push, open the PR, and merge it once checks pass (project instructions).
5. Tell the user what was built, the numbers, and how to try it (Esc → Character).
