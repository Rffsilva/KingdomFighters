# Controls

> **Combat rework (built 2026-10-26):** this document was written for light / medium / heavy attacks, the Gatling and two weapon sets. Combo and Unique attacks, off hands, the poise bar and 2 + 1 + 1 Skills replaced them: where the two differ, [combat-rework.md](combat-rework.md) is right.

**Three first-class input methods: gamepad, keyboard and touch.** Every action can be done with any of them. The design is written in Xbox gamepad notation; the keyboard and touch versions map onto it.

> **New layout (decided and built 2026-11-03, skill rework step 1, [docs/design/skill-rework.md](skill-rework.md)):** A **interacts**, B **dodges**, LT **defends** and RT is the **Super**; the Soulslike preset is retired (only **Default** and **Custom**); the keyboard's E is **Interact** (Enter too) and the Ultimate moved to R; touch shows an **Interact** button only while something is in reach. Until Ultimates are retired into Supers (step 2), the Ultimate sits on the right stick's click (RS on touch). Where an older line below says otherwise, this wins.

## The kit
Nine buttons cover the game (see [combat-rework.md](combat-rework.md)): **Combo** attack, **Unique** attack, **Defend** (block or parry), **Dodge** (the dash), two **Specials**, the **Super**, the **Ultimate** (until step 2) and **Interact**. There is no weapon swap button and no two-button input.

## Gamepad presets
Chosen in Settings (or the training menu's Controls tab) and, in Versus, by each gamepad player on the character select (LB / RB):
- **Default** (called Arcade until 2026-11-03; its saved id is still `arcade`).
- **Custom**: starts as Default; the only preset that can be rebound.

The **Soulslike** preset was retired on 2026-11-03: a player who had it plays on Default.

| Button | Default |
|---|---|
| **A** | Interact (and confirm in menus) |
| **B** | Dodge (the dash) |
| **X** | Combo attack |
| **Y** | Unique attack |
| **LB** / **RB** | Special 1 / Special 2 |
| **LT** | Defend: block with an off hand, parry without |
| **RT** | Super |
| **Right stick click** | Ultimate (until Ultimates are retired) |

View resets (Training Room) and Start / Menu opens the menu.

- **Interact** uses whatever is in reach: NPCs, doors, chests, the exit gate, the book, and leaving at a run's end. In a fight with nothing in reach it does nothing. Potions and coins are still taken by walking over them.
- **The triggers count from a light press** (20% of their travel, `InputBindings.TRIGGER_THRESHOLD`, Proposed), so Defend's 5 frame Perfect parry window answers like a button. Sticks keep 50%.
- **Survivor cards** are picked with Interact (or a tap). For 20 ticks after the cards open no press counts (`CARD_LOCKOUT_TICKS` in `survivors.gd`), so mashing in the fight never picks one.
- **SG** is the Super gauge: dealing damage fills it twice as fast as taking damage.
- **Arcade sticks are supported**: the D-pad only moves (like the stick).

## Keyboard (defaults)

| Action | Key |
|---|---|
| Move | W A S D (they steer the menus too, like the arrows) |
| Combo / Unique | J / K |
| Defend (block / parry) | L |
| Dodge | Space |
| Specials | I / O |
| Super | Q |
| Ultimate | R (until Ultimates are retired; it was E until 2026-11-03) |
| Interact | E, and Enter |
| Menu | Esc |

A saved keyboard that still had the old default (Ultimate on E) moves to the new one by itself; a key the player changed is kept.

## Touch
- **Left side: a stick** that appears wherever the thumb lands.
- **Right side: the gamepad's buttons, placed like on the pad**: the face buttons in a diamond (Y Unique top, X Combo left, B Dodge right, A Interact bottom), with LB and RB (the Specials) above it and LT (Defend) and RT (the Super) above those, and a smaller RS button (the Ultimate, until step 2) between the triggers. The Super and Ultimate have gold rims.
- **Interact shows only while something is in reach**, named after what it does there ("Use", "Leave"), so a fight keeps its other buttons.

## Scrolling Windows
- Every window that scrolls (Info's two tabs, Settings, the training menu's Presets and Character tabs) scrolls with a **finger drag** on touch screens and with the **right stick** on a gamepad (the mouse wheel on desktop). A drag that starts on a button scrolls instead of pressing it.

## Menu Navigation (built 2026-10-25)
Every menu is a **grid** the D-pad, the left stick and the arrow keys (or W A S D) walk the same way (`scripts/game/menu_nav.gd`, the `MenuNavigation` autoload; `tools/menu_audit.gd` prints each screen's grid and draws row and column numbers on screenshots):
- Items on the same line are a **row**, ordered left to right. **Left / right** step along the row and **wrap** around its ends. **Up / down** go to the row above or below and **wrap** from the first row to the last.
- **Up / down keep your column**: going down through a shorter row and back up lands where you started; in a row with fewer items you land on the nearest one.
- A **zone** (a scrolling window, or a container marked with `MenuNav.mark_zone`) keeps its own rows: the gear chest's slots and its list, the Gemsmith's two lists, the creator's tiles. Up / down walk the zone's rows and then the buttons above and below it; left / right at the edge of a row cross into the zone beside it, level with the item.
- **Sliders, text fields, lists and an open drop-down keep their own left and right.** On a page with one row and a scrolling window (Info), up / down scroll it. Right stick scrolls any window.
- **Typing happens in a dialog** (2026-10-25, `text_prompt.gd`): W A S D step the menu, so a text field on a menu page (every one: Online sign-in, account pages, Kingdom names and codes, room and server codes, a character's name) doesn't take typing itself. Enter, A or a click opens a box with the field (masked for passwords); Enter / A / OK keeps the text, Esc / B / Cancel drops it. On a phone in the browser the browser's own prompt is used.
- Layout rules that make it work: a repeating row has the same columns in every row (Kingdom slots: banner, Rename, Appearance, Delete; the creator's tiles are fixed grids: 5 heads or 10 swatches wide, 4 and 5 in portrait); things with their own shortcut are still focus stops where a pad would otherwise miss them (the creator's Turn buttons are a zone beside the options: left from the first column reaches them, or LB / RB, Q / E); the creator's tiles show a bright double ring when focused, and a hint line at the bottom lists the controls for the pad or the keyboard in use, and on a touch screen only the gestures ("Tap  Select", 2026-10-27); disabled buttons are skipped.
- **Tabs** are switched with LB / RB (the training menu, the gear chest, the Gemsmith and the Celestial Blacksmith, Info), **accept** is A / Enter and **back** B / Esc on every screen. The creator's steps are the row of buttons on top (Page Up / Page Down on a keyboard).

## Rebinding
- **Keyboard and gamepad can be rebound** in the menu. Each action has one binding per device: **one input, or two pressed together** (a combination), though no default uses one now.
- When a combination completes, it replaces the single action of its last input.
- **Esc / the Menu button can't be rebound**, and cancel a rebind in progress. Bindings are saved on the device.
- **Set up gamepad** (web): if a pad's buttons land in the wrong places, the controls page can learn its layout by asking for each button in turn.
- With a PlayStation pad, button names switch to PlayStation's (Cross = A, Circle = B, Square = X, Triangle = Y, L1 / R1 = LB / RB, L2 / R2 = LT / RT, Options = Menu).
