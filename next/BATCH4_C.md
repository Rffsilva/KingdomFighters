# Bug batch 4, bundle C: the menus told against the sheet, the menu sounds, phone and pad (2026-12-08)

1. A tap on a phone made two sounds (a focus step, then the press): the step is skipped when a finger did it. `ui/stack.ts`, `launcher.ts`.
2. The footer's Back on a phone made three sounds (step, back, select); it now makes the back sound alone. `ui/stack.ts`.
3. Pages that redraw and put the focus back at once (Settings toggles, the Trainer's "+", Weapon Master picks, the Gambler, the Bank, the Blacksmith) added a step sound to every press; the step is told apart from a rebuilt control now (and a card that redraws on focus no longer hides real steps). `ui/stack.ts`.
4. Pressing a Settings slider made the slider tick and the select sound; now the tick alone. `ui/stack.ts`.
5. In the menus page (hub.html) Settings, moving Master, Effects, Music or Ambience did not change the volume until the page was left, so Effects at zero still clicked. `hub_main.ts`.
6. Holding Esc on the title walked back through every page; a held key now acts once. `launcher.ts`.
7. The Trainer said "3 for each level you reach"; the rule gives 6. `ui/screens/npcs.ts`, `ui/views/npcs.ts`.
8. A Super's card said "Super bars" with no number; it now says "2 Super bars". `ui/screens/skills.ts`, `ui/views/skills.ts`.
9. The Gambler's prize card said "In your Armory" when the Armory was full and the piece was sold; it says "Sold: the Armory was full". `ui/views/npcs.ts`.
10. A family name of only spaces made the saved fighter vanish from the title (slot shown empty, Continue gone, open to overwrite); the name is trimmed at Begin. `launcher.ts`, `hub_main.ts`.
11. The Armory card showed a cut's name but never its two stat lines or the set bonuses a piece switches on or off (2 and 4 pieces), and the Total showed none; both are shown now ("Gains Fire 2: ...", "Loses ..."). `ui/views/armory.ts`, `ui/screens/armory.ts`.

Checked and found true (no fix): compare card numbers equal the sheet's change for 3 classes x levels 1, 12, 30 over 440 pieces; Blacksmith level, jewel cost and failed results; Skill tree points, reset and capstones; Weapon Master picks saved; creator looks kept after Begin and reload; every page of the menus reachable by arrows in four directions on 1280x720 and 844x390; a mocked pad (A, B, RB, Start, D-pad) on the menus.

## For others
- `SkillQuests.quest_text_for` vs `SkillQuests.goal` (src/game/skill_quests.ts, GDScript SkillQuests): a stat quest's text says "Reach 6 Strength" or "Reach 24 Intelligence" while its counter reads 3/3 and 6/6 (the counter uses `base_requirement`).
- `GearBest.score` (GDScript GearBest) ranks by tier only: "Equip best" on a Wizard with Spirit-heavy stats swapped Barrier 294 for 93 (Scholar pieces). With Intelligence stats it is better each time.
- New fighters from the title have no look choices (only the in-game "New family" has Body, Hair and Skin).

## Not checked
- Real sound output (the gate and the log were checked, not the ears); Settings Keys page on a pad; the Castle pages (not mine).
