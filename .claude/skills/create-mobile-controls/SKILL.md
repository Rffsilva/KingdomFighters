---
name: create-mobile-controls
description: Build or change anything about playing Kingdom Fighters on a phone (the touch stick and buttons, gestures, haptics, landscape lock, rotate card, safe areas, thumb reach, touch targets in menus and the HUD). Use whenever a change touches TouchControls, InputBindings' touch fields, ScrollSupport, the web shell, or places UI where a thumb sits, even if the user only says "make it work on mobile".
---

# Create mobile controls

Phones are **landscape only** (decided 2026-10-27): one orientation to design for, the 1280×720 view shown whole. Touch is one of the three first-class inputs, so every action works on it. This skill is the practices (from the research below) and how our system works. Menu look is [create-ui](../create-ui/SKILL.md), pad rules [controller-menus](../controller-menus/SKILL.md); run [add-anything](../add-anything/SKILL.md) before calling anything done.

## How it works here
- `scripts/game/touch_controls.gd` (`TouchControls`, a Node2D over the game): a **floating stick** on the left half (`STICK_ZONE_X`; appears where the thumb lands, and **follows** a thumb that drags past the rim, `drag_stick`), and the **gamepad's buttons on the right, laid out like the pad** (`BUTTONS`, each `{action, pad, at: [center, radius]}` in view pixels). Touches go to `InputBindings.touch_held` (buttons) and `touch_stick` (-1..1). Nothing touches the sim: input only, so rollback stays safe.
- Each button shows its pad name and the loadout's move name; unusable Skills dim. `name_overrides` / `demo_actions` serve the tutorial.
- Menus: `MenuNav` + `ScrollSupport` (finger drag scrolls, a drag starting on a button scrolls instead of pressing). Hint lines show only gestures on touch.
- **Landscape lock**: `display/window/handheld/orientation=4` (sensor landscape, native). Web: `tools/web/head_include.html` is the source of the Web preset's `html/head_include` (a test checks they match; edit both together): a **Turn your phone sideways** card in portrait on coarse pointers, and on the first tap fullscreen + `screen.orientation.lock("landscape")`. The game keeps running under the card (a pause would desync an Online room). Since 2026-11-03 a phone held upright is no longer shown a card: the page turns itself 90 degrees with CSS and maps touch and mouse back (head include), and the touch Defend button sits at the right of the top row (Super left of it).
- **HUD text drawn in the view** (not Controls, so `TouchText` never reaches it): draw HUD groups through `ArenaView._hud_corner(anchor)` and scene notes at `UiTheme.hud_text(size)` so a phone sees touch size (`tests/test_phone_hud.gd`). Phone shots: pass `touch=1` (survivor and dungeon shots) or call `ShotTouch.tap` so the touch controls and hints show.
- `TouchControls.fit_screen` always keeps the aspect. The portrait layouts (`is_portrait`, `top_margin`, the `PORTRAIT_*` zooms) were deleted 2026-10-28; nothing lays out for portrait.

