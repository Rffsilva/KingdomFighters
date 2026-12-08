# Bug batch 5, helper E (leftovers)

1. A level 30 fighter's cleared-floor card no longer says "+N XP" it did not get (src/modes/kingdom_mode.ts).
2. The Deep's cleared card now says "Cleared in time" (and which Depth opened) or "Cleared late: nothing new opens" (src/modes/kingdom_mode.ts).
3. The Dodge button shows the word "Dodge" instead of an empty plate (the old game has no Dodge icon file either; its button is the word) (src/client/hud.ts).
4. Online Survivor now honours Early chest and the Great Tree's Survivor perks, shows the real time to survive, and shows no XP at level 30 (src/online/results.ts).
5. A quick Esc, Esc on a slow phone no longer loses the second press: the pause key waits 250 ms of real time, not 20 frames (src/client/shell.ts).
6. In an Online courtyard a run whose picture cannot start no longer leaves a black page or restarts for ever; the run is left and a notice shows (src/modes/courtyard_room.ts).
7. The title page no longer scrolls 4 px on a phone held sideways (src/launcher.ts).
8. A phone turned upright in a solo run no longer plays on unseen under the "Turn your phone sideways" card; the run waits (Online runs have their own loop and are untouched) (src/client/input.ts, orientation.ts, shell.ts).
9. The Wild 4 piece bonus now reads "... and a Spell hit your next Melee hit 15% harder." (data/loot/cut_table.tres, tools/data/cuts.json; every other cut line was checked, no more holes).
10. W A S D work with Caps Lock or Shift on the result card, the vault choice card and the title page (src/modes/result_overlay.ts, src/online/vault_sync.ts, src/launcher.ts; card_overlay already uses key codes).
11. The Combat options card looks for the new quest id "s_crypt_1" (src/modes/combat_ask.ts); no other old quest id is tested in src.

Test: test/modes/batch5_e.test.ts.

## Skipped
- toLocaleString without "en-US": every call in next/src already has it (chest_reveal.ts line 47 was fixed earlier).
- Druid "Club" sharpened_branch without a shield: not a defect. It is the Elderthorn Spear (two-handed, Melee and Magic); only the one-handed Hammer, Axe, Flail and Club carry a shield, and each of their weapon files has one. Nothing changed in data/weapons.
- No extra defects found beyond the list; none invented.

## Notes
- test/client/kingdom.test.ts "a new family starts in its first fight" fails with and without these changes (the first-fight hint is not empty after 8 kills); not mine, left.
- Not checked on a device: the Dodge word and the orientation pause in a real phone browser (headless only for the title page).
