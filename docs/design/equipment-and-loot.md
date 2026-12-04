# Equipment and Loot

What a fighter holds and wears, how gear is tiered, rolled and upgraded, and where it comes from. Numbers are **Proposed** unless stated. Retired designs (dual wielding, weapon sets, off hands, gems and sockets, the Gemsmith, Merge, the per-weapon first-pass move tables, the first-pass preset armor sets, the generic Light to Fortified armor) are in [archive/equipment-and-loot-retired.md](archive/equipment-and-loot-retired.md); never build from them.

## Weapons
- A fighter holds **one weapon**. There is no off hand, no dual wielding and no second weapon set. Weapons are changed in the menu (the Armory, the Training Room's Character tab), never in combat. With no weapon in hand a fighter uses **Fists**, the default (`sim_config.tres`).
- A weapon is **one-handed or two-handed** by nature, with no toggle.
- Every weapon has a **Combo** (light, medium and heavy attacks, X) and a **Unique** (Y); a shield weapon's Y is the **Block**. Every attack is an Action with startup, active and recovery frames; the numbers are data in `data/weapons/<family>/`.
- **Shield weapons**: the Hammer, Axe, Flail and Club families come with a shield attached (`WeaponData.shield`, set by `tools/gen_gear_tiers.py`, drawn from `shield_look`). Y blocks, threat is x2, and the weapon still deals its damage. The loose Shield, Seal, Catalyst and Buckler families are retired: an owned copy turns into gold once at its sell price (`RetiredGear`) with a one-line notice.
- **20 weapon families**, each with 4 tiers (see [Gear tiers](#gear-tiers)): War Hammer, Greatmaul, Wand, Staff, Galewing Recurve (Bow), Kestrel Knives (Throwing weapons), Elderthorn Spear, Thornroot Cudgel (Club), Censer Flail, Dawnbreaker (Morning Star), Bloodsand Axe, Colosseum Halberd, Dawnfist Wraps (Spirit Fists), Windreaper (Scythe), Penitent's Lash (Ceremonial Whip), Last Rite Sceptre, Litany Scroll, Codex of Ages (Tome), Rimeblood Kris (Ritual Dagger), Gloamfrost Spellblade. Swords exist only as Spellblades. A family's tiers share its moves, animations, sounds and grip; numbers per weapon are in [weapon-charts.md](../content/weapon-charts.md) and [weapon-classes.md](../content/weapon-classes.md); what light, medium and heavy are for is in [weapon-attack-design.md](weapon-attack-design.md).
- A few plain weapons are not tiered and never drop as player gear: Fists, the Brigand's Club, the training dummy's weapon and the enemies' and soldiers' weapons (races, Grunts, Champions, Elites).

### Weapon types
Every weapon has one or more **types**: Melee, Ranged, Magic, Holy ([soft-classes/weapons.md](soft-classes/weapons.md)). A Skill of a type needs a weapon of that type in hand ([skills.md](skills.md#skill-types)). A weapon has a **base damage** and a **weight**; its attacks deal a percent of the base damage. Damage grows from the wielder's school stat ([roles-and-stats.md](roles-and-stats.md)); a weapon's scaling weights only name the stats it needs (`WeaponData.required_stats`). Every weapon attack has a short melee hitbox, so a bow or a catalyst still chains up close; arrows and bolts themselves do not start a gatling.

### Weapon damage in menus
The Armory, the Celestial Blacksmith and the Characters screen's weapon pickers show a weapon's base damage (and the base at its upgrade level), its school, the damage bonus the wearer gets and what its Combo chain and its Unique deal this character before armor. `WeaponReadout` uses the same formula as `CombatSim.hit_damage_milli`, so the numbers match combat (`tests/test_weapon_readout.gd`). `SkillReadout` does the same for Skills ("Damage N a hit", `tests/test_skill_readout.gd`).

## Armor
- **4 slots**: helm, gloves, chest, pants, each drawn over its body part ([art.md](art.md)). A piece may belong to a set or stand alone (a boss's helm).
- **10 armor types** ([soft-classes/defenses.md](soft-classes/defenses.md)). Four pure types, each needing one stat: **Plate** (Strength: defense), **Arcane** (Intelligence: Barrier), **Duelist** (Dexterity: Delayed damage), **Vestments** (Spirit: percent Health and regeneration). Six hybrids need **both** of their stats and give half of each parent: Brigandine (Str / Dex), Templar Mail (Str / Spirit), Barkhide (Str / Int), Shadowweave (Int / Dex, 70% of each), Runecloth (Int / Spirit), Pilgrim Wraps (Dex / Spirit). Every archetype wears its own armor type.
- **Defense** adds up over the pieces; damage taken is multiplied by `defense_scale / (defense_scale + total defense)` (`SimConfig.defense_scale`), so it never reaches zero. **Barrier** soaks damage before Health and refills after a pause without damage. **Delayed damage** puts a share of each Health hit off, paid back in ticks.
- **Weight** counts toward equip weight (below). Each archetype has a class set per tier (`data/armor/<set>/`); soldier and boss gear are single pieces.

## Gear tiers
Every archetype has 4 named tiers of its weapons and armor, each with its own look. All of it is data written by `tools/gen_gear_tiers.py`, which holds every number.
- **Requirements** (checked in the Armory; a locked piece says "Locked: needs Str 30"): **6 / 30 / 60 / 90** points in the archetype's stat for tiers 1 to 4, **half in each stat** for a hybrid (3 / 15 / 30 / 45). A new character starts with its archetype's tier 1 gear.
- **Weapons**: the family's moves are shared; base damage, scaling weights and requirement change per tier. A higher tier is about **10% stronger** than the one below once its requirement is met. A Magic or Holy weapon keeps its base on every tier (its spells deal their own damage).
- **Armor**: a full set's values are 100 / 125 / 155 / 190% of tier 1's, its weight 100 / 130 / 165 / 200% (tier 1 weighs at most 20, what a level 1 character carries). Every tier grows +0.25% per effective point in its type's stat (`ArmorData.scaling`; a hybrid averages its two stats) on every value it gives. A piece's share of its set: helm 20%, gloves 10%, chest 40%, pants 30%.
- The worn tier, for quests, is the lowest worn piece.

### Class signatures
Each archetype owns one head shape and one body motif no other class uses, so a class is known by its outline: Barbarian horns, fur and bone; Wizard pointed hat, stars and crescent; Ranger feathers, a short cape and a quiver; Cleric tall headwear and the sun disc; Gladiator a crested helm and one big shoulder; Crusader the great helm, tabard and cross; Druid antlers, plants and beast hoods; Assassin the pointed cowl and the mask (theirs alone); Scholar caps, books and quills; Monk a bare head, the straw hat and the halo. Tiers step up: tier 1 drab with one accent, tier 2 the classic, tier 3 ornate with a little glow, tier 4 mythic with glow, and a tier never reuses a lower tier's head shape or main colors. Each tier of a weapon has its own silhouette and theme, not only its own colors; shapes keep their canvas and reach, so moves and hitboxes never change. The models are in `tools/lowpoly/` ([art-style.md](art-style.md)); `tools/weapon_tier_sheet.py out_dir [archetype]` and `tools/art_shots.gd -- tiers only=<archetype>` draw the ladders.

## Rarity and attributes
- **Rarity**: Normal (0 attributes), Uncommon (1), Rare (2) (`AttributeTable.slots_by_rarity`). **Legendaries and uniques drop only from bosses** ([boss-uniques.md](boss-uniques.md)). Rarity is rolled from the dungeon level's weights (`ChestConfig.rarity_weights`); the boss room's extra gear is at least Uncommon.
- **Attributes** replaced gems on 2026-11-05: effects of the attribute table (weapon attributes on weapons, armor attributes on armor, each small / medium / large) rolled on the piece itself. There are no sockets, gem items or pouch. A piece never rolls one kind twice; sizes weigh 70 / 25 / 5 (`ChestConfig.attribute_weights`); a weapon's roll leans (`attribute_lean_percent`) toward what fits how the player fights. A two-handed weapon's attributes are worth 120%. Rolls come from the dungeon seed and the player's slot, so every machine agrees.
- Attributes are fixed for the life of the piece, except through the Celestial Blacksmith's Upgrade and Shuffle jewels. Effects in the sim: `GearAttributes`, `FighterStats.armor_attribute`, `CombatSim.attack_attribute` / `skill_attribute`. Code and saves keep the old names (`gem`, `gems`, `data/attributes/`) so saves and the server vault load; what the player reads says attributes. Race Fighters wear them the same way.

## Upgrade levels and jewels
Every piece has an **upgrade level, +1 to +12**; each level is a **5% multiplier on top of everything** the piece gives (applied once to the final value, so +12 is 60% stronger; weight is not multiplied). Numbers are in `data/loot/jewel_table.tres` (`JewelTable`), rules in `GearUpgrade`, the multiplier in `GearLevels` (`tests/test_gear_levels.gd`).

| Levels | Jewel | Success | On a failure |
|---|---|---|---|
| +1 to +5 | Jewel of Power | 100% | |
| +6 to +9 | Jewel of Chance | 75% | back to +6 |
| +10 to +12 | Jewel of Chaos | 50%, up to 75% with extra jewels (Power +2%, Chance +5%, Chaos +10% each) | the piece is destroyed (gold insurance on the Chaos steps keeps it, [loot-drops.md](loot-drops.md#chaos-insurance)) |

The jewel is spent whether it works or not. Two more jewels work on attributes: **Upgrade** adds one random attribute and raises the rarity by one (not on a Rare), **Shuffle** rerolls one picked attribute; both always work. A weapon's level multiplies its attacks and the Skills it carries (a spell takes the level of the held weapon of its type); an armor piece's level multiplies its defense, Barrier, Delayed damage, Health and regeneration.

**Where**: the **Celestial Blacksmith**, at his counter in the castle courtyard's crafting quarter (`celestial_blacksmith.gd`). He lists every piece, the jewel the next level takes, the chance and what a failure does, and asks twice when a try can fail. A shared piece becomes the character's own copy first (`GearInstance.own`). In Online mode he sends you to your own castle.

**Looks** (numbers in `art/human/rig.tres`, `SpriteRig`'s upgrade group): to +5 more saturation and contrast; from +3 a glint every 2.5 s; from +6 a faint glow; from +10 a breathing aura behind the figure (gold +10, cyan +11, magenta +12) with sparks.

## Where gear comes from
Gear comes from each player's **chest at the end of a dungeon** and the other modes' chests ([loot-drops.md](loot-drops.md): tier and rarity odds, the Open World camps, Survivor and Battles' bonus) and from bosses (uniques and Legendaries). It lands in the **Armory**, the account's one chest in the courtyard; the **Kingdom Bank** (200 pieces, [loot-drops.md](loot-drops.md#built-the-kingdom-bank)) is where unwanted pieces are shared between characters. Potions are the only thing that drops during a mission, picked up by walking over them. There are no consumable slots or item buttons.

### The Armory and the Character panel
- The Armory lists the gear the character wears and the account's pieces; pieces whose requirements are not met, or that are too heavy, stay visible and say what they need. Each piece shows its tier, requirement, rarity, attributes and upgrade level.
- The **Character panel** (a column on the right, toggled by the Character button) lists Damage (the Combo chain's three hits, the Unique, power, poise damage), Vitals (Health, Mana and their regeneration), Defense (armor and the share of a hit it cuts, Barrier, Delayed damage) and Other (movement and action speed, Super gauge gain, armor weight, carry capacity). **Focusing a piece** sets the character with it on against the character as is and shows the change on each row (+12 in gold when better, -3 in red when worse; armor weight is never colored). `CharacterStats` reads every number through the sim's rules and `WeaponReadout` (`tests/test_character_stats.gd`).
- **Equip best** gives every slot the best piece the character can wear: a higher tier first, then upgrade level, then more attributes; a tie is not better (`GearBest`, `GearChest.equip_best`, `tests/test_recommended.gd`). A **Wearable only** switch is on by default and a green arrow marks a piece better than the one worn. A run's loot fills a bare slot by itself (`GearChest.equip_bare_from`) and the loot summary says "Wearing now: ...".

## Equip weight
Every weapon and armor piece has a weight. **Equip weight** is the four armor pieces plus the weapon; **carry capacity** (from levels and the Carry Weight stat, [soft-classes/stats.md](soft-classes/stats.md#carry-weight-secondary)) only limits it: a character either carries its equipment or cannot wear it, with no other penalty. The Characters screen will not save gear over capacity.

## Tests
`tests/test_gear_tiers.gd`, `test_gear_levels.gd`, `test_attributes.gd`, `test_chest.gd`, `test_weapon_readout.gd`, `test_character_stats.gd`, `test_recommended.gd`, `test_shield_weapons.gd`.
