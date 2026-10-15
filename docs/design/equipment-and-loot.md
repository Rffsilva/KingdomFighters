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

### Weapon types
> Built 2026-10-14 as part of the [Soft Class System](soft-classes/README.md) (see [weapons.md](soft-classes/weapons.md)). Weapon types replace the old weapon classes.

Every weapon has **one or more types**: **Melee, Ranged, Magic, Holy**. **Each type has its own scaling** on the weapon (a weapon is of a type when it has that type's scaling). A Skill of a type needs a weapon of that type in hand (see [skills.md](skills.md#skill-types)). Every weapon also has a **base damage** and a **weight**. Its attacks (and Melee and Ranged Skills) deal a percent of the base damage; the damage numbers in the move tables below are those percents at 0 stats (see [weapons.md](soft-classes/weapons.md#damage-and-scaling-decided-and-built-2026-10-14)).

| Weapon | Types | Damage | Scaling (**Proposed** weights) | Weight |
|---|---|---|---|---|
| Fists | Melee | 12 | Melee: Str 100 | 0 |
| Club | Melee | 12 | Melee: Str 100 | 5 |
| Spear | Melee | 11 | Melee: Str 100 | 6 |
| Round Shield | Melee | 9 | Melee: Str 100 | 5 |
| War Hammer | Melee | 14 | Melee: Str 100 | 6 |
| Greatmaul | Melee | 18 | Melee: Str 100 | 14 |
| Staff | Magic | 9 | Magic: Int 100, Prec 20 | 4 |
| Wand | Magic | 9 | Magic: Int 100, Prec 20 | 1 |
| Catalyst | Magic | 9 | Magic: Int 100, Prec 20 | 2 |
| Sacred Mace | Melee and Holy | 11 | Melee: Str 50, Spirit 50. Holy: Spirit 100 | 5 |
| Hunting Bow | Ranged | 10 | Ranged: Prec 100, Dex 30 | 3 |
| Litany Scroll (Scroll) | Magic and Holy | 8 | Magic: Int 60, Spirit 60. Holy: Int 60, Spirit 60 | 1 |
| Codex of Ages (Tome, two-handed) | Magic and Holy | 9 | Magic: Int 60, Spirit 60. Holy: Int 60, Spirit 60 | 2 |

- A weight of 100 is **+1% damage per effective stat point** (after diminishing returns, see [stats.md](soft-classes/stats.md)). Weights are per weapon (data).
- A weapon's own attacks use its first type's scaling unless the attack names another (so the Staff's melee jab uses its Magic scaling). Its melee hits still get Strength's flat bonus.
- Two-handed weapons get +20% on their scalings, so the Staff out-scales the one-handed Wand and Catalyst. Dual wielded, two hands combine as a stat-weighted average (they don't add up).
- Arrows and bolts don't start a gatling, but every weapon attack that fires one also has a short melee hitbox that does (decided 2026-10-14). Up close a bow or Catalyst chains like a melee weapon; from range its shots are separate.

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
| Light (RB) | 8 / 3 / 13 | 14 | 7 | Light | 8 | 18 | 65 (half width 10, proximity lock 55) | 8 |
| Medium (LB) | 13 / 4 / 17 | 18 | 11 | Medium | 10 | 26 | 85 (half width 12) | 14 |
| Heavy (RT) | 23 / 6 / 30 | 26 | 20 | Heavy | 12 | 30 | 103 (half width 14) | 24 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | | | |

### Round Shield (off hand)
In the off hand next to a weapon it gives the **Shield Bash** (LB) and the **Shield Block** (LT), with its **Shield Counter**. Alone, it gives all 4 of its moves.

| Move | Frame data | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Shield Jab (RB, alone) | 6 / 3 / 10 | 12 | 5 | 14 / 6 | 32 | Push 10 |
| Shield Bash (LB) | 10 / 4 / 14 | 16 | 9 | 24 / 10 | 55 (half width 34) | Steps in 30 px, push 24 |
| Shield Slam (RT, alone) | 16 / 5 / 24 | 22 | 14 | 30 / 14 | 40 | Push 40 |
| Shield Block (LT) | 3 / 10+ / 16 (AF held as long as LT is) | 8 + 12 per second held past the AF | | | | Directional block (3 front directions). No parry. |
| Shield Counter (LB after a block) | 10 / 4 / 14 | 16 | 9 | 24 / 10 | 40 | The Shield Bash with **10 invulnerable frames**: only in the 5 frames after a blocked hit (a dodge works there too). Gatlings like the bash (LB again → heavy) and can be parried |

### Staff (Magic, two-handed)
Weak melee with reach, and a heavy that fires a magic bolt. The full gatling (jab → sweep → bolt) combos from the jab's max reach.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Staff Jab (RB) | 6 / 3 / 11 | 12 | 6 | 16 / 6 | 66 (half width 10, proximity lock 50) | Push 8 |
| Staff Sweep (LB) | 11 / 5 / 15 | 16 | 9 | 30 / 8 | 81 (half width 24) | Push 14 |
| Arcane Bolt (RT) | 20 / 2 / 26 | 20 | 16 | 30 / 14 | Projectile: 540 px/s, 32 frames (288 px); melee 40 (half width 14) | Push 20 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | |

### Sacred Mace (Melee and Holy, one-handed)
A club-like weapon whose heavy smites everything around the user.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Mace Strike (RB) | 6 / 3 / 10 | 13 | 7 | 15 / 6 | 50 (half width 14, proximity lock 45) | Push 8 |
| Mace Swing (LB) | 10 / 5 / 14 | 17 | 11 | 24 / 8 | 56 (half width 18) | Push 14. From the off hand it combos with every one-handed main hand (Club, War Hammer) |
| Smite (RT) | 20 / 5 / 26 | 24 | 18 | 32 / 15 | **All around** (radius 56) | Push 30 away from the user |
| Parry (LT) | 2 / 10 / 5 | 10 | | | | |

### Hunting Bow (Ranged, two-handed)
Every attack is an arrow, with a short bow bash as its melee hitbox. Up close the bash hits and the full gatling (light → medium → heavy) combos; an arrow hit doesn't gatling.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Arrow | Notes |
|---|---|---|---|---|---|---|
| Quick Shot (RB) | 9 / 2 / 12 | 12 | 6 | 18 / 6 | 600 px/s, 40 frames (400 px) | Bash reach 24 (half width 12). Proximity lock 50, push 6 |
| Aimed Shot (LB) | 14 / 2 / 16 | 16 | 10 | 24 / 8 | 700 px/s, 45 frames (525 px) | Bash reach 32 (half width 12), so it still reaches after the Quick Shot's push. Push 12 |
| Power Shot (RT) | 20 / 2 / 24 | 22 | 18 | 30 / 14 | 800 px/s, 40 frames (533 px) | Bash reach 24 (half width 12). Push 40 |
| Parry (LT) | 3 / 8 / 8 | 10 | | | | |

### War Hammer (Melee, one-handed)
The Barbarian's one-handed weapon (**Proposed** first pass of the Hammers family): a hefty one-hander, every attack a swing. Slower and stronger than the Club.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Hammer Knock (RB) | 8 / 3 / 13 | 15 | 9 | 18 / 7 | 55 (half width 18, proximity lock 50) | Push 10 |
| Hammer Swing (LB) | 14 / 5 / 18 | 20 | 14 | 28 / 9 | 57 (half width 24) | Push 16 |
| Hammer Crush (RT) | 20 / 6 / 30 | 26 | 22 | 32 / 15 | 62 (half width 28) | Push 36 |
| Parry (LT) | 3 / 9 / 8 | 10 | | | | |

### Greatmaul (Melee, two-handed)
The Barbarian's Colossal Weapon (**Proposed** first pass): the slowest startup and recovery, the most damage, reach, hitstun and blockstun, and the biggest Stamina costs.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Maul Shove (RB) | 11 / 4 / 16 | 18 | 12 | 22 / 9 | 78 (half width 22, proximity lock 60) | Push 12 |
| Maul Sweep (LB) | 18 / 5 / 22 | 24 | 18 | 34 / 12 | 78 (half width 30) | Push 20 |
| Maul Smash (RT) | 30 / 7 / 36 | 32 | 30 | 40 / 20 | 94 (half width 34) | Push 45 |
| Parry (LT) | 4 / 9 / 9 | 12 | | | | |

### Wand (Magic, one-handed)
The Wizard's one-handed weapon: melee light, a long arcane lash for the medium (the melee and ranged hybrid), a strong bolt for the heavy, and a parry.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Wand Flick (RB) | 5 / 3 / 10 | 11 | 5 | 15 / 5 | 36 (half width 10, proximity lock 45) | Push 6 |
| Arcane Lash (LB) | 10 / 4 / 14 | 15 | 9 | 26 / 8 | 64 (half width 14) | Push 14 |
| Wand Blast (RT) | 18 / 2 / 24 | 20 | 16 | 30 / 14 | Projectile: 600 px/s, 40 frames (400 px); melee 30 (half width 12) | Push 22 |
| Parry (LT) | 2 / 10 / 5 | 10 | | | | |

### Catalyst (Magic, one-handed)
A crystal focus, meant for the off hand next to a Wand. Finished on 2026-10-14 as decided: **fully magical** (every attack is a spell, no melee swing) and **slower than the Wand** on every attack. Numbers are **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Focus Pulse (RB) | 9 / 2 / 14 | 12 | 5 | 16 / 6 | Projectile: 420 px/s, 20 frames (140 px), radius 10; melee 24 (half width 12) | Proximity lock 45, push 8. Up close the melee hit starts a gatling; the bolt doesn't |
| Arcane Burst (LB) | 14 / 4 / 18 | 16 | 9 | 26 / 8 | **All around** (radius 52) | Push 16 |
| Mana Lance (RT) | 22 / 2 / 28 | 20 | 15 | 30 / 14 | Projectile: 360 px/s, 50 frames (300 px), radius 14; melee 28 (half width 14) | Push 24 |
| Parry (LT) | 3 / 9 / 6 | 10 | | | | |

**Wand and Catalyst** gatling: Wand Flick → Arcane Burst → Wand Blast (flick hitstun 15 covers the burst's SF 14; the burst's hitstun 26 covers the blast's SF 18 and flight). **Hammer and shield**: Hammer Knock → Shield Bash → Hammer Crush (18 covers 10; 24 covers 20).

### Litany Scroll (Scroll: Magic and Holy, one-handed)
The Scholar's one-handed weapon, the first Scroll (2026-10-15): it builds the **Scrolls' move set**, which every later Scroll reuses. A parchment on a wooden roller: a swat, a burst of sacred verse at mid range, a slow ray of illuminated script. Numbers are **Proposed**. Damage at 0 stats (base damage 8).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Scroll Swat (RB) | 6 / 3 / 11 | 12 | 5 (60%) | 16 / 6 | 40 (half width 14, proximity lock 50) | Push 8 |
| Verse Burst (LB) | 12 / 4 / 16 | 16 | 8 (100%) | 30 / 8 | 64 (half width 22) | Push 12; Holy scaling |
| Illuminated Ray (RT) | 20 / 2 / 28 | 22 | 3 × 4 (50% each, 150% in all) | 30 / 14 | Projectile: 360 px/s, 40 frames (240 px), radius 16, 3 hits every 5 frames | Push 30 per hit over 5 frames and no hitstop, so it **carries** the target like Super Fireball. **No melee hitbox** (an exception to the short-hitbox rule): an action's hitbox and its projectile hit a target once, so a melee hitbox would replace the 3-hit ray up close with one 4-damage hit |
| Scroll Parry (LT) | 2 / 10 / 6 | 10 | | | | |

Gatling: swat hitstun 16 covers the burst's SF 12 + 2; the burst's 30 covers the ray's SF 20 + 2 and its flight. **Off hand**: the Verse Burst combos next to every one-handed main hand in the catalog (Club, War Hammer, Wand, Catalyst, Sacred Mace lights ≥ 14; burst hitstun 30 ≥ their heavies' SF + 2), and a Scroll main hand combos with every one-handed off hand (swat 16 ≥ their medium SF + 2; their medium hitstun ≥ the ray's SF 20 + 2). Fists (light hitstun 10) don't combo into it.

### Codex of Ages (Tome: Magic and Holy, two-handed)
The Scholar's two-handed weapon, the first Tome (2026-10-15): it builds the **Tomes' move set**. A heavy red-bound book on a chain: a page flick, a short arcane bolt, a sacred glyph that flares all around. Numbers are **Proposed**. Damage at 0 stats (base damage 9; the sim adds the two-handed +20% to its scalings).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Page Flick (RB) | 7 / 3 / 12 | 13 | 5 (60%) | 17 / 6 | 44 (half width 14, proximity lock 50) | Push 8 |
| Footnote Bolt (LB) | 12 / 2 / 16 | 16 | 9 (100%) | 28 / 8 | Projectile: 480 px/s, 22 frames (176 px), radius 12; melee 32 (half width 14) | Push 14; Magic. Up close the melee hit starts the gatling |
| Sacred Glyph (RT) | 20 / 5 / 26 | 22 | 14 (150%) | 32 / 15 | **All around** (radius 60) | Push 30; Holy scaling |
| Codex Parry (LT) | 3 / 9 / 7 | 10 | | | | |

Gatling: flick hitstun 17 covers the bolt's SF 12 + 2; the bolt's 28 covers the glyph's SF 20 + 2. The glyph's hitstun 32 covers every Scholar Special's SF.

## Armor
- **4 armor slots**: **helm, gloves, chest, pants**. Each piece is drawn over its body part (helm → head, chest → body, gloves → arms, pants → legs; see [art.md](art.md)).
- **Pieces don't have to belong to a set.** Some come in sets (like Leather), others are single pieces (e.g. a helmet dropped by a boss).
- **Armor types** (built 2026-10-14, see [defenses.md](soft-classes/defenses.md)): **Plate** needs Strength and gives defense; **Arcane** needs Intelligence and gives **Barrier**. A piece below its requirement gives nothing. Untyped pieces (the leather set, the Iron Helm) have no requirement.
- **Proposed** stats (a first pass, to be changed):
  - **Defense**: the pieces' defense adds up. Damage taken is multiplied by `50 / (50 + total defense)`, so it never reaches zero (50 is a variable, `SimConfig.defense_scale`; it was 100 before the 2026-10-14 balancing pass).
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

The Iron Helm is an open helm (the face shows) with a nasal bar, cheek guards and a red plume. Alone it cuts damage by about 11% (50 / 56); with the other 3 leather pieces (14 defense) about 22%. Its gem slots do nothing until gems are in the game, and the Brigand Chief and loot drops don't exist yet.

- **Warlord set (Plate, Normal rarity)**: the Barbarian preset's armor. **Proposed** numbers (2026-10-14):

| Piece | Slot | Requires | Defense | Weight |
|---|---|---|---|---|
| Horned Helm | Helm | Str 20 | 6 | 8 |
| Iron Bracers | Gloves | Str 10 | 3 | 4 |
| Fur Mantle | Chest | Str 40 | 12 | 16 |
| Iron Greaves | Pants | Str 30 | 9 | 12 |

The full set gives 30 defense (about 23% less damage) for 40 weight.

- **Arcane set (Arcane, Normal rarity)**: the Wizard preset's armor. **Proposed** numbers (2026-10-14):

| Piece | Slot | Requires | Barrier | Weight |
|---|---|---|---|---|
| Wizard Hat | Helm | Int 15 | 40 | 2 |
| Spellweave Gloves | Gloves | Int 10 | 25 | 1 |
| Arcane Robe | Chest | Int 40 | 100 | 6 |
| Arcane Leggings | Pants | Int 25 | 60 | 3 |

The full set gives a 225 Barrier for 12 weight (raised from 45 in the 2026-10-14 balancing pass), and no defense. The Barrier soaks damage before Health and refills after 4 seconds without damage (see [defenses.md](soft-classes/defenses.md#barrier-arcane-armor-intelligence)).

These replace the presets' earlier Wizard Hat, Arcane Robe and Fur Mantle numbers. _Proposed_ (2026-10-13): each look has its own colors (see [art-style.md](art-style.md)).

- **Runescribe set (Arcane, Normal rarity)**: the Scholar preset's armor (2026-10-15): an ink-blue hooded robe with a parchment-lined collar, a sash of rolled scrolls and gold runes along the hem, ink-stained wraps and loose breeches. The Scholar's own armor type, **Runecloth** (Int / Spirit: Barrier + Health regeneration), isn't built, so this is **Arcane as a stand-in** (Intelligence, Barrier) until it exists. Light tier: less Barrier for less weight than the Arcane set. **Proposed** numbers:

| Piece | Slot | Requires | Barrier | Weight |
|---|---|---|---|---|
| Runescribe Cowl | Helm | Int 10 | 25 | 1 |
| Inkbound Gloves | Gloves | Int 5 | 15 | 1 |
| Runescribe Robe | Chest | Int 30 | 70 | 5 |
| Runescribe Breeches | Pants | Int 20 | 40 | 2 |

The full set gives a 150 Barrier for 9 weight, and no defense.

## Equip Weight
- **Every item has a weight**, weapons and shields included, and it all counts toward equip weight.
- **Carry capacity only limits equip weight.** Either the character can carry their equipment or they can't. There are no other effects or penalties.
- **In the prototype** (2026-10-14): equip weight counts the 4 armor pieces and the weapons in all 4 hand slots (both weapon sets). Carry capacity comes from levels and the Carry Weight stat (see [stats.md](soft-classes/stats.md#carry-weight-secondary)). The Presets tab shows weight / capacity; going over isn't penalized yet.

## Items
- **No consumable slots and no item buttons** (the D-pad only moves).
- **Unique items drop from Champion and Elite monsters** (later development; see Later in [decisions.md](../decisions.md)).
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
