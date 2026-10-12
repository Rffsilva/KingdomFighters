# Equipment and Loot

## Weapons
- **Many weapon types**, as in D&D or Elden Ring. Each one is **one-handed or two-handed** by nature, with no toggle.
- One-handed weapons can go in **either hand**.
- **Every weapon has 3 attacks (RB, RT, LB) and 1 defense (LT).** So does every shield: its LT is a block and its LB attack is unique (shield bash, shield throw, etc.).
- Which weapon each input comes from:

| Loadout | RB, RT | LB, LT |
|---|---|---|
| Dual wielding (two one-handed weapons, or weapon + shield) | Main hand | Off hand |
| Single weapon (two-handed, or one-handed alone) | That weapon | That weapon |

- **2 weapon sets**, swapped in combat with D-pad Down. That's the only equipment change allowed in combat.
- Weapons and sets are changed in the **menu**, like in Dark Souls.

### Fists (default weapon)
- **Fists are the weapon of any character with no weapon equipped** (both hands empty).
- **An empty hand next to a weapon is not a fist.** A one-handed weapon with an empty off hand counts as a single weapon: it provides all 4 moves.
- Like every weapon, Fists have a light, medium and heavy attack, and a parry.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Poise | Hitstop |
|---|---|---|---|---|---|
| Light (RB) | 4 / 3 / 6 | 12 | 8 | Light | 8 |
| Medium (LB) | 8 / 6 / 9 | 16 | 12 | Medium | 10 |
| Heavy (RT) | 12 / 6 / 20 | 22 | 18 | Heavy | 12 |
| Parry (LT) | 2 / 10 / 4 | 10 | | | |

## Armor
- **4 armor slots**: **helm, gloves, chest, pants**. Each piece is drawn over its body part (helm → head, chest → body, gloves → arms, pants → legs; see [art.md](art.md)).
- **Pieces don't have to belong to a set.** Some come in sets (like Leather), others are single pieces (e.g. a helmet dropped by a boss).
- **Proposed** stats (a first pass, to be changed):
  - **Defense**: the pieces' defense adds up. Damage taken is multiplied by `100 / (100 + total defense)`, so it never reaches zero (100 is a variable).
  - **Weight**: counts toward equip weight.
  - **Rarity**, which sets the gem slots (see Loot Rarities). **Rarity only changes the number of gem slots**, never the item's stats.
- **First armor set: Leather (Normal rarity)**:

| Piece | Slot | Defense | Weight |
|---|---|---|---|
| Leather Cap | Helm | 2 | 2 |
| Leather Gloves | Gloves | 1 | 1 |
| Leather Jerkin | Chest | 4 | 5 |
| Leather Trousers | Pants | 3 | 3 |

The full set gives 10 defense: about 9% less damage from every hit.

## Equip Weight
- **Carry capacity only limits equip weight.** Either the character can carry their equipment or they can't. There are no other effects or penalties.

## Items
- **Unique item (D-pad Up)**: special powers or temporary buffs, with cooldowns.
- **Consumables (D-pad Left / Right)**: two slots, set up in the menu or before a mission.
- **Loot**: all of it comes from the player's chest at the end of a mission, and it is managed at the castle. Nothing drops during a mission.

## Loot Rarities

| Rarity | Enchant (gem) slots |
|---|---|
| **Normal** | 0 |
| **Uncommon** | 1 |
| **Rare** | 3 |
| **Legendary** | Premade items: **1 open slot** + up to 3 **unique enchants fixed to the item** (not gems) |

## Gems and Crafting
- **Enchants live in gems.** A gem goes into an open enchant slot on an item.
- 3 crafting actions:

| Action | What it does |
|---|---|
| **Salvage** | Breaks the item and recovers **all its gems** |
| **Prime** | Destroys **all the item's gems** and opens all its slots |
| **Enchant** | Puts a gem into an **open slot** |

- **Legendaries can only be Enchanted, and only once.** They can't be Salvaged or Primed, and their unique enchants can never be removed.
- **Gem sizes**: small, medium, large. **Combining**: 3 small → 1 medium, 3 medium → 1 large.
- **Gem sources**: gems drop **inside items** (already in slots) and **on their own** (in the end chest).
