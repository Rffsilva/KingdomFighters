# Bug batch 3, bundle B (runs, fights, HUD)

1. The cast bar showed the Skill's id ("ember_motes"); it now shows its name ("Ember Motes"). `src/view/snapshot.ts`
2. A Super with an empty gauge looked ready (its slot was never dimmed), and Skill costs ignored the Mana discounts; the slot now asks the sim for both. `src/view/snapshot.ts`
3. The Dodge slot stayed half dark whenever a charge was missing, even when Dodge could be used; it now drains only while no charge is left. `src/view/snapshot.ts`
4. The XP strip under the vitals was always empty in Survivor and the Open World; it now shows the saved character's XP plus what the run or outing has earned. `src/modes/rewards.ts`, `survivor_mode.ts`, `world_mode.ts`
5. In Survivor, a named fighter arriving ("wants a duel") gave no word; the banner is back. `src/modes/survivor_mode.ts`
6. A Survivor run that ended before the chest's time said nothing about why no loot came home; the card now says "Survive 5 minutes to bring loot home." `src/modes/survivor_mode.ts`
7. The Open World was silent about boss mechanics: the burrowing ground, the throne winding up and jamming, ritual fires going out and relit, a god's checkpoint with retries, the eaten carts, the shiny coin, an ambusher cleared, and the ambusher's name. All the old lines are back. `src/modes/world_mode.ts`
8. A beaten god's line did not name the title you win ("You are now ..."). `src/modes/world_mode.ts`
9. The Quartermaster did not say what the patch-up cost. `src/modes/world_mode.ts`
10. A dungeon floor made the renderer build a 15 KB key from the whole tile map on every frame (jank on phones); the floor now has a short key. `src/client/dungeon_view.ts`

Also (not counted): the HUD's XP strip and the boss poise strip are clamped to their bars. `src/client/hud.ts`

Tests: `test/modes/batch3_b.test.ts` (fixes 1 to 7).

## For others
- The HUD's Dodge slot has no picture: the texture "dodge" does not exist in `art/icons` (art thread). `src/view/snapshot.ts` asks for `dodge`.
- `tsc` reports one old error in `test/online/realm.test.ts(21,12)` ('gold.realm' is unknown); not from this batch.
- The Survivor slots do not show the AUTO tag although Survivor fires every kind by itself (`renderer.ts` takes the mask from the Combat options only).

## Not checked
Online parties in these modes; Battles and the Duel Pit (parked); a real pad on hardware (a mocked pad picked a card and moved the choice); sound.
