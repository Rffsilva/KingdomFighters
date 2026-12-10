# Bug batch 6, bundle F (runs, round 2): 4 fixes

Played: Survivor to a fall and to a win card (barbarian, druid, cleric, with the page's clock and a refilled-Health bot), Play again twice, a mocked pad through Survivor's cards and result card, the Tutorial's lesson card, the Open World map and pause, the Training Room's pause pages, a dungeon chest card, the Deep at Depth 5 (pause, Try again twice, sand out), card texts of all ten classes (382 cards, no stale words), the first fight at 844x390 touch.

## Fixes

1. On a pad, a Survivor level-up card opened already on the second card when the stick was held right (the stick that was running the fighter): the held stick counted as a new push. A held stick or A now counts only after a release. (`src/modes/card_overlay.ts`)
2. On a pad, the Survivor result card opened with the focus on "Back" instead of "Play again" when the stick was still held right as the fighter fell; one press of A then left the run. Same cause, same fix. (`src/modes/result_overlay.ts`)
3. Restarting a Survivor run from the pause menu (or leaving it) played the defeat jingle although the run had not ended. It now plays only when the run really fell or was won. (`src/modes/survivor_mode.ts`)
4. On a phone held sideways in the first fight the coach line ("Left thumb moves...") overlapped the tracked quest note by about 12 px. The line sits lower on a phone. (`src/client/hud.ts`)

Hal: `dungeon.graveyard` and `dungeon.boss_floor` failed "the chest pays XP (0)" for a level 30 fighter, who takes no XP; the check now skips level 30 (not a counted fix). (`tools/hal/features/dungeons.mjs`)

## For others

- The "Floor cleared" card (`src/modes/kingdom_mode.ts` `summaryScreen`, bundle D) opens with the focus on the first loot tile, not on its "Go deeper" or "Back to the castle" button: with a pad or keys the hint says "A: Continue" but A does nothing until the player steps down. Fix: give the Screen `focus: ".btn"`. B does nothing on it either (by design, modal).
- Deep "Try again" rolls new curses and sand each time (12:00 then 8:00 with Fast sand at Depth 5): maybe intended, a question for the Deep's owner.

## Not checked

- A 20 minute Survivor run killing the last boss (the bots never did; the win card was reached by settling the run) and a god fought by a held-Unique class; falling and waking in the Open World; touch with two fingers; Online.
- Pad on the chest reveal beyond the focus order; two pads.

## Hal

- survivor.run PASS, world.scrapmoor PASS, world.barrowfields PASS, world.ember_marches PASS, world.warcamp/cinderspine/deepmoss/god_arena PASS (hal2: 6 of 6)
- training.room PASS, tutorial.lessons PASS, dungeon.fall PASS, dungeon.deep WARN (bot fell at Depth 1)
- dungeon.crypt WARN (bot fell), dungeon.graveyard and dungeon.boss_floor FAIL (stale XP check, fixed in Hal), dungeon.dressing, dungeon.descent, dungeon.tips, fight.hud_bits, classes.shield_block, phone.touch, phone.portrait, boss.effects PASS
