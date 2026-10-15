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
| Move | W A S D |
| Light / Medium / Heavy | J / L / I |
| Parry | K |
| Dodge | Space |
| Specials (X / B / Y) | 1 / 2 / 3 |
| Super 1 | Space + 1 (like A + X) |
| Super 2 | 2 + 3 (like B + Y) |
| Ultimate | J + L (like RB + LB) |
| Switch weapon set | I + K (like RT + LT) |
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
- Every window that scrolls (What is Kingdom Fighters?, Settings, the training menu's Presets and Character tabs) scrolls with a **finger drag** on touch screens and with the **right stick** on a gamepad (the mouse wheel on desktop). A drag that starts on a button scrolls instead of pressing it.

## Rebinding
- **Keyboard and gamepad can be rebound** in the menu. Each action has one binding per device: **one input, or two pressed together** (a combination). So Supers and the Ultimate can sit on a single key or on a pair.
- When a combination completes, it replaces the single action of its last input: with Super 1 on A + X, pressing X while holding A gives Super 1, not Special 1. The SF-window rule above still decides how a Super replaces an action already started.
- **Esc / the Menu button can't be rebound**, and cancel a rebind in progress. Bindings are saved on the device.
- **Set up gamepad** (web): if a pad's buttons land in the wrong places, the controls page can learn its layout by asking for each button in turn.
- With a PlayStation pad, button names switch to PlayStation's (Cross = A, Circle = B, Square = X, Triangle = Y, L1 / R1 = LB / RB, L2 / R2 = LT / RT, Options = Menu).