## Practices (research, 2026-10-27)
Sources were mostly developer guides and forum threads; no vendor design docs exist for most games, so treat numbers as rules of thumb and **test on a real phone** (Ricardo's, needs a GPU browser).
1. **Floating stick beats a fixed one**: it appears under the first touch, fits small and large hands, and should re-center when the thumb drifts ([bugnet](https://bugnet.io/blog/how-to-fix-mobile-virtual-joystick-feeling-bad), [Construct](https://www.construct.net/en/tutorials/touch-stick-controllers-241)). Small dead zone, direction (angle) matters more than distance because screen DPI varies; map by a fraction of the radius.
2. **Targets**: a thumb contact is about 9-11 mm; crowded or thumbtack-sized buttons cause mis-taps ([bugnet QA guide](https://bugnet.io/blog/qa-testing-for-touch-controls-on-mobile), [GameDev.net](https://gamedev.net/forums/topic/656391-designing-a-control-scheme-for-touch-screens/)). Our buttons are at least 76 view px across (~8 mm on a phone; the hit area is 15% wider than the drawn circle). Keep the count low; ours is 8 plus Menu / Reset.
3. **Thumb zones**: the bottom corners are home; the top of the screen is a dead zone mid-fight. Frequent actions (Combo, Dodge, Unique) at the thumb's rest, Skills fanned above, rare ones (Menu, Reset) up and away to avoid accidental taps.
4. **Notches and corners**: keep the cluster ~40 px in from the right edge; never anchor critical controls to the extreme corners.
5. **Buttons over gestures for a frame-data game**: swipe fighters (Marvel Contest of Champions, Injustice 2) trade depth for approachability; swipes are slow to complete, limited in variety and hide the screen ([TouchArcade](https://toucharcade.com/?p=138294), GameDev.net). Ours are exact frames with cancels and buffers, so use **buttons** for actions and reserve gestures for menus (drag-scroll) and, if ever added, shortcuts that only call the same button.
6. **Mobile ARPGs** (Diablo Immortal: floating pad left, big attack button right, small abilities fanned around it; [TechRadar](https://www.techradar.com/news/ive-played-diablo-immortal-how-blizzards-dark-action-rpg-plays-on-smartphones), [Blizzard](https://news.blizzard.com/en-us/article/23797159/making-diablo-immortal-for-pc)) match our layout. Genshin has no remapping ([Sportskeeda](https://www.sportskeeda.com/esports/genshin-impact-controller-support-android-ios-compatibility-details)); Diablo Immortal does: layout editing is expected but not first-day.
7. **Aim assist**: Brawl Stars-style tap = auto-aim at the nearest, drag = manual (weaker sources). We have the equivalent: the short proximity lock toward the nearest opponent on attacks; no lock-on. Keep it deterministic.
8. **Feedback**: pressed state on the button (gold fill), a short haptic (`Input.vibrate_handheld`, `HAPTIC_MS`; Android browsers only, iOS Safari has no vibration API), the sound. Haptics help confirm but stay optional and short.
9. **Multitouch**: every touch has its own index; a button held while the stick moves must not steal it, and a release must clear exactly that button. Test thumb on stick + two buttons at once.
10. **Orientation**: `screen.orientation.lock` needs fullscreen on Android Chrome and is not available in iPhone Safari ([W3C spec](https://www.w3.org/TR/2022/WD-screen-orientation-20221103/)), so the rotate card is the real guarantee.

## When you add or change
1. A new action needs a touch button (`test_touch_has_every_action` fails otherwise): pick the pad spot it mirrors; keep every button ≥ 76 px wide, no overlap, 40 px from the edge (`test_touch_layout_dont_overlap`).
2. Menus: targets at least a button tall (~38 px in view), no hover-only info, nothing important in the top corners, drag to scroll.
3. HUD: nothing on the right-bottom cluster or the left-bottom stick zone (the Skill bar is centered for that reason).
4. Never read touch in the sim; add fields to `InputBindings` only.
5. Screenshot at 1280×720 with the controls visible; the PR needs one.
6. Run `tests/test_input_bindings.gd`, `test_menu_nav`, `test_tutorial`.

## Later (see docs/todo.md)
Built 2026-11-06 (Settings > Display): touch opacity slider, haptics switch, left-handed mirror (`ViewSettings.touch_*`, `TouchControls.mirror_point`; new button positions must stay mirror-safe). Still later: dragging and sizing buttons.

## The new client (next/)
Phone layout lives in `next/src/client/touch_layout.ts`: one list of thumb spots shared by the DOM hit zones (`mountTouchControls` in input.ts) and the HUD, which draws each skill icon inside its button. Change a button there, never in two places. A phone starts with device "touch" (no key letters), menus get Back / Close buttons instead of key hints (`ui/stack.ts`), and the guidance line sits at the top. Check with Playwright at 390x844 and 844x390 with `?touch=1`.

Menu rules of the new client learned on 2026-12-08 (`next/src/ui/stack.ts`, `nav.ts`, `theme.css`):
- A card that must be answered with its own buttons (a run's result) is a Screen with `modal: true`: Back, Start, the backdrop and the phone's Close do nothing there, and no Close button shows. Never write `onBack: () => true` for it (the phone then shows a Close that is a dead end).
- A control that takes left and right itself (a slider) carries `data-adjust` and listens for `kfadjust` (detail +1 or -1); Nav sends it from keys and the pad. A keydown handler on the control is too late: Nav listens in the capture phase.
- A screen that redraws itself on every press must put the focus back (a `data-k` on each control, as `quest_log.ts` and `settings.ts` do), or keys and the pad lose their place.
- Heights use `dvh` after the `vh` fallback (a phone's browser bars), and `@media (max-height:480px)` is the phone held sideways: slim chrome, two columns.
- `el.style.cssText = ...` wipes every style set before it: set single properties after it.
- Hints are written with the word "interact" ("Press interact: Armory"); the Shell turns it into the device's button (`sayButtons` in input.ts: "Press P", "Press A", "Tap Use").
- DOM notes over the scene (toast, tip, guide arrow, minimap) are placed by hand in `kingdom_main.ts` and `guidance.ts`: check a new one against the others at 844x390 and 1280x720.
