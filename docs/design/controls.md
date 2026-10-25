# Controls

**Three first-class input methods: gamepad, keyboard and touch.** Every action can be done with any of them. The design is written in Xbox gamepad notation; the keyboard and touch versions map onto it.

## Gamepad Presets
The gamepad has three presets, chosen in Settings (or the training menu's Controls tab) and, in Versus, by each gamepad player on the character select (LB / RB):
- **Arcade** (the default): face buttons attack, shoulders and triggers hold the Specials and the parry.
- **Soulslike**: the original layout below, attacks on the shoulders and triggers, Specials on X / B / Y.
- **Custom**: starts as Arcade; the only preset that can be rebound.

The combinations stay on the same buttons in every preset: **A + X** Super 1, **B + Y** Super 2, **RB + LB** Ultimate, **RT + LT** weapon swap, View resets (Training Room).

| Button | Arcade | Soulslike |
|---|---|---|
| **A** | Dodge | Dodge |
| **X** | Light attack | Special 1 |
| **Y** | Medium attack | Special 3 |
| **B** | Heavy attack | Special 2 |
| **RB** | Special 1 | Light attack |
| **RT** | Special 2 | Heavy attack |
| **LB** | Special 3 | Medium attack |
| **LT** | Parry / block | Parry / block |

## Soulslike Layout

| Input | Function | Notes |
|---|---|---|
| **Left stick** or **D-pad** | Move | Not an Action. Snaps to 8 directions and sets facing. The D-pad is an alternative to the stick (arcade sticks) |
| **Right stick** | _(unused for now)_ | |
| **RB** | Light attack | Fast, low commitment. Light poise level |
| **RT** | Heavy attack | More range, slower SF, longer AF and RF. Heavy poise level |
| **LB** | Off-hand / medium attack | Unique per weapon or shield. Medium poise level |
| **LT** | Defense | Parry, or block with a shield |
| **A** | Dodge | The only function of A (no interact button) |
| **X / B / Y** | Specials | Prototype: Fireball, Lightning Dash, Dragon Punch |
| **A + X** | Super 1 | 1 bar |
| **B + Y** | Super 2 | 1 bar |
| **RB + LB** | Ultimate | 3 bars |
| **RT + LT** | Switch weapon set | An Action (`6 / 1 / 12`, Proposed); the sets switch on its first AF frame. Can be changed later |
| **Start (Menu button)** | Main menu | Equipment, inventory, etc. |
| **Select (View button)** | Map | To be defined |

- **X + B and X + Y are intentionally unused** because they aren't ergonomic.
- **Arcade sticks are supported**: the D-pad only moves (like the stick), and the 8 buttons cover every action.
- Which weapon each attack button uses depends on the loadout (see [equipment-and-loot.md](equipment-and-loot.md)).

## Two-Button Inputs
- **Rule for every two-button input**: the window to press the second button is the **SF of whatever action the first button started**. If the second button arrives in time, that action is replaced by the Super or Ultimate.
  - A then X: the dodge has 0 SF, so there is no SF window. Instead, **any dodge can be canceled into a Super at any point**, so pressing X during the dodge brings out **Super 1**.
  - B then Y (or Y then B): the Special's SF is the window for **Super 2**.
  - RB then LB (or LB then RB): the attack's SF is the window for the **Ultimate**. Since anything can cancel into the Ultimate, a late second press still works.
  - RT then LT (or LT then RT): the heavy's (or the defense's) SF is the window for the **weapon swap**.
- In the sim this is: **a Super, the Ultimate or the weapon swap replaces any action still in its SF** (and gives back its Stamina and Mana). A dodge can be canceled into a Super at any point, and anything into the Ultimate.
- These are the gamepad's default chords. Remapped controls can use any input or pair of inputs (see Rebinding).

## Keyboard (defaults)

| Action | Key |
|---|---|
| Move | W A S D (they steer the menus too, like the arrows) |
| Light / Medium / Heavy | J / K / L |
| Parry | I |
| Dodge | Space |
| Specials (X / B / Y) | 1 / 2 / 3 |
| Super 1 | Q |
| Super 2 | E |
| Ultimate | R |
| Switch weapon set | Tab |
| Menu | Esc |

