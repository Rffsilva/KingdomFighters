# Controls (Xbox controller, gamepad only)

| Input | Function | Notes |
|---|---|---|
| **Left stick** | Move | Not an Action. Snaps to 8 directions and sets facing |
| **Right stick** | _(unused for now)_ | |
| **RB** | Light attack | Fast, low commitment. Light poise level |
| **RT** | Heavy attack | More range, slower SF, longer AF and RF. Heavy poise level |
| **LB** | Off-hand / medium attack | Unique per weapon or shield. Medium poise level |
| **LT** | Defense | Parry, or block with a shield |
| **A** | Dodge | The only function of A (no interact button) |
| **X / B / Y** | Skills | Prototype: Fireball, Lightning Dash, Dragon Punch |
| **A + X** | Super 1 | 1 bar |
| **B + Y** | Super 2 | 1 bar |
| **RB + LB** | Ultimate | 3 bars |
| **D-pad Up** | Unique item | |
| **D-pad Left / Right** | Consumables | |
| **D-pad Down** | Switch weapon set | |
| **Start (Menu button)** | Main menu | Equipment, inventory, etc. |
| **Select (View button)** | Map | To be defined |

- **X + B and X + Y are intentionally unused** because they aren't ergonomic.
- **Touch is not a supported way to play.** The web build has on-screen controls only as a development tool for testing on a phone (see [tech.md](../tech.md)).
- **Arcade sticks are not supported**: the scheme needs the D-pad as well as the stick and 8 buttons.
- Which weapon each attack button uses depends on the loadout (see [equipment-and-loot.md](equipment-and-loot.md)).

## Two-Button Inputs
- **Rule for every two-button input**: the window to press the second button is the **SF of whatever action the first button started**. If the second button arrives in time, that action is replaced by the Super or Ultimate.
  - A then X: the dodge has 0 SF, so there is no SF window. Instead, **any dodge can be canceled into a Super at any point**, so pressing X during the dodge brings out **Super 1**.
  - B then Y (or Y then B): the Skill's SF is the window for **Super 2**.
  - RB then LB (or LB then RB): the attack's SF is the window for the **Ultimate**. Since anything can cancel into the Ultimate, a late second press still works.
