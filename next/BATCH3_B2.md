# Bug batch 3, bundle B, round 2 (runs, fights, HUD)

1. Survivor's slots never showed the AUTO tag; they now show it for the kinds Survivor fires by itself (Combo, Unique, Skills; not the Super). `src/view/snapshot.ts`, `src/client/renderer.ts`, `src/modes/survivor_mode.ts`
2. The boss bar in dungeons read "Brigand" for every boss; it now shows the boss's own title ("Boom the Bomb King"). `src/view/snapshot.ts`
3. Survivor's level-up cards ran off the top and bottom of a small phone held sideways (667x375): the cards now shrink to three in a row and the page scrolls. `src/modes/card_overlay.ts`
4. Holding Interact, Enter or Space when a level-up card appeared (key repeat) took the card for you, and the next ones too; a held key now picks nothing. `src/modes/card_overlay.ts`
5. A result line promised "+N XP" to a level 30 fighter, who gets none; it now says nothing about XP there (Survivor and the Open World). `src/modes/rewards.ts`, `survivor_mode.ts`, `world_mode.ts`
6. With Hints off, a lost god arena showed no word on how to try again, and chest loot, coins banked and the Quartermaster's bill vanished with the hints; they now stay. `src/modes/world_mode.ts`
7. The Open World's map stayed at its old size after a window resize or a phone turned sideways; it now follows the screen. `src/modes/minimap.ts`

Tests: `test/modes/batch3_b2.test.ts` (1, 2, 5, 6).

## For others
- A god's arena shows no boss bar at the start: the god stands 1700 px away and the bar needs 1400 (`mode_kit.ts` `visibleSnapshot`, a design number; left alone).
- The Open World preset fighters have only two Skills: slot 3 shows an empty frame with a key letter (`src/view/snapshot.ts` `slot()` / the presets; not changed).
- "Brigand" on unit bars (`snapshot.ts` line 195) is still the other thread's.
- `tsc` reports the old error in `test/online/realm.test.ts(21,12)`.

## Not checked
Real pad and phone hardware, sound, a hidden tab for a minute (headless Chromium never hides; the shell caps catch-up at 4 ticks), Online parties, the Deep's sand clock running out (the card is in `kingdom_mode.ts`, not mine). Checked and clean: ten classes at levels 1, 12 and 30 in the dungeon, Survivor and the Open World (no undefined, empty or non-finite HUD values), 10 restarts and 8 falls without growth in Pixi nodes or DOM, tutorial text on keyboard, pad and touch, six floor-3 bosses, the twelve lands and arenas without errors.
