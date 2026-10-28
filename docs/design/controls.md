# Controls

> **Combat rework (built 2026-10-26):** this document was written for light / medium / heavy attacks, the Gatling and two weapon sets. Combo and Unique attacks, off hands, the poise bar and 2 + 1 + 1 Skills replaced them: where the two differ, [combat-rework.md](combat-rework.md) is right.

**Three first-class input methods: gamepad, keyboard and touch.** Every action can be done with any of them. The design is written in Xbox gamepad notation; the keyboard and touch versions map onto it.

## The kit (combat rework, stage 1 built 2026-10-26)
Eight buttons cover the whole fight (see [combat-rework.md](combat-rework.md)): **Combo** attack, **Unique** attack, **Block / Parry**, **Dash** (the dodge), two **Specials**, the **Super** and the **Ultimate**. The Skills are on the top buttons. There is no weapon swap button and no two-button input.

## Gamepad Presets
The gamepad has three presets, chosen in Settings (or the training menu's Controls tab) and, in Versus, by each gamepad player on the character select (LB / RB):
- **Arcade** (the default): face buttons for the attacks, the dash and the block; shoulders for the Specials, triggers for the Super and the Ultimate.
- **Soulslike**: the Combo on the right shoulder, the Unique on the right trigger, the block on the left trigger, the Skills on the face buttons.
- **Custom**: starts as Arcade; the only preset that can be rebound.

| Button | Arcade | Soulslike |
|---|---|---|
| **A** | Dash | Dash |
| **X** | Combo attack | Special 1 |
| **Y** | Unique attack | Super |
| **B** | Block / parry | Special 2 |
| **LB** | Special 1 | Ultimate |
| **RB** | Special 2 | Combo attack |
| **LT** | Super | Block / parry |
| **RT** | Ultimate | Unique attack |

View resets (Training Room) and Start / Menu opens the menu on both.

| Input | Function | Notes |
|---|---|---|
| **Left stick** or **D-pad** | Move | Not an Action. Snaps to 8 directions and sets facing. The D-pad is an alternative to the stick (arcade sticks) |
| **Right stick** | _(unused for now)_ | |
| **Combo** | Combo attack | The weapon's cone attack; pressing it again as a hit connects chains it (stage 2) |
| **Unique** | Unique attack | One per weapon family. Until stage 5 gives each family its own, the old heavy attack stands in for it |
| **Block / Parry** | B on Arcade | Blocks with an off hand, parries without one (stage 4; until then the weapon's own defense) |
| **Dash** | A | The dodge and the dash are the same action. The only function of A (no interact button) |
| **Special 1, 2** | Specials | Mana only |
| **Super** | 1 bar of SG | |
| **Ultimate** | 2 bars of SG | |

- **SG** is the Super gauge. It fills the same way as before: dealing damage fills it twice as fast as taking damage.
- **Arcade sticks are supported**: the D-pad only moves (like the stick), and the 8 buttons cover every action.
- Which weapon each attack button uses depends on the loadout (see [equipment-and-loot.md](equipment-and-loot.md)).

## Keyboard (defaults)

| Action | Key |
|---|---|
| Move | W A S D (they steer the menus too, like the arrows) |
| Combo / Unique | J / K |
| Block / parry | L |
| Dash | Space |
| Specials | I / O |
| Super | Q |
| Ultimate | E |
| Menu | Esc |

## Touch
- **Left side: a stick** that appears wherever the thumb lands.
- **Right side: the gamepad's buttons, placed like on the pad**: the face buttons in a diamond (Y Unique top, X Combo left, B Block / Parry right, A Dash bottom), with LB and RB (the Specials) above it and LT and RT (the Super and the Ultimate) above those. Supers and the Ultimate have gold rims.
- **Each button shows its pad name and what it does with the loadout in hand**: Combo, Unique, Parry (or Block with a shield), Dash, and the names of the Specials, Super and Ultimate. A Skill whose weapon type isn't in hand, or an empty slot, is dimmed.
- Menu and Reset (View) buttons.
- **Landscape only** (decided 2026-10-27): the controls lie over the game, the button cluster 40 px in from the right edge, every button at least 76 px across. The stick **follows** a thumb that drags past its rim, and a button press gives a 12 ms haptic buzz where the phone can. Portrait is retired: the project sets sensor landscape, the web shell (`tools/web/head_include.html`, the Web preset's head include) shows a **Turn your phone sideways** card in portrait and locks landscape in fullscreen on the first tap (iPhone Safari allows neither, the card covers it). The old portrait panel and HUD zooms are gone from `TouchControls`; the zoom branches in `ArenaView`, `XpBar` and the character creator are dead code to delete. How to work on it: the `create-mobile-controls` skill.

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
