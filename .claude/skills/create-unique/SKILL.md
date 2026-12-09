---
name: create-unique
description: Add or change a weapon's Unique attack (the Y move that costs Stamina; three signature Uniques per weapon family, each with one rule nobody else has), its Stamina cost, or the held Block of shield weapons - the data tables, the sim rule, looks, text, tests, goldens and the Hal check. Use whenever a Unique's rule or numbers change, a new weapon family needs its three Uniques, or Stamina, dodge or Block costs are retuned.
---

# create-unique (signature Uniques and Stamina, since 2026-12-09)

Ricardo's decisions (2026-12-09, numbers Proposed): Stamina pays the Unique, the dodge and Block; Agility (key `dexterity`) is the bar's size; every weapon family has **three signature Uniques, each with a rule of its own**; shield weapons **tap Y to strike, hold Y to block**. Design: [docs/design/weapon-customization.md](../../../docs/design/weapon-customization.md) "Signature Uniques" (the table as built) and [docs/design/combat.md](../../../docs/design/combat.md) (Stamina, Block).

## What a Unique's rule must be
- **One rule, nobody else's**: check the table first; a rule another Unique or a Skill already has is refused.
- Readable from the picture; it rewards a **choice of place or moment, never a fast reaction** (no timing windows).
- A boss is never moved, rooted, pulled, swapped or thrown. Same rule for every fighter that holds the weapon (monsters too).
- Every number is data. A new mechanic is proposed to Ricardo before it is built ([docs/content/workflow.md](../../../docs/content/workflow.md)).

## Where things are
| What | Where |
|---|---|
| The default Unique of a family | `tools/signature_uniques.py` (table), written by its generator |
| The second and third Unique | `tools/signature_picks.py`, `tools/gen_signature_picks.py`; `tools/gen_weapon_moves.py` leaves signature families alone |
| Shield families' Uniques | the same two tables (all three are in `tools/signature_picks.py`); their rules and the held Block are in `scripts/sim/shield_rules.gd` |
| Rules in the sim | `scripts/sim/signature_rules.gd`, `shield_rules.gd`, fields `ActionData.sig_*`; reuse zones, `chain_jump`, `pierce`, `line_zone`, pulls and statuses before adding a field |
| Stamina | `StatRules` (`stamina_*`, `block_*`), `ActionData.stamina_cost`, `tools/gen_stamina_costs.py` (it can reorder unrelated `.tres` files: revert those) |
| Tests | `tests/test_signature_uniques*.gd` (one function per Unique), `tests/test_stamina.gd`, `tests/test_held_block.gd` |
| Hal | `classes.signature_uniques`, `classes.signature_picks`, `classes.shield_block`, `classes.stamina` |

## Steps
1. Edit the table entry (rule fields, damage, `stamina`, `purpose`, `description`), add a `sig_*` field and a small rule only if nothing existing fits, run the generator.
2. Look, sound and motion: an effect look, a reused sound cue, the family's Unique motion (`add-anything`); zones must show in the new client.
3. A test function proving the rule (and a boss's immunity where it moves someone).
4. Port and prove: skill `sim-to-ts` (`npm run sim:gen`, `npm run data`, `node tools/bundle_data.mjs`, goldens once the sim is final, `sh tools/regen_anim_golden.sh`, `npm test`, `npx tsc --noEmit`).
5. Hal: add the pick to `classes.signature_picks` and run the four features above.
6. Docs: the table in weapon-customization.md, the decisions log, status.

## Gotchas
- A test that presses Y for one tick on a shield weapon now strikes; hold 12 ticks or more to block.
- Held Uniques (Staff, Scroll, Wraps, Halberd, Greatmaul) hold only in the new client; the Godot game and auto combat use a fixed hold.
- Rules that read Health use `max_health()` at run time, not the stats value.
- Fighters spawned in Hal's play page die from one hit: set their max health.
- Never run a Godot test while `npm run sim:golden` runs (up to 25 minutes); tests can rewrite `data/` files, check `git status`.
