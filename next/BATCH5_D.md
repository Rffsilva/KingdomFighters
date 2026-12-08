# Bug batch 5, bundle D: menus, castle, quests

Played in headless Chromium (1280x720 and 844x390 touch) with new families of all ten classes (six hybrids first): creator, Armory, Skill book and every Skill tree (170), Weapon Master (both weapon families of every class), Trainer, Blacksmith, Gambler, the castle tabs with a full queue and ledger, the 21 story quests in order, the quest log, the tour, the deeds board.

## Fixes

1. Class armor in the Armory showed no cut (name, two stat lines) on its card or tile, and the Blacksmith's tile had no cut mark: the cut was looked up with its id instead of the cut. Hybrids' Reaper, Zeal, Wild, Sage, Blade and Skirmisher armor now say so. (`src/ui/views/armory.ts`)
2. The Trainer never counted spent levels as picked: after spending every point the HUD still said "levels waiting" and the story quest "Spend your level" could never finish. (`src/ui/views/npcs.ts`)
3. That quest's text promised "one button picks for you"; the Trainer has no such button. It says "with the + buttons". (`src/modes/quest_data.ts`)
4. The Weapon Master, Open World gate, Timeline and Blacksmith stayed closed after the first Crypt floor even though their signs said loot or a gear find opens them (they waited for quest ids the new log never writes). They open by the new quests and the signs say so. (`src/modes/stop_reveal.ts`, test `g1_tour`)
5. The Great Tree page ran 26 px off the right edge on a phone held sideways (the narrow layout only started under 760 px width). (`src/ui/m1.css`)
6. The creator's colour swatches were 30 px on touch; now 40 px. (`src/ui/m1.css`)
7. Begin (and Save in the wardrobe) made the family and then stepped back one page of the creator instead of leaving it. (`src/ui/screens/creator.ts`)
8. Enter in the name box did nothing; it now begins. (`src/ui/screens/creator.ts`)
9. The gold, level and Health in a menu's title strip stayed old while the page changed them (Gambler, Bank, Trainer). They follow now. (`src/ui/stack.ts`)
10. Menu keys (W A S D, Q, E) did nothing with Caps Lock or Shift held. (`src/ui/nav.ts`)
11. A tip already told was looked up in storage (read and parsed) on every tick of a fight, for each ready Skill: jank on phones. It is remembered after the first look. (`src/modes/tip_tracker.ts`)
12. Gold in the strip, the Gambler, Bank and Throne pages and the deeds board used the browser's own number format ("1.234" in some languages) while the rest says "1,234". All say "1,234". (`src/ui/stack.ts`, `kit.ts`, `screens/npcs.ts`, `screens/keep.ts`, `modes/castle_signs.ts`)

Tests: `next/test/ui/batch5_d.test.ts` (1, 2, 4, 11); 3, 5 to 10 and 12 are text or look or DOM only, checked in Chromium.

## For others

- `scripts` data text (bundle A): the Wild 4 set bonus reads "...and a Spell hit your next Melee hit." (the percent is missing; it should say "15% harder"). Source: the cut table text in `data/loot/cut_table.tres` / `tools/data/skill_trees/druid.json` style lines, shown by `CutView.bonus_text`.
- Bundle A: Gladiator Super "Arena Quake" (`tools/data/skill_trees/gladiator.json`) has 4 plain nodes (power, wide, wall, cool); Supers have 3.
- `next/src/modes/result_overlay.ts` line 36 (bundle B): menu keys compare `e.key` with lower case letters only, so W A S D do nothing on a result card with Caps Lock on (same cause as fix 10).
- `next/src/modes/chest_reveal.ts` line 47 (bundle B): `toLocaleString()` without "en-US" (same cause as fix 12).
- `next/src/modes/combat_ask.ts` line 24 (bundle B): looks for the old quest id "crypt_1" in `quests_done`; the new log writes "s_crypt_1" (the level 2 test hides it).
- `next/src/client/kingdom_main.ts` line 60 (bundle C): the courtyard's quest note is set with `innerHTML`; quest text is fixed data today, but `textContent` would be safe.

## Not checked

- Online pages (`screens/online.ts`) with a real server and 12 members; the Kingdoms page of `lobby.ts` is mock data only.
- Menus with a real pad (mocked pad not driven this round).
- The steward in the castle only considers castle buildings (the Godot steward also orders estate outbuildings and the building furthest behind): a parity gap for the thread that compares with the old game, not a defect.
