---
name: ui-shots
description: Screenshots a changed Kingdom Fighters screen at desktop, phone landscape and phone portrait sizes, checks nothing is clipped or off screen and that the pad can reach every control, and attaches the images to the PR. Use whenever a menu, HUD, courtyard stop, card or any visible UI changes, before saying it is fixed.
---

# UI shots

Visual and UI fixes have shipped without anyone seeing them (the Stats view, the Armory fix, the mobile menus), and menus that do not fit a phone keep coming back. A UI claim needs a picture. `create-ui` and `controller-menus` say how to build; `mac-testing` says where to run; this says what to check and what to show.

## 1. Pick the sizes
Always three: desktop `1280x720`, phone landscape `844x390`, phone portrait `390x844` (the touch controls are boosted on a phone window, so the fit only counts at phone size).

## 2. Run the audits (headless where possible)
- Fit on a phone window: `xvfb-run -a -s "-screen 0 844x390x24" godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/menu_fit_audit.gd -- [screen names] shots=<dir>`. It exits 1 and prints `OFFSCREEN` for a button a finger cannot press (a Close or Back there traps the player). Phones are locked to landscape (2026-11-06), so 390x844 only shows the turn-your-phone card. The `shots=` folder must exist first (`mkdir -p`), or no pictures are written. On a phone `TouchText` raises every menu text to `UiTheme.touch_min_text()`; check the shots still fit.
- Mouse reach: the same command at `1280x720` with `mouse` added hovers every button, tile and slider and prints `NOMOUSE` for one the pointer cannot reach or focus (covered, or ignoring the mouse).
- Words: the same command with `text` added prints `WORDS [screen]` and `LONG` for every text over 12 words; cut or justify a new `LONG` line (`create-ui`, Few words).
- Pad reach: `tools/menu_audit.gd` prints a screen's grid; `tests/test_menu_nav.gd` and `test_menu_hints.gd` check the rules. Every control reachable with the D-pad, Back leaves the screen, A is Interact / confirm.
- Screens without play: `tools/icon_shots.gd <name> out.png` (names in `docs/commands.md`), `tools/npc_shots.gd`, `tools/art_shots.gd`.
- Anything that needs play: `tools/play_script.gd` steps with `shot` (see `mac-testing`).

## 3. Look
Images are the dearest thing a thread reads ([token budget](../../../docs/content/token-budget.md)): trust the audits' text output first, then open **at most 3 images** per task, the screens the change touched, at the size most likely to break (phone landscape). Use the other sizes only when an audit flags them. Check: Check: text clipped or overlapping, a panel taller than the view, icons without names on focus, red requirement chips, empty states, long names (a 12 letter character name, the longest Skill name), and the focus highlight visible. Fix and re-shoot.

## 4. Show
Write the images to `/mnt/project-files/ui-shots/<topic>/` and attach them to the reply (the PR cannot hold them). The reply says: `Seen at: desktop, phone landscape, phone portrait; audits: <fit exit 0, nav test green>; not checked: <e.g. real touch, real gamepad>`. If the game could not run, say "not seen" and ask Ricardo for the hand-check, with the one thing to look at.

## 5. The new client (next/), and old versus new
The steps above shoot the Godot game. For the PixiJS client:
- One screen you changed: the Hal feature that plays it writes its pictures (`t.shot`), see `project-hal`.
- Every surface at once (title, each courtyard stop's menu, pause pages, a Crypt fight) at 1280x720 and 844x390: `cd next && npx vite --port 5199`, then `PORT=5199 OUT=/tmp/new node tools/ui_review/shoot_new.cjs [names] [desk|phone]`. It walks to each stop with Hal's brain and skips the doors that leave the page.
- The old game's side of a comparison: `menu_fit_audit.gd -- shots=<dir>` with no screen names shoots all 125 menu screens in about 4 minutes; the HUD in play comes from `python3 tools/look_book.py shoot <dir> --only crypt_combat,courtyard_well`.
- Side by side for Ricardo: `python3 next/tools/ui_review/pair.py out.png old.png new.png`.
- Phone fit and pad focus, measured in the DOM instead of by eye: `VIEW=phone node tools/ui_review/phone_fit.cjs` (window inside the screen, card visible, 40 px controls, 13 px text; `VIEW=portrait` too) and `node tools/ui_review/pad_walk.cjs` (mocked pad: default focus, unreachable controls, focus lost after A).
- The built game reads atlas packs, the dev server loose files: a bug of atlas frames (a sheet tiled over a floor, a trimmed layer out of place) shows only after `npm run atlas` (5 min; the dev server then serves `/packs/`). Shoot once with packs before calling a look done. A notch is faked with `.kf-menu{padding:0 59px 21px 59px !important}`.
- What the new client's UI must keep to is in [docs/design/menu-ui.md](../../../docs/design/menu-ui.md#ui-review-of-the-new-client-2026-12-09) (fonts, strips behind world text, sizes, the Close button, pictures over text); `menu.review_c_chrome` and `hud.review_c_world_text` check it.
- Traps: the dev server's index is the migration spike page, so the title is `launcher.html` (`titleUrl()` in `client/back.ts`); `h()` of `ui/dom.ts` drops CSS custom properties in `style` (use `el.style.setProperty`); Pixi loads pictures in a worker, so a page's CDP session does not see those requests (listen on the browser context).
