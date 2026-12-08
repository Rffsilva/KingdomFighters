# Batch 3, bundle A, round 2: the castle and the courtyard (2026-12-08)

11 fixes. Branch fix/b3r2-a. Test file: test/modes/batch3_a2.test.ts. New angles: odd saves, long sessions, phone, clock jumps, words and numbers.

1. A progress save of another shape (`kf.next.progress.v1` with `lessons` or `tour` not a list) made the quest tracker and the tour throw every tick. It now reads as empty. (src/modes/progress_store.ts)
2. A tips save that was not a list (`kf.next.tips.v1`) made every tip, and the long table, throw. It now reads as empty. (src/modes/guidance.ts)
3. A sign or the deeds board could say "NaN days ago" (a deed with no time), and "60 min ago" or "48 h ago" at the edge of a unit. It now says "just now" and rounds up a unit. (src/modes/castle_signs.ts)
4. Build times read "1 h 60 min" when the minutes rounded up (7190 s). They now read "2 h". The castle and the Estate share one function. (src/ui/screens/keep.ts, src/ui/screens/kingdom.ts)
5. A finished order in the Queue read "at once left" and its bar could run past full. It reads "done". (src/ui/screens/kingdom.ts)
6. The Great Tree threw (a bad dot count) for a passive whose saved rank was above the maximum, and could show negative points. Dots and points are kept in range. (src/ui/screens/keep.ts)
7. "1 servings" on the feast sign and "(1 towns)" on the Merchant's plate now use the singular. (src/modes/castle_signs.ts, src/modes/work.ts)
8. Big numbers had no separators in the castle and courtyard while gold had them: goods, Renown, costs (Throne, Buildings, Estate), the deeds board's week table, a cleared floor's XP and gold, a yard's pay per hour, a store's "have of room". They now have. (src/ui/screens/keep.ts, kingdom.ts, src/modes/deeds_screen.ts, kingdom_mode.ts, work.ts, castle_signs.ts)
9. After the clock was set back, work strokes were held (unpaid) until the clock caught up. A report is paid at once then. (src/modes/work.ts)
10. Touch players could not pick the hearth's dish (the Special buttons are hidden outside the pen). A "Dish" button now shows at the hearth on touch, and the hint says "tap Dish to change". (src/client/kingdom_main.ts, src/modes/kingdom_mode.ts)
11. On a phone held sideways a tip and a toast (a quest done) drew on top of each other at the top middle. The tip now sits under the quest note at the left. (src/modes/guidance.ts)

## For others
- test/online/realm.test.ts(21,12): TS18046, old, not in my files.
- The Timeline Manager's "Press again" for the great clock stays armed after the focus moves to another tile (a later single press on that clock turns back the whole land). Free to turn back, so not fixed (src/modes/timeline_page.ts, needs a redraw on focus).
- The long table reads the device's Kingdom while the sign over it reads the Online Kingdom's feast: signed in, "A feast is laid" can be shown over a bare local table (src/modes/kingdom_mode.ts eatAtTable, needs a server op to eat; not built).

## Not checked
- A real pad (no pad in headless Chromium; the mocked pad pass was not run).
- A Kingdom answer from the server in another shape: KingdomState.from_dict accepted every odd shape tried, so nothing was changed there.
- Opening every stop 10 times and entering a dungeon 5 times: no pile-up (DOM nodes and Pixi objects stayed level), nothing to fix.
