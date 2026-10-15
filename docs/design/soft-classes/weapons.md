# Weapons

Part of the [Soft Class System](README.md). Every weapon **belongs to one stat or one hybrid** (its family and design identity) and has one or more **weapon types** (Melee, Ranged, Magic, Holy), **each with its own stat scaling**.

## Damage and scaling (decided and built 2026-10-14)
> Replaces the per-move damage numbers. Built in `CombatSim.hit_damage_milli`; every knob is data (see "Built" at the end of this section).

- **Every weapon has a base damage**, and **every spell has its own base damage**.
- **Attacks** (a weapon's light, medium and heavy, and Melee and Ranged Skills) take the **weapon's damage** as their base.
  - **Each attack sets what percent of its weapon's damage it deals** (a variable on the attack). **Defaults: light 60%, medium 100%, heavy 150%.** An attack Skill sets its own percent too (e.g. Lunge 120%, **Proposed**).
- **Spells** (Magic and Holy Skills) ignore the weapon's damage and use their **own base damage**. The weapon is the catalyst: only its scaling counts.
- **Scaling is a percent increase** on that base: each weapon has, per type, a scaling per stat point. A Strength scaling of 2 with 20 Strength gives **+40%** to every attack and Skill used with that weapon. Same for Intelligence, Precision and Spirit.
  - **Proposed**: diminishing returns still apply, so 20 Strength counts as 24 and gives +48%.
- **How this keeps casters and fighters apart**: a caster weapon has a **low base damage** (a Wand: 10) and its spells have **high base damages** (e.g. 40). With +40% scaling, the Wand's medium deals 14 and a 40 spell deals 56. Melee and Ranged weapons have **higher base damages**, and since their Skills are mostly attacks, those Skills inherit it. Holy weapons and Spirit work like Magic and Intelligence.
- **Strength's flat bonus is added to the weapon's base damage** (decided 2026-10-14), so it grows with the attack's percent and the scaling like the rest of the base (a light gets 60% of it, a heavy 150%). It goes on the melee hits of attacks; spells don't use the weapon's damage, so they get none.
- **Formula**: `attack = (weapon damage + Strength bonus on melee hits) × attack percent × (1 + scaling)`, `spell = spell damage × (1 + scaling)`, then armor.
- **Dual wielding: a stat-weighted average** (decided 2026-10-14). When both hands hold a weapon of a Skill's type, the two hands combine as `(SC1 × S1 + SC2 × S2) / (S1 + S2)`:
  - **SC** is that hand's result: its scaling bonus for a spell, or its damage after scaling for an attack Skill.
  - **S** is the wielder's points in the stats that hand's weapon scales with, added together for a weapon with two stats (a Flail with 20 Spirit and 10 Strength: S = 30).
  - So a hand you have few points for counts less, and dual wielding isn't punished for an off hand you're not fully attuned to. Two weapons scaling with the same stat give a plain average (a Wand at +43% and a Catalyst at +57%: +50%).
  - **Proposed**: with 0 points in both, the two hands average equally (nothing divides by zero).
  - Dual wielding never scales above the better hand (the user is fine with it: a hybrid build can take a weapon from one of its parent stats to lean into the play style it prefers). The off hand brings its moves and its type, not extra damage.
  - **The formula stays open to tinker with**: it lives in one place (`StatRules.combine_hands`), with a dual wielding damage bonus at 0% for now (`StatRules.dual_wield_bonus_percent`; see the parked bonus in [decisions.md](../../decisions.md#later)).
- **Two-handed weapons keep +20% to all their scalings** (see below).
- **Weapons have stat requirements to wield** (decided 2026-10-14): you can't use a weapon you have no stats for. _Replaces the earlier Proposed "no stat requirement to wield"._ Not built yet.
- **Neutral Skills** keep their own damage and their own scaling (**Proposed**: Strength's flat bonus joins their base on melee hits, like an attack's).
- **Built** (2026-10-14):
  - `WeaponData.damage` is the weapon's base damage. **Proposed** starting values: each weapon's old medium damage (Fists, Club, Arming Sword 12; War Hammer 14; Greatmaul 18; Spear, Sacred Mace 11; Hunting Bow 10; Round Shield, Staff, Wand, Catalyst 9), so lights and heavies kept their old numbers.
  - `ActionData.damage_percent` is an attack's percent of its weapon's damage: the weapon's own moves and Melee and Ranged Skills (parries and guards: 0). Attacks round the weapon part to whole points at 0 stats (`WeaponData.attack_damage`). Spells and Neutral Skills keep `ActionData.damage`. **Proposed** Skill percents were set so each Skill hits as hard as before with the weapon it was made for: Fists (12) for Melee Skills, the Greatmaul (18) for the Barbarian's second set, the Hunting Bow (10) for Ranged Skills. With a bigger weapon they now hit harder (a Lunge: 12 with Fists, 18 with the Greatmaul).
  - `StatRules.two_handed_scaling_percent` (120) and `StatRules.dual_wield_bonus_percent` (0).
  - **Proposed** retune so fight length stays where it was (AI vs AI, `tools/balance_sim.gd`): the Wand and Catalyst no longer add up, so both go to Magic Int 100, Prec 20 (was Int 60 / Int 80, Prec 10), and the Staff stays the best caster at +20%; Strength's flat bonus goes from 0.15 to **0.125** per point, since it's now multiplied by the attack percent and scaling.

## Weapon types (decided 2026-10-14)
- **Four weapon types**: **Melee, Ranged, Magic, Holy**. They are the mechanical damage categories. The 10 damage types (Blunt, Fire, Ice, ...) stay as **design identities** for each family and archetype, not as a damage mechanic (see [damage-types.md](damage-types.md)).
- **A weapon has one or more types.** A throwing axe can be **Melee and Ranged**; a flail can be **Melee and Holy**.
- **Each type on a weapon has its own scaling** (stat weights). The weapon carries the scaling of every type it has. Example, a **Flail** (Melee and Holy):
  - **Melee scaling**: 5 × Strength + 2 × Spirit.
  - **Holy scaling**: 6 × Spirit + 2 × Strength.
- **Melee and Ranged** scaling power the weapon's **attacks** (weapon attacks and Melee or Ranged Skills).
- **Magic and Holy** scaling power **spells**, like staves and seals in Elden Ring: the weapon is the catalyst, and a spell's damage comes from the catalyst's Magic or Holy scaling, never from the weapon's attack damage.
- **Skills** have the same four types plus **Neutral** (see [archetypes.md](archetypes.md#skill-types-decided-2026-10-14)):

| Skill type | Kind | Needs in hand | Damage from |
|---|---|---|---|
| **Melee** | Attack | A Melee weapon | That weapon's damage and Melee scaling |
| **Ranged** | Attack | A Ranged weapon | That weapon's damage and Ranged scaling |
| **Magic** | Spell | A Magic weapon | The Skill's own base, with the weapon's Magic scaling |
| **Holy** | Spell | A Holy weapon | The Skill's own base, with the weapon's Holy scaling |
| **Neutral** | Either | Nothing | The Skill's own base and its own stat scaling (e.g. a shout or a stomp scaling with Strength only) |

- **Strength's flat melee bonus** (see [stats.md](stats.md)) joins the base damage of every melee hit of an attack (not spells).
- **Built** (2026-10-14): `WeaponData` has `melee_scaling`, `ranged_scaling`, `magic_scaling` and `holy_scaling`. A weapon is of a type when that scaling is set. It also has a `weight` (see [equipment-and-loot.md](../equipment-and-loot.md)). Skills need a held weapon of their type (`ActionData.required_class`); Neutral Skills scale with their own `own_scaling` (none means no scaling).

### Basic attacks (decided 2026-10-14)
- A weapon's own attacks (light, medium, heavy) **always start from the weapon's base damage** (each at its own percent, see "Damage and scaling" above).
- **Each attack says which of its weapon's scalings it uses** (a field on the attack). Example: a bow whose light is an arrow uses the bow's Ranged scaling; a staff's melee light uses the staff's **Magic** scaling. Built as `ActionData.scaling_type`; left empty, an attack uses its weapon's first type (in the order Melee, Ranged, Magic, Holy).
- **A weapon's types are what it has, not what its attacks look like.** A staff is **Magic only**, even though its light is a melee swing, so it **can't use Melee Skills**. Its swing still counts as a melee hit, so it gets Strength's flat bonus (decided).

### Two-handed weapons (decided 2026-10-14)
- A two-handed weapon gets **+20% to all its scalings** (every type it has; a variable). Built as `StatRules.two_handed_scaling_percent`. It gives up the flexibility of a second weapon or a shield for raw power.
- Example: a two-handed weapon with Melee scaling 5 × Strength scales as 6 × Strength.

### Dual wielding (decided 2026-10-14)
- A Skill uses **both hands when both hold a weapon of its type**.
- How the two hands combine: a **stat-weighted average** (see "Damage and scaling" above).
- If only one hand holds a weapon of the Skill's type, the Skill uses that hand alone.
- **Replaced** (2026-10-14): both hands combine as a **stat-weighted average**, not a sum (see "Damage and scaling" above). Built.
- **Later**: dual wielding may get its own advantage, e.g. **+20% damage** when a weapon is dual wielded (see [decisions.md](../../decisions.md#later)).

Unchanged from today: each weapon is one- or two-handed by nature, has 3 attacks (RB, LB, RT) and 1 defense (LT: a parry, or a block for shields), and there are 2 weapon sets (see [equipment-and-loot.md](../equipment-and-loot.md)).

## Weapon families

| Stat(s) | Archetype | Damage type | Weapons |
|---|---|---|---|
| Strength | Barbarian | Blunt | Colossal Weapons, Hammers, Shields |
| Intelligence | Wizard | Arcane | Magic Scythes, Wands, Catalysts |
| Precision | Fencer | Pierce | Crossbows, Rapiers, Bows |
| Spirit | Cleric | Holy | Sceptres, Seals, Morning Stars |
| Strength / Precision | Gladiator | Slash | Axes, Halberds, Swords (**Proposed**) |
| Strength / Spirit | Crusader | Fire | Flails, Holy Shields |
| Strength / Intelligence | Druid | Nature | Clubs, Spears |
| Intelligence / Precision | Assassin | Ice | Crystal Knives, Spellblades |
| Intelligence / Spirit | Scholar | Sacred | Tomes, Scrolls |
| Precision / Spirit | Monk | Lightning | Sacred Fists, Quarterstaffs |

The diagram calls the pure stats' lists **"common weapons"**: they're the usual picks, not the only ones.

## Scaling
- **Decided**: scaling is per weapon type, set on each weapon (data), so every weapon is built case by case. **Proposed** starting point: a pure family's weapon weights its stat most (e.g. a Hammer's Melee scaling is mostly Strength); a hybrid's weapon splits between its two stats, leaning to the stat that fits each type (like the Flail above).
- **Stat requirements to wield** (decided 2026-10-14): a weapon needs its stats to be used. Heavy weapons are also limited by carry capacity (the **Carry Weight** stat).
- **Skills are tied to weapon types again** (decided 2026-10-14, replaces the 2026-10-13 rule that Skills only need stats): a Melee, Ranged, Magic or Holy Skill needs a weapon of that type in hand; Neutral Skills need none (see the table above).

## Existing weapons, mapped
**Proposed** mapping of the prototype's weapons:

| Weapon | Types today (built) | New family | Notes |
|---|---|---|---|
| Round Shield | Melee | Strength: Shields | |
| War Hammer, Greatmaul | Melee | Strength: Hammers, Colossal Weapons | |
| Staff | Magic | Intelligence: Magic Scythes | Replaces Staffs in the family list (2026-10-14); the built Staff stays until a Magic Scythe is made |
| Wand, Catalyst | Magic | Intelligence: Wands, Catalysts | |
| Spear | Melee | Strength / Intelligence: Spears (Druid) | Moved from the Fencer (2026-10-14); gets Melee and Magic types and the Druid's stats |
| Sacred Mace | Melee and Holy | Spirit: Morning Stars (**Proposed**) | Becomes the first Morning Star, dropping Melee |
| Club | Melee | Strength / Intelligence: Clubs (Druid) | Would gain the Magic type |
| Fists | Melee | Neutral default (**Proposed**) | The Monk's version is Sacred Fists |
| Arming Sword | Melee | Strength / Precision: Swords (Gladiator, **Proposed**) | Would gain the Ranged type |
| Hunting Bow | Ranged | Precision: Bows | Bows joined the Fencer (2026-10-14) |

The scalings and weights of each are in [equipment-and-loot.md](../equipment-and-loot.md#weapon-types).

## Questions for every weapon
The user will give each weapon a unique description. To build one, these are the answers needed. The general ones apply to every weapon; each weapon below adds its own.

**General (for each weapon):**
1. What does it do that no other weapon does (its unique mechanic)?
2. One-handed or two-handed?
3. What are its light (RB), medium (LB) and heavy (RT) attacks? Any projectile, area or movement?
4. Its defense (LT): a parry (how long a window?) or a block?
5. Speed and reach: fast and short, slow and long, or something else?
6. Which weapon types does it have (Melee, Ranged, Magic, Holy), and what is each type's scaling?

### Strength (Barbarian, Blunt)
**Colossal Weapons** (decided, replaces Pole-Hammers)
- **Big damage** and **big reach**, paid for with **big Stamina costs**.
- **Slower startup and slower recovery** than any other family.
- **The highest hitstun and blockstun** of any family.
- Still open: one- or two-handed, the three attacks, the LT defense, guard breaking, hyperarmor on the heavy, and whether the whole length hits or only a sweet spot.

**Hammers** (decided)
- **One-handed**: the Barbarian's one-handed option (next to a shield or another one-handed weapon).
- **Smaller and faster than Colossal Weapons, but still hefty.**
- **Blunt, so every attack is a swing**: no thrusts or pokes, damage comes from swinging motions.
- Still open: the three attacks, the LT parry window, and knockdown or stun on the heavy.

**Shields** (decided)
- **A full weapon**: it can go in the main hand, with its own light, medium and heavy, and its gatling, like any other weapon. Its defense (LT) is a block.
- **Hefty, physical offense**: shield bash, shield throw, shield rush and the like.
- Still open: which of these is the light, medium and heavy, and how heavy shields drain Stamina on block.

### Intelligence (Wizard, Arcane)
**Magic Scythes** (decided 2026-10-14, replace Staffs). The details decided for Staffs carry over to the Magic Scythe until told otherwise (**Proposed**):
- **Two-handed**: the Wizard's two-handed weapon.
- **Light: a quick bolt** (ranged magic). **Medium: a magic long forward cut spell. Heavy: a long swipe attack** (melee). This inverts the order decided for Staffs (melee light, ranged heavy), 2026-10-14.
- **Below-average attack damage.** A Magic Scythe doesn't boost Skills: most Wizard Skills are spells, which scale only with stats (see [archetypes.md](archetypes.md#attacks-and-spells-decided)).
- Still open: the LT parry window. The light bolt gatlings through its melee hitbox, like every projectile attack (decided 2026-10-14).

**Wands** (decided)
- **One-handed**: the Wizard's one-handed weapon, so it can pair with another weapon or a Tome.
- **Light: melee. Medium: a hybrid of melee and ranged. Heavy: a strong ranged attack.**
- **Defense (LT): a parry.**
- **No special mechanics for now** (no extra Mana per hit or other unique effect).

**Catalysts** (decided)
- **One-handed and fully magical**: every attack (light, medium and heavy) is magic.
- **Slow to attack**, to balance having no melee.
- **Built** (2026-10-14): light Focus Pulse is a short bolt (9 / 2 / 14), medium Arcane Burst 14 / 4 / 18, heavy Mana Lance 22 / 2 / 28. Like bow arrows, its light bolt doesn't start a gatling; its melee hitbox does.
- Still open: what a catalyst looks like (orb, crystal, focus), and its LT defense.

### Precision (Fencer, Pierce)
**Crossbows** (decided)
- **One-handed, fast and linear.**
- **No reload**: it fires freely, one bolt per shot.
- **Light: a fast, short-range melee swipe in front of it. Medium: a fast shot. Heavy: a heavy shot.** Both shots are ranged and fire a single bolt.
- Still open: the LT defense, and whether bolts pierce through targets.

**Rapiers** (decided)
- **One-handed, fast, and scaling with Precision.**
- **An improved parry**: compared with other weapons it has fewer startup frames, more active frames and less recovery.
- **No riposte** and **no bonus for hitting right after a dodge.**
- Still open: the light, medium and heavy attacks.

**Bows** (decided 2026-10-14, replace Spears in the Fencer's list)
- The built Hunting Bow is the starting point: ranged, two-handed.
- **Proposed** (inferred 2026-10-15): **two-handed**, keeps the built Hunting Bow's three shots (Quick, Aimed, Power), each with its short bash as melee hitbox, and its small Dexterity scaling. **Defense (LT)**: a parry.

### Spirit (Cleric, Holy)
**Sceptres** (**Proposed**, inferred 2026-10-15)
- **One-handed Holy caster**: the Cleric's Wand. Types: **Holy** (Spirit 100, Precision 20).
- **Light: a short holy mace knock** (melee). **Medium: a flash of light in front of it** (short cone). **Heavy: a holy orb** (projectile, with its short melee hitbox).
- **Unique**: its hits build the **Super gauge faster** (e.g. +25%), so Clerics reach Supers sooner.
- **Defense (LT)**: a parry.

**Seals** (**Proposed**, inferred 2026-10-15)
- **One-handed holy sigil**, held up like Elden Ring's seals; the slow, fully holy caster (the Cleric's Catalyst). Types: **Holy** (Spirit 100, Precision 20).
- **Light: a quick spark** (short projectile). **Medium: a holy ward on the ground in front of it** (a short-lived area that hits anyone standing in it). **Heavy: a column of light** at mid range.
- **Unique**: the only weapon that places a lingering area with its own attacks.
- **Slow to attack**, like the Catalyst. **Defense (LT)**: a parry.

**Morning Stars** (**Proposed**, inferred 2026-10-15)
- **One-handed melee for the Cleric**, made to pair with a shield or a Sceptre. Types: **Holy** only, with its swings using the Holy scaling (Spirit 100, Strength 20), like the Staff's jab uses Magic.
- **Light: an overhead knock. Medium: a side swing. Heavy: a smite that bursts all around** (the built Sacred Mace's Smite).
- **The Sacred Mace becomes the first Morning Star.** Today it is Melee and Holy; as a pure Spirit weapon it would drop Melee (open: keep it as a Crusader weapon instead).
- **Defense (LT)**: a parry. Medium speed and reach, between a Hammer and a Wand.

### Hybrid weapons (decided 2026-10-15)
- **A hybrid family's weapons have both of their stats' types** and **scale with both stats**. Each stat brings its type: **Strength → Melee, Precision → Ranged, Intelligence → Magic, Spirit → Holy**.
- **Proposed** weights: each type weights its own stat 100 and the other stat 40 (e.g. an Axe: Melee Str 100, Prec 40; Ranged Prec 100, Str 40). Two-handed hybrids get +20% on both, as usual.
- Each attack says which type it uses (melee swings on the first type, shots or spells on the second), and both types open their Skills (an Axe can use Melee and Ranged Skills).

### Strength / Precision (Gladiator, Slash)
**Axes** (**Proposed**, inferred 2026-10-15)
- **One-handed, made to dual wield**: fast, wide slashes. Types: **Melee and Ranged**.
- **Light: a quick slash. Medium: a wide horizontal slash** (hits two targets side by side). **Heavy: a throw**: the axe flies straight ahead and **comes back** on its own (projectile, Ranged scaling, with its short melee hitbox on the throw).
- **Unique**: while thrown, that hand is empty until the axe returns (its next attack waits).
- **Bleed**: parked under "Later" until status effects exist. **Defense (LT)**: a parry.

**Halberds** (**Proposed**, inferred 2026-10-15)
- **Two-handed polearm**: the Gladiator's reach weapon. Types: **Melee and Ranged**.
- **Light: a long thrust. Medium: a wide sweeping slash** (hits all in a wide arc). **Heavy: a lunging thrust that releases a short air slash** (Ranged scaling, travels a little past the blade).
- **Different from a Spear** (Druid): no spells, a wider arc and a hook-and-slash style. **Different from a Colossal Weapon**: long reach with medium speed, not the slowest and hardest hitting.
- **Defense (LT)**: a parry.

### Strength / Spirit (Crusader, Fire)
**Flails** (**Proposed**, inferred 2026-10-15)
- **One-handed ball on a chain.** Types: **Melee and Holy**, like the Flail example above (Melee Str 100, Spirit 40; Holy Spirit 100, Str 40).
- **Light: a quick swing. Medium: an overhead swing that comes down past a shield**. **Heavy: a spin** that hits all around and keeps the momentum (holding it spins longer for Stamina).
- **Unique**: its medium **ignores blocks** (it goes over a shield), but it can still be parried.
- **Fire**: the heavy's spin leaves a burst of holy fire (Holy scaling). **Defense (LT)**: a parry.

**Holy Shields** (magical in nature, decided)
- **Proposed** (inferred 2026-10-15): **one-handed shield**, Types: **Melee and Holy**. Its block is a shield block like the Round Shield.
- **Light: a shield bash** (melee). **Medium: a flash of light from the shield's face** (short cone, Holy). **Heavy: a gout of holy fire** spewed forward (short-range projectile stream, Holy).
- **Unique**: a **blocked hit builds the Super gauge** (Spirit's role), so turtling pays the Crusader back.

### Strength / Intelligence (Druid, Nature)
**Clubs** (**Proposed**, inferred 2026-10-15)
- **One-handed**, keeps today's Club moveset (light, medium, heavy swings). Types: **Melee and Magic** (adds Magic to the built Club).
- **Nature**: the heavy's impact makes **roots burst from the ground** in front of it (a small area, Magic scaling) after the swing.
- **Defense (LT)**: a parry.

**Spears** (decided, moved here from the Fencer on 2026-10-14)
- **Druid stats**: they scale with the Druid's Strength / Intelligence and are a Nature weapon (decided 2026-10-14, replacing the Precision scaling decided while Spears were a Fencer weapon).
- **Melee and Magic types**: a Spear has both weapon types, each with its own scaling, so it can use **melee attacks and spells** (Melee and Magic Skills).
- **Two-handed**: they can't be used one-handed, and **can't be used with a shield** or a second weapon.
- **Medium: a spear swipe.** Slower than the other attacks, but good for clearing groups (area of effect).
- **Proposed** (inferred 2026-10-15): **light: a quick thrust; heavy: a long thrust that ends in a burst of thorns** at its tip (Magic). Keep the prototype's thrust frame data. **Defense (LT)**: a parry. Weights: Melee Str 100, Int 40; Magic Int 100, Str 40.

### Intelligence / Precision (Assassin, Ice)
**Crystal Knives** (**Proposed**, inferred 2026-10-15)
- **One-handed, made to dual wield**: the fastest weapon, with low damage. Types: **Magic and Ranged**.
- **Light: a quick stab. Medium: a thrown ice shard** (fast, short range). **Heavy: a fan of three shards**.
- **Unique**: the stabs use the Ranged scaling (Precision), the shards the Magic one. **Chill / slow** on hit is parked under "Later" until status effects exist.
- **Defense (LT)**: a parry with a short window and fast recovery.

**Spellblades** (**Proposed**, inferred 2026-10-15)
- **One-handed sword that casts.** Types: **Magic and Ranged**.
- **Light: a quick slash. Medium: a thrust. Heavy: a slash that fires an ice blade wave** (projectile, Magic scaling).
- **No Mana per hit and no mode switch**: the heavy's wave is its spell.
- **Defense (LT)**: a parry.

### Intelligence / Spirit (Scholar, Sacred)
**Tomes** (**Proposed**, inferred 2026-10-15)
- **One-handed, held in the off hand or the main hand.** Types: **Magic and Holy**.
- **Light: a page flick** (short melee). **Medium: a short arcane bolt** (Magic). **Heavy: a sacred glyph that bursts around the user** (Holy).
- **Unique**: it **empowers Skills**: a Tome's scalings count for Magic and Holy spells cast with the other hand's weapon too (via dual wielding), so it's the best off hand for casters.
- **Defense (LT)**: a parry.

**Scrolls** (**Proposed**, inferred 2026-10-15)
- **One-handed, a strong spell on a slow weapon.** Types: **Magic and Holy**.
- **Light: a scroll swat** (melee). **Medium: a mid-range sacred burst**. **Heavy: a long, slow-starting beam** (multi-hit projectile).
- **Different from a Tome**: the Scroll hits hard on its own but is slow; the Tome is weak but boosts spells.
- **Defense (LT)**: a parry.

### Precision / Spirit (Monk, Lightning)
**Sacred Fists** (decided 2026-10-14, replace Fist Weapons)
- **Proposed** (inferred 2026-10-15): **wraps or gauntlets on both hands**, built on today's Fists moveset (light jab, medium hook, heavy). Types: **Ranged and Holy**, so their punches use the Ranged scaling (Precision) like the Staff's jab uses Magic. They can't use Melee Skills.
- **Lightning**: the heavy releases a **short lightning burst** in front of it (Holy).
- **Bare Fists stay a Neutral default** (see below), not a Monk weapon.
- **Defense (LT)**: a parry.

**Quarterstaffs** (decided 2026-10-14, replace Whips / Chains, which are dropped)
- **Proposed** (inferred 2026-10-15): **two-handed and fast**, fluid strikes from both ends. Types: **Ranged and Holy**.
- **Light: a quick end strike. Medium: a spinning sweep** (all around). **Heavy: a vault strike** that moves forward and hits with a lightning crack.
- **Different from a Magic Scythe** (Wizard): fast and close, no bolts, built for long gatlings.
- **Defense (LT)**: a parry.

### Not in the diagram yet
**Fists (default weapon)** (**Proposed**, inferred 2026-10-15)
- **Neutral**: a stand-in for any character without a weapon, kept as built (Melee, Strength scaling). The Monk's version is Sacred Fists.

**Arming Sword** (**Proposed**, inferred 2026-10-15)
- **Gladiator (Slash)**: swords join the Strength / Precision family as a third weapon. Types: **Melee and Ranged** (Ranged only for scaling and Skills; all its attacks stay melee). One-handed, pairs with a shield.
