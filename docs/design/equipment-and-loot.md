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

- **2 weapon sets**, swapped in combat with **RT + LT** (an Action). That's the only equipment change allowed in combat. In the Training Room, set 2 is chosen in the Character tab.
- Weapons and sets are changed in the **menu**, like in Dark Souls.

### Weapon classes
> **Being replaced** by the [Soft Class System](soft-classes/README.md) (designed 2026-10-13, not built yet). This section describes the game as it is today.

Every weapon has a **class**. It sets which stats the weapon scales with, and which Specials, Supers and Ultimates it can use (see [skills.md](skills.md)).

| Class | Weapons | Scales with (**Proposed** weights) | Skills |
|---|---|---|---|
| **Melee** | Fists, Club, Spear, Arming Sword, Round Shield | Strength (100) | Martial |
| **Magic** | Staves and wands: Staff | Intelligence (100), Precision (20) | Magic |
| **Holy** | Sacred weapons: Sacred Mace | Strength + Endurance (50 each) **or** Endurance + Intelligence (50 each): whichever gives more | Incantations |
| **Ranged** | Bows: Hunting Bow | Precision (100), Dexterity (30) | Ranged |

- A weight of 100 is **+1% damage per stat point**. Weights are per weapon (data), so a later weapon can scale differently from its class's default.
- **Proposed**: a Holy weapon automatically uses the stat pair that gives more damage, so one weapon suits both a paladin (Strength + Endurance) and a cleric (Endurance + Intelligence) build.
- **Proposed**: arrows and bolts don't start a gatling (only melee contact does), so ranged weapons fight from range rather than in chains.

### Fists (default weapon)
- **Fists are the weapon of any character with no weapon equipped** (both hands empty).
- **An empty hand next to a weapon is not a fist.** A one-handed weapon with an empty off hand counts as a single weapon: it provides all 4 moves.
- Like every weapon, Fists have a light, medium and heavy attack, and a parry.
- **Dual wielding is in the game**: the Character tab has a main hand and an off hand. A shield or one-handed weapon in the off hand gives the medium (LB) and the defense (LT); the main hand gives the light (RB) and heavy (RT). A two-handed weapon ignores the off hand. Shields go in either hand: in the main hand a shield is a full weapon with its own light, medium and heavy.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Poise | Hitstop |
|---|---|---|---|---|---|
| Light (RB) | 4 / 3 / 6 | 12 | 8 | Light | 8 |
| Medium (LB) | 8 / 6 / 9 | 16 | 12 | Medium | 10 |
| Heavy (RT) | 12 / 6 / 20 | 22 | 18 | Heavy | 12 |
| Parry (LT) | 2 / 10 / 4 | 10 | | | |

