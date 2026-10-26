# Archetypes, and Stat Requirements on Skills

Part of the [Soft Class System](README.md). An **archetype is a fantasy direction** for making Specials, Supers and Ultimates. It isn't something the player picks: a fighter plays like an archetype because of their stats, and the Skills they can use follow from those stats.

## Stat requirements
- **Every Special, Super and Ultimate has stat requirements**: a minimum in one stat (pure archetypes) or two stats (hybrids). Dexterity can appear as an extra requirement.
- **The more a Skill requires, the more powerful it is.** Not only more damage: **more extreme, more Mana, more defined or unique effects**.
- Requirements apply **on top of** the Skill's weapon type (decided 2026-10-14): a Melee, Ranged, Magic or Holy Skill also needs a weapon of that type in hand (see below).
- **Proposed**: the roguelike offers (3 random choices at each unlock, see [skills.md](../skills.md)) only draw Skills whose requirements the fighter meets, weighted by stats as today.
- **Built** (2026-10-14): every Skill has its requirements set (`ActionData.requires_strength`, `requires_intelligence`, `requires_precision`, `requires_spirit`, `requires_dexterity`), from the table below plus **Proposed** ones for the rest (see [balance.md](../../content/balance.md)). The Character tab shows them. **The sim doesn't enforce them yet**: any fighter can still equip and use any Skill.

