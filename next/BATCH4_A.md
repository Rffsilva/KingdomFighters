# Bug batch 4, bundle A: quests and the castle (2026-12-08)

1. The castle card said "Level 3 -> 4" and priced level 4 while orders up to level 6 were already queued; the cost and time were for level 7. It now names the level the next order builds, and "(ordered to 6)" when some are queued. (`src/ui/views/castle.ts`, `src/ui/screens/kingdom.ts`)
2. Ordering the last level a building could take (the button turns dead) threw the focus, and the card, to the last tile, Watchtower. The focus stays on the building's own tile. (`src/ui/screens/kingdom.ts`)
3. The same jump in the Estate: after the last allowed upgrade the focus and the page went to the locked plot 6. It stays on the plot. (`src/ui/screens/kingdom.ts`)
4. The courtyard's signs (stores, the crew's order) never settled the Kingdom: goods the farms made overnight and orders that had run out showed only after the table was opened. The signs now bring the device's Kingdom up to the clock first. (`src/modes/kingdom_mode.ts`)
5. After a new Skill the guide arrow and "Next:" line pointed at the Skill book for ever, hiding the tracked quest: the new-Skill mark was never cleared when the book was visited (the Godot book clears it). Visiting the lectern clears it. (`src/modes/kingdom_mode.ts`)
6. On a phone held sideways the quest log's Track / Stop tracking button was below the fold. It now sits under the quest's title. (`src/modes/quest_log.ts`)

## For others
- Menu Games (`new Game(sheet)` in `kingdom_mode.ts` useSpot) use `Date.now`, not `mode.clock`, so a test that moves `mode.clock` moves the signs but not the castle menus (test-only).
- A second character of a family completes every Kingdom list quest (Kingdom level 5 and the like) at once and is paid gold, jewels and Renown again: quests are done per character (`sheet.quests_done`) but pay into the family's chest. Suggested answer: pay each quest once per family (a `quests_paid` list on the chest), or keep the Kingdom and Friends lists on the chest.
- The Timeline's great clock tile is `disabled` when nothing has fallen, so it leaves the pad focus walk (batch 3 kept such buttons focusable with `aria-disabled`).
- `markTour("pen")` reads and parses the progress save every tick while standing in the pen (`kingdom_mode.ts` step).

## Not checked
- Online (shared Kingdom) flows, timer shifts, the Online deeds board; the parked trades' yards; the level reward card at the throne; a real old-save file (read by code: old ids are ignored, no loss).
- Quest toasts overlapping other notes at 844x390.
