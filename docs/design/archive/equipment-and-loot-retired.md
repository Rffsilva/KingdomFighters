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