### Spear
- **Two-handed.** Fights with thrusts: all three attacks are narrow forward stabs that reach well past the Club's, so it controls mid range and can start its gatling from far away.
- Pays for the reach with slower SF and RF than the Club, narrow hitboxes (easy to sidestep), a slower parry (SF 3, RF 7) and less push on the heavy (24 vs the Club's 30) so the target stays at spear range.
- The full gatling (light → medium → heavy) combos from the light's max reach.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Poise | Hitstop | Hitstun | Reach | Push |
|---|---|---|---|---|---|---|---|---|
| Light (RB) | 8 / 3 / 13 | 14 | 7 | Light | 8 | 18 | 58 (half width 10, proximity lock 55) | 8 |
| Medium (LB) | 13 / 4 / 17 | 18 | 11 | Medium | 10 | 26 | 75 (half width 12) | 14 |
| Heavy (RT) | 23 / 6 / 30 | 26 | 20 | Heavy | 12 | 30 | 90 (half width 14) | 24 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | | | |

### Arming Sword (one-handed)
Between the Fists and the Club: quick, solid reach.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Push |
|---|---|---|---|---|---|---|
| Light (RB) | 5 / 3 / 9 | 12 | 8 | 13 / 6 | 42 | 8 |
| Medium (LB, alone) | 9 / 5 / 12 | 16 | 12 | 18 / 7 | 55 | 12 |
| Heavy (RT) | 14 / 6 / 22 | 22 | 19 | 32 / 15 | 68 | 20 |
| Parry (LT, alone) | 2 / 10 / 5 | 10 | | | | |

### Round Shield (off hand)
In the off hand next to a weapon it gives the **Shield Bash** (LB) and the **Shield Block** (LT), with its **Shield Counter**. Alone, it gives all 4 of its moves.

| Move | Frame data | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Shield Jab (RB, alone) | 6 / 3 / 10 | 12 | 5 | 14 / 6 | 32 | Push 10 |
| Shield Bash (LB) | 10 / 4 / 14 | 16 | 9 | 24 / 10 | 40 | Steps in 16 px, push 24 |
| Shield Slam (RT, alone) | 16 / 5 / 24 | 22 | 14 | 30 / 14 | 40 | Push 40 |
| Shield Block (LT) | 3 / 10+ / 16 (AF held as long as LT is) | 8 + 12 per second held past the AF | | | | Directional block (3 front directions). No parry. |
| Shield Counter (LB after a block) | 10 / 4 / 14 | 16 | 9 | 24 / 10 | 40 | The Shield Bash with **10 invulnerable frames**: only in the 5 frames after a blocked hit (a dodge works there too). Gatlings like the bash (LB again → heavy) and can be parried |

### Staff (Magic, two-handed)
Weak melee with reach, and a heavy that fires a magic bolt. The full gatling (jab → sweep → bolt) combos from the jab's max reach.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Staff Jab (RB) | 6 / 3 / 11 | 12 | 6 | 16 / 6 | 52 (half width 10, proximity lock 50) | Push 8 |
| Staff Sweep (LB) | 11 / 5 / 15 | 16 | 9 | 30 / 8 | 62 (half width 24) | Push 14 |
| Arcane Bolt (RT) | 20 / 2 / 26 | 20 | 16 | 30 / 14 | Projectile: 540 px/s, 32 frames (288 px) | Push 20 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | |

### Sacred Mace (Holy, one-handed)
A club-like weapon whose heavy smites everything around the user.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Mace Strike (RB) | 6 / 3 / 10 | 13 | 7 | 15 / 6 | 38 (half width 14, proximity lock 45) | Push 8 |
| Mace Swing (LB) | 10 / 5 / 14 | 17 | 11 | 24 / 8 | 45 (half width 18) | Push 14. From the off hand it combos with every one-handed main hand (Club, Arming Sword) |
| Smite (RT) | 20 / 5 / 26 | 24 | 18 | 32 / 15 | **All around** (radius 56) | Push 30 away from the user |
| Parry (LT) | 2 / 10 / 5 | 10 | | | | |

### Hunting Bow (Ranged, two-handed)
Every attack is an arrow. No gatlings: arrows don't make melee contact.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Arrow | Notes |
|---|---|---|---|---|---|---|
| Quick Shot (RB) | 9 / 2 / 12 | 12 | 6 | 18 / 6 | 600 px/s, 40 frames (400 px) | Proximity lock 50, push 6 |
| Aimed Shot (LB) | 14 / 2 / 16 | 16 | 10 | 24 / 8 | 700 px/s, 45 frames (525 px) | Push 12 |
| Power Shot (RT) | 20 / 2 / 24 | 22 | 18 | 30 / 14 | 800 px/s, 40 frames (533 px) | Push 40 |
| Parry (LT) | 3 / 8 / 8 | 10 | | | | |

### War Hammer (Melee, one-handed)
The Barbarian's one-handed weapon (**Proposed** first pass of the Hammers family): a hefty one-hander, every attack a swing. Slower and stronger than the Club.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Hammer Knock (RB) | 8 / 3 / 13 | 15 | 9 | 18 / 7 | 42 (half width 18, proximity lock 50) | Push 10 |
| Hammer Swing (LB) | 14 / 5 / 18 | 20 | 14 | 28 / 9 | 52 (half width 24) | Push 16 |
| Hammer Crush (RT) | 20 / 6 / 30 | 26 | 22 | 32 / 15 | 62 (half width 28) | Push 36 |
| Parry (LT) | 3 / 9 / 8 | 10 | | | | |

### Greatmaul (Melee, two-handed)
The Barbarian's Colossal Weapon (**Proposed** first pass): the slowest startup and recovery, the most damage, reach, hitstun and blockstun, and the biggest Stamina costs.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Maul Shove (RB) | 11 / 4 / 16 | 18 | 12 | 22 / 9 | 62 (half width 22, proximity lock 60) | Push 12 |
| Maul Sweep (LB) | 18 / 5 / 22 | 24 | 18 | 34 / 12 | 78 (half width 30) | Push 20 |
| Maul Smash (RT) | 30 / 7 / 36 | 32 | 30 | 40 / 20 | 94 (half width 34) | Push 45 |
| Parry (LT) | 4 / 9 / 9 | 12 | | | | |

### Wand (Magic, one-handed)
The Wizard's one-handed weapon: melee light, a long arcane lash for the medium (the melee and ranged hybrid), a strong bolt for the heavy, and a parry.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Wand Flick (RB) | 5 / 3 / 10 | 11 | 5 | 15 / 5 | 36 (half width 10, proximity lock 45) | Push 6 |
| Arcane Lash (LB) | 10 / 4 / 14 | 15 | 9 | 26 / 8 | 64 (half width 14) | Push 14 |
| Wand Blast (RT) | 18 / 2 / 24 | 20 | 16 | 30 / 14 | Projectile: 600 px/s, 40 frames (400 px) | Push 22 |
| Parry (LT) | 2 / 10 / 5 | 10 | | | | |

### Catalyst (Magic, one-handed)
A crystal focus, meant for the off hand next to a Wand (**Proposed**: the Catalyst questions in the soft class docs are still open, so it's a plain one-handed weapon for now). Its medium is a short burst all around the user.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Focus Pulse (RB) | 6 / 3 / 11 | 12 | 5 | 16 / 6 | 40 (half width 16, proximity lock 45) | Push 8 |
| Arcane Burst (LB) | 11 / 4 / 16 | 16 | 9 | 26 / 8 | **All around** (radius 52) | Push 16 |
| Mana Lance (RT) | 20 / 2 / 26 | 20 | 15 | 30 / 14 | Projectile: 360 px/s, 50 frames (300 px), radius 14 | Push 24 |
| Parry (LT) | 3 / 9 / 6 | 10 | | | | |

**Wand and Catalyst** gatling: Wand Flick → Arcane Burst → Wand Blast (flick hitstun 15 covers the burst's SF 11; the burst's hitstun 26 covers the blast's SF 18 and flight). **Hammer and shield**: Hammer Knock → Shield Bash → Hammer Crush (18 covers 10; 24 covers 20).

**Sword and shield** gatling: sword light → Shield Bash → sword heavy (light hitstun 13 covers the bash's SF 10; the bash's hitstun 24 covers the heavy's SF 14, and also the Club's heavy SF 22).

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

- **Single pieces** (not part of a set, e.g. boss drops) follow the same material tiers as sets (see `docs/content/balance.md`). What makes them special is their rarity.

| Piece | Slot | Rarity | Material | Defense | Weight | Source |
|---|---|---|---|---|---|---|
| Brigand Chief's Iron Helm | Helm | Rare (3 gem slots) | Iron (heavy) | 6 | 8 | Brigand Chief (boss) |
| Wizard Hat | Helm | Normal | Cloth (light) | 1 | 1 | Wizard preset |
| Arcane Robe | Chest | Normal | Cloth (light) | 3 | 3 | Wizard preset |
| Fur Mantle | Chest | Normal | Fur and leather (light) | 5 | 6 | Barbarian preset |

The Iron Helm is an open helm (the face shows) with a nasal bar, cheek guards and a red plume. Alone it cuts damage by about 6% (100 / 106); with the other 3 leather pieces (14 defense) about 12%. Its gem slots do nothing until gems are in the game, and the Brigand Chief and loot drops don't exist yet.

_Proposed_ (2026-10-13): the presets' archetype pieces give each look its own colors (see [art-style.md](art-style.md)). Cloth is a little lighter than leather, fur a little heavier.

## Equip Weight
- **Every item has a weight**, weapons and shields included, and it all counts toward equip weight.
- **Carry capacity only limits equip weight.** Either the character can carry their equipment or they can't. There are no other effects or penalties.

## Items
- **No consumable slots and no item buttons** (the D-pad only moves).
- **Potions drop from monsters**: each monster has a **chance to drop a potion**, picked up by **walking over it**. Saved for later development (open questions under Later in [decisions.md](../decisions.md)).
- **Loot**: everything else comes from the player's chest at the end of a mission, and it is managed at the castle. Potions are the only thing that drops during a mission.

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