## Touch
- **Left side: a stick** that appears wherever the thumb lands.
- **Right side: the gamepad's buttons, placed like on the pad**: the face buttons in a diamond (Y top, X left, B right, A bottom), with LB and RB above it and LT and RT above those.
- **Each two-button move has its own button between its two buttons** (no chords on touch): Super 1 between A and X, Super 2 between B and Y, the Ultimate between LB and RB, the weapon swap between LT and RT. Supers and the Ultimate have gold rims.
- **Each button shows its pad name and what it does with the loadout in hand**: Light, Medium, Heavy, Parry (or Block with a shield), Dodge, and the names of the Specials, Supers and Ultimate of the weapon set in hand. A Skill whose weapon type isn't in hand, or an empty slot, is dimmed.
- Menu and Reset (View) buttons.
- **Landscape**: the controls lie over the game.
- **Portrait**: the game sits at the top and the controls on a panel below it, like a handheld console.

## Scrolling Windows
- Every window that scrolls (Info's two tabs, Settings, the training menu's Presets and Character tabs) scrolls with a **finger drag** on touch screens and with the **right stick** on a gamepad (the mouse wheel on desktop). A drag that starts on a button scrolls instead of pressing it.

## Menu Navigation (built 2026-10-25)
Every menu is a **grid** the D-pad, the left stick and the arrow keys (or W A S D) walk the same way (`scripts/game/menu_nav.gd`, the `MenuNavigation` autoload; `tools/menu_audit.gd` prints each screen's grid and draws row and column numbers on screenshots):
- Items on the same line are a **row**, ordered left to right. **Left / right** step along the row and **wrap** around its ends. **Up / down** go to the row above or below and **wrap** from the first row to the last.
- **Up / down keep your column**: going down through a shorter row and back up lands where you started; in a row with fewer items you land on the nearest one.
- A **zone** (a scrolling window, or a container marked with `MenuNav.mark_zone`) keeps its own rows: the gear chest's slots and its list, the Gemsmith's two lists, the creator's tiles. Up / down walk the zone's rows and then the buttons above and below it; left / right at the edge of a row cross into the zone beside it, level with the item.
- **Sliders, text fields, lists and an open drop-down keep their own left and right.** On a page with one row and a scrolling window (Info), up / down scroll it. Right stick scrolls any window.
- **Typing happens in a dialog** (2026-10-25, `text_prompt.gd`): W A S D step the menu, so a text field on a menu page (every one: Online sign-in, account pages, Kingdom names and codes, room and server codes, a character's name) doesn't take typing itself. Enter, A or a click opens a box with the field (masked for passwords); Enter / A / OK keeps the text, Esc / B / Cancel drops it. On a phone in the browser the browser's own prompt is used.
- Layout rules that make it work: a repeating row has the same columns in every row (Kingdom slots: banner, Rename, Appearance, Delete; the creator's tiles are fixed grids: 5 heads or 10 swatches wide, 4 and 5 in portrait); things with their own shortcut are still focus stops where a pad would otherwise miss them (the creator's Turn buttons are a zone beside the options: left from the first column reaches them, or LB / RB, Q / E); the creator's tiles show a bright double ring when focused, and a hint line at the bottom lists the controls for the pad or the keyboard in use (2026-10-25); disabled buttons are skipped.
- **Tabs** are switched with LB / RB (the training menu, the gear chest, the Gemsmith and the Celestial Jeweler, Info), **accept** is A / Enter and **back** B / Esc on every screen. The creator's steps are the row of buttons on top (Page Up / Page Down on a keyboard).

## Rebinding
- **Keyboard and gamepad can be rebound** in the menu. Each action has one binding per device: **one input, or two pressed together** (a combination). So Supers and the Ultimate can sit on a single key or on a pair.
- When a combination completes, it replaces the single action of its last input: with Super 1 on A + X, pressing X while holding A gives Super 1, not Special 1. The SF-window rule above still decides how a Super replaces an action already started.
- **Esc / the Menu button can't be rebound**, and cancel a rebind in progress. Bindings are saved on the device.
- **Set up gamepad** (web): if a pad's buttons land in the wrong places, the controls page can learn its layout by asking for each button in turn.
- With a PlayStation pad, button names switch to PlayStation's (Cross = A, Circle = B, Square = X, Triangle = Y, L1 / R1 = LB / RB, L2 / R2 = LT / RT, Options = Menu).
