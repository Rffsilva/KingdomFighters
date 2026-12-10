# Bug batch 6, round 2, bundle H: menus, castle, quests, title (branch batch6-d)

Played in Chromium against the dev server: a new Crusader (shield) and a new Wizard (staff) family through the first 10 to 11 story quests (real stops, real floors, forced clears for floors 2 and 3), a mocked pad (`pad_walk` on a lived-in castle: 60 Armory pieces, 40 Bank pieces, 200 ledger lines, Kingdom level 4), the phone fit probe, a word audit of every stop, tab and title page, and 20 reopenings of every stop with listener counts. Tests: `test/ui/batch6_h.test.ts`.

## Fixed

1. The Training Room switch said "Infinite dodges" although it frees all Stamina. It says "Infinite Stamina". `src/ui/screens/training.ts`
2. The first-fight coach line said "The arrow button dodges". It says "is the Dodge". `src/modes/kingdom_mode.ts`
3. The Roll tab said sworn fighters "lead the side lanes in a siege" (Battles are parked). The sentence is gone. `src/ui/screens/keep.ts`
4. The Trainer never said what Agility gives. A line says it makes the Stamina bar hold 2 more per point. `src/ui/screens/npcs.ts`
5. "Customize look and weapons" filled the first empty slot, not the slot picked on the Characters page. The slot is kept for the creator. `src/launcher.ts`, `src/ui/views/creator.ts`
6. The first-fighter page at 844x390 needed a scroll to reach Customize and Back. On short landscape screens the ten classes sit in one row and the three buttons side by side. `src/launcher.ts`
7. Story quest "Order a building" never said the Kingdom pays from its treasury: a new player with 1,200 gold met "Short of 500 gold". It now names the Kingdom Bank first. `src/modes/quest_data.ts`
8. Every Skill card chart said "Hitstun" (retired: hits never stun). It says "Stun". `src/ui/star_chart.ts`
9. Story quest 13 sent a level 3 fighter to the Herald's tower, which stayed closed until level 5 ("Closed for now. Reach level 5."). It opens once the throne quest is done. `src/modes/stop_reveal.ts`
10. The "First steps" arrow and line asked again for the Armory and the Trainer after the player had visited them out of order. Done stops are skipped. `src/modes/tour_flow.ts`
11. Every opening of Settings added a fullscreen listener to the page that was never removed (11 after ten openings). One listener now. `src/ui/screens/settings.ts`
12. The castle's Queue page footer said "Cancel" with nothing queued. It says "Order". `src/ui/screens/kingdom.ts`
13. The title footer said "Arrows Move, Enter Select" on a phone and with a pad. It shows keys only where there are keys. `src/launcher.ts`

## For others

- URGENT, `src/modes/*` runs and `src/game`: nothing in the new client ever gives Skill XP or counts Skill quests. `scripts/game/super_tally.gd` (xp_counts, quest_counts, `save_into`) was never ported: `add_skill_xp` is called only by `src/ui/views/demo.ts`. After full floors with Specials cast, `sheet.skill_xp` stays empty. So story quest 7 "A Skill that grows" (skill level 3) can never be done by play, and the story stops there (quests 8 to 21 never open); `g_skill_10`, `g_skill_20`, every Skill level, tree point and Skill quest (new Skills) are stuck too. I used `add_skill_xp(path, 3000)` to go on.
- `src/hub_main.ts:48`: Back out of the creator opened by "Customize" goes to the title's main page, not to the first-fighter page with the name and class (`titleUrl("play")` when the hash is `#creator`).
- Glossary (bundle E, `scripts/game/glossary.gd` and the skill purposes data): "Your Skills" still says "Perfect Blocks for a reversal" (line 294), the Purposes entry says "leaves the target in high hitstun" (data), the Frame data entry (glossary.gd:384) lists "parries", and "Sworn fighters" still says they lead the side lanes in a siege (`glossary.json` line 1093).
- Castle store sign can read "50,000 of 600 food" when goods exceed storage (only seen with goods set by hand).
- `src/client/kingdom_main.ts:60` fills the quest note with `innerHTML` (quest text is static, so safe today).
- Touch players in a dungeon see the keyboard legend ("Combo: J Unique: K ...") behind the buttons until the first touch (`src/client/hud.ts`).

## Not checked

- Story quests 12 to 21 played to the end (build, throne, Herald, road, camp, level 6, Graveyard, tier 2 gear, field boss, level 10): only read, and the stop gates tested by `batch6_h.test.ts`. Survive and Open World runs were not played; their quest counters were set by hand.
- The optional lists beyond a read of their counters; the Kingdom list with 12 real members (a device Kingdom has one); the deeds board with 12 members.
- The tracker at 390x844 upright (the machine timed out); at 844x390 it fits (209 px wide, 51 px high).
- Sound doubled after reopening menus.
