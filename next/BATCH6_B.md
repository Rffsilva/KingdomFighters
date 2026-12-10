# Bug batch 6, bundle B (runs): 7 fixes

Played: dungeon floor 3 of every theme and the Deep at Depth 5 and 10 with a shield class holding Block and a Cleric tapping, the Open World (Scrapmoor, every camp, held Block, auto combat), a 20 minute Survivor run with a Wizard (cards, bosses, no errors), the Tutorial (every demo), the Training Room, the card and result pages at 844x390 and 667x375, a scan of 479 sim scenarios for NaN in the body motion (clean).

## Fixes

1. The new green Stamina bar was drawn over the XP strip and its "Highest level" / XP words (the strip still sat where the old two bars ended). The strip now sits under the Stamina bar. (`src/client/hud.ts`)
2. The gold counter over the bars read "12345 gold" with no separators while every other gold shows "12,345". (`src/client/hud.ts`)
3. A shield class (Hammer, Axe, Flail, Club) lost its AUTO tag on the Unique slot, but since the tap rule the game does fire its Unique strike in Survivor and with the Combat options on. The tag is back. (`src/view/snapshot.ts`, `src/client/hud.ts`, `test/modes/batch5_b.test.ts` follows the new rule)
4. The run lesson on the fall card said "You took 8 hits and never blocked" to a shield player who had blocked many: a held guard reports "parry", the coach only counted "block". Both count now. (`src/modes/run_coach.ts`)
5. The Tutorial said "Press special_1 to cast Fireball" (and special_2, special_3) in every Skill lesson: only "sp1" was known. It now shows your key, or "Special 1" on a phone. (`src/modes/tutorial_mode.ts`)
6. The one line tip stayed at the phone's place (top left) after the player went back to a keyboard or pad (a laptop with a touch screen, a phone with a keyboard), and its style was rewritten every tick. It follows the device and is set once per change. (`src/modes/fight_notes.ts`)
7. Closing the tab (or the phone killing it) in the middle of an Open World outing lost the outing's XP and coins, and in the middle of a Survivor run lost the whole run's pay; leaving by the menu paid both. The Open World banks on pagehide and when hidden (it pays only what is new, never twice), Survivor settles on pagehide. (`src/modes/world_main.ts`, `survivor_main.ts`, `survivor_mode.ts`)

## For others

- `src/ui/screens/training.ts:57` (bundle D): the Training Room toggle "Infinite dodges" now also makes the Unique and Block free (`stamina_free` in `combat_sim.ts:922`), so it should read "Infinite Stamina".
- `src/modes/kingdom_mode.ts:290` (bundle D): the first fight's phone line says "The arrow button dodges", but the Dodge button is the word "Dodge" since batch 5.
- Sim (bundle A, `combat_sim.ts:1621`): a guard break (Stamina too low to hold a blocked hit) turns the hit into a plain hit with no event, so nothing tells the player the guard broke (no word, no sound cue). A cue would be a feature.
- `src/sim/character_sheet.ts:19` still says "Precision" but nothing imports that file (the live one is `src/game/character_sheet.ts`): a stale copy.

## Not checked

- Real fingers and a real pad holding the Unique (bundle C's angle); only a keyboard hold was played (guard up, released, pose back to rest, tap strikes).
- Online runs; the Deep with a party.
- Open question for the owner of `snapshot.ts` (mine, left as is): a shield's Unique slot is "ready" at the Block cost (10) while a tap strike needs the Unique's own cost, so between 10 and the cost the slot looks ready but a tap does nothing (a hold works). Suggested: leave, the hold is what the slot is for.
- A 20 minute Survivor run with real fighting to the last boss (the bots did not kill it), Hal.