## Skill types (decided 2026-10-14)
Every Special, Super and Ultimate has a **type**: **Melee, Ranged, Magic, Holy or Neutral** (see [weapons.md](weapons.md#weapon-types-decided-2026-10-14)).
- **Melee** and **Ranged** Skills are **attacks**: they need a weapon of that type in hand and use its damage, scaled by Power (e.g. a lunging strike with a spear).
- **Magic** and **Holy** Skills are **spells**: they need a Magic or Holy weapon in hand (like staves and seals in Elden Ring) and scale with **Power**, never with the weapon's attack damage.
- **Neutral** Skills need no weapon: they have their own built-in stat scaling (e.g. a shout or a stomp scaling with Strength only).
- This replaces the 2026-10-13 rule that Skills aren't tied to weapons. Stat requirements (below) still apply on top.
- Weapons and archetypes still trade off: a **Staff has below-average attack damage** but strong Magic scaling, so a Wizard deals **high spell damage with low weapon damage**. A Barbarian with a Colossal Weapon gets the opposite: big Melee Skills from a big weapon.
- **Dual wielding** (decided): attacks and typed Skills scale with the character's **Power**, the stat-weighted average of both hands' scalings whatever their types (2026-10-16). See [weapons.md](weapons.md#dual-wielding-decided-2026-10-14).

### Requirement tiers
**Proposed** tiers, by the total of the requirements (numbers are examples):

| Tier | Total requirement | Example | What the Skill is like |
|---|---|---|---|
| **I. Initiate** | 10 | Int 10 | Simple and cheap: a bolt, a dash, a strike |
| **II. Adept** | 25 | Str 15 / Prec 10 | A clear twist: multi-hit, a status, a short buff |
| **III. Expert** | 45 | Spirit 45 | Defined effects: areas, zones, transformations of a move |
| **IV. Master** | 70 | Int 40 / Spirit 30 | Extreme: big areas, long buffs, heavy Mana cost, high risk |
| **V. Legend** | 100 | Str 100 | Unique, game-changing (mostly Ultimates) |

- **Proposed** ranges: **Specials** tiers I to IV, **Supers** II to V, **Ultimates** III to V.
- **What grows with each tier**:
  - **Power**: damage, healing, Barrier.
  - **Extremity**: bigger areas, longer reach, longer durations, more hits.
  - **Cost**: more Mana (Specials), longer RF, more commitment.
  - **Identity**: effects that only that archetype does (see below).
- A hybrid Skill's tier counts both stats, so a Master Druid Special might need Str 35 / Int 35.

## How each stat leans
- **Strength**: few Specials, more weapon-based moves. Supers and Ultimates are brutish: grabs, slams, hyperarmor, charges.
- **Intelligence**: the Special user. Many Specials, ranged, high Mana, zoning. Supers and Ultimates are big spells.
- **Precision**: cheap, fast, frequent. Mobility, counters, i-frames, follow-ups after a dodge. Low Mana costs, cheap Stamina (Precision's own Stamina cost reduction).
- **Spirit**: big effects for clutch moments. Large AoEs, AoE heals, team buffs. Supers and Ultimates are its strength (it fills the Super gauge fastest and can hold more than 3 bars).

## The 10 archetypes
The **Armor** line is the defense of that archetype's armor type (see [defenses.md](defenses.md)); any fighter can wear any armor whose requirements they meet.

Example Skills are a **fantasy direction** (Proposed), not a list to build.

**Presets** (2026-10-15): every archetype has a level 30 preset with its weapon sets, an armor set and the Skills it learned on the way (hybrids carry two of their one-handed weapon and their two-handed one). Since 2026-10-22 pure archetypes start dual wielding with the defensive weapon in the left hand, and hybrids start with their two-handed weapon. Their Skills, with types and requirements, are listed in [skills.md](../skills.md#all-ten-presets) and [balance.md](../../content/balance.md).

### The Barbarian (Strength)
- **Fantasy**: a brute in heavy armor with a huge hammer. Wins by hitting hardest and not falling over.
- **Armor**: Armor.
- **Skills**: ground slams, earthquakes, grabs and throws, war cries, hyperarmor charges. Rage states.
- **Examples**: *Ground Slam* (I), *Shoulder Charge* with hyperarmor (II), Super *Earthsplitter* (a line quake), Ultimate *Rage Grab* (already in the game).

### The Wizard (Intelligence)
- **Fantasy**: the primordial spellcaster. Stands back behind a Barrier, controls space with spells.
- **Elemental spells** (decided 2026-10-15): fire, ice, lightning and arcane, as wizards are usually shown in games and media.
- **Armor**: Barrier.
- **Skills**: bolts, orbs, novas, blinks, walls, slows. Higher tiers: huge Mana costs, spells that fill the screen.
- **Examples**: *Arcane Orb* (I), *Blink* (II), *Arcane Nova* (III), Super *Arcane Barrage*, Ultimate *Singularity* (pulls everything in, then explodes).

### The Ranger (Precision)
- **Fantasy**: a hunter (the Fencer until 2026-10-21). Light armor, throwing knives, a crossbow or a bow, never where the hit lands: every attack is thrown or shot.
- **Armor**: Delayed damage (and dodge i-frames).
- **Skills**: quick throws and shots, snares and caltrops, volleys, shots fired point-blank while rolling or dashing past, counters, cheap repeatable moves.
- **Examples**: *Skirmish Throw* (I), *Counter Shot* (II, a counter), *Pinning Shot*, Super *Thousand Knives*, Ultimate *Hunt's End* (a dash-in that triggers a cinematic volley).

### The Cleric (Spirit)
- **Fantasy**: a priest with a sceptre, a seal or a ceremonial whip. Holds the line with heals and smites, saves the team at the last second.
- **Armor**: Health and Health regeneration.
- **Skills**: AoE heals, holy pillars, sanctified ground, resurrection-like clutch moves, big Super and Ultimate moments.
- **Examples**: *Heal* (I), *Holy Pillar* (II), *Sanctuary* (III, a healing area), Super *Judgment* (a huge holy area), Ultimate *Divine Intervention* (full AoE heal and a burst of damage around the Cleric).

### The Gladiator (Strength / Precision)
- **Fantasy**: an arena fighter with axes or a halberd. Armored but agile, a showman.
- **Armor**: Armor + Delayed damage.
- **Skills**: spinning slashes, cleaves, bleeds, axe throws, executions.
- **Examples**: *Cyclone Slash* (already in the game), *Axe Throw* (II), Super *Whirlwind* (already in the game), Ultimate *Execution* (a finisher grab on a low-Health target).

### The Crusader (Strength / Spirit)
- **Fantasy**: a holy knight with a flail or a morning star. Burns the wicked, shrugs off wounds.
- **Armor**: Armor + Health regeneration.
- **Skills**: fire-charged swings, burning ground, holy fire shields, auras around the Crusader.
- **Examples**: *Fireball* (I), *Burning Charge* (II), Super *Super Fireball* (already in the game), Ultimate *Pyre* (a burning area that heals the Crusader inside it).

### The Druid (Strength / Intelligence)
- **Fantasy**: a wild caster with a club or spear. Roots, thorns and beasts.
- **Armor**: Armor + Barrier.
- **Skills**: roots, thorn walls, poison, shapeshifts (a bear form for melee), summoned vines.
- **Examples**: *Thorn Lash* (I), *Entangling Roots* (II), Super *Bear Form* (a timed transformation), Ultimate *Wrath of the Wild* (a forest erupts in an area).

### The Assassin (Intelligence / Precision)
- **Fantasy**: a **magic assassin** (decided 2026-10-15): magic and cunning to kill their targets, with blades that cast magic (two-handed Spellblades, one-handed Ritual Daggers). Strikes, curses, vanishes.
- **Armor**: Barrier + Delayed damage.
- **Skills**: thrown ice knives, chilling slows, teleport strikes, shatter (bonus damage on frozen targets).
- **Examples**: *Ice Knife* (I), *Shadow Step* (II, teleport behind), Super *Frost Flurry*, Ultimate *Absolute Zero* (freezes the area, then shatters it).

### The Scholar (Intelligence / Spirit)
- **Fantasy**: a sage with tomes and scrolls. Knowledge as power: wards, sacred script, the long game.
- **Armor**: Barrier + Health regeneration.
- **Skills**: written wards on the ground, sacred runes, buffs and debuffs, Barrier for allies, delayed spells.
- **Examples**: *Sacred Rune* (I, a delayed trap), *Ward* (II, Barrier to allies), Super *Scripture* (a zone that powers allies' Specials), Ultimate *Time Warp* (rewind 5 seconds, from the design's Ultimate examples).

### The Monk (Precision / Spirit)
- **Fantasy**: a martial artist with spirit fists and a scythe, throwing waves of light and wind. Fast, fluid, charged with lightning.
- **Armor**: Delayed damage + Health regeneration.
- **Skills**: rushes, uppercuts, lightning dashes, scythe sweeps, flurries.
- **Examples**: *Lightning Dash* (already in the game), *Dragon Punch* (already in the game), Super *Barrage* (already in the game), Ultimate *Thunder God* (already in the game).

## Existing Skills, mapped
**Proposed**, following [damage-types.md](damage-types.md). The requirements are now set in the data (not enforced); the types are the built ones:

| Skill | Type (built) | Archetype | Requirement (set) |
|---|---|---|---|
| Ground Slam | Melee | Barbarian | Str 10 |
| Rage Grab (Ultimate) | Neutral | Barbarian | Str 60 |
| Arcane Orb | Magic | Wizard | Int 10 |
| Arcane Nova | Magic | Wizard | Int 30 |
| Lunge | Melee | Ranger | Prec 10 |
| Pinning Shot, Retreating Shot | Ranged | Ranger | Prec 15 |
| Heal | Holy | Cleric | Spirit 10 |
| Holy Pillar | Holy | Cleric | Spirit 20 |
| Cyclone Slash | Melee | Gladiator | Str 10 / Prec 10 |
| Whirlwind (Super) | Melee | Gladiator | Str 15 / Prec 15 |
| Fireball | Magic | Crusader | Str 5 / Spirit 5 |
| Super Fireball (Super) | Magic | Crusader | Str 15 / Spirit 15 |
| Lightning Dash | Neutral | Monk | Prec 5 / Spirit 5 |
| Dragon Punch | Melee | Monk | Prec 10 / Spirit 10 |
| Barrage (Super) | Melee | Monk | Prec 15 / Spirit 15 |
| Thunder God (Ultimate) | Holy | Monk | Prec 30 / Spirit 30 |

## Open questions
1. ~~**Weapon in hand**~~: decided 2026-10-14, Melee, Ranged, Magic and Holy Skills need a weapon of their type; Neutral Skills don't.
2. **Tiers**: are 5 tiers with totals 10 / 25 / 45 / 70 / 100 the right shape? Should Ultimates only exist at the top tiers?
3. **Neutral Skills**: should some Skills have no requirement at all (a level 1 fighter at 0 in every stat has nothing otherwise)?
4. **Fireball**: Crusader (Fire) as its damage type says, or reworked into a Wizard Arcane bolt?
5. **Dexterity requirements**: can Skills require Dexterity (e.g. fast Ranger and Monk moves)? The field exists; only Time Slip uses it for now (Dex 20, **Proposed**).
6. **Mentoring**: can a family member teach a Skill to one who doesn't meet its requirements yet?
7. **Enforcing requirements**: should the sim refuse a Skill whose requirements aren't met, or only the menus and roguelike offers?
