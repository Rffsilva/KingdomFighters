# Equipment and loot (retired chapters)

> Retired, kept for history. Moved out of [equipment-and-loot.md](../equipment-and-loot.md); never build from it.

## Gems and Crafting (history: gems were retired into attributes on 2026-11-05, see above)
Decided 2026-10-25 (the user, answering Claude's six questions, then "Add your ideas please they sound good. build the gem system and the npc in the castle so we can use it"). **Built (2026-10-25)**: the 17 gems, gear copies with gems, the Gemsmith NPC in the castle courtyard and the chest's gem drops. Every number below is a **Proposed** baseline in data (`data/attributes/attribute_table.tres`, written by `tools/gen_attributes.py`), expected to be tweaked.

**Enchants live in gems.** A gem goes into an open gem slot on an item (Normal 1, Uncommon 2, Rare 3 since 2026-10-27, every piece takes a gem; a Legendary has a single slot and its own design, see [Loot Rarities](#loot-rarities)). Items have no stats, so gems are the only thing that makes two pieces of the same tier and rarity different.

### Wording
**Add** is a flat increase ("Add 20 Health"), **Increase** a percentage ("Increase attack speed by 10%"). Used in the gem names, the glossary and the code (`ADD_*`, `INCREASE_*` in `AttributeData.Effect`). **Reduce** is a percentage cut (a cost).

### Weapon gems (rework built 2026-10-27, 29 gems)
A weapon gem works on **either attacks or Skills, never both**. A gem in a **two-handed** weapon is worth **1.2x** (the total of a weapon's gems of one effect, rounded to the nearest). **Attack** gems work on the attacks of the weapon they sit in (its Combo and Unique, projectiles included, not its Specials); **Skill** gems work on the Skills of the weapon set they sit in, and the gems of both hands add up. **Weapon gems Decrease what you pay a lot of** (a percentage of a cost) **or change what a hit does**. **Bastion** works on the off hand it sits in (blocking). The new gems' numbers are **Proposed**.

#### Attack gems (19)

| Gem | Effect (X = the value) | Small / medium / large |
|---|---|---|
| **Lifesteal** | Heal X% of all the damage you deal (Combo, Unique and Skills) | 2% / 4% / 8% |
| **Poise** | Add X poise level(s) to your attacks | 1 / 2 / 4 |
| **Swiftness** | Increase the attack speed of your attacks by X% | 3% / 6% / 12% |
| **Concussion** | Add X frame(s) of hitstun to your attacks | 1 / 2 / 4 |
| **Thrift** | Decrease the Stamina cost of your attacks by X% | 5% / 10% / 20% |
| **Surge** | Add X% of a Super bar every time your attacks hit | 2% / 4% / 8% |
| **Fleetshot** | Increase the speed of your attacks' projectiles by X% | 10% / 20% / 40% |
| **Barbs** | Your hits also deal X% of your Thorns damage | 25% / 50% / 100% |
| **Rending** | X% chance for your hits to cause Bleeding | 8% / 16% / 32% |
| **Venom** | X% chance for your hits to cause Poisoned | 8% / 16% / 32% |
| **Cinder** | X% chance for your hits to cause Burning | 8% / 16% / 32% |
| **Frost** | X% chance for your hits to cause Slow | 10% / 20% / 40% |
| **Executioner** | Increase your attacks' damage by X% to targets under 30% Health | 6% / 12% / 24% |
| **Momentum** | Increase your movement speed by X% for 2 seconds after a hit | 6% / 12% / 24% |
| **Breaker** | Increase the poise damage of your attacks by X% | 10% / 20% / 40% |
| **Reach** | Add X pixels of reach to your attacks | 4 / 8 / 16 |
| **Riposte** | Increase your attacks' damage by X% for 3 seconds after a parry | 8% / 16% / 32% |
| **Bastion** | Decrease the Stamina this off hand loses blocking by X% | 5% / 10% / 20% |

#### Skill gems (11)

| Gem | Effect (X = the value) | Small / medium / large |
|---|---|---|
| **Focus** | Decrease the Mana cost of your Specials by X% | 5% / 10% / 20% |
| **Reserve** | Decrease the Super gauge cost of your Supers and Ultimates by X% | 3% / 6% / 12% |
| **Lingering** | Increase how long the status effects of your Skills last by X% | 10% / 20% / 40% |
| **Echo** | X% chance for a Special to cost no Mana | 5% / 10% / 20% |
| **Quickcast** | Decrease the startup and recovery of your Specials by X% | 5% / 10% / 20% |
| ~~Siphon Soul~~ | Retired 2026-10-30: counts as a Lifesteal of the same size | |
| ~~Stoic~~ | Retired 2026-10-30 (poise is never changed by gear, so PvP stays even): counts as a Bulwark of the same size | |
| **Soul Tap** | Add X Mana every time a Skill hits | 2 / 4 / 8 |
| **Resonance** | Add X% of a Super bar every time a Special hits | 2% / 4% / 8% |
| **Wide Cast** | Increase the area of your Skills by X% | 6% / 12% / 24% |
| **Mending** | Increase the healing of your Skills by X% | 10% / 20% / 40% |
| **Warding Cast** | Add X Barrier every time you cast a Special | 5 / 10 / 20 |

### Armor gems (rework built 2026-10-27, 18 gems)
An armor gem sits in one of the 4 pieces and works on the wearer, whichever piece it is in. There is no two-handed bonus. **Armor gems Add something you have little of** (Health, Stamina, Mana, Barrier, Thorns), flat. Bulwark stays the one percentage armor gem.

| Gem | Effect (X = the value) | Small / medium / large |
|---|---|---|
| **Bulwark** | Increase this piece's defense, Barrier, Delayed damage and Health by X% | 5% / 10% / 20% |
| **Vitality** | Add X max Health | 10 / 20 / 40 |
| **Wellspring** | Add X Mana regeneration a second | 0.5 / 1 / 2 |
| **Second Wind** | Add X Stamina regeneration a second | 0.5 / 1 / 2 |
| **Soul Vessel** | Add X% of a bar to your max Super gauge | 5% / 10% / 20% |
| **Enduring** | Add X second(s) to how long your buffs last | 1 / 2 / 4 |
| **Fleetfoot** | Add X to your movement speed | 3 / 6 / 12 |
| **Thorns** | Add X Thorns damage: whoever hits you in melee takes it | 3 / 6 / 12 |
| **Nimble** | Reduce the Stamina cost of dashing by X | 1 / 2 / 4 |
| **Stamina Reservoir** | Add X max Stamina | 10 / 20 / 40 |
| **Mana Font** | Add X max Mana | 10 / 20 / 40 |
| **Regrowth** | Add X Health regeneration a second | 0.5 / 1 / 2 |
| **Reprisal** | Add X% of a Super bar every time you are hit | 1% / 2% / 4% |
| **Steadfast** | Reduce how long status effects last on you by X seconds | 0.1 / 0.2 / 0.4 |
| **Medic** | Add X Health to what a Health potion restores | 10 / 20 / 40 |

**Bulwark, the defense gem** (the user, 2026-10-25: "when I said defence gems I meant it increased all the stats from the armor ... a multiplier from the value and scaling of the armor"): it multiplies each of the values the piece gives, after the piece's stat scaling and before the upgrade level (`ArmorData.scaled_hundredths`: `value x scaling x (100 + gem) x upgrade level`). It Increases only the piece it sits in. The other armor gems each do what their name says and are not multipliers of the armor. The values are added up over the four pieces **in hundredths and rounded once to the nearest**, because Delayed damage is a few percent a piece.

**Thorns and Barbs** (the user, 2026-10-27): **Thorns** is a flat amount of damage whoever hits the wearer in melee takes, past their armor. **Barbs** makes each of your own hits also deal a share of your Thorns damage (25 / 50 / 100%), so it does nothing without a Thorns gem; they are a pair, not damage over block.

**Wards dropped (2026-10-28):** the game has one element, so there are no per-type resist gems.

Names, colors and numbers are placeholders. Damage is not a gem: it comes from the tier, the stats and the upgrade level (a Skill or attack gem that trades a cost for damage may come later, the user, 2026-10-27). Stacking is not capped, so a Decrease gem total past 100% just makes the cost 0. Loot and XP gems (Scavenger, Scholar) were left out on purpose: they are hard to balance.

### Rules
- **Sizes**: small, medium, large. **Combining**: 3 small make 1 medium, 3 medium make 1 large, always. **Every gem takes one slot whatever its size**, so the goal is to evolve them slowly; the counterpart is that a gem is lost when its item is destroyed on the way to +10 and up (a failed Jewel of Chaos).
- **No caps.** Gems stack without limit (the same gem in every slot is allowed), and nothing is capped across the kit. **Versus is a standardised mode** where gear doesn't matter much power-wise, so the balance question stays out of the sim.
- **Any gem fits any slot of its kind** (weapon gems in weapons, armor gems in armor). Gems have **no level requirement and change none** of the gear's own requirements.
- **Chest gems are rolled by size, then by kind** (`AttributeTable.weapon_gem_percent`, 50% a weapon gem, then one of that face's kinds with equal odds; a weapon gem leans toward how the player fights: Skill gems with a Magic or Holy main hand, attack gems otherwise, `ChestConfig.gem_lean_percent` 200%). **2 gem rolls a chest, 1 more from the boss room** (2026-10-27).
- 3 crafting actions, paid in gold at the Gemsmith (the price grows with the gem's size, the item's tier and, for Prime, the number of gems in it; combining is free; Steady Hands doubles Enchant's gold):

| Action | What it does | Gold (tier 1; x1 / 1 / 1.5 / 2 / 3 for tier 0 to 4) |
|---|---|---|
| **Salvage** | Breaks the item and recovers **all its gems** | 30 |
| **Prime** | Destroys **all the item's gems** and opens all its slots | 20 + 20 per gem |
| **Enchant** | Puts a gem into an **open slot** | 25 / 75 / 225 by size |

- **Losing a gem** (the user, 2026-10-27: "putting in gems is active thought, not something you do without downsides"): **setting a gem can destroy it**: a small gem never breaks, a medium one 5% and a large one 10% (`AttributeTable.break_percent`). The piece and its other gems are never touched and the gold is spent either way. **Steady Hands** costs double the gold and halves the chance. A full piece takes a gem **over one it holds**; the old gem is destroyed (and a broken new gem leaves the old one in place). There is **no Extract**: gems leave a piece only by being lost, by Prime (all of them, destroyed) or by Salvage (all of them, safe, the piece breaks). `GemWorkshop.enchant(piece, code, replace, steady)` returns `BROKE`.
- **From +10 the gems are locked**: Enchant and Prime refuse. **Salvage is still allowed**, with a **warning that you are destroying an item of great value** (it returns the gems, which are the only thing of the item left). Prime and Salvage ask for a second press on every item.
- **Legendaries** have their own design and a single gem slot (this replaces the 2026-10-11 premade-enchants rule); the details wait for the Legendary design.
- **Gem sources**: the **end chest** (a gem roll gives a size, then a kind), and **items** that drop with empty slots (see [loot-drops.md](../loot-drops.md)).

### How it is built (2026-10-25)
- **Data**: `AttributeData` (a kind: face, scope, effect, three values) and `AttributeTable` (`scripts/sim/`) in `data/attributes/attribute_table.tres`, written by `python3 tools/gen_attributes.py`. A gem is an int code, `kind * 3 + size`. The table also holds the slot counts by rarity, the lock level, the two-handed percent, the gold prices and the chest's weapon-gem percent.
- **Gear copies**: a piece with a rarity above Normal or with gems is its own copy of the shared data (`GearInstance`, with `rarity`, `gems`, `gear_level` and `source_path` on `WeaponData` and `ArmorData`); a plain piece stays the shared resource. Saved as the data path, or `{path, rarity, gems, level}`; a worn piece with gems is saved as `@index` into the character's `owned` list (written whole in a character sent as text, so Online Versus peers agree). Loaded gems are checked (face, slot count).
- **Sim**: `GearAttributes` totals a piece's gems; `FighterStats.armor_attribute / weapon_attribute / worn_attribute` and `CombatSim.attack_attribute / skill_attribute` read them where the effect applies (costs, speed, poise, hitstun, lifesteal, Super gain, projectile and status duration, regeneration, defense, Health, gauge capacity, buff duration, walking speed). All integer math; `ProjectileState.speed_percent` is fixed when fired.
- **The Gemsmith** (`gear_menu.gd`): an NPC behind a counter in the castle courtyard (Kingdom mode; in Online mode the NPC sends you to your own castle). Gear tab (Enchant, Prime, Salvage), Gems tab (combining, jewel counts; upgrade levels are the Celestial Blacksmith's, see [Upgrade levels: how they're built](#upgrade-levels-how-theyre-built-2026-10-25)) (the Chest tab was removed with the Armory, 2026-10-25: pieces are worn straight from the Armory). The account (gold, gem pouch, chest pieces) is saved in `user://account.json` (`AccountStore`); Long piece lists (more than 12) get **Sort** (default, tier, rarity, upgrade level, name) and **Show** (all, weapons, armor, worn) buttons. Each action has a sound (`gem_enchant`, `gem_prime`, `gem_salvage`, `gem_combine`). What the worn gems add up to is shown per effect ("Lifesteal +12%") for the armor and each weapon set in the gear chest's info line, the Training Room's Character tab and a preset's summary (`GearAttributes.worn_summary`). `GemWorkshop` holds the rules, `tests/test_attributes.gd` the tests.
- **Not built**: the end chest in a playable dungeon, Legendaries. (Upgrade levels and jewels are built since 2026-10-25, so the +10 lock now happens.)

## The old main document (retired 2026-12-04)

The whole text of `equipment-and-loot.md` as it stood before the clean-up: dual wielding and weapon sets, off hands, the per-weapon move tables with Stamina and the Parry, the first-pass preset armor sets, the generic Light to Fortified tiers (deleted), Merge, gem slots and dated change notes. Numbers here are history; the current rules are in [equipment-and-loot.md](../equipment-and-loot.md). Its headings are two levels down.


> **Step 4b (built 2026-11-27, [roles-and-stats.md](../roles-and-stats.md)): one weapon, no off hand.** A fighter holds one weapon. The Hammer, Axe, Flail and Club families come with a **shield attached** (`WeaponData.shield`, set by `tools/gen_gear_tiers.py`; Y is the Block, threat x2, the shield drawn from `shield_look`); two-handers deal damage. The Shield, Seal, Catalyst and Buckler families and dual wielding are **retired**: an owned copy turns into gold once at its sell price (`RetiredGear`) with a one-line notice. Boss uniques that were off hands are now main-hand weapons of the same archetype. Everything below about off hands and dual wielding is history.

#### Weapons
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

##### Weapon damage in menus (built 2026-10-26)
The Armory, the Gemsmith, the Celestial Blacksmith and the Characters screen's weapon pickers show a weapon's base damage (and the base at its upgrade level), its scaling (an Increase to damage per stat point, before diminishing returns), the Power it gives with the other hand's weapon, and the damage its light, medium and heavy deal this character, before armor. `WeaponReadout` uses the same formula as `CombatSim.hit_damage_milli`, so the numbers match combat; `tests/test_weapon_readout.gd` checks that. **Beyond weapons (built 2026-10-27):** `SkillReadout` (`tests/test_skill_readout.gd`) asks a throwaway sim for the damage of one hit of a Skill with the weapons in hand, so the Armory's Skills tab, the level-up offers and the Training Room's Skill drop-downs say "Damage N a hit" (nothing for a Skill that deals none or has no weapon of its type in hand); the Training Room's weapon drop-downs add the light, medium and heavy damage alone, updated when the loadout changes; the Kingdom Bank's weapon tiles show the same readout as the Gemsmith's.

##### The Character panel (built 2026-10-27)
The Armory has a **Character** panel (a column on the right, shown by default, toggled by the Character button) that lists the character's numbers: Damage (the Normal chain's three hits, the Unique, Power, poise damage), Vitals (Health, Stamina, Mana and their regeneration), Defense (Armor and the share of a hit it cuts, Barrier, Delayed damage) and Other (movement and action speed, the Stamina cost Reduce, Super gauge gain, armor weight, carry capacity). **Focusing a piece** (the mouse over a tile focuses it, so the pad sees the same) sets the character with that piece on against the character as is, and each row shows the change: **+12** in gold when better, **-3** in red when worse, nothing when equal; armor weight is shown but never colored. `CharacterStats` (`scripts/game/character_stats.gd`) reads every number through the sim's rules and `WeaponReadout`; `GearChest.preview_stats` puts the piece on a copy of the gear and puts it back. `tests/test_character_stats.gd` checks it. **Equip best (built 2026-11-02, Proposed):** the Equipment tab has an **Equip best** button (every slot gets the best piece the character can wear: a higher tier first, then upgrade level, then more gems; a tie is not better, and a two-handed weapon never replaces a worn off hand; `GearBest`, `GearChest.equip_best`), a **Wearable only** switch on by default (locked and too heavy pieces hidden; the locked piece's detail still says what it needs) and a **green arrow** on any piece better than the one worn. A run's loot fills a **bare slot** it has a piece for by itself (`GearChest.equip_bare_from`, called by the courtyard on arrival) and the loot summary says "Wearing now: ..." and puts the arrow on any piece that beats what is worn. `tests/test_recommended.gd`. Not built: gems in the diff before they are socketed (the Gemsmith), the Skills tab's Skills, and the panel in the Training Room, the Characters screen and the courtyard's Start menu.

##### Weapon types
> Built 2026-10-14 as part of the [Soft Class System](../soft-classes/README.md) (see [weapons.md](../soft-classes/weapons.md)). Weapon types replace the old weapon classes.

Every weapon has **one or more types**: **Melee, Ranged, Magic, Holy**. **Each type has its own scaling** on the weapon (a weapon is of a type when it has that type's scaling). A Skill of a type needs a weapon of that type in hand (see [skills.md](../skills.md#skill-types)). Every weapon also has a **base damage** and a **weight**. Its attacks (and Melee and Ranged Skills) deal a percent of the base damage; the damage numbers in the move tables below are those percents at 0 stats (see [weapons.md](../soft-classes/weapons.md#damage-and-scaling-decided-and-built-2026-10-14)).

| Weapon | Types | Damage | Scaling (**Proposed** weights) | Weight |
|---|---|---|---|---|
| Fists | Melee | 12 | Melee: Str 100 | 0 |
| Club | Melee | 12 | Melee: Str 100 | 5 |
| Spear | Melee | 11 | Melee: Str 100 | 6 |
| Round Shield | Melee | 9 | Melee: Str 100 | 5 |
| War Hammer | Melee | 14 | Melee: Str 100 | 6 |
| Greatmaul | Melee | 18 | Melee: Str 100 | 14 |
| Staff | Magic | 9 | Magic: Int 100, Dex 20 | 4 |
| Wand | Magic | 9 | Magic: Int 100, Dex 20 | 1 |
| Catalyst | Magic | 9 | Magic: Int 100, Dex 20 | 2 |
| Sacred Mace | Melee and Holy | 11 | Melee: Str 50, Spirit 50. Holy: Spirit 100 | 5 |
| Hunting Bow | Ranged | 10 | Ranged: Dex 100, Spd 30 | 3 |
| Censer Flail (Flail) | Melee and Holy | 15 | Melee: Str 60, Spirit 60. Holy: Str 60, Spirit 60 | 5 |
| Dawnbreaker (Morning Star, two-handed) | Melee and Holy | 18 | Melee: Str 60, Spirit 60. Holy: Str 60, Spirit 60 | 10 |
| Bloodsand Axe (Axes) | Melee and Ranged | 18 | Melee: Str 60, Dex 60. Ranged: Str 60, Dex 60 | 5 |
| Colosseum Halberd (Halberds, two-handed) | Melee and Ranged | 21 | Melee: Str 60, Dex 60. Ranged: Str 60, Dex 60 | 10 |
| Dawnfist Wraps (Spirit Fists) | Ranged and Holy | 13 | Ranged: Dex 60, Spirit 60. Holy: Dex 60, Spirit 60 | 2 |
| Windreaper (Scythe, two-handed) | Ranged and Holy | 15 | Ranged: Dex 60, Spirit 60. Holy: Dex 60, Spirit 60 | 8 |
| Kestrel Throwing Knives (Ranger, 1H) _Proposed_ | Ranged | 15 | Ranged: Dex 100, Spd 30 | 3 |
| Wasp Hand Crossbow (Ranger, 1H) _Proposed_ | Ranged | 15 | Ranged: Dex 100, Spd 30 | 4 |
| Galewing Recurve (Ranger, 2H) _Proposed_ | Ranged | 18 | Ranged: Dex 100, Spd 30 | 3 |
| Penitent's Lash (Ceremonial Whip) | Holy | 10 | Holy: Spirit 80 | 2 |
| Sunward Seal (Seal) | Holy | 10 | Holy: Spirit 120 | 1 |
| Sceptre of the Last Rite (Sceptre, two-handed) | Holy | 12 | Holy: Spirit 100 | 5 |
| Litany Scroll (Scroll) | Magic and Holy | 8 | Magic: Int 60, Spirit 60. Holy: Int 60, Spirit 60 | 1 |
| Codex of Ages (Tome, two-handed) | Magic and Holy | 9 | Magic: Int 60, Spirit 60. Holy: Int 60, Spirit 60 | 2 |
| Rimeblood Kris (Ritual Dagger) | Ranged and Magic | 10 | Ranged and Magic: Int 60, Dex 60 | 1 |
| Gloamfrost Spellblade (Spellblade, two-handed) | Ranged and Magic | 12 | Ranged and Magic: Int 60, Dex 60 | 7 |

- A weight of 100 is **+1% damage per effective stat point** (after diminishing returns, see [stats.md](../soft-classes/stats.md)). Weights are per weapon (data).
- A weapon's own attacks use its first type's scaling unless the attack names another (so the Staff's melee jab uses its Magic scaling). Strength's flat bonus only goes to Melee weapons, so the Staff's jab gets none.
- Two-handed weapons get +20% on their scalings, so the Staff out-scales the one-handed Wand and Catalyst. Dual wielded, two hands combine as a stat-weighted average (they don't add up).
- Arrows and bolts don't start a gatling, but every attack that fires one also has a short melee hitbox that does (decided 2026-10-14; since 2026-10-16 every weapon attack has a melee hitbox, no exceptions). Up close a bow or Catalyst chains like a melee weapon; from range its shots are separate.

##### Fists (default weapon)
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

##### Spear
- **Two-handed.** Fights with thrusts: all three attacks are narrow forward stabs that reach well past the Club's, so it controls mid range and can start its gatling from far away.
- Pays for the reach with slower SF and RF than the Club, narrow hitboxes (easy to sidestep), a slower parry (SF 3, RF 7) and less push on the heavy (24 vs the Club's 30) so the target stays at spear range.
- The full gatling (light → medium → heavy) combos from the light's max reach.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Poise | Hitstop | Hitstun | Reach | Push |
|---|---|---|---|---|---|---|---|---|
| Light (RB) | 8 / 3 / 13 | 14 | 7 | Light | 8 | 18 | 65 (half width 10, proximity lock 55) | 8 |
| Medium (LB) | 13 / 4 / 17 | 18 | 11 | Medium | 10 | 26 | 85 (half width 12) | 14 |
| Heavy (RT) | 23 / 6 / 30 | 26 | 20 | Heavy | 12 | 30 | 103 (half width 14) | 24 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | | | |

##### Round Shield (off hand)
In the off hand next to a weapon it gives the **Shield Bash** (LB) and the **Shield Block** (LT), with its **Shield Counter**. Alone, it gives all 4 of its moves.

| Move | Frame data | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Shield Jab (RB, alone) | 6 / 3 / 10 | 12 | 5 | 14 / 6 | 32 | Push 10 |
| Shield Bash (LB) | 10 / 4 / 14 | 16 | 9 | 24 / 10 | 55 (half width 34) | Steps in up to 80 px (reaches 135), push 24 |
| Shield Slam (RT, alone) | 16 / 5 / 24 | 22 | 14 | 30 / 14 | 40 | Push 40 |
| Shield Block (LT) | 3 / 10+ / 16 (AF held as long as LT is) | 8 + 12 per second held past the AF | | | | Directional block (3 front directions). No parry. |
| Shield Counter (LB after a block) | 10 / 4 / 14 | 16 | 9 | 24 / 10 | 55 (half width 34) | The Shield Bash with **10 invulnerable frames** (its SF): only in the 5 frames after a blocked hit (a dodge works there too). Gatlings like the bash (LB again → heavy) and can be parried |

##### Staff (Magic, two-handed)
Weak melee with reach, and a heavy that fires a magic bolt. The full gatling (jab → sweep → bolt) combos from the jab's max reach.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Staff Jab (RB) | 6 / 3 / 11 | 12 | 6 | 16 / 6 | 66 (half width 10, proximity lock 50) | Push 8 |
| Staff Sweep (LB) | 11 / 5 / 15 | 16 | 9 | 30 / 8 | 81 (half width 24) | Push 14 |
| Arcane Bolt (RT) | 20 / 2 / 26 | 20 | 16 | 30 / 14 | Projectile: 540 px/s, 32 frames (288 px); melee 40 (half width 14) | Push 20 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | |

##### Sacred Mace (Melee and Holy, one-handed)
A club-like weapon whose heavy smites everything around the user.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Mace Strike (RB) | 6 / 3 / 10 | 13 | 7 | 15 / 6 | 50 (half width 14, proximity lock 45) | Push 8 |
| Mace Swing (LB) | 10 / 5 / 14 | 17 | 11 | 24 / 8 | 56 (half width 18) | Push 14. From the off hand it combos with every one-handed main hand (Club, War Hammer) |
| Smite (RT) | 20 / 5 / 26 | 24 | 18 | 32 / 15 | **All around** (radius 56) | Push 30 away from the user |
| Parry (LT) | 2 / 10 / 5 | 10 | | | | |

##### Hunting Bow (Ranged, two-handed)
Every attack is an arrow, with a short bow bash as its melee hitbox. Up close the bash hits and the full gatling (light → medium → heavy) combos; an arrow hit doesn't gatling.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Arrow | Notes |
|---|---|---|---|---|---|---|
| Quick Shot (RB) | 9 / 2 / 12 | 12 | 6 | 18 / 6 | 600 px/s, 40 frames (400 px) | Bash reach 24 (half width 12). Proximity lock 50, push 6 |
| Aimed Shot (LB) | 14 / 2 / 16 | 16 | 10 | 24 / 8 | 700 px/s, 45 frames (525 px) | Bash reach 32 (half width 12), so it still reaches after the Quick Shot's push. Push 12 |
| Power Shot (RT) | 20 / 2 / 24 | 22 | 15 | 30 / 14 | 800 px/s, 40 frames (533 px) | Bash reach 24 (half width 12). Push 40 |
| Parry (LT) | 3 / 8 / 8 | 10 | | | | |

##### War Hammer (Melee, one-handed)
The Barbarian's one-handed weapon (**Proposed** first pass of the Hammers family): a hefty one-hander, every attack a swing. Slower and stronger than the Club.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Hammer Knock (RB) | 8 / 3 / 13 | 15 | 9 | 18 / 7 | 55 (half width 18, proximity lock 50) | Push 10 |
| Hammer Swing (LB) | 14 / 5 / 18 | 20 | 14 | 28 / 9 | 57 (half width 24) | Push 16 |
| Hammer Crush (RT) | 20 / 6 / 30 | 26 | 22 | 32 / 15 | 62 (half width 28) | Push 36 |
| Parry (LT) | 3 / 9 / 8 | 10 | | | | |

##### Greatmaul (Melee, two-handed)
The Barbarian's Colossal Weapon (**Proposed** first pass): the slowest startup and recovery, the most damage, reach, hitstun and blockstun, and the biggest Stamina costs.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Maul Shove (RB) | 11 / 4 / 16 | 18 | 12 | 22 / 9 | 78 (half width 22, proximity lock 60) | Push 12 |
| Maul Sweep (LB) | 18 / 5 / 22 | 24 | 18 | 34 / 12 | 78 (half width 30) | Push 20 |
| Maul Smash (RT) | 30 / 7 / 36 | 32 | 30 | 40 / 20 | 94 (half width 34) | Push 45 |
| Parry (LT) | 4 / 9 / 9 | 12 | | | | |

##### Wand (Magic, one-handed)
The Wizard's one-handed weapon: melee light, a long arcane lash for the medium (the melee and ranged hybrid), a strong bolt for the heavy, and a parry.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Wand Flick (RB) | 5 / 3 / 10 | 11 | 5 | 15 / 5 | 36 (half width 10, proximity lock 45) | Push 6 |
| Arcane Lash (LB) | 10 / 4 / 14 | 15 | 9 | 26 / 8 | 64 (half width 14) | Push 14 |
| Wand Blast (RT) | 18 / 2 / 24 | 20 | 16 | 30 / 14 | Projectile: 600 px/s, 40 frames (400 px); melee 30 (half width 12) | Push 22 |
| Parry (LT) | 2 / 10 / 5 | 10 | | | | |

##### Catalyst (Magic, one-handed)
A crystal focus, meant for the off hand next to a Wand. Finished on 2026-10-14 as decided: **fully magical** (every attack is a spell, no melee swing) and **slower than the Wand** on every attack. Numbers are **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Focus Pulse (RB) | 9 / 2 / 14 | 12 | 5 | 16 / 6 | Projectile: 420 px/s, 20 frames (140 px), radius 10; melee 24 (half width 12) | Proximity lock 45, push 8. Up close the melee hit starts a gatling; the bolt doesn't |
| Arcane Burst (LB) | 14 / 4 / 18 | 16 | 9 | 26 / 8 | **All around** (radius 52) | Push 16 |
| Mana Lance (RT) | 22 / 2 / 28 | 20 | 15 | 30 / 14 | Projectile: 360 px/s, 50 frames (300 px), radius 14; melee 28 (half width 14) | Push 24 |
| Magic Parry (LT) | 3 / 13 / 2 | 10 | | | | Only 2 RF, the saved RF added to its AF (decided 2026-10-21); a purple bubble |

**Wand and Catalyst** gatling: Wand Flick → Arcane Burst → Wand Blast (flick hitstun 15 covers the burst's SF 14; the burst's hitstun 26 covers the blast's SF 18 and flight). **Hammer and shield**: Hammer Knock → Shield Bash → Hammer Crush (18 covers 10; 24 covers 20).

##### Censer Flail (Flail: Melee and Holy, one-handed)
The Crusader preset's weapon, dual wielded (added 2026-10-15). A gilded handle, a chain and a pierced iron censer full of embers. It's a **Flail**: base damage 15, Melee and Holy both scaling Str 60 / Spirit 60, weight 5 (the family defaults). It reuses the Flails' built move set, the Sacred Mace's (Mace Strike, Mace Swing, Smite all around, Mace Parry), so at 0 stats it hits for 10 / 15 / 25. Dual wielded, both hands are Flails: the off hand gives the same medium and parry. Numbers are **Proposed**.

##### Dawnbreaker (Morning Star: Melee and Holy, two-handed)
The Crusader preset's second weapon and the **first Morning Star** (added 2026-10-15): a long haft wrapped in red cloth and a gilded spiked ball like a rising sun. Base damage 18, Melee and Holy both scaling Str 60 / Spirit 60, weight 10 (the family defaults). It builds the Morning Stars' move set in `data/weapons/dawnbreaker/`, which later Morning Stars reuse: slower than a Flail, faster than a Colossal Weapon. Frame data is **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Star Knock (RB) | 10 / 4 / 15 | 16 | 11 (60%) | 20 / 8 | 66 (half width 20, proximity lock 55) | An overhead knock. Push 10 |
| Star Sweep (LB) | 14 / 5 / 20 | 22 | 18 (100%) | 32 / 11 | 70 (half width 32) | A wide side swing. Push 18 |
| Dawn Smite (RT) | 26 / 6 / 32 | 28 | 27 (150%) | 36 / 17 | **All around** (radius 72) | A smite that bursts all around, push 40 away from the user |
| Star Parry (LT) | 3 / 9 / 8 | 11 | | | | |

Gatling: Star Knock → Star Sweep → Dawn Smite (20 covers 14 + 2; 32 covers 26 + 2). The Smite's hitstun 36 covers the Crusader's Specials and the Divine Verdict Super (SF 12).

##### Bloodsand Axe (Axes: Melee and Ranged, one-handed)
The Gladiator's arena axe, carried in pairs (2026-10-15, built for the Gladiator preset). The first Axe: it builds the **Axes' shared move set** in `data/weapons/bloodsand_axe/`, which every later Axe reuses. Base damage 18 (17.5 rounded up), scaling Str 60 / Dex 60 on both types, weight 5. Fast, short slashes, and a heavy that throws the axe. Numbers are **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Hatchet Slash (RB) | 6 / 3 / 11 | 13 | 11 (60%) | 17 / 6 | 48 (half width 16, proximity lock 50) | Push 8 |
| Wide Cleave (LB) | 11 / 5 / 15 | 17 | 18 (100%) | 26 / 8 | 52 (half width 30) | Push 14 |
| Axe Throw (RT) | 18 / 2 / 24 | 22 | 27 (150%) | 30 / 14 | Projectile: 480 px/s, 40 frames (320 px), radius 10; melee 32 (half width 14) | Ranged scaling, push 24. Flies straight out: the return the family design proposes needs new code |
| Parry (LT) | 2 / 10 / 6 | 10 | | | | |

Gatling: slash hitstun 17 covers the cleave's SF 11 + 2; the cleave's 26 covers the throw's SF 18 + 2 and its short flight. Off hand: a Bloodsand Axe's Wide Cleave combos next to an Axe, a War Hammer or a Club in the main hand (their light hitstun ≥ 13, its hitstun 26 ≥ their heavy SF + 2), not next to Fists (light hitstun 10).

##### Colosseum Halberd (Halberds: Melee and Ranged, two-handed)
The Gladiator's halberd (2026-10-15, built for the Gladiator preset). The first Halberd: it builds the **Halberds' shared move set** in `data/weapons/colosseum_halberd/`. Base damage 21, scaling Str 60 / Dex 60 on both types (+20% two-handed), weight 10. Long reach paid for in startup; the heavy hurls the halberd (decided: the Halberds' heavy is a throw). Numbers are **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Halberd Thrust (RB) | 9 / 3 / 14 | 15 | 13 (60%) | 19 / 6 | 70 (half width 10, proximity lock 55) | Push 8 |
| Sweeping Cut (LB) | 14 / 5 / 18 | 19 | 21 (100%) | 28 / 8 | 80 (half width 30) | Push 14 |
| Halberd Hurl (RT) | 22 / 2 / 30 | 26 | 32 (150%) | 32 / 14 | Projectile: 600 px/s, 45 frames (450 px), radius 12; melee 40 (half width 16) | Ranged scaling, push 30 |
| Parry (LT) | 3 / 9 / 7 | 10 | | | | |

Gatling: thrust hitstun 19 covers the cut's SF 14 + 2; the cut's 28 covers the hurl's SF 22 + 2.

##### Dawnfist Wraps (Spirit Fists: Ranged and Holy, one-handed)
The Monk preset's set 1, one in each hand, and the first **Spirit Fists**: the family's shared move set lives in `data/weapons/dawnfist_wraps/` (built 2026-10-15, **Proposed** frame data). Fast like the Fists, and the heavy throws a **wave of light**. Base damage 13 (12.5 rounded up).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Spirit Jab (RB) | 4 / 3 / 6 | 11 | 8 | 14 / 5 | 36 (half width 15, proximity lock 45) | Push 8 |
| Spirit Hook (LB) | 8 / 5 / 9 | 15 | 13 | 26 / 6 | 46 (half width 20) | Steps in 16 px, push 12 |
| Palm of Dawn (RT) | 13 / 4 / 20 | 20 | 20 | 32 / 15 | Wave of light: 420 px/s, 40 frames (280 px), radius 14; melee 30 (half width 16) | Uses the Holy scaling. Push 24 |
| Spirit Parry (LT) | 2 / 10 / 5 | 10 | | | | |

Gatling: jab hitstun 14 covers the hook's SF 8, the hook's 26 covers the palm's SF 13 and the wave's flight. **Off hand**: the Spirit Hook combos inside every one-handed main hand's gatling (their lights' hitstun ≥ 10; 26 covers heavies up to SF 24), and the Round Shield's bash inside the Dawnfist Wraps' (14 covers 10; 24 covers 13). As a main hand next to an off-hand War Hammer or Catalyst, the jab (hitstun 14) is too short for their medium (SF 14).

##### Windreaper (Scythe: Ranged and Holy, two-handed)
The Monk preset's set 2 and the first **Scythe**: the family's shared move set lives in `data/weapons/windreaper/` (built 2026-10-15, **Proposed** frame data). Long reaping cuts, and **waves of wind**. Base damage 15.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Reaping Cut (RB) | 8 / 3 / 12 | 14 | 9 | 18 / 6 | 62 (half width 18, proximity lock 55) | Push 8 |
| Gale Sweep (LB) | 13 / 5 / 17 | 18 | 15 | 28 / 8 | Wave of wind: 360 px/s, 40 frames (240 px), radius 16; melee sweep 56 (half width 26) | Push 14. The melee sweep is longer than the usual 24–32 for a move that fires a projectile: a scythe's reach |
| Leaping Reap (RT) | 20 / 5 / 26 | 24 | 23 | 32 / 15 | Leaps 50 px in its SF; big gust: 300 px/s, 44 frames (220 px), radius 24; melee 60 (half width 22) | Push 30 |
| Scythe Parry (LT) | 3 / 9 / 7 | 10 | | | | |

Gatling: cut hitstun 18 covers the sweep's SF 13, the sweep's 28 covers the reap's SF 20.

##### Kestrel Throwing Knives (Ranged, one-handed): the Throwing Weapons' move set
The Ranger preset's main hand and the first Throwing Weapon (replaced the Silverthorn Rapier, 2026-10-21): it builds the throwing knives' move set (`data/weapons/kestrel_knives/`, reused by every later throwing knife; shurikens, chakrams and kunai have their own, below). A belt of leaf-bladed knives with ring pommels. Every attack throws a blade (one projectile, one hit) and keeps a melee hitbox at the button's range (90 / 135 / 180, no step-in), like the bows. Quicker to throw and shorter-flying than a bow or a crossbow; the medium is a wide fan, the heavy knocks back. Frame data **Proposed** (2026-10-21).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Flick Knife (RB) | 6 / 2 / 9 | 10 | 60% | 16 / 5 | Knife 720 px/s, 18 frames (216 px), radius 6; melee 90 (proximity lock 50) | Push 6 |
| Twin Knives (LB) | 11 / 2 / 14 | 15 | 100% | 22 / 7 | Two knives side by side (one hit), 540 px/s, 26 frames (234 px), **radius 28**; melee 135 | Push 14 |
| Spinning Hurl (RT) | 16 / 2 / 22 | 20 | 145% | 30 / 12 | Knife 660 px/s, 30 frames (330 px), radius 10; melee 180 | Push 36 |
| Improved Parry (LT) | 1 / 11 / 7 | 8 | | | | 1 SF, the saved SF added to its AF (decided 2026-10-21); a yellow flash |

##### Ironleaf Shuriken, Moonring Chakram, Nightfang Kunai (Ranged, one-handed): the other Throwing Weapons (2026-10-21, **removed 2026-10-28**: Ricardo had them deleted; kept here as history)
The user narrowed the family to knives, chakrams, shurikens and kunai; each kind got its own move set (**Proposed**), so the four throw differently. Same rules as the knives: one projectile per throw, a melee hitbox at the button's range, the improved parry 1 / 11 / 7.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| **Shuriken**: Flick Star (RB) | 5 / 2 / 8 | 9 | 55% | 14 / 5 | Star 840 px/s, 224 px, radius 5; melee 90 | The fastest throw. Push 4 |
| Star Volley (LB) | 9 / 2 / 12 | 13 | 90% | 22 / 7 | 840 px/s, 280 px, radius 7; melee 135 | Push 10 |
| Great Shuriken (RT) | 14 / 2 / 20 | 18 | 135% | 28 / 12 | 720 px/s, 360 px, radius 12; melee 180 | Push 30 |
| **Chakram**: Ring Toss (RB) | 8 / 3 / 11 | 11 | 60% | 18 / 6 | Ring 480 px/s, 160 px, radius 14; melee 90 (half width 16) | Push 6 |
| Wide Arc (LB) | 13 / 3 / 16 | 16 | 110% | 24 / 8 | 450 px/s, 225 px, radius 22; melee 135 (half width 22) | Push 18 |
| Reaping Ring (RT) | 19 / 3 / 24 | 22 | 165% | 32 / 14 | 420 px/s, 252 px, **radius 30**; melee 180 (half width 24) | Push 44 |
| **Kunai**: Kunai Stab (RB) | 5 / 3 / 8 | 10 | 60% | 14 / 5 | Melee 44, **steps in** 46 (stops in range) | No throw. Push 6 |
| Kunai Throw (LB) | 10 / 2 / 13 | 14 | 95% | 22 / 7 | 900 px/s, 330 px, radius 6; melee 135 | Push 10 |
| Chain Kunai (RT) | 16 / 2 / 22 | 20 | 135% | 32 / 12 | 800 px/s, 360 px, radius 8; melee 180 | **Pulls the target 40 px in** |

##### Wasp Hand Crossbow (_removed 2026-10-26_: now the Wasp Buckler, an off hand that only blocks; history below)
The Ranger preset's off hand and the first Crossbow: it builds the family's move set (`data/weapons/wasp_crossbow/`). A small hand crossbow, fast and linear, **no reload**: a stock swipe up close, then a bolt per shot (bolts don't pierce). Frame data **Proposed** (2026-10-15).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Stock Swipe (RB) | 5 / 3 / 8 | 11 | 9 | 14 / 5 | 34 (half width 16, proximity lock 45) | Push 6. Melee only |
| Snap Bolt (LB) | 8 / 2 / 12 | 14 | 15 | 22 / 7 | Bolt 900 px/s, 30 frames (450 px), radius 6; melee 40 | Push 10 |
| Heavy Bolt (RT) | 16 / 2 / 22 | 20 | 23 | 30 / 14 | Bolt 1000 px/s, 32 frames (533 px), radius 8; melee 48 | Push 36 |
| Crossbow Parry (LT) | 3 / 9 / 7 | 10 | | | | |

**Knives and crossbow**: Throwing Knives main hand, Crossbow off hand: Flick Knife → Snap Bolt → Spinning Hurl (the knife's hitstun 16 covers the bolt's SF 8; the bolt's 22 covers the hurl's SF 16). The other way round (Crossbow main, Knives off: the Ranger's set 1 since 2026-10-22, so the improved parry is in the left hand) also combos: Stock Swipe → Twin Knives → Heavy Bolt (14 covers 11; 22 covers 16). From the off hand the Snap Bolt combos with every one-handed main hand built so far (War Hammer: 22 vs 20 + 2).

##### Galewing Recurve (Ranged, two-handed)
The Ranger preset's second set: a pale ash recurve with a teal grip and white feather charms. **Reuses the Hunting Bow's moves** (the Bows' move set: Quick Shot, Aimed Shot, Power Shot, Bow Parry) at the table's base damage **18** (the Hunting Bow keeps its old 10 until the retune, so the Recurve hits 80% harder).

##### Cleric weapons (Holy, built 2026-10-15 for the Cleric preset)
The first weapons of the Cleric's three families, so each builds its family's shared move set (later Ceremonial Whips, Seals and Sceptres reuse these files). Base damages from the family table (Holy 10, two-handed 12); every attack uses the Holy scaling. Frame data, names and weights are **Proposed**.

**Penitent's Lash** (Ceremonial Whip, one-handed, the attack-oriented one): long-reach lashes, paid for with Spear-like startup.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Lash Crack (RB) | 8 / 3 / 13 | 13 | 6 | 18 / 6 | 72 (half width 8) | Proximity lock 55, push 8 |
| Sweeping Lash (LB) | 13 / 5 / 17 | 18 | 10 | 27 / 8 | 80 (half width 30, wide) | Push 14 |
| Overhead Lash (RT) | 22 / 5 / 30 | 24 | 15 | 31 / 14 | **112** (half width 12), the longest | Push 26 |
| Lash Parry (LT) | 3 / 9 / 7 | 10 | | | | |

**Sunward Seal** (Seal, one-handed, the highest Holy scaling): every attack is a spell, slow like the Catalyst.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Sacred Spark (RB) | 9 / 2 / 14 | 12 | 6 | 16 / 6 | Projectile: 420 px/s, 24 frames (168 px), radius 10; melee 24 (half width 12) | Proximity lock 45, push 8 |
| Radiant Burst (LB) | 14 / 4 / 18 | 16 | 10 | 26 / 8 | **All around** (radius 64) | Push 16 |
| Column of Light (RT) | 22 / 2 / 28 | 20 | 15 | 32 / 14 | A column **90 px ahead** (radius 26, speed 0); melee 28 (half width 14) | Push 24 |
| Holy Block (LT) | 3 / 10+ / 16 | 8 + 12 per second held past the AF | | | | The Shield Block's numbers, a golden ward of light (decided 2026-10-21) |
| Holy Counter (LB after a block) | 10 / 4 / 14 | 16 | 10 | 24 / 10 | 55 (half width 34) | The Shield Counter's numbers as a holy palm strike: 10 invulnerable frames, only in the 5 frames after a blocked hit |

**Sceptre of the Last Rite** (Sceptre, two-handed).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Sceptre Knock (RB) | 7 / 3 / 12 | 13 | 7 | 17 / 6 | 60 (half width 12) | Melee, Holy scaling. Proximity lock 50, push 8 |
| Flash of Grace (LB) | 12 / 4 / 16 | 16 | 12 | 28 / 8 | 70 (half width 34): a short, wide cone of light | Push 16 |
| Holy Orb (RT) | 20 / 2 / 26 | 20 | 18 | 32 / 14 | Projectile: 300 px/s, 60 frames (300 px), radius 14; melee 36 (half width 14) | Push 24 |
| Sceptre Parry (LT) | 3 / 9 / 7 | 10 | | | | |

Gatlings: Lash 18 ≥ 13 + 2, 27 ≥ 22 + 2; Seal 16 ≥ 14 + 2, 26 ≥ 22 + 2; Sceptre 17 ≥ 12 + 2, 28 ≥ 20 + 2. **Lash and Seal** (the Cleric's set 1): Lash Crack → Radiant Burst → Overhead Lash (18 ≥ 16; 26 ≥ 24), up close only, since the burst reaches about 40 px from the body while the crack reaches 72. Off-hand pairs that combo: the Seal or the Lash next to the Club or the War Hammer; not next to the Fists (light hitstun 10).

##### Litany Scroll (Scroll: Magic and Holy, one-handed)
The Scholar's one-handed weapon, the first Scroll (2026-10-15): it builds the **Scrolls' move set**, which every later Scroll reuses. A parchment on a wooden roller: a swat, a burst of sacred verse at mid range, a slow ray of illuminated script. Numbers are **Proposed**. Damage at 0 stats (base damage 8).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Psalm Spark (RB) | 6 / 3 / 11 | 12 | 5 (60%) | 16 / 6 | 40 (half width 14, proximity lock 50) | Push 8 |
| Verse Burst (LB) | 12 / 4 / 16 | 16 | 8 (100%) | 30 / 8 | 64 (half width 22) | Push 12; Holy scaling |
| Illuminated Ray (RT) | 20 / 2 / 28 | 22 | 3 × 4 (50% each, 150% in all) | 30 / 14 | Projectile: 360 px/s, 40 frames (240 px), radius 16, 3 hits every 5 frames | Push 30 per hit over 5 frames and no hitstop, so it **carries** the target like Super Fireball. Melee 40 (half width 14), like every attack (2026-10-16): up close it counts as the ray's first hit and the ray deals the other 2 |
| Scroll Parry (LT) | 2 / 10 / 6 | 10 | | | | |

Gatling: swat hitstun 16 covers the burst's SF 12 + 2; the burst's 30 covers the ray's SF 20 + 2 and its flight. **Off hand**: the Verse Burst combos next to every one-handed main hand in the catalog (Club, War Hammer, Wand, Catalyst, Sacred Mace lights ≥ 14; burst hitstun 30 ≥ their heavies' SF + 2), and a Scroll main hand combos with every one-handed off hand (swat 16 ≥ their medium SF + 2; their medium hitstun ≥ the ray's SF 20 + 2). Fists (light hitstun 10) don't combo into it.

##### Codex of Ages (Tome: Magic and Holy, two-handed)
The Scholar's two-handed weapon, the first Tome (2026-10-15): it builds the **Tomes' move set**. A heavy red-bound book on a chain: a page flick, a short arcane bolt, a sacred glyph that flares all around. Numbers are **Proposed**. Damage at 0 stats (base damage 9; the sim adds the two-handed +20% to its scalings).

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Glyph Flick (RB) | 7 / 3 / 12 | 13 | 5 (60%) | 17 / 6 | 44 (half width 14, proximity lock 50) | Push 8 |
| Footnote Bolt (LB) | 12 / 2 / 16 | 16 | 9 (100%) | 28 / 8 | Projectile: 480 px/s, 22 frames (176 px), radius 12; melee 32 (half width 14) | Push 14; Magic. Up close the melee hit starts the gatling |
| Sacred Glyph (RT) | 20 / 5 / 26 | 22 | 14 (150%) | 32 / 15 | **All around** (radius 60) | Push 30; Holy scaling |
| Codex Parry (LT) | 3 / 9 / 7 | 10 | | | | |

Gatling: flick hitstun 17 covers the bolt's SF 12 + 2; the bolt's 28 covers the glyph's SF 20 + 2. The glyph's hitstun 32 covers every Scholar Special's SF.

##### Druid weapons: Thornroot Cudgel and Elderthorn Spear
The Druid preset's weapons (added 2026-10-15), the first built to the hybrid family rules: **Melee and Magic**, scaling **Str 60 / Int 60** on both types. Each reuses its family's built move set (the Club's and the Spear's: see the Spear above and the Club in [balance.md](../../content/balance.md#weapon-attacks)). Base damages from the table in [weapons.md](../soft-classes/weapons.md); weights the family defaults. **Proposed** wield requirements (not built): about Str 10 / Int 10 for the cudgel, Str 15 / Int 15 for the spear.

| Weapon | Family | Types | Hands | Damage | Scaling | Weight | Light / medium / heavy at 0 stats |
|---|---|---|---|---|---|---|---|
| Thornroot Cudgel | Clubs | Melee and Magic | One | 13 | Melee: Str 60, Int 60. Magic: Str 60, Int 60 | 5 | 8 / 13 / 22 |
| Elderthorn Spear | Spears | Melee and Magic | Two | 15 | Melee: Str 60, Int 60. Magic: Str 60, Int 60 | 6 | 10 / 15 / 27 |

- A gnarled root cudgel with a mossy, thorned knot, and a bark-wrapped spear tipped with a pale thorn. The Druid dual wields two cudgels: the off hand gives the medium and the parry, so the gatling is the Club's (light hitstun 16 covers the medium's SF 12 + 2; medium hitstun 26 covers the heavy's SF 22 + 2).
- They hit harder than the built Club (12) and Spear (11) until those are retuned to their families (they'd gain the Magic type).

##### Rimeblood Kris (Ritual Dagger: Ranged and Magic, one-handed)
The Assassin's dagger (built 2026-10-15), the first **Ritual Dagger**: it builds the family's shared move set (`data/weapons/rimeblood_kris/`), which every later Ritual Dagger reuses. **The fastest weapon**: its light beats every other light's SF and RF. A wavy frost-steel kris with a blood-red pommel stone. Numbers are **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Kris Stab (RB) | 3 / 2 / 5 | 10 | 6 (60%) | 12 / 4 | 30 (half width 10, proximity lock 45) | Push 6 |
| Hex Knife (LB) | 8 / 2 / 11 | 14 | 10 (100%, Magic scaling) | 22 / 6 | Thrown knife: 720 px/s, 30 frames (360 px), radius 7; melee 36 (half width 12) | Push 10 |
| Rime Lunge (RT) | 14 / 3 / 18 | 18 | 15 (150%, Magic scaling) | 28 / 12 | Melee 100 (half width 18) after an **80 px lunge** through SF (stops in range): 180 in all | Push 18 |
| Kris Parry (LT) | 2 / 8 / 3 | 8 | | | | A short window, the fastest recovery |

Gatling: stab hitstun 12 covers the Hex Knife's SF 8; the knife's hitstun 22 covers the Rime Lunge's SF 14. **Off hand**: the Hex Knife and the Kris Parry. Kris + Kris, War Hammer + Kris and Wand + Kris all combo (main light hitstun ≥ 10, Hex Knife hitstun 22 ≥ main heavy SF + 2 for heavies up to SF 20); Kris + Round Shield too (stab hitstun 12 covers the bash's SF 10).

##### Gloamfrost Spellblade (Spellblade: Ranged and Magic, two-handed)
The Assassin's sword (built 2026-10-15), the first **Spellblade**: it builds the family's move set (`data/weapons/gloamfrost_spellblade/`). A long blade with a frost rune channel. Its slashes use Ranged scaling (its first type); the Gloam Wave is Magic. Numbers are **Proposed**.

| Move | Frame data (SF / AF / RF) | Stamina | Damage | Hitstun / blockstun | Reach | Notes |
|---|---|---|---|---|---|---|
| Spellblade Slash (RB) | 6 / 3 / 11 | 13 | 7 (60%) | 17 / 6 | 52 (half width 16, proximity lock 50) | Push 8 |
| Spellblade Thrust (LB) | 11 / 4 / 15 | 17 | 12 (100%) | 26 / 8 | 66 (half width 10) | Steps in 16 px, push 12 |
| Gloam Wave (RT) | 18 / 4 / 24 | 22 | 18 (150%, Magic scaling) | 30 / 14 | Melee 80 (half width 22); blade wave 480 px/s, 36 frames (288 px), radius 14 | Push 22 |
| Spellblade Parry (LT) | 3 / 9 / 6 | 10 | | | | |

Gatling: slash hitstun 17 covers the thrust's SF 11; the thrust's hitstun 26 covers the wave's SF 18. Each reach covers the previous push (52 + 8 ≤ 66, 66 + 12 ≤ 80).

#### Armor
- **4 armor slots**: **helm, gloves, chest, pants**. Each piece is drawn over its body part (helm → head, chest → body, gloves → arms, pants → legs; see [art.md](../art.md)).
- **Pieces don't have to belong to a set.** Some come in sets (like Leather), others are single pieces (e.g. a helmet dropped by a boss).
- **Armor types** (built 2026-10-14, see [defenses.md](../soft-classes/defenses.md)): **Plate** needs Strength and gives defense; **Arcane** needs Intelligence and gives **Barrier**; **Duelist** needs Dexterity and gives **Delayed damage** (built 2026-10-16); **Vestments** needs Spirit and gives **Health and Health regeneration** (built 2026-10-16, the Dawn Vestments). The 6 **hybrid** types need both of their stats (the same requirement in each) and give both defenses; Every preset wears its own archetype's armor type (2026-10-16). Since 2026-10-24 armor and weapons had **no stat requirements** (to test before the gear update, the user, 2026-10-25: they came back with the gear tiers, checked in the gear chest, see [Gear tiers](#gear-tiers-how-theyre-built-2026-10-25-every-archetype)): any piece works for anyone in the sim, and the armor worn can't weigh more than the carry capacity (weapons don't count). Requirements were raised by 20% on 2026-10-25 with the 6 stat points a level; the tables below show the new numbers. Untyped pieces (the leather set, the Iron Helm) have no requirement.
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
| Horned Helm | Helm | Str 24 | 6 | 8 |
| Iron Bracers | Gloves | Str 12 | 3 | 4 |
| Fur Mantle | Chest | Str 48 | 12 | 16 |
| Iron Greaves | Pants | Str 36 | 9 | 12 |

The full set gives 30 defense (about 23% less damage) for 40 weight.

- **Arcane set (Arcane, Normal rarity)**: the Wizard preset's armor. **Proposed** numbers (2026-10-14):

| Piece | Slot | Requires | Barrier | Weight |
|---|---|---|---|---|
| Wizard Hat | Helm | Int 18 | 40 | 2 |
| Spellweave Gloves | Gloves | Int 12 | 25 | 1 |
| Arcane Robe | Chest | Int 48 | 100 | 6 |
| Arcane Leggings | Pants | Int 30 | 60 | 3 |

The full set gives a 225 Barrier for 12 weight (raised from 45 in the 2026-10-14 balancing pass), and no defense. The Barrier soaks damage before Health and refills after 8 seconds without damage, in 5 seconds (see [defenses.md](../soft-classes/defenses.md#barrier-arcane-armor-intelligence)).

These replace the presets' earlier Wizard Hat, Arcane Robe and Fur Mantle numbers. _Proposed_ (2026-10-13): each look has its own colors (see [art-style.md](../art-style.md)).

- **Templar set (Templar Mail, Normal rarity)**: the Crusader preset's armor (2026-10-15): a flat-topped great helm with a cross visor, steel gauntlets, mail under a white tabard with a red cross, and mail chausses with steel shin plates. **Templar Mail** (Str / Spirit: Armor + Health regeneration) since 2026-10-16 (Plate as a stand-in before, 25 defense): each piece needs its requirement in **both Strength and Spirit** and gives half of a Plate set's defense and half of a Vestments set's Health and regeneration at its weight (between medium and heavy, about 2.5× light: Vestments +150 Health and +10 a second, **Proposed**). **Proposed** numbers:

| Piece | Slot | Requires | Defense | Health | Health regen | Weight |
|---|---|---|---|---|---|---|
| Templar Great Helm | Helm | Str 18 / Spirit 18 | 3 | +15 | +1/s | 6 |
| Templar Gauntlets | Gloves | Str 12 / Spirit 12 | 2 | +10 | +0.5/s | 4 |
| Templar Tabard | Chest | Str 42 / Spirit 42 | 5 | +30 | +2/s | 13 |
| Templar Greaves | Pants | Str 30 / Spirit 30 | 3 | +20 | +1.5/s | 9 |

The full set gives 13 defense (about 16% less damage, 70 / 83), +75 Health and +5 Health a second for 32 weight.

- **Gladiator set (Brigandine, Normal rarity)**: the Gladiator preset's arena armor (2026-10-15): a bronze galea with a red transverse crest, a segmented steel manica, a half-plate harness (a bronze chest plate, one layered pauldron, a red sash) and bronze greaves over leather pteruges. The **medium tier**. **Brigandine** (Str / Dex: Armor + Delayed damage) since 2026-10-16 (Plate as a stand-in before, 20 defense): each piece needs its requirement in **both Strength and Dexterity** and gives half of a medium Plate set's defense and half of a medium Duelist set's Delayed damage. **Proposed** numbers:

| Piece | Slot | Requires | Defense | Delayed damage | Weight |
|---|---|---|---|---|---|
| Crested Galea | Helm | Str 18 / Dex 18 | 2 | 3% | 5 |
| Gladiator's Manica | Gloves | Str 12 / Dex 12 | 1 | 2% | 3 |
| Gladiator's Half-Plate | Chest | Str 36 / Dex 36 | 4 | 6% | 12 |
| Gladiator's Greaves | Pants | Str 24 / Dex 24 | 3 | 5% | 8 |

The full set gives 10 defense (about 12.5% less damage, 70 / 80) and 16% Delayed damage for 28 weight.

- **Pilgrim set (Pilgrim Wraps, Normal rarity)**: the Monk preset's armor, light tier. **Pilgrim Wraps** (Dex / Spirit: Delayed damage + Health) since 2026-10-16 (untyped with 10 defense before): each piece needs its requirement in **both Dexterity and Spirit** and gives half of the light Duelist set's Delayed damage and half of a light Vestments set's Health and regeneration (light Vestments, **Proposed**: +60 Health and +4 Health a second for a full set). **Proposed** numbers:

| Piece | Slot | Requires | Delayed damage | Health | Health regen | Weight |
|---|---|---|---|---|---|---|
| Pilgrim's Headwrap | Helm | Dex 12 / Spirit 12 | 3% | +6 | +0.5/s | 1 |
| Prayer-Bead Wraps | Gloves | Dex 6 / Spirit 6 | 2% | +4 | +0.25/s | 1 |
| Pilgrim's Wraps | Chest | Dex 36 / Spirit 36 | 4% | +12 | +0.75/s | 4 |
| Pilgrim's Trousers | Pants | Dex 24 / Spirit 24 | 3% | +8 | +0.5/s | 2 |

The full set gives 12% Delayed damage, +30 Health and +2 Health a second for 8 weight, and no defense. The look: a saffron headband with fluttering tails and a gold sun mark, white hand wraps with a loop of prayer beads, saffron robes over one shoulder with a big string of prayer beads, and baggy trousers with wrapped shins.

- **Duelist set (Duelist, Normal rarity)**: the Ranger preset's armor. A wine-red plumed hat, black fencing gloves, a teal doublet with a ruff and a short cape, teal breeches in tall boots. **Duelist** armor (Dexterity, Delayed damage) since 2026-10-16 (untyped with 10 defense before), the **light tier**: about 60% of a full heavy Duelist set's 40%. **Proposed** numbers:

| Piece | Slot | Requires | Delayed damage | Weight |
|---|---|---|---|---|
| Duelist's Plumed Hat | Helm | Dex 12 | 5% | 1 |
| Duelist's Fencing Gloves | Gloves | Dex 6 | 3% | 1 |
| Duelist's Doublet | Chest | Dex 36 | 10% | 4 |
| Duelist's Breeches | Pants | Dex 24 | 6% | 2 |

The full set gives 24% Delayed damage for 8 weight, and no defense: a duelist dresses to move, and hitting back cancels damage still to come.

- **Dawn Vestments (Vestments, Normal rarity)**: the Cleric preset's armor, priestly vestments of the light-to-medium tier. **Vestments** (Spirit: Health) since 2026-10-16 (untyped with 17 defense before). About 1.7× the light tier (light Vestments +60 Health and +4 a second, **Proposed**), with regeneration kept a little lower since the Cleric already heals. **Proposed** numbers:

| Piece | Slot | Requires | Health | Health regen | Weight |
|---|---|---|---|---|---|
| Mitre of the Dawn | Helm | Spirit 18 | +15 | +1/s | 3 |
| Votive Gloves | Gloves | Spirit 12 | +10 | +0.5/s | 2 |
| Chasuble of the Dawn | Chest | Spirit 42 | +45 | +2.5/s | 8 |
| Hallowed Cassock | Pants | Spirit 30 | +30 | +2/s | 6 |

The full set gives +100 Health and +6 Health a second for 19 weight, and no defense. Ivory cloth with gold trim, a crimson stole and a sun on the chest and mitre.

- **Runescribe set (Runecloth, Normal rarity)**: the Scholar preset's armor (2026-10-15): an ink-blue hooded robe with a parchment-lined collar, a sash of rolled scrolls and gold runes along the hem, ink-stained wraps and loose breeches. **Runecloth** (Int / Spirit: Barrier + Health regeneration) since 2026-10-16 (Arcane with a 150 Barrier before): each piece needs its requirement in **both Intelligence and Spirit** and gives half of a light Arcane set's Barrier (140) and half of light Vestments (+60 Health, +4 a second). **Proposed** numbers:

| Piece | Slot | Requires | Barrier | Health | Health regen | Weight |
|---|---|---|---|---|---|---|
| Runescribe Cowl | Helm | Int 12 / Spirit 12 | 10 | +6 | +0.5/s | 1 |
| Inkbound Gloves | Gloves | Int 6 / Spirit 6 | 5 | +4 | +0.25/s | 1 |
| Runescribe Robe | Chest | Int 36 / Spirit 36 | 35 | +12 | +0.75/s | 5 |
| Runescribe Breeches | Pants | Int 24 / Spirit 24 | 20 | +8 | +0.5/s | 2 |

The full set gives a 70 Barrier, +30 Health and +2 Health a second for 9 weight, and no defense.

- **Barkhide set (Barkhide, Normal rarity)**: the Druid preset's armor, bark plates, moss and antlers. **Barkhide** (Str / Int: Armor + Barrier) since 2026-10-16 (before, the helm and chest were Plate and the gloves and pants Arcane): every piece now gives both and needs its requirement in **both Strength and Intelligence**. The totals stay the same: about half the Warlord's and the Arcane set's strength. **Proposed** numbers:

| Piece | Slot | Requires | Defense | Barrier | Weight |
|---|---|---|---|---|---|
| Antler Crown | Helm | Str 18 / Int 18 | 3 | 15 | 6 |
| Rootbound Gloves | Gloves | Str 12 / Int 12 | 2 | 10 | 1 |
| Barkhide Hauberk | Chest | Str 42 / Int 42 | 6 | 30 | 12 |
| Mossweave Leggings | Pants | Str 36 / Int 36 | 4 | 25 | 4 |

The full set gives 15 defense (about 18% less damage, 70 / 85) and an 80 Barrier for 23 weight.

- **Shadowweave set (Shadowweave, Normal rarity)**: the Assassin preset's armor (2026-10-15): shadowy hooded leathers with frost trim. **Shadowweave** (Int / Dex: Barrier + Delayed damage) since 2026-10-16 (Arcane with a 140 Barrier before), at the **light tier**: each piece needs its requirement in **both Intelligence and Dexterity**. Half of a light Arcane set (140 Barrier) and of the light Duelist set (24%) would be a 70 Barrier and 12%; Shadowweave gets **about 40% more of each** (the user, 2026-10-16), because Delayed damage only stagger **Health** damage, never what the Barrier soaks, so its two defenses don't work together the way the other hybrids' do. **Proposed** numbers:

| Piece | Slot | Requires | Barrier | Delayed damage | Weight |
|---|---|---|---|---|---|
| Shadowweave Cowl | Helm | Int 12 / Dex 12 | 15 | 3% | 1 |
| Shadowweave Wraps | Gloves | Int 6 / Dex 6 | 10 | 2% | 1 |
| Shadowweave Coat | Chest | Int 36 / Dex 36 | 45 | 7% | 4 |
| Shadowweave Leggings | Pants | Int 24 / Dex 24 | 30 | 5% | 2 |

The full set gives a 100 Barrier and 17% Delayed damage for 8 weight, and no defense.

##### Armor tiers
Built 2026-10-16 (the user asked for 4 tiers, lighter to heavier, each piece selectable, heavier giving more defenses). Every armor type comes in **Light, Medium, Heavy and Fortified**, each a helm, gloves, chest and pants (160 pieces in `data/armor/tiers/`, written by `tools/gen_armor_tiers.py`, which holds every number). They reuse the look of their type's archetype set (`ArmorData.art_id`). **Proposed** numbers, for a full set of a pure type:

| Tier | Defense (Plate) | Barrier (Arcane) | Delayed damage (Duelist) | Percent Health (Vestments; hybrids about half, since 2026-10-31) | Weight | Requirement (hybrids: half in each stat) |
|---|---|---|---|---|---|---|
| Light | 8 | 120 | 20% | 15% | 8 | 6 (3 / 3) |
| Medium | 15 | 180 | 27% | 30% | 16 | 30 (15 / 15) |
| Heavy | 22 | 240 | 34% | 45% | 28 | 60 (30 / 30) |
| Fortified | 30 | 300 | 40% | 60% | 40 | 90 (45 / 45) |

Requirements (decided 2026-10-25, the user: tier 1 needs an archetype's 6 starting points, 3 and 3 for a hybrid; the rest **Proposed**): **6 / 30 / 60 / 90** for a pure type, half of it in each stat for a hybrid, the ladder planned for the gear tiers 1 to 4 (a character putting about 3.6 of its 6 points a level into its archetype meets tier 2 around level 8, tier 3 around 16 and tier 4 around 25). The Light tier is every archetype's starting armor until the tier 1 sets exist. Before, 10 / 20 / 30 / 40 in each stat.

A piece's share of the set: helm 20%, gloves 10%, chest 40%, pants 30%. Hybrids give half of each parent's defenses (Shadowweave 70%, as in [defenses.md](../soft-classes/defenses.md)) and need the requirement in both stats. At level 30 with no Carry Weight, carry capacity is 49: a Fortified set (40) plus weapons needs some Carry Weight.

#### Gear tiers, rarity and upgrade level (decided 2026-10-25; every archetype's tiers built; upgrade levels built)
The user's itemization: gear grows on **three separate axes**, and items have **no rolled stats**.

- **Tiers 1 to 4**: every archetype gets 4 named tiers of its weapons and armor, each with its own look, more elaborate as they climb (MU Online's sets as the reference). A tier sets the **requirements**: tier 1 needs an archetype's **6 starting points** (6 in a pure archetype's stat, 3 and 3 for a hybrid); then **30, 60 and 90** (half in each stat for a hybrid; decided 2026-10-25), the ladder of the [armor tiers](#armor-tiers). A higher tier has a **higher base value and about the same scaling** (changed 2026-10-30, see [progression.md](../progression.md#damage-growth-decided-and-built-2026-10-30); before, a lower base and a higher scaling), about **10% stronger than the tier below once its requirement is met**. **Proposed** ladder for weapons: base damage 100 / 85 / 71 / 61% and scaling weight 50 / 150 / 250 / 350% of the family's. Armor tiers also **weigh more**, their base values grow and their scaling stays flat (armor gets a scaling too). Names and looks per archetype: the [itemization proposal](https://claude.ai/artifact/S1h1JvwN9Go7XGtZ3C8sRg) (_Proposed_, tiers numbered from 0 there).
- **Rarity**: Normal, Uncommon, Rare (0, 1, 3 gem slots, see [Loot Rarities](#loot-rarities)); Legendary later.
- **Upgrade level, +1 to +12** (MU Online's): every level is a **5% multiplier on top of everything** the item gives (decided 2026-10-25: applied once to the final value, so +12 is exactly 60% stronger; armor values too).

| Levels | Jewel | Success | On a failure | Look |
|---|---|---|---|---|
| +1 to +5 | Jewel of Power | 100% | - | The gear's color grows more intense |
| +6 to +9 | Jewel of Chance | 75% | The item goes back to +6 | +7 to +9 add shine |
| +10 to +12 | Jewel of Chaos, given to an NPC | 50%, raised by adding more jewels of any kind, at most 75% | The item is destroyed | A glow |

From +10 the item's gems are locked: they can't be changed any more (see [Gems and Crafting](#gems-and-crafting-history-gems-were-retired-into-attributes-on-2026-11-05-see-above)). Gold pays an NPC for **Prime, Enchant and Salvage**; later it will pay for crafting and upgrading gear, and a blacksmith will craft gear already seen. Gear comes only from each player's chest at the end of a dungeon (see [loot-drops.md](../loot-drops.md)), into the **account-wide chest**; the **Kingdom Bank** (200 pieces, built, see [loot-drops.md](../loot-drops.md#built-the-kingdom-bank)) is where the unwanted ones are thrown and shared between characters.

##### Upgrade levels: how they're built (2026-10-25)
Every number is in `data/loot/jewel_table.tres` (`JewelTable`): the 5% a level, the jewel, chance and failure of each step, the extra jewels and the levels the looks start at. The user confirmed (2026-10-25) that gems are not multiplied and the extra jewels' percents; the rest marked **Proposed** is Claude's reading:

- **What the level multiplies**: a weapon's attacks and the Skills it carries. A weapon's own moves take that weapon's level; a Melee or Ranged Skill takes each hand's level on that hand's base (before the two hands are combined); a spell (Magic or Holy) and its heals take the average level of the held weapons of its type; a Neutral Skill takes none. An armor piece's defense, Barrier, Delayed damage, Health and regeneration take its level, on top of its scaling and its Increase defense gems (**Proposed** where it splits Skills and spells). **Gems are not multiplied** (confirmed by the user: they are what the piece holds, not what it gives), and neither is weight.
- **Where**: the **Celestial Blacksmith** (decided by the user, 2026-10-25: a new NPC who does the upgrades), at his own counter in the castle courtyard's crafting quarter, west of the forge (`CourtyardLayout.blacksmith`; east of the Gemsmith's until the organic layout of 2026-11-04): a broad smith in a leather apron and a headband with a hammer that swings down on his anvil (redrawn 2026-10-28, he was a robed jeweler). His menu (`celestial_blacksmith.gd`, built on the Gemsmith's) does every level, Jewels of Chaos included: it lists every piece (any rarity), shows the jewel the next level takes, the chance and what a failure does, and asks for a second press when a try can fail; a Chaos try warns that the piece can be destroyed. A character's plain shared piece becomes its own copy first (`GearInstance.own`), so its level isn't everyone's. In Online mode he sends you to your own castle, like the Gemsmith.
- **Failures**: a failed Chance try leaves the piece at +6, or where it was if lower (a failed +6 stays +5). A failed Chaos try destroys the piece and its gems; a worn piece is taken off. **The jewel is spent whether it works or not**, extras included.
- **Extra jewels** (from the step to +10; confirmed by the user): each adds Power **+2%**, Chance **+5%**, Chaos **+10%**, up to 75%; extras are ignored and not taken on the steps below +10.
- **Chaos insurance** (built 2026-11-11, Proposed): on the Chaos steps a checkbox pays gold (1250 x the piece's tier x 1, 2, 3) so a failure keeps the piece at its level; see [loot-drops.md](../loot-drops.md#chaos-insurance).
- **Looks** (the numbers in `art/human/rig.tres`, `SpriteRig`'s Upgrade levels group): each level to +5 adds saturation, contrast and a little brightness to the piece's art; from +3 a slanted glint sweeps across it every 2.5 seconds, brighter each level to +9; from +6 a faint pale glow rings the piece, stronger each level (`preglow_*`); from +10 a soft breathing aura rings the glowing pieces behind the whole figure, gold at +10, cyan at +11, magenta at +12, and sparks of that color rise round the fighter (`spark_*`). (Changed 2026-11-10 after the art review: +1 to +9 could not be told apart and the +10 aura was a hard outline.) The art is made at run time from each piece's own art (`CharacterPainter._gear_texture`, `_silhouette`). `tools/art_shots.gd -- levels only=<preset> tier=<1-4>` draws a preset at +0 to +12.
- Rules in `GearUpgrade`, the multiplier in `GearLevels`, tests in `tests/test_gear_levels.gd`; the Glossary has a "Upgrade levels and jewels" part under Gems and upgrade levels.

##### Merge (decided 2026-10-28, numbers Proposed)
The Celestial Blacksmith's second tab. **3 equal pieces** of the Armory (same base, same rarity) make **1 piece of that base one rarity up**: Normal to Uncommon (0 to 1 gem slot), Uncommon to Rare (1 to 3). The new piece is **+0 with empty slots**. The three given up are the ones that lose least (lowest upgrade level, fewest gems); **their gems come back to the pouch, their upgrade levels are lost** (a second press asks when levels are lost). Armory pieces and the character's **worn** pieces (built 2026-10-28: a worn piece is given up last on a tie and taken off, with a second press asking; the new piece lands in the Armory); Rare doesn't merge (Legendary has its own design). Numbers in `data/loot/merge_table.tres` (`MergeTable`), rules in `GearMerge`, test `tests/test_merge.gd`. **Sound and animation** (built 2026-10-28): `gem_merge` (three pings falling in on one note, an anvil blow, a rising chord) and a short flourish over the detail column (the pieces given up slide together, the new one pops in a flash and fades). **The count stays 3** (the same as combining gems; no play data says otherwise). Why: duplicates are what the chest gives most; Merge turns them into slots without a gold sink or a new gamble, and losing the upgrade level keeps the +10 to +12 gamble the only way to get strong.

##### Gear tiers: how they're built (2026-10-25, every archetype)
Every tiered item is data written by `tools/gen_gear_tiers.py`, which holds every number (**Proposed**): `WeaponData.tier` and `ArmorData.tier` (1 to 4; 0 = not tiered), `WeaponData.family` (its tier 2 weapon's id), the requirement, and for armor `ArmorData.scaling`. **Tier 2 is the gear from before the tiers** (each preset's weapons and armor set): it keeps its numbers, so the presets play as before, and the other tiers are worked out from it.

- **Weapons**: a tiered weapon shares its family's moves (and animations, sounds, charts and how it is held); only its base damage, scaling and requirement change. Each tier's scaling weight starts at 40 / 100 / 150 / 200% of tier 2's, its base damage is **solved** for the step and rounded, then the weight is solved again on that base, so the light, medium and heavy attacks together are **10% stronger than the tier below at its requirement**, counting diminishing returns, the two-handed +20% and Strength's flat melee bonus. Every stat of a scaling grows alike (a Wand's small Dexterity share too); the requirement is only in the main stats (the top weight: both of a hybrid's).
- **Spell weapons keep their base** (**Proposed**, 2026-10-25): a Magic or Holy weapon's spells deal their own damage, grown only by the scaling, so a lower base would leave them more than 10% stronger per tier. Its base stays the same on every tier and the scaling alone makes the 10% step, for its attacks and its spells alike.
- **Armor**: a full set's values are 100 / 125 / 155 / 190% of tier 1's (tier 1's being 100 / 125 of tier 2's) and its weight 100 / 130 / 165 / 200%, split helm 20%, gloves 10%, chest 40%, pants 30%. **Tier 1 weighs at most 20**, what a level 1 character carries; when that caps it, tier 2 follows (the Templar Mail now weighs 26, was 32; the Brigandine 26, was 28). Tier 2 keeps its pieces' values. **Every tier grows +0.25% per effective point in its type's stat** (`ArmorData.scaling = 25`, about +21% at 90; a hybrid averages its two stats), on every value it gives (defense, Barrier, Delayed damage, Health, regeneration). Pieces without tiers (the generic Light to Fortified pieces, soldier gear) stay flat.
- **Off hands need half** (decided 2026-10-28, Ricardo): a Shield, Seal, Catalyst or Buckler needs 3 / 15 / 30 / 45 points in its stat (a main hand needs 6 / 30 / 60 / 90), so a hybrid with half its points in each parent stat can wear its pure parents' defensive items: a Crusader (3 Strength, 3 Spirit) opens the Hide Shield (3 Strength) and the Wooden Ankh (3 Spirit), but not the Stonehead Hammer. A hybrid's own weapons stay at half in each stat, so a hybrid that meets its weapon's requirement meets both parents' off hands of that tier. `OFF_HAND_REQUIREMENT_PERCENT` in `tools/gen_gear_tiers.py`; the off hands' ladder is solved again at the lower requirement (a Catalyst's scaling grows, its base stays; tier 2 keeps its numbers). Armor requirements, the Carry Weight gate on armor weight and the Barrier-from-Arcane rule are untouched.
- **Requirements are checked again** (the user, 2026-10-25: the "no requirements" rule was only for testing): the courtyard's **Armory** (the gear chest before 2026-10-25) lists the gear the character wears and the Armory's pieces, those whose requirements aren't met locked ("Locked: needs Str 30"). Characters made before archetypes, the Training Room and Versus presets aren't checked. Each item shows its tier and requirement. A hybrid's tier needs half in each stat (3 / 15 / 30 / 45).
- **Class signatures** (gear look pass, built 2026-11-14, Ricardo: "the assassin hood and the ranger look super identical", "make them pop"): each archetype owns one head shape and one body motif that no other archetype uses, so a class is known by its outline: Barbarian horns, fur and bone; Wizard pointed hat, stars and crescent; Ranger feathers and birds of prey, a short cape and a quiver; Cleric tall headwear and the sun disc; Gladiator a crested helm and one big shoulder; Crusader the great helm, tabard and cross; Druid antlers, plants and beast hoods; **Assassin the pointed cowl and the mask (theirs alone)**; Scholar caps, books and quills; Monk a bare head, the straw hat and the halo. Tiers step up: tier 1 drab with one accent, tier 2 the classic, tier 3 ornate with a little glow, tier 4 mythic with glow. Rebuilt in this pass: Assassin tiers 1, 3, 4, Ranger tier 1, Cleric tier 1, Wizard tiers 1, 3, 4, Gladiator tier 3, Druid tier 4; weapons: the Barbarian's tier 3 and 4 hammers and mauls, the Ranger's tier 3 and 4 bucklers and Bone Recurve, the Druid's tier 2 and 3 club and spear, the Myrmidon axe and halberd, the Solar Disc Sceptre. Helm names: Poacher's Cap, Cutpurse's Scarf, Acolyte's Coif, Archmage's Turban, Worldroot Crown. **Second round** (Ricardo, same day: "Tier 2 and 4 of druid look very alike, 2 and 3 mage as well"): a tier may not reuse a lower tier's head shape or main colors even inside its class's signature, so Druid tier 4 became the blossom tree and Wizard tier 3 the gold turban; the old models stay as `*_legacy` builders for the boss uniques built on them. Spec and sheets: project files `specs/gear-look-pass.md`, `gear-look-pass/`.
- **Weapon tiers look distinct** (the user, 2026-10-25: the armor tiers differed but the weapons were too alike): each tier of a weapon has its own silhouette and theme, not only its own colors (the Ranger's Poacher skinning knife, Falconer talon blade with feathers, Stormfeather lightning blade between wings; the Gladiator's rusty hatchet, crescent Myrmidon axe, double-bitted Imperator axe in a laurel; the Wizard's twig wand, crescent-and-sapphire wand, star wand, and so on). Shapes keep their canvas and reach, so moves and hitboxes don't change. Built for every archetype but the Barbarian (already distinct): the Ranger, Gladiator, Wizard, Cleric, Monk, Scholar, Crusader, Druid and Assassin (the Cleric's lashes get their own heads and chain colors through the rig's `dangling` `variants`). `python3 tools/weapon_tier_sheet.py out_dir [archetype]` writes a sheet of the 4 tiers per family.
- A new character starts with its archetype's **tier 1** gear (the tier 1 versions of its preset's set 1 weapons, and its tier 1 set).
- **Looks**: the Barbarian's sets and weapons are in `tools/lowpoly/armor.py` and `weapons.py`, every other archetype's in `tools/lowpoly/tier_armor.py` and `tier_weapons.py` (built on the tier 2 shapes with their own colors and add-ons: tier 1 plain and worn, tier 3 grand, tier 4 glowing). `tools/art_shots.gd -- tiers only=<archetype>` draws a preset in each tier.

Weapons show base damage / the top scaling weight; armor shows a full set's values before the scaling.

**Barbarian** (Str)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (6) | **Tribesman** | Hide hood with a bone charm and feathers, laced hide vest, sinew-bound wraps; ochre-red paint | Stonehead Hammer 12 / 40, Stonehead Maul 12 / 45, Hide Shield 10 / 37 | 24 defense, weight 20 |
| 2 (30) | **Warlord** | Horned helm, fur mantle and red cape over dark steel | War Hammer 11 / 100, Greatmaul 11 / 100, Round Shield 9 / 100 | 30 defense, weight 26 |
| 3 (60) | **Bloodbear** | A wide bear's head as a hood with fangs down the snout, the pelt as a cloak, claws, blood-red sash | Clawband Hammer 10 / 143, Clawband Maul 9 / 151, Bloodbear Shield 8 / 145 | 37 defense, weight 33 |
| 4 (90) | **Jotun King** | A frost giant's skull as a horned crown, bone plate over dark iron, glowing rime, deep blue cape | Jotun Rune Hammer 8 / 197, Jotun Rune Maul 7 / 208, Jotun Bulwark 6 / 205 | 46 defense, weight 40 |

**Wizard** (Int)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (6) | **Apprentice** | Grey patched wool, a brimless student's cap with a drooping tip, a rope belt, a satchel on the back, birch wand and staff, a cracked crystal | Birch Wand 23 / 64, Cracked Crystal 23 / 64, Birch Staff 17 / 69 | 270 Barrier, weight 9 |
| 2 (30) | **Arcane** | Violet robe and pointed hat | Wand 23 / 100, Catalyst 23 / 100, Staff 17 / 100 | 338 Barrier, weight 12 |
| 3 (60) | **Archmage** | Midnight blue, a sage's great turban in cloth of gold with a glowing star jewel and a tall plume (no pointed hat: that is tier 2's), a stand-up collar and a gold-trimmed mantle, three crystals orbiting the shoulders, caged crystals | Archmage's Wand 23 / 126, Caged Crystal 23 / 126, Archmage's Staff 17 / 123 | 418 Barrier, weight 15 |
| 4 (90) | **Starweaver** | No hat: an open cowl with a tall collar under a floating halo of two gold rings and a bright brow star, a star-strewn night-sky cape with a glowing hem, an open coat over a silver robe, crescent pauldrons, bell sleeves; a staff with a tiny sun | Starweaver Wand 23 / 151, Starheart Catalyst 23 / 151, Sunspire Staff 17 / 145 | 513 Barrier, weight 18 |

**Cleric** (Spirit)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (6) | **Acolyte** | A rounded linen coif with a gold circlet, a sun-gold stole with a sun on the back, a knee-length tunic, a rope belt and a wooden sun on a cord, wrapped shins; a wooden ankh | Rope Scourge 10 / 46, Wooden Ankh 10 / 82, Acolyte's Staff 20 / 69 | 80 Health, +4.8 regen/s, weight 15 |
| 2 (30) | **Dawn Vestments** | The Dawn vestments: a crimson saturno (a round priest's hat), an ivory cassock under a crimson shoulder cape, a gold sun on a chain | Penitent's Lash 10 / 80, Sunward Seal 10 / 120, Sceptre of the Last Rite 20 / 100 | 100 Health, +6 regen/s, weight 19 |
| 3 (60) | **Hierophant** | A tall gold-banded mitre with lapis lappets, a white alb under a lapis cope with gold orphreys and a shield on the back; a solar disc sceptre | Hierophant's Scourge 10 / 104, Hierophant's Seal 10 / 148, Solar Disc Sceptre 20 / 123 | 124 Health, +7.44 regen/s, weight 25 |
| 4 (90) | **Sun Pontiff** | A white veil under a crown of gold rays before a blazing sun disc, a collar of gold rays over the shoulders, a gold breastplate and crimson stole; a blazing ankh | Pontiff's Sunlash 10 / 126, Blazing Ankh 10 / 175, Sun Pontiff's Sceptre 20 / 145 | 152 Health, +9.12 regen/s, weight 30 |

**Ranger** (Dex)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (6) | **Poacher** | A hunter's pointed cap with one long feather, a scarf, a short drab cape and a chest strap, patched leather, a rabbit pelt at the belt | Poacher's Knives 16 / 42, Poacher's Crossbow 16 / 48, Poacher's Shortbow 15 / 41 | 19% Glancing, weight 6 |
| 2 (30) | **Duelist** | The Duelist's plumed hat and doublet | Kestrel Throwing Knives 15 / 100, Wasp Hand Crossbow 15 / 100, Galewing Recurve 14 / 100 | 24% Glancing, weight 8 |
| 3 (60) | **Falconer** | A falconer's hood with a beak and cream feathers, a feathered mantle, one great gauntlet, a bone recurve | Falconer's Knives 14 / 152, Falconer's Crossbow 14 / 148, Bone Recurve 13 / 136 | 29% Glancing, weight 10 |
| 4 (90) | **Stormfeather** | An eagle's head helm, a feather cloak, gold and storm blue, lightning on the string | Stormfeather Knives 13 / 194, Stormfeather Arbalest 13 / 200, Stormfeather Longbow 11 / 207 | 36% Glancing, weight 12 |

**Crusader** (Str / Spirit)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (3) | **Squire** | A kettle hat over a padded coif, a quilted gambeson, mail chausses | Squire's Flail 14 / 29, Squire's Morning Star 10 / 34 | 10 defense, 30 Health, +4 regen/s, weight 20 |
| 2 (15) | **Templar** | Templar great helm, tabard with the red cross | Censer Flail 14 / 60, Dawnbreaker 10 / 60 | 13 defense, 38 Health, +5 regen/s, weight 26 |
| 3 (30) | **Lionheart** | Gilded plate and a lion's mane round the helm, crimson tabard | Lionheart Censer 14 / 81, Lionheart Morning Star 10 / 78 | 16 defense, 46 Health, +6.2 regen/s, weight 33 |
| 4 (45) | **Seraph** | White and gold plate, a feathered wing on each side of the helm, a burning halo, feathered pauldrons, a falling-star morning star | Seraph's Censer 14 / 99, Falling Star 10 / 94 | 19 defense, 57 Health, +7.6 regen/s, weight 40 |

**Gladiator** (Str / Dex)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (3) | **Pit Fighter** | Rags, a leather cap, one bronze shoulder guard, chipped hatchets | Chipped Hatchet 13 / 29, Pit Fighter's Halberd 21 / 18 | 8 defense, 13% Glancing, weight 20 |
| 2 (15) | **Gladiator** | The crested galea and bronze half-plate | Bloodsand Axe 13 / 60, Colosseum Halberd 20 / 60 | 10 defense, 16% Glancing, weight 26 |
| 3 (30) | **Myrmidon** | A murmillo in polished steel, crimson and bronze: a brimmed helm with a tall fin crest and a grille, one big segmented shoulder, crimson-cheeked blades | Myrmidon Axe 12 / 89, Myrmidon Halberd 19 / 88 | 12 defense, 20% Glancing, weight 33 |
| 4 (45) | **Imperator** | A gold galea with a laurel wreath, a lion on the breastplate, a purple cape, the eagle standard | Imperator's Axe 11 / 122, Eagle Standard 17 / 121 | 15 defense, 25% Glancing, weight 40 |

**Monk** (Dex / Spirit)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (3) | **Novice** | A sleeveless hemp gi with bare arms, a rope belt, a cloth headband, wrapped shins and straw sandals | Novice's Wraps 19 / 29, Novice's Scythe 17 / 34 | 10% Glancing, 24 Health, +1.6 regen/s, weight 6 |
| 2 (15) | **Pilgrim** | A wide straw kasa hat, the saffron robe draped over a maroon under-robe, a mala of big wooden beads | Dawnfist Wraps 19 / 60, Windreaper 17 / 60 | 12% Glancing, 30 Health, +2 regen/s, weight 8 |
| 3 (30) | **Iron Lotus** | Lacquered iron lamellar laced in lotus pink, lotus-petal shoulders, a sash with long tails, an iron lotus crown on a shaven head, iron bracers | Iron Lotus Fists 19 / 81, Lotus Blade 17 / 78 | 16% Glancing, 37 Health, +2.48 regen/s, weight 10 |
| 4 (45) | **Ascended** | White silk trimmed in gold, a third eye on a gold diadem, a ring of light above the head, a silk ribbon floating behind the shoulders, a wheel of light behind the back, beads of light; wraps of light | Wraps of Light 19 / 99, Ascended Reaper 17 / 94 | 19% Glancing, 46 Health, +3.04 regen/s, weight 12 |

**Scholar** (Int / Spirit)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (3) | **Scribe** | A green eyeshade and round spectacles, a quill over the ear, an ink-stained leather apron with a pocket of quills, a scroll case on the back; a plain ledger | Scribe's Scroll 11 / 29, Scribe's Ledger 13 / 34 | 56 Barrier, 24 Health, +1.6 regen/s, weight 7 |
| 2 (15) | **Runescribe** | An academic cap with a gold tassel, an ink-blue gown open over a wine waistcoat, the academic hood down the back, bell sleeves | Litany Scroll 11 / 60, Codex of Ages 13 / 60 | 70 Barrier, 30 Health, +2 regen/s, weight 9 |
| 3 (30) | **Loremaster** | A burgundy chaperon, spectacles, a long houppelande with a fur collar and hem, a gold chain of office, wax seals, a book on the girdle | Loremaster's Scroll 11 / 81, Chained Codex 13 / 78 | 87 Barrier, 37 Health, +2.48 regen/s, weight 12 |
| 4 (45) | **Archivist** | A deep teal cowl under two turning rings of glowing glyphs, glowing script down the robe, open books on the shoulders, pages orbiting, a chained book; a lectern tome | Scroll of Ages 11 / 99, Lectern Tome 13 / 94 | 106 Barrier, 46 Health, +3.04 regen/s, weight 14 |

**Druid** (Str / Int)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (3) | **Grove Tender** | A grass circlet, a woven grass tunic, a crooked branch | Crooked Branch 15 / 29, Sharpened Branch 15 / 34 | 12 defense, 64 Barrier, weight 18 |
| 2 (15) | **Barkhide** | Antler crown and barkhide | Thornroot Cudgel 15 / 60, Elderthorn Spear 15 / 60 | 15 defense, 80 Barrier, weight 23 |
| 3 (30) | **Thornwarden** | A wolf's head hood, thorny bark, a wolf pelt cloak | Thornwarden Cudgel 15 / 81, Thornwarden Spear 15 / 78 | 19 defense, 99 Barrier, weight 30 |
| 4 (45) | **Worldroot** | The World Tree itself: white bark over deep moss, a carved white-bark face mask with glowing sap eyes and a mane of long green leaves swept back over the head (Ricardo's pick, 2026-11-14; no antlers: those are tier 2's; no flowers on the head, Ricardo 2026-11-14), a mantle of petals down the back, white bark shoulders with glowing mushrooms and sap | Worldroot Club 15 / 99, World-Tree Spear 15 / 94 | 23 defense, 122 Barrier, weight 36 |

**Assassin** (Int / Dex)

| Tier (needs) | Set | Look | Weapons (base / scaling) | Armor (set) |
|---|---|---|---|---|
| 1 (3) | **Cutpurse** | No hood up: a crimson scarf over nose and mouth, the hood bunched at the neck, a knife bandolier, dark leather, a rusty dagger | Rusty Dagger 22 / 29, Cutpurse's Blade 10 / 34 | 80 Barrier, 14% Glancing, weight 6 |
| 2 (15) | **Shadowweave** | The Shadowweave cowl and coat | Rimeblood Kris 22 / 60, Gloamfrost Spellblade 10 / 60 | 100 Barrier, 17% Glancing, weight 8 |
| 3 (30) | **Frostfang** | The winter wolf: a wolf-eared cowl, a white fur ruff, a bone mask with frost runes, a blood-red sash, frost fangs at the shoulders | Frostfang Kris 22 / 81, Frostfang Spellblade 10 / 78 | 124 Barrier, 22% Glancing, weight 10 |
| 4 (45) | **Gloam Wraith** | A crown of tall ice shards over the black hood, a glowing ice-crystal mask, a torn cloak with a glowing hem, floating shards, black ice blades | Wraith Kris 22 / 99, Black Ice Spellblade 10 / 94 | 152 Barrier, 27% Glancing, weight 12 |

The Barbarian's hammer hits harder than the first ladder at tier 1 (base 12, scaling 40; was 13 / 22) since every archetype's weapons now use the same solve. The presets keep tier 2; the armor scaling raises their values a little (the Barbarian's defense from 30 to 34 at Str 78, the Wizard's Barrier and the Cleric's Health about 20%) and the Templar and Brigandine sets weigh less (no other balance change; no balance pass, not asked).

#### Equip Weight
- **Every item has a weight**, weapons and shields included, and it all counts toward equip weight.
- **Carry capacity only limits equip weight.** Either the character can carry their equipment or they can't. There are no other effects or penalties.
- **In the prototype** (2026-10-14): equip weight counts the 4 armor pieces and the weapons in all 4 hand slots (both weapon sets). Carry capacity comes from levels and the Carry Weight stat (see [stats.md](../soft-classes/stats.md#carry-weight-secondary)). The Presets tab shows weight / capacity; going over isn't penalized in the sim, but the Characters screen won't save a character's gear over capacity (2026-10-16).

#### Items
- **No consumable slots and no item buttons** (the D-pad only moves).
- **Unique items drop from Champion and Elite monsters** (later development; see Later in [decisions.md](../../decisions.md)).
- **Potions drop from monsters**: each monster has a **chance to drop a potion**, picked up by **walking over it**. Baseline numbers in [loot-drops.md](../loot-drops.md#potions-first-to-build).
- **Loot**: everything else comes from the player's chest at the end of a mission (what it holds: [loot-drops.md](../loot-drops.md)), and it is managed at the castle. Potions are the only thing that drops during a mission.

#### Loot Rarities

| Rarity | Enchant (gem) slots |
|---|---|
| **Normal** | 1 |
| **Uncommon** | 2 |
| **Rare** | 3 |
| **Legendary** | Premade items with their own design and a **single gem slot** (decided 2026-10-25; before: 1 open slot + up to 3 unique enchants fixed to the item) |

#### Attributes: gems retired (2026-11-05)
Decided by Ricardo (thread "Replace gems with gear attributes": "remove gems all together and move things to attributes in the gear. So the white one will be the base one with no attributes. Then we have uncommon with 1 and rare with 2. We will also stop being able to raise rarity on the gem smith as it stands now. I will add some crafting. But it's on top of this system."). Built the same day; the numbers are **Proposed**.

- **What an attribute is**: one of the effects the gems had (the 47 kinds of the table, weapon attributes on weapons and armor attributes on armor, each small / medium / large), now rolled on the piece itself. There are **no sockets, no gem items, no gem pouch, no gem rolls** in a chest and no gem tiles.
- **How many**: Normal (white) **0**, Uncommon **1**, Rare **2** (`AttributeTable.slots_by_rarity`). A piece never rolls one kind twice. Rarity is still rolled from the dungeon level's weights (`ChestConfig.rarity_weights`); the boss room's extra gear is at least Uncommon (`boss_min_rarity`), so it always has an attribute. There is no higher rarity (Legendary is still only designed, see the to-do list).
- **How they are rolled**: after the rarity, `ChestRoller._roll_attributes` draws the kinds of the piece's face (weapon or armor), one by one without repeating, and a size from `ChestConfig.attribute_weights` (70 / 25 / 5). A weapon attribute leans (`attribute_lean_percent`, 200%) toward the ones that fit how the player fights, as the gems did (Skill ones with a Magic or Holy main hand, attack ones otherwise). All from the dungeon seed and the player's slot, so every machine agrees. The chest's gem rolls (2, +1 boss, +1 a Race Fighter) are gone with the gems.
- **Fixed for the life of the piece**: nothing changes them. Gone with the gems: Enchant, Prime, Salvage, combining, Steady Hands, the chance to lose a gem, the lock at +10, and the Celestial Blacksmith's **Merge** (3 equal pieces into 1 of the next rarity). A failed Jewel of Chaos still destroys the piece. Upgrade levels, jewels and tiers are unchanged.
- **The Gemsmith** stays in the courtyard (so the quarter, the quests that meet him and the tour still work): one tab that lists the pieces that have attributes (worn and in the Armory) with what each carries, and says it has no crafting yet. Ricardo will add crafting on top of this system later.
- **Effects in the sim** are unchanged (`GearAttributes`, `FighterStats.armor_attribute` / `weapon_attribute` / `worn_attribute`, `CombatSim.attack_attribute` / `skill_attribute`); a two-handed weapon's attributes are worth 120%. The names `gem`, `AttributeTable`, `AttributeData`, `GearAttributes`, `gems` (the field) and `data/attributes/` stayed in code and data to keep saves and the server vault working; what the player reads says attributes. Race Fighters wear their attributes the same way (1 at Uncommon, 2 at Rare, medium from level 10, large from 20).
- **Saves**: a piece keeps its saved attributes up to its rarity's count (a Rare that had 3 gems keeps 2, a Normal with a gem keeps none) and the account's gem pouch is dropped (the account file and the server vault ignore it). Old gem items are not refunded (see the to-do list).
- **Quests**: the gem and merge quests went (Set a gem, Three become one, Merge three into one, the gem crafting and Merge side quests); the forge steps now ask for **pieces with attributes** and attributes worn (6 worn at the Troll Caverns, 10 for the side questline, a Rare kit at the end). `tools/gen_quests.py`.
- Tests: `tests/test_attributes.gd` (the table, the effects, the chest's attributes, saving, the Gemsmith menu), `tests/test_attribute_rework.gd`, `tests/test_chest.gd`.

> Retired chapter (Gems and Crafting: gems, sockets, the Gemsmith) moved to [archive/equipment-and-loot-retired.md](equipment-and-loot-retired.md). Gear rolls attributes instead (see above).
