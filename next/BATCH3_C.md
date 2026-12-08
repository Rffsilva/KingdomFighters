# Batch 3, bundle C: menus (13 fixes)

1. A held Enter, Space or Esc repeated in menus (a held Esc closed every level, a held Enter bought again): key repeats are ignored except for the arrows. ui/nav.ts
2. Ctrl+D, Ctrl+S, Alt+Left and the like were swallowed by the menus and the title: modifier keys are left to the browser. ui/nav.ts, launcher.ts
3. Back on a pad (or a tap) while the Keys page waited for a key left the menu stuck in capture: a pad button or a tap cancels, the menu ignores the pad while waiting. ui/nav.ts, ui/screens/settings.ts
4. Back from a page put the focus on the first control, not the door that opened it (Courtyard, Landing, Skill book): the stack remembers it. ui/stack.ts
5. Tab hint said "LB / RB" on a keyboard and on a phone: it now says Q / E, the pad's buttons, or nothing on touch. ui/kit.ts, ui/stack.ts, ui/theme.css
6. Big text pushed the window off the screen (bottom and right cut off): the zoomed layer is sized to fit. ui/theme.css
7. Armory: wearing a piece you cannot wear showed its message for no time and jumped focus away; the message now stays with that piece. ui/screens/armory.ts
8. The Courtyard page kept the old family name in its title after "New family". ui/index.ts
9. Training and Duel options: left or right turned the value and also moved the focus; on a pad left could not turn it back. They use the slider's adjust event now. ui/screens/training.ts, duel.ts
10. Keys page let you bind W, A, S, D, Backspace or "." (walk, reset, frame step): refused with a reason. client/keymap.ts, ui/screens/settings.ts
11. The title page scrolled 48 px for nothing (padding added to full height). launcher.ts
12. Title: Back from "All modes" went to Battle even when you came from Play or Characters: Back follows the pages you came through. launcher.ts
13. Progress bars showed "NaN%" width when given NaN. ui/kit.ts

## For others
- ui/screens/npcs.ts (Trainer "+", Gambler tiles, Bank "Give"): `disabled` removes the focused button from the focus walk, so after the last point, last affordable roll or gift the pad has nothing focused (Gambler after one roll with 2000 gold). Use `aria-disabled="true"` (theme.css already styles it) and keep the click's own refusal text.
- ui/screens/npcs.ts Blacksmith: after the first upgrade of a base (not instance) piece, `sel` is looked up by `ref` which was replaced by a copy, so the card jumps to the first piece and the next Enter upgrades another piece. Match by index/id.
- ui/screens/npcs.ts Info: default hints say "A Choose", but the cards do nothing; use `hints: [{key:"B",label:"Back"}]`. Same for the Skill book Quests tab (ui/screens/skills.ts is mine, unchanged).
- ui/views/npcs.ts Blacksmith: tooltip "(worn)" for every owned piece, worn or not.
- test/online/realm.test.ts(21,12): tsc error TS18046, not mine.

## Not checked
Real pad, real phone; Online screens; castle pages; Blacksmith/Gambler fixes above (others'). Tab-hint CSS only checked on keyboard.
