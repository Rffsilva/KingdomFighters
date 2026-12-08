# Bug batch 5, bundle C: shell, sound, input, phone, Online

12 fixes. Branch batch5-c. Tests: `test/client/batch5_c.test.ts`, `server/test/batch5_c.test.ts`.

1. On an iPhone or iPad the first sound never came (or never came back after a call or the app in the background) until a reload: every page woke the sound only on the first pointerdown or key, once, and iOS allows it only from the end of a touch. Every page now listens for key, pointer, touchend and click for the whole visit and asks the sound to run again whenever it is not running. (`src/client/audio.ts` wakeOnPress, `shell.ts`, `sfx.ts`, `online/run_view.ts`, `play.ts`, `demo.ts`)
2. Music got quieter for good after two jingles close together: a second duck remembered the already ducked level as the level to come back to. It comes back to the slider's level, and moving a volume slider drops a duck in progress. (`src/client/audio.ts`)
3. A long session ran the phone out of memory: every music track played (about 20 MB decoded each, with its fight stem) stayed in memory for ever. Only the last few stay. (`src/client/audio.ts`)
4. A friend whose phone lost its signal or was locked stayed in the room (and in the party) for ever, and kept the server awake: the server pinged but never cut a client that did not answer. A client that answers no ping for a round is cut. (`server/src/gateway.ts`)
5. On a phone a double tap zoomed the page, a long press on menu text opened the callout or selected it, and a pull down reloaded the page; online.html also allowed pinch zoom. Every page now has the phone rules (touch-action, no callout or selection on touch outside text boxes, no pull to refresh). (`next/*.html`)
6. The touch stick stayed locked after the app went to the background with a finger on it (no pointerup comes): every later touch on the left half did nothing. It is let go when the page is hidden or left. (`src/client/input.ts`)
7. Online, a run whose picture could not start (no graphics, a failed context) left the menu hidden and tried again every quarter second for ever. The run is left, the menu comes back and says so. (`src/online/menu.ts`)
8. After an Online run in the courtyard page the courtyard went on with the title's tune and no bed; the page's own tune and bed now come back. (`src/online/run_view.ts`)
9. A browser with no sound (or one that refuses another audio context) threw an error on every key press. It stays silent without errors. (`src/client/audio.ts`)
10. The HUD's skill icons sat in the wrong place against the touch buttons after turning the phone (the notch changes sides, the bars change): it read the safe-area numbers once. The numbers are measured again on every resize and turn, and the HUD holds the live ones. (`src/client/touch_layout.ts`)
11. Online, a party that fell, or a player who left a dungeon floor or closed the tab before the chest, lost the XP of the kills (the solo run keeps it; the card said "Nothing was lost but the run."). The kills' XP is paid once, and the card says "The XP of your kills is kept." (`src/online/results.ts`, `run_view.ts`)
12. An Online siege card said "1 soldiers lost." (`src/online/results.ts`)

## For others
- `src/modes/courtyard_room.ts` line 214 to 225 (`startRun`): `new RunView(...)` is outside the `try`. If it throws (the renderer cannot make its canvas), `starting` stays true, `onRun(true)` already hid the canvas and took the keys, and the courtyard page is a black page for good. And when `v.start()` fails, the catch only calls `onRun(false)` but leaves `room.descent` set, so line 140 starts a new RunView on the next tick, for ever. The same cure as `src/online/menu.ts` (run now fixed there): build inside the `try`, and on failure `room.leaveDescent()`, clear `duel`, `hook()`, `startPump()`.
- `src/client/hud.ts` line 118: `insets = safeInsets()` was read once; fixed from my side (touch_layout.ts hands out one live object), nothing to do unless the HUD copies the numbers.
- Phone, 844x390, `kingdom.html?...&touch=1`: the Dodge button shows an empty plate with two dots (no icon, no word). Looks unfinished next to the Skill icons; `src/client/hud.ts` (owner: B). Not checked against the old game.
- `launcher.html` scrolls 4 px at 844x390 (scrollHeight 394): `src/launcher.ts` / `ui/theme.css` (owner: D).
- Design question, not changed: the "Turn your phone sideways" card covers the game but the solo run goes on under it, so a phone turned upright in a fight can lose the fight unseen. Suggested answer: pause solo modes (not Online) while the card shows.

## Not checked
- Real iOS Safari (only headless Chromium: the wake rule is from what WebKit documents, the pages were checked to wake on a tap).
- Real gamepads (no pad was mocked this round), pinch and callout behaviour on a device.
- Online with a real dead phone (the heartbeat is tested with a client that does not pong).
- Voices and tracks counted over 40 scene changes in the courtyard page: no live node left behind, tracks bounded, gain back at rest; Survivor, Open World and Battles pages were only checked to wake on a first tap.
