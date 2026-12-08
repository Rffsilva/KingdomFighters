# Batch 3, bundle C, round 2: menus (11 fixes)

1. The Trainer's "+", the Gambler's tiles and the Bank's Give buttons dropped out of the focus walk when they could not act, so the pad had nothing focused after the last point, roll or gift: they stay focusable (`aria-disabled`) and the click says why. Same for the Blacksmith's Upgrade button and the Skill tree's Reset button. ui/screens/npcs.ts, ui/screens/skills.ts
2. Blacksmith: after the first upgrade of a piece the card jumped to the first piece and the next Enter upgraded another one: the selection is kept by id. ui/screens/npcs.ts
3. Blacksmith: after an upgrade the focus is back on the Upgrade button. ui/screens/npcs.ts
4. Info page footer said "A Choose" for cards that do nothing: Back only. ui/screens/npcs.ts
5. Skill book Quests tab said "A Choose": Back and Tab only. ui/screens/skills.ts
6. Blacksmith tooltip said "(worn)" for every owned piece: worn, owned or in the Armory. ui/screens/npcs.ts
7. On a phone the tabs, the Trainer's "+" and the creator's look buttons were 31 to 35 px tall: 40 px minimum on touch. ui/theme.css
8. A 24 letter name ran out of its button on the Characters page and Continue: it is cut with "...". launcher.ts
9. Pressing Enter on the Skill book's Quests tab moved the focus to the first tab: a chosen tab keeps the focus. ui/kit.ts
10. Tapping the dim area beside the New family creator went Back and lost the name and picks: only Back leaves it. ui/stack.ts, ui/screens/creator.ts
11. Settings opened from the title: with Fullscreen saved on, the switch showed on but the page was not fullscreen (two presses to turn it off and on), and walking out of the page switched it off: first press takes the screen, leaving keeps the switch. hub_main.ts

## For others
- Nothing found in sim or game files. src/client/shell.ts is fine; the one tsc error in test/online/realm.test.ts(21,12) is still helper D's.

## Not checked
Real pad and phone (a mocked pad and Chromium touch emulation only: A, B, LB / RB, stick repeat and Start work on the Skill book); castle, Keep and Online pages (not mine); Keys page rebinding with big text; the 4 px the title's main page scrolls at 844x390; a slider at 100% goes to 0 on Enter or A (left as designed).
