# The core loop and parked systems

Asked by Ricardo 2026-12-07 ("cut and polish before adding more"). Review: https://claude.ai/artifact/QkPsfiJjt2DUbCAw47iQD2. The "Decided" table is what is in force.

## The core loop
Walk the courtyard, go down a dungeon with friends, come back with loot and goods, grow the castle together. Core systems are polished first in the new client (`next/`): the courtyard, the six dungeons, the Online Kingdom and co-op dungeons, a fighter's growth (levels, gear, Armory, Skill book, Trainer, Celestial Blacksmith), castle buildings, the Tutorial.

Kept as they are (earlier decisions, not reopened): Survivor mode, the estate, the five jewels, upgrade levels, the Chaos gamble. The Deep, the Great Tree and the Training Room stay.

## Parked systems
A parked system is **hidden, never deleted**: its door leaves the title screen, its stops leave the courtyard or show a closed sign, its classes leave the creator. Code, data, saves and tests stay. Only Ricardo decides what is parked.

- The one list: `PARKED` in [`next/src/modes/parked.ts`](../../next/src/modes/parked.ts); `SYSTEMS` there says what each id hides (mode ids of `registry.ts`, courtyard spot ids, class ids, a closed sign).
- Readers: the title screen (`launcher.ts` through `openModes()` and `openClasses()`), the courtyard (`courtyard.ts` `spot()`, `courtyard_view.ts` name plates and NPCs).
- Preview in a browser without changing the list: `?parked=open_world,battles` (kept for that browser), `?parked=none`, `?parked=default`.
- Developer pages (Wave Fight, Castle menus) are off the door list; `?dev=1` on the title page shows them.
- Test: `next/test/modes/parked.test.ts`. The Godot build is not changed (the cutover retires it).

## Decided
| System | State | Date |
|---|---|---|
| Open World | **Open** (Ricardo picked "Keep it open"); joins the polish list | 2026-12-07 |
| Battles and the realm map | **Parked** (`battles`): the Marshal and the map table leave the courtyard, no Siege door in the Online room | 2026-12-08 |
| Duel Pit | **Parked** (`duel_pit`): the Pit Marshal, the stands and the duel marks stop working, no Duel buttons in the Online room | 2026-12-08 |
| Six hybrid classes | **Open again** (Ricardo, 2026-12-08 evening: "I can only choose 4 classes to start now"): all ten classes are on offer. The `hybrid_classes` id stays in `PARKABLE` and can be parked again | 2026-12-08 |
| Angler, Merchant, Armourer, Smith | **Parked** (`extra_trades`): the pond, stall, bench and forge stand unused; trade levels and stock are kept | 2026-12-08 |

The four parks of 2026-12-08 follow the review's recommendations after Ricardo's "a lot of idle tabs, please complete those"; he did not pick each one on a card, so each stays easy to undo: take its id off `PARKED`.
