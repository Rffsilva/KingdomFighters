---
name: controller-menus
description: Best practices for building or changing any Kingdom Fighters menu so it works fully with a gamepad (also keyboard and touch): default focus, A to select, B to go back one level only, Start or Close to leave, grid navigation, nested pickers, hint footer, typing dialogs and the pad pitfalls we hit. Use this whenever you add or change a menu, shop, NPC window, picker, overlay or settings page, alongside add-anything.
---

# Controller menus

Ricardo plays with an **Xbox pad** (he also has a PS4 pad) and the web build is where he tests. Every menu must be fully usable with the pad alone, then with keyboard and touch. This skill is what the existing menus (Armory, Gemsmith, Kingdom Bank, Celestial Blacksmith, main menu, Start menus) already do and the mistakes behind it. Design rules: [controls.md](../../../docs/design/controls.md#menu-navigation-built-2026-10-25). It is step 8 of [add-anything](../add-anything/SKILL.md) in detail.

## The rules

1. **Something is focused the moment the menu opens.** Call `grab_focus()` on the most useful control (the first slot, the first row, the current value), after the menu is visible and built (`call_deferred` if you build in `_ready`). Reopening a menu puts focus back where it was or on the first stop. A menu with no focus is dead to a pad.
2. **A / Enter selects** the focused control (Godot's `ui_accept`). Never make an action reachable only by mouse click, hover, drag or right-click. Hover and focus show the same thing (name, description), so a pad user sees what a mouse user sees.
3. **B / Esc goes back exactly one level and never closes the whole menu.** Inside a picker or list: back to what opened it (the Armory's list goes back to its slots, `gear_chest.gd` `_step_back`). On the top level of the menu B does nothing. A drop-down or text dialog: B cancels it.
4. **Start, Esc and a visible Close button leave the menu.** Only those. A player who mashes B to "get out" must not lose a half-made choice. (The Gatekeeper and the Helper follow this since 2026-10-27.)
5. **Handle the keys in `_input`, mark them handled.** The menu owns `Esc`, `JOY_BUTTON_START` and `ui_cancel` while visible, calls `get_viewport().set_input_as_handled()`, so the game under it (courtyard, fight) doesn't also react. Guard every handler with `if not visible: return`. Two overlays open at once: the top one eats the input.
6. **Walk it as a grid, don't write focus code.** `MenuNav` (the `MenuNavigation` autoload) moves the D-pad, stick and arrows: rows left to right with wrapping, up / down keep the column. Lay out so it works: **a repeating row has the same columns in every row**, side by side windows are **zones** (`MenuNav.mark_zone`), disabled buttons are skipped, anything with its own shortcut is still a focus stop. Do not set `focus_neighbor_*` by hand and do not hide controls off screen that can take focus. Sliders, text fields, lists and open drop-downs keep their own left / right. Right stick scrolls any window (`ScrollSupport`), and a focused control scrolls into view (`MenuNav.show_in_scroll`).
7. **Tabs: LB / RB** (Q / E on keys). Say so in the hints. A tab switch keeps the player in the same menu and puts focus on the new tab's first stop.
8. **Nested pickers**: the opener keeps focus memory. Open with A, focus lands on the current value inside; B returns focus to the control that opened it, not to the top. Picking a value closes the picker, applies it and returns focus to the opener. A picker never opens a second picker without a back path of one B per level.
9. **Text goes in a dialog.** W A S D step the menu, so a text field on a page never takes typing itself: use `text_prompt.gd` (A / Enter opens, Enter / OK keeps, B / Esc cancels, masked for passwords, the browser prompt on phones). Never put a bare `LineEdit` in a menu page.
10. **Hint footer.** Every menu shows `MenuHints` (`MenuHints.attach(parent, [SELECT, BACK, ...])`): the buttons that work *here*, in the names of the input in use (PlayStation names after a PS pad). Say what B does on this screen ("Back" in a picker, nothing on the top level, "Menu" for Start). `tabs()` for tab screens. `tests/test_menu_hints.gd`.
11. **Destructive or costly actions need a second step** (a confirm dialog whose default focus is the *safe* button) and a sound. The focus ring must be unmistakable: a bright ring, not just a color shift.
12. **Same shape everywhere.** A new NPC window (Armory, Gatekeeper, Helper, Gemsmith, Blacksmith, Bank, Kingdom) opens centered over a dimmed courtyard, has a title, the tabs on top, the content, then Close and the hint footer; same fonts and `UiTheme`. Players learn one menu.
13. **Pause rules**: Kingdom menus pause the tree (`PROCESS_MODE_ALWAYS` for the menu node); Online keeps the room running and just stops the character from acting while a menu is open. The menu must not leave the character walking with the stick.
14. **Touch**: every control is a big enough button, no hover-only info, drag to scroll. Phones are landscape only; the touch rules are in [create-mobile-controls](../create-mobile-controls/SKILL.md).

## Pad pitfalls we already hit
- **Gamepad `InputEvent`s made with `.new()` default to device 0.** Browsers often number a pad 1 or higher, so an `InputMap` event for A/B must set `device = -1` (all devices) or it only matches pad 0 (PR #53: "A doesn't confirm in menus", reported three times). Read events by `event.button_index`, never by device.
- **Confirm which pad and browser** before assuming a layout (Xbox vs PlayStation names; Ricardo uses the Xbox pad on Chromium). Do not build a layout screen for a guessed pad. Reproduce a pad bug in Chromium with a simulated pad (`navigator.getGamepads` override via Playwright) at index 0 **and** index 1.
- **Stick and D-pad can both fire**: `MenuNav` repeats a stick step by itself; do not add your own repeat timer.
- **Echo and release**: ignore key echoes (`not event.echo`) and use `pressed` only, or a held A re-triggers the next menu's default button.
- **First-frame input**: the A that opened a menu must not select its first button. Open on `pressed`, select on the next press.
- **Tests that press buttons** run in parallel and share `user://` files; run each with a clean user data folder.

## Research additions (2026-10-27)
Sources reachable from the cloud session were thin (Microsoft's gamepad and remote design page, the Xbox Accessibility Guidelines index, developer write-ups; TRC/XR and Valve docs need developer access), so the rules below mix those with common console practice. Mark each as checked or not when you audit.
- **Focus is the cursor** (Microsoft gamepad design guidance): the focus visual must be obvious at TV distance and match what hover shows. `UiTheme` has a 3 px gold ring; keep any custom tile's focus at least that strong, never a color shift alone.
- **A engages, B backs out, a menu button (Start) opens or closes the menu**: already rules 2 to 4.
- **Prompts follow the last device used** (keys, Xbox, PlayStation, touch): `MenuHints` does this; any hand-written "Press A" text must use `Gamepads.button_name`.
- **Remember focus**: after a refresh or rebuild, put focus back on the same item (the Gemsmith's `key` meta), never on the first stop.
- **Repeat**: a held direction waits, then repeats (Gamepads: 0.4 s, then every 0.12 s). Do not add a second timer. Lists over about 20 items need Sort or a page jump (LB / RB or Sort button), not only single steps.
- **No timing demands in menus** (Xbox Accessibility Guidelines, input and UI navigation): no hold-only or button-mash actions in menus. Hold-to-confirm exists as `HoldButton` (1 s on A, Enter, click or touch; emits `held`; used for Delete character). Every control must work on keys, mouse and touch as well as the pad: hover = focus, no hover-only info, touch targets at least 44 px.
- **Destructive**: the safe button has default focus, the danger button says what is lost.
- **Audio feedback**: move, select, back and error each have a sound (`ui_*`, wired by `sound_player.gd`); a new custom control connects them too.
- **Open**: untested here, to try with a real pad: stick dead zone feel, trigger-only chords.

## Checklist before you call a menu done
1. Open it with nothing but the pad: reach, change and confirm every control, then leave it with Start and with Close.
2. B on the top level does nothing; B in each picker goes up one level.
3. `godot --headless --path . --script res://tools/menu_audit.gd -- <screen>` prints the grid: same columns per row, no stray stops, no unreachable control, and `SMALL` for any button under 44 px (touch); with `PHONE=1` set, run it under `xvfb-run -a -s "-screen 0 1280x720x24"` (no `--headless`) and the window is 844x390, `SMALL` means under 30 px on the real screen (`PHONE_MIN`), and a fixed-size swatch or stepper button takes `UiTheme.touch_square(size)`. Buttons are 44 px tall by `UiTheme.BUTTON_PAD`; a `custom_minimum_size` under 44 is a bug. Mind the scale: the game is 1280x720 with `canvas_items` stretch, so on a landscape phone (844x390) everything is drawn at about 0.54: a 44 px button is about 24 css px there. `UiTheme.build` therefore grows button padding (up to 28 px) and text (+4) when the window scale is under 0.8 (`touch_pad_boost`, `touch_text_boost`), desktop unchanged. Check a new screen at 844x390: `KF_SCALE` is not needed, run `xvfb-run -a -s "-screen 0 844x390x24" godot --rendering-driver opengl3 --resolution 844x390 --script res://tools/icon_shots.gd -- <screen> out.png`. A window with its own fixed size must still fit. A global content scale was tried and clips every fixed-width window, so do not use it. Add the screen to `tests/test_menu_nav.gd`.
4. The hint footer is right for each state (top level, picker, dialog) and for both pad and keys.
5. Mouse, keyboard and touch still work; landscape only (phones are held sideways).
6. Screenshot it (`tools/icon_shots.gd`, see CLAUDE.md) and look.
7. Run `tests/test_menu_nav.gd`, `test_menu_hints.gd`, `test_text_prompt.gd`, `test_main_menu_return.gd`, then every other test.
8. Done the add-anything pass and `todo-on-close`.
