# Bug batch 5, bundle B: Runs (the Deep, dungeons, Survivor, Open World)

Played in headless Chromium (desktop 1280x720 and phone 844x390 touch) and by stepping the sim in the page: the Deep (Depths 1 to 10, sand run out, fall, Try again, pause), every dungeon theme and floor to the boss with a level 30 fighter, first fights of the six hybrid classes, whole Survivor runs (to 20 minutes with a level 20 fighter), Open World outings through every camp of five lands (field bosses, the god's gate, a fall, the gate out) with the save compared before and after, pause menus and a mocked pad in every mode page, Battles and the Duel Pit for crashes. No page errors were found in the parked modes.

## Fixed

1. The Kingdom's Great Tree did nothing for Survivor's and the Open World's chests: Lucky find, Loot sack and Early chest (Survivor), Camp raider, Rare find and Boss jewel (Open World) were never read. They are now, and "Survive 5 minutes to bring loot home" names the time Early chest leaves (for example "4 minutes 20 seconds"). (feast.ts, survivor_mode.ts, world_mode.ts)
2. Result lines read "+44501 XP, +3808 gold" with no separators, and the chest tiles said "Sold for 1200 gold" and "+1500" goods the same way. They now have them, as the castle does. (rewards.ts, chest_reveal.ts)
3. A fighter who fell on the way to the chest of a cleared floor (spikes, a roamer) was stuck: the hint still said "The floor is clear", the chest could not open for the fallen and no fall card came. It is a fall now, with the card. (dungeon.ts)
4. The Deep was silent about its sand: no opening line (Depth, theme, time, curses), nothing when the sand ran out ("Sand left: 0:00" for ever), and a clear never said "in time" or "late". All three lines are back, as in the Godot game. (dungeon.ts)
5. A dungeon floor never said its name and the way out, and nothing told of an ambush, a Race Fighter waking (its name card) or a roaming Race Fighter that saw you. (dungeon.ts)
6. On a phone held sideways the boss bar and its portrait sat on top of the tracked quest's note at the top left. The bar sits under it on touch. (hud.ts)
7. A shield's Unique slot (the Block) showed the AUTO tag in Survivor and with the Combat options on, though the game never fires a Block by itself. The tag is gone there. (hud.ts, snapshot.ts)
8. The Open World's small map on a phone ran 8 px over the Super button; it is 84 px now. (minimap.ts)

## For others

- `src/modes/kingdom_mode.ts` `payChest` / `summaryScreen` (about lines 66 to 87 and 460): the cleared-floor card says "+17,050 XP" to a level 30 fighter (the same cause as batch 3 fix 39: the card should show 0 / hide the line when the sheet is at the top level, use `xpGiven` from rewards.ts); the Deep's card is titled "Floor cleared" and never says "in time" or "late" nor "Late: nothing new opens." (Godot `_run_note`); the card's loot tiles are fine.
- `src/view/snapshot.ts` line about 632, owner of the art: the Dodge slot asks for the texture "dodge", which is no file, so the Dodge button is an empty frame on every page (art thread; not drawn by me).
- `src/online/results.ts` line 49: Online Survivor's "Survive N minutes" and its chest ignore Early chest and the Tree's Survivor perks (same as fix 1); `unique_misses` (the pity count for uniques) is passed as empty everywhere (dungeon `payChest`, Survivor, Open World): a missing old-game feature.
- Data (rules owner): the Druid's starting Club `sharpened_branch` has no shield (`has_shield()` false) though the design says every Club comes with one; Mogrash the Mountain (Troll Caverns floor 3) regenerates faster than a gearless level 30 sample fighter hurts him (a wizard took 4,400 of 11,673 in 10 minutes, a ranger 0): balance, only if real gear does the same.
- `src/modes/survivor_mode.ts` has no `survivors_runs` counter nor "Quick study" (passive `survivor_quest`); the Godot game bumps it at the end of a run.
- `src/modes/battle_mode.ts` (parked) pays and shows XP to a level 30 fighter (`p.xp = xp`, not `xpGiven`) and rolls its chest without the Tree's perks.
- The pause key is ignored for 20 ticks after Resume (the shell's `cooldown`), counted in ticks, so on a slow phone a quick Esc, Esc does nothing the second time (client/shell.ts, bundle C).

## Not checked

- The art packs are not served in dev (every `/art/*.png` is a 404), so how the boss, Dodge and Skill icons really look was not seen; only layout was checked.
- Online co-op runs (two pages) and Deep runs with a party.
- A Deep run played by hand through to the chest with real walking (the floor was cleared by setting the rooms, the fights and the boss floors were played by a bot that teleports to the boss).
