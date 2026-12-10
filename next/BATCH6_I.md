# Bundle I (bug batch 6, round 3)

## Fixed
1. My Skills never gained experience and Skill quests never counted. They do now, in floors, the Deep, Survivor (a quarter share) and the Open World, saved with the fighter (`src/modes/skill_xp.ts`, `dungeon.ts`, `kingdom_mode.ts`, `survivor_mode.ts`, `world_mode.ts`, generated `src/game/super_tally.ts`).
2. Field bosses I beat were never remembered, so the story quest and "Boss hunter" could not finish (`world_mode.ts`).
3. Zul-Vahar's fall did not count as a god (`world_mode.ts`).
4. Quests finish on the floor, not only back in the castle (`kingdom_mode.ts`).
5. The Floor cleared card opens with a button in focus (`kingdom_mode.ts`).
6. On a phone the Floor cleared buttons were off screen; they now stick at the foot (`kingdom_mode.ts`).
7. Back in the creator goes to the first-fighter page (`hub_main.ts`).
8. The quest note overlapped the coach line on a phone held sideways (`client/kingdom_main.ts`).
9. The quest note is built from text, not HTML (`client/kingdom_main.ts`).
10. Glossary named retired things: Perfect Blocks, parries, side lanes (`scripts/game/glossary.gd`, `ui/data/glossary.json`).
11. Skill purposes and One Inch Finale said hitstun (`tools/skill_purposes.py`, `data/`).
12. Sixteen Skill cards said they push or knock foes back when they do not (`data/specials`, `data/supers`, `tools/skill_pools`).
13. Mending now reads "Increase your Skills' healing by {v}%" (`data/attributes`, `tools/gen_attributes.py`).
14. Sworn fighters text now says the gear and Skills are kept as sworn in (`glossary.gd`).

## For others
- Party win paid one of two winners: likely `src/online/results.ts` (bundle J).
- Dev-only 404 for Wizard legs `/art/legs_E_1.png` (in the pack manifest, not loose).
- `src/sim/character_sheet.ts` has a stale copy.
- Shield Unique slot shows ready at the Block cost, the tap needs the Unique cost.
- The Deep "Try again" rolls new curses. Suggested answer: keep.
- Godot `world.gd` uses the camp name "zulvahar" for the god flag, same mismatch.
- Hal `dungeon.tips` is flaky when the bot falls.
- Capstones that need a second press, a Shade or a kill are unplayed.

## Not checked
- A full Survivor win and the last boss.
- The 60 capstones.
- The touch keyboard legend (not reproduced).
- Online runs (bundle J).
- Story work strokes and orders were set by hand.
- Castle store sign "50,000 of 600" (only reachable with hand-set goods).
