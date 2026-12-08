# Batch 3, bundle A: the castle and the courtyard (2026-12-08)

13 fixes. Branch fix/b3-a. Test file: test/modes/batch3_a.test.ts.

1. A fish catch more than three days old still drew a full drying rack at the pond (the freshness lookup answered "none" and was read as the fullest rack). The rack now leaves. (src/modes/castle_signs.ts)
2. The stands and ground of the parked trades (Fish pond, Merchant's stall, Armourer's bench, forge) were still drawn in the courtyard with no stop and no name, so they looked like places that did nothing. They are not drawn while parked. (src/client/courtyard_view.ts)
3. The signs of parked systems still stood in the courtyard and read out their lines (siege kits, tempered steel, trade crates, the Marshal's muster, the realm banners), and friends working at a parked yard were drawn. They are hidden while the system is parked. (src/modes/castle_signs.ts)
4. On a phone the hearth said "(Special 1 to change)" for the dish, a button that does not exist there. The line now names only the dish on touch. (src/modes/kingdom_mode.ts)
5. Eating at the long table said "your next run pays 10% more." without saying more of what (gold, goods in carts, XP or Renown). It now names it, as the Godot game does. (src/modes/kingdom_mode.ts)
6. A second press at the long table while already fed ate another serving, taking it from friends and giving nothing. It now says you are fed already and keeps the serving. (src/modes/kingdom_mode.ts)
7. In the quest log, a main quest that is not due yet (Available tab) had a "Take this quest" button that did nothing and threw the page back to the Active tab. It now says it comes after the quests before it. (src/modes/quest_log.ts)
8. The quest log and the castle footers named only one tab button (RB, or LB). They now show both, "LB Last tab" and "RB Next tab". (src/modes/quest_log.ts, src/ui/screens/kingdom.ts)
9. The Helper's "Side quests" opened the log on the Available tab but put the focus on the Active tab. The focus now starts on the tab shown. (src/modes/quest_log.ts)
10. The Estate's first pick for an empty plot was always the Mill, so once the Mill stood, every other plot opened on a Build button that could not work. The pick moves to the first free outbuilding. (src/ui/screens/keep.ts)
11. The pay line of the last stroke ("+3 timber") replaced the "Press interact: <stop>" prompt for two seconds after you walked from a yard to the next stop. The prompt wins now. (src/modes/kingdom_mode.ts)
12. Closing the tab was covered, but a phone sent to the background (no pagehide) lost unpaid work strokes and kill XP. The page now also writes when it becomes hidden, and writes the menu's copy of the character when a menu is open. (src/client/kingdom_main.ts, src/modes/kingdom_mode.ts)
13. Once the "You have levels waiting" tip had been told, it still won the pick every time while levels stayed unspent, so the first-feast, first-work and throne tips were never shown. A tip already told is skipped. (src/modes/guidance.ts)

## For others
- test/online/realm.test.ts(21,12): `npx tsc --noEmit -p .` reports TS18046 ('gold.realm' is of type 'unknown'). It was there before this batch (not in my files).
- Touch players have no way to pick the hearth's dish: the Special buttons are hidden outside the pen (noCombat in src/client/touch controls). A small "Dish" touch button at the hearth would fix it (src/client/input.ts or the touch layer).
- src/ui/index.ts castle(): nothing wrong found, but the family list is read from the roster on every redraw.

## Not checked
- Gamepad play in a real browser (no pad in headless Chromium): reasoned from the code and the MenuStack rules.
- Online room with two real clients (courtyard_room.ts read only).
- The look of the signs and yard art beyond a draw-without-error check of every sign kind, step, label and shape.
