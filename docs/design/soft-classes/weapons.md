# Weapons

> **Step 4b (2026-11-27): one weapon, no off hand, no dual wielding.** The dual wield average, the off hand discount and the Shield, Seal, Catalyst and Buckler families below are retired; the Hammer, Axe, Flail and Club come with a shield attached (see [equipment-and-loot.md](../equipment-and-loot.md)).

Part of the [Soft Class System](README.md). Every weapon **belongs to one stat or one hybrid** (its family and design identity) and has one or more **weapon types** (Melee, Ranged, Magic, Holy) and **one stat scaling** that converts into the wielder's **Power** (decided 2026-10-16).

## Damage and scaling (decided and built 2026-10-14)
> Replaces the per-move damage numbers. Built in `CombatSim.hit_damage_milli`; every knob is data (see "Built" at the end of this section).

- **Every weapon has a base damage**, and **every spell has its own base damage**.
- **Attacks** (a weapon's light, medium and heavy, and Melee and Ranged Skills) take the **weapon's damage** as their base.
  - **Each attack sets what percent of its weapon's damage it deals** (a variable on the attack). **Defaults: light 60%, medium 100%, heavy 150%**, scaled by the attack's commitment since 2026-10-21: a slower attack deals a higher percent (see [weapon-attack-design.md](../weapon-attack-design.md)). An attack Skill sets its own percent too (e.g. Lunge 120%, **Proposed**).
- **Spells** (Magic and Holy Skills) ignore the weapon's damage and use their **own base damage**. The weapon is the catalyst: only its scaling counts.
- **Scaling is a percent increase** on that base: each weapon has **one scaling** (stat weights), whatever its types, and it turns into **Power**. A Strength scaling of 2 with 20 Strength gives **+40%** to every attack and Skill used with that weapon. Same for Intelligence, Dexterity and Spirit.
  - **Proposed**: diminishing returns still apply, so 20 Strength counts as 24 and gives +48%.
- **How this keeps casters and fighters apart**: a caster weapon has a **low base damage** (a Wand: 5) and its spells have **high base damages** (e.g. 40). With +40% scaling, the Wand's medium deals 7 and a 40 spell deals 56. Melee and Ranged weapons have **higher base damages**, and since their Skills are mostly attacks, those Skills inherit it. Holy weapons and Spirit work like Magic and Intelligence.
- **Strength's flat bonus is added to the weapon's base damage** (decided 2026-10-14), so it grows with the attack's percent and the scaling like the rest of the base (a light gets 60% of it, a heavy 150%). It goes only on **Melee weapons** (decided 2026-10-16): the melee hits of their attacks and of the Melee Skills they power. Nothing else gets it: not other weapons' swings (a staff jab, a rapier thrust), Ranged Skills, spells or Neutral Skills.
- **Formula**: `attack = (weapon damage + Strength bonus on melee hits) × attack percent × (1 + scaling)`, `spell = spell damage × (1 + scaling)`, then armor. The scaling is the character's **Power** (below) for every attack and typed Skill.
- **Power** (decided 2026-10-16): a stat on the character, **the scaling bonus of everything it deals**: the weapons' light, medium and heavy attacks and every typed Skill (Melee, Ranged, Magic, Holy). The user: "damage is calculated by base damage of what you are doing times the power". Both hands count, **whatever their types**: a War Hammer and a Hand Crossbow both feed a Ranged Skill's scaling, even though only the crossbow is Ranged. A Skill still only needs one hand of its type to be used.
  - Each hand brings its weapon's scaling bonus, **every stat it scales with counted**: a Flail with Strength 60 and Spirit 60, wielded with 20 Strength and 10 Spirit, gives 20 × 60 + 10 × 60 (after diminishing returns). The hands combine with the stat-weighted average below.
  - Melee and Ranged Skills still take their **base** from the held weapons of their type (both hands' bases averaged the same way when both are of its type), then multiply it by `1 + Power`. Spells: `spell damage × (1 + Power)`.
  - A weapon's own moves (light, medium, heavy): that weapon's base × the attack's percent × `1 + Power` (since 2026-10-16, second entry). Neutral Skills keep their own scaling.
  - Built: `StatRules.power`, `CombatSim.power`; shown in the Training Room's Character tab and each preset's summary.
- **Dual wielding: a stat-weighted average** (decided 2026-10-14, applied to Power since 2026-10-16). The two hands combine as `(SC1 × S1 + SC2 × S2) / (S1 + S2)`:
  - **SC** is that hand's scaling bonus (for an attack Skill's base: that hand's base damage).
  - **S** is the wielder's points in the stats that hand's weapon scales with, added together for a weapon with two stats (a Flail with 20 Spirit and 10 Strength: S = 30).
  - So a hand you have few points for counts less, and dual wielding isn't punished for an off hand you're not fully attuned to. Two weapons scaling with the same stat give a plain average (a Wand at +43% and a Catalyst at +57%: +50%).
  - **Proposed**: with 0 points in both, the two hands average equally (nothing divides by zero).
  - Dual wielding never scales above the better hand (the user is fine with it: a hybrid build can take a weapon from one of its parent stats to lean into the play style it prefers). The off hand brings its moves and its type, not extra damage.
  - **The formula stays open to tinker with**: it lives in one place (`StatRules.combine_hands`), with a dual wielding damage bonus at 0% for now (`StatRules.dual_wield_bonus_percent`; see the parked bonus in [decisions.md](../../decisions.md#later)).
- **Two-handed weapons keep +20% to all their scalings** (see below).
- **Weapons have stat requirements to wield** (decided 2026-10-14): you can't use a weapon you have no stats for. _Replaces the earlier Proposed "no stat requirement to wield"._ **Built 2026-10-16** (`WeaponData.requirement`, the same number in each stat its scaling uses; enforced on the Characters screen, not in the sim). **Proposed** numbers: one-handed 10, two-handed 15, weight 10 or more 25; Fists none.
- **Neutral Skills** keep their own damage and their own scaling (Strength's flat bonus doesn't apply to them, decided 2026-10-16).
- **Built** (2026-10-14):
  - `WeaponData.damage` is the weapon's base damage. **Proposed** starting values: each weapon's old medium damage (Fists, Club 12; War Hammer 14; Greatmaul 18; Spear, Sacred Mace 11; Hunting Bow 10; Round Shield, Staff, Wand, Catalyst 9), so lights and heavies kept their old numbers.
  - `ActionData.damage_percent` is an attack's percent of its weapon's damage: the weapon's own moves and Melee and Ranged Skills (parries and guards: 0). Attacks round the weapon part to whole points at 0 stats (`WeaponData.attack_damage`). Spells and Neutral Skills keep `ActionData.damage`. **Proposed** Skill percents were set so each Skill hits as hard as before with the weapon it was made for: Fists (12) for Melee Skills, the Greatmaul (18) for the Barbarian's second set, the Hunting Bow (10) for Ranged Skills. With a bigger weapon they now hit harder (a Lunge: 12 with Fists, 18 with the Greatmaul).
  - `StatRules.two_handed_scaling_percent` (120) and `StatRules.dual_wield_bonus_percent` (0).
  - **Proposed** retune so fight length stays where it was (AI vs AI, `tools/balance_sim.gd`): the Wand and Catalyst no longer add up, so both go to Magic Int 100, Dex 20 (was Int 60 / Int 80, Dex 10), and the Staff stays the best caster at +20%; Strength's flat bonus goes from 0.15 to **0.125** per point, since it's now multiplied by the attack percent and scaling.

## Weapon types (decided 2026-10-14)
- **Four weapon types**: **Melee, Ranged, Magic, Holy**. They are the mechanical damage categories. The 10 elements (Blunt, Fire, Ice, ...) are **not a mechanic and no longer belong to an archetype** (2026-10-15): they're the look of individual Skills (see [damage-types.md](damage-types.md)).
- **A weapon has one or more types.** A throwing axe can be **Melee and Ranged**; a flail can be **Melee and Holy**.
- **A weapon has one scaling, not one per type** (decided 2026-10-16; replaces "each type has its own scaling" from 2026-10-14). All of it converts into Power, which scales every attack and Skill. Types only decide which Skills the weapon unlocks. Example, a **Flail** (Melee and Holy, a Strength / Spirit hybrid): scaling 60 × Strength + 60 × Spirit, so 20 Strength and 10 Spirit give 20 × 60 + 10 × 60 (after diminishing returns).
- **Melee and Ranged** Skills are **attacks** (they use the weapon's damage); **Magic and Holy** Skills are **spells**, like staves and seals in Elden Ring: their own base damage, never the weapon's. Both scale with Power.
- **Skills** have the same four types plus **Neutral** (see [archetypes.md](archetypes.md#skill-types-decided-2026-10-14)):

| Skill type | Kind | Needs in hand | Damage from |
|---|---|---|---|
| **Melee** | Attack | A Melee weapon | That weapon's damage, × (1 + Power) |
| **Ranged** | Attack | A Ranged weapon | That weapon's damage, × (1 + Power) |
| **Magic** | Spell | A Magic weapon | The Skill's own base, × (1 + Power) |
| **Holy** | Spell | A Holy weapon | The Skill's own base, × (1 + Power) |
| **Neutral** | Either | Nothing | The Skill's own base and its own stat scaling (e.g. a shout or a stomp scaling with Strength only) |

- **Strength's flat melee bonus** (see [stats.md](stats.md)) joins the base damage of the melee hits of Melee weapons only (not other weapons, spells or Neutral Skills).
- **Built** (2026-10-16): `WeaponData` has one `scaling` (`StatScaling`) and the type flags `melee`, `ranged`, `magic` and `holy`. It also has a `weight` (see [equipment-and-loot.md](../equipment-and-loot.md)). Skills need a held weapon of their type (`ActionData.required_class`); Neutral Skills scale with their own `own_scaling` (none means no scaling).

### Basic attacks (decided 2026-10-14)
- A weapon's own attacks (light, medium, heavy) **always start from the weapon's base damage** (each at its own percent, see "Damage and scaling" above).
- **Each attack can say which type it is** (`ActionData.scaling_type`, e.g. a staff's melee light is Magic); left empty, it's the weapon's first type. It doesn't change the damage: every attack scales with Power.
- **A weapon's types are what it has, not what its attacks look like.** A staff is **Magic only**, even though its light is a melee swing, so it **can't use Melee Skills**. Its swing gets no Strength flat bonus either, since that goes only to Melee weapons (decided 2026-10-16).

### Two-handed weapons (decided 2026-10-14)
- A two-handed weapon gets **+20% to its scaling** (a variable) and **+20% base damage** (decided 2026-10-15, not built yet). Built as `StatRules.two_handed_scaling_percent`. It gives up the flexibility of a second weapon or a shield for raw power.
- Example: a two-handed weapon with scaling 5 × Strength scales as 6 × Strength.

### Dual wielding (decided 2026-10-14)
- A Skill uses **both hands when both hold a weapon of its type**.
- How the two hands combine: a **stat-weighted average** (see "Damage and scaling" above).
- If only one hand holds a weapon of the Skill's type, the Skill uses that hand alone.
- **Replaced** (2026-10-14): both hands combine as a **stat-weighted average**, not a sum (see "Damage and scaling" above). Built.
- **Later**: dual wielding may get its own advantage, e.g. **+20% damage** when a weapon is dual wielded (see [decisions.md](../../decisions.md#later)).

Unchanged from today: each weapon is one- or two-handed by nature, has 3 attacks (RB, LB, RT) and 1 defense (LT: a parry, or a block for shields and Seals), and there are 2 weapon sets (see [equipment-and-loot.md](../equipment-and-loot.md)).

## Weapon families

| Stat(s) | Archetype | Weapons |
|---|---|---|
| Strength | Barbarian | Colossal Weapons, Hammers, Shields |
| Intelligence | Wizard | Staves, Wands, Catalysts |
| Dexterity | Ranger | Bucklers (off hand), Throwing Weapons, Bows |
| Spirit | Cleric | Sceptres, Seals, Ceremonial Whips |
| Strength / Dexterity | Gladiator | Axes, Halberds |
| Strength / Spirit | Crusader | Flails, Morning Stars |
| Strength / Intelligence | Druid | Clubs, Spears |
| Intelligence / Dexterity | Assassin | Spellblades, Ritual Daggers |
| Intelligence / Spirit | Scholar | Tomes, Scrolls |
| Dexterity / Spirit | Monk | Spirit Fists, Scythes |

The diagram calls the pure stats' lists **"common weapons"**: they're the usual picks, not the only ones. **Fists** are the unarmed weapon (no weapon in either hand), outside the families. **Swords exist only as Spellblades** (decided 2026-10-15: the Arming Sword is deleted).

## What a weapon is (decided 2026-10-15)
A weapon is **only** these four things, plus its weight (decided 2026-10-14, for the Carry Weight stat). **No unique effects**: no boosts to spells or Skills, no extra Super gauge or Mana, no special rules.

1. **Categories (types)**: Melee, Ranged, Magic, Holy. One or more.
2. **Base damage**: what attack damage is calculated from (see "Damage and scaling" above). **Melee 20, Ranged 15, Holy 10, Magic 5; hybrids average their two; two-handed +20%** (see below).
3. **Scaling**: how much the wielder's stats multiply the base damage of its attacks and the spells cast with it.
4. **A move set**: light (RB), medium (LB), heavy (RT) and defense (LT). **Every weapon of a family has the same move set**, including frame data, reach, pushback and movement. Two Axes differ only in base damage, scaling and weight.

### Base damage (decided 2026-10-15)
- **By category**: **Melee 20, Ranged 15, Holy 10, Magic 5.**
- **Hybrids** take the **average** of their two categories.
- **Two-handed** weapons get **+20% base damage** (on top of their +20% scaling).

| Categories | One-handed | Two-handed |
|---|---|---|
| Melee | 20 | 24 |
| Melee and Ranged | 17.5 | 21 |
| Ranged | 15 | 18 |
| Melee and Holy | 15 | 18 |
| Melee and Magic | 12.5 | 15 |
| Ranged and Holy | 12.5 | 15 |
| Holy | 10 | 12 |
| Ranged and Magic | 10 | 12 |
| Magic and Holy | 7.5 | 9 |
| Magic | 5 | 6 |

Every weapon of a family has the same base damage (it follows from its categories and hands). **Strength adds to the base damage of physical hits** (its flat melee bonus, decided 2026-10-14 and built), so Strength users hit harder by nature. Today's built weapons keep their old numbers until they're retuned (e.g. Fists, Club 12; Wand 9).

### Scaling (**Proposed** weights)
- **Pure weapons**: each category weights its stat 100 and a secondary stat 20 (as built, e.g. Wand Magic: Int 100, Dex 20).
- **Hybrids are real hybrids** (decided 2026-10-15): they have **both** of their stats' categories (**Strength → Melee, Dexterity → Ranged, Intelligence → Magic, Spirit → Holy**), and **every category scales with both stats equally**: 60 and 60 (e.g. an Axe: Melee Str 60, Dex 60; Ranged Str 60, Dex 60). So a hybrid needs both stats, and 20 points in each scale it like 40 points in a pure weapon's stat.
- A weapon's attacks use the category that fits them (a swing Melee, a shot Ranged, a spell Magic or Holy), and each category opens its Skills (an Axe can use Melee and Ranged Skills).
- Two-handed weapons get +20% on all their scalings, as usual.
- **Stat requirements to wield** (decided 2026-10-14): a weapon needs its stats to be used; heavy weapons are also limited by **Carry Weight**.
- **Skills are tied to weapon types** (decided 2026-10-14): a Melee, Ranged, Magic or Holy Skill needs a weapon of that type in hand; Neutral Skills need none.

## Existing weapons, mapped
**Proposed** mapping of the prototype's weapons:

| Weapon | Types today (built) | New family | Notes |
|---|---|---|---|
| Fists | Melee | The unarmed weapon | Outside the families (decided 2026-10-15) |
| Round Shield | Melee | Strength: Shields | |
| War Hammer, Greatmaul | Melee | Strength: Hammers, Colossal Weapons | |
| Staff | Magic | Intelligence: Staves | Its built moves (jab, sweep, bolt) predate the Staves move set below |
| Wand, Catalyst | Magic | Intelligence: Wands, Catalysts | |
| Hunting Bow | Ranged | Dexterity: Bows | |
| Spear | Melee | Strength / Intelligence: Spears (Druid) | Would gain the Magic type |
| Club | Melee | Strength / Intelligence: Clubs (Druid) | Would gain the Magic type |
| Sacred Mace | Melee and Holy | Strength / Spirit: Flails (Crusader) | One-handed Melee and Holy, like a Flail |

The built scalings and weights of each are in [equipment-and-loot.md](../equipment-and-loot.md#weapon-types).

## The families
Each entry gives the four things a weapon is. Items not marked otherwise were decided by the user; **Proposed** items were inferred by Claude (2026-10-15).

### Strength (Barbarian)
**Colossal Weapons**
- **Types**: Melee. **Two-handed** (**Proposed**). **Base damage**: 24, like every two-handed Melee weapon. Their big damage comes from **higher scaling** than other Melee weapons (decided 2026-10-15) and from Strength's flat bonus.
- **Move set**: **big reach, big Stamina costs, slower startup and recovery than any other family, the highest hitstun and blockstun.** **Proposed**: light an overhead slam, medium a wide horizontal swing, heavy a charged slam; LT a parry with a short window.

**Hammers**
- **Types**: Melee. **One-handed**: the Barbarian's one-handed option. **Base damage**: 20.
- **Move set**: **smaller and faster than Colossal Weapons, but still hefty; every attack is a swing** (blunt). **Proposed**: light a short knock, medium a side swing, heavy an overhead crush; LT a parry.

**Shields** (Strength only, decided 2026-10-15: Holy Shields are removed)
- **Types**: Melee. **One-handed**, main or off hand. **Base damage**: 20.
- **Move set**: **a full weapon with its own gatling; LT is a block. Hefty physical offense**: **Proposed** light a shield bash, medium a shield rush (moves forward), heavy a shield throw (projectile with its melee hitbox).

### Intelligence (Wizard)
**Staves** (back with the Wizard, decided 2026-10-15; they keep the move set decided for the Wizard's two-handed weapon)
- **Types**: Magic. **Two-handed**. **Base damage**: 6.
- **Move set**: **light a quick bolt, medium a magic long forward cut spell, heavy a long swipe** (melee). **Proposed**: LT a parry.

**Wands**
- **Types**: Magic. **One-handed**. **Base damage**: 5.
- **Move set**: **light melee, medium a hybrid of melee and ranged, heavy a strong ranged attack; LT a parry.**

**Catalysts**
- **Types**: Magic. **One-handed**. **Base damage**: 5.
- **Move set**: **every attack is magic, slow to attack.** Built: light Focus Pulse (a short bolt), medium Arcane Burst (all around), heavy Mana Lance. LT the **magic parry** (decided 2026-10-21, see [combat.md](../combat.md#defense-parry-and-block-lt)).

### Dexterity (Ranger)
**Crossbows** _(removed 2026-10-26, combat rework stage 4: the Ranger's off hand is now a Buckler, see combat-rework.md; the text below is history)_
- **Types**: Ranged. **One-handed**. **Base damage**: 15.
- **Move set**: **fast and linear, no reload. Light a fast short-range melee swipe, medium a fast shot, heavy a heavy shot**, each firing a single bolt. **Proposed**: LT a parry; bolts don't pierce.
- **Built**: Wasp Hand Crossbow (2026-10-15, the Ranger preset; builds the move set: Stock Swipe, Snap Bolt, Heavy Bolt, Crossbow Parry in `data/weapons/wasp_crossbow/`).

**Throwing Weapons** (replaced the Rapiers, decided 2026-10-21: the user, "since all the attacks of the fencer are now ranged", renamed the Fencer the Ranger and swapped its blade for throwing weapons)
- **Types**: Ranged. **One-handed**. **Base damage**: 15.
- **Family** (decided 2026-10-21, the user: "throwing knifes, chakrams, shurikens and kunais. Since gladiators already throw halberds and axes"): **throwing knives, chakrams, shurikens and kunai**; no throwing axes or javelins (the Gladiator's Axes and Halberds are thrown already).
- **Move set** (**Proposed**): **quick throws, shorter-flying than bows and crossbows**, every throw one projectile (one hit) with a melee hitbox at the button's range and no step-in; LT the **improved parry** 1 / 11 / 7 (decided 2026-10-21, see [combat.md](../combat.md#defense-parry-and-block-lt)). Unlike other families, **each kind has its own move set** (Claude's call, 2026-10-21, so the four throw differently):
  - **Throwing knives**: the all-rounder. Light a flicked knife, medium two knives thrown side by side (one wide hit, changed from a fan of blades 2026-10-22), heavy a spinning hurl that knocks back.
  - **Shurikens**: the fastest and lightest. Small, quick stars (light SF 5), a big shuriken for the heavy.
  - **Chakrams**: slow and wide. Rings with the widest projectiles (radius 14 / 22 / 30), 3 active frames, the most damage and knockback, short flights.
  - **Kunai**: a stab and a chain. The light is a melee stab that steps in, the medium a long fast throw, the heavy a chained kunai that **pulls the target in**.
- **Shuriken, Chakram and Kunai removed 2026-10-28** (Ricardo: delete them); only the Kestrel Throwing Knives remain. Their notes below are history.
- **Built** (2026-10-21): **Kestrel Throwing Knives** (the Ranger preset; Flick Knife, Twin Knives, Spinning Hurl, Improved Parry in `data/weapons/kestrel_knives/`), **Ironleaf Shuriken** (Flick Star, Star Volley, Great Shuriken; weight 2), **Moonring Chakram** (Ring Toss, Wide Arc, Reaping Ring; weight 4), **Nightfang Kunai** (Kunai Stab, Kunai Throw, Chain Kunai; weight 3).

**Bows**
- **Types**: Ranged. **Two-handed**. **Base damage**: 18.
- **Move set** (**Proposed**): the built Hunting Bow's three shots (Quick, Aimed, Power), each with a short bash as its melee hitbox; LT a parry.
- **Built**: Galewing Recurve (2026-10-15, the Ranger preset; base damage 18, the Hunting Bow's moves).

### Spirit (Cleric)
**Sceptres** (two-handed, decided 2026-10-15)
- **Types**: Holy. **Two-handed**. **Base damage**: 12.
- **Move set** (**Proposed**): light a sceptre knock (melee), medium a flash of light in a short cone, heavy a holy orb (projectile); LT a parry.
- Built: **Sceptre of the Last Rite** (2026-10-15, Cleric preset; Holy: Spirit 100, weight 5): Sceptre Knock, Flash of Grace (a wide short hitbox for the cone), Holy Orb, Sceptre Parry.

**Seals** (one-handed, the heavy Holy scaling one, decided 2026-10-15)
- **Types**: Holy. **One-handed**. **Base damage**: 10; **the highest Holy scaling** of the Cleric's weapons.
- **Move set** (**Proposed**): every attack is a spell, slow like the Catalyst: light a quick spark, medium a burst of light around the user, heavy a column of light at mid range; LT the **holy block** (decided 2026-10-21, see [combat.md](../combat.md#defense-parry-and-block-lt)).
- Built: **Sunward Seal** (2026-10-15, Cleric preset; Holy: Spirit 120, weight 1): Sacred Spark, Radiant Burst, Column of Light (90 px ahead), Holy Block (and its Holy Counter).

**Ceremonial Whips** (one-handed, the attack-oriented one, decided 2026-10-15)
- **Types**: Holy. **One-handed**. **Base damage**: 10, with **the lowest Holy scaling** of the Cleric's weapons.
- **Move set** (**Proposed**): long-reach lashes: light a quick crack, medium a wide sweeping lash, heavy an overhead lash with the longest reach; LT a parry.
- Built: **Penitent's Lash** (2026-10-15, Cleric preset; Holy: Spirit 80, weight 2): Lash Crack (reach 72), Sweeping Lash, Overhead Lash (reach 112), Lash Parry.

### Strength / Dexterity (Gladiator)

**Axes**
- **Types**: Melee and Ranged. **One-handed**. **Base damage**: 17.5.
- **Move set** (**Proposed**): light a quick slash, medium a wide slash, heavy a **throw** that flies straight and comes back (Ranged, with its melee hitbox); LT a parry.
- **Built**: Bloodsand Axe (2026-10-15, the Gladiator preset; base damage 18, weight 5): Hatchet Slash, Wide Cleave, Axe Throw (flies straight out; the return needs new code), Axe Parry. See [equipment-and-loot.md](../equipment-and-loot.md#bloodsand-axe-axes-melee-and-ranged-one-handed).

**Halberds** (throwable, decided 2026-10-15)
- **Types**: Melee and Ranged. **Two-handed**. **Base damage**: 21.
- **Move set**: **Proposed** light a long thrust, medium a wide sweeping slash; **heavy a throw** (decided: it mixes melee and ranged), the halberd flying straight ahead (Ranged, with its melee hitbox); LT a parry.
- **Built**: Colosseum Halberd (2026-10-15, the Gladiator preset; base damage 21, weight 10): Halberd Thrust, Sweeping Cut, Halberd Hurl, Halberd Parry. See [equipment-and-loot.md](../equipment-and-loot.md#colosseum-halberd-halberds-melee-and-ranged-two-handed).

### Strength / Spirit (Crusader)
**Flails** (one-handed, decided 2026-10-15)
- **Types**: Melee and Holy. **One-handed**. **Base damage**: 15.
- **Move set**: **its attacks don't go over blocks** (decided 2026-10-15). **Proposed**: light a quick swing, medium an overhead swing, heavy a spin that hits all around and ends in a burst of holy fire (Holy); LT a parry.
- **Built**: Sacred Mace (the family's move set), **Censer Flail** (2026-10-15, the Crusader preset: base damage 15, Melee and Holy Str 60 / Spirit 60, weight 5, reuses the Sacred Mace's moves).

**Morning Stars** (two-handed, moved from the Cleric, decided 2026-10-15)
- **Types**: Melee and Holy. **Two-handed**. **Base damage**: 18.
- **Move set** (**Proposed**): light an overhead knock, medium a wide side swing, heavy a smite that bursts all around (like the Sacred Mace's Smite); LT a parry.
- **Built**: **Dawnbreaker** (2026-10-15, the Crusader preset: base damage 18, Melee and Holy Str 60 / Spirit 60, weight 10). It built the family's move set in `data/weapons/dawnbreaker/`: Star Knock 10 / 4 / 15, Star Sweep 14 / 5 / 20, Dawn Smite 26 / 6 / 32 (all around, radius 72), Star Parry 3 / 9 / 8 (**Proposed**).

### Strength / Intelligence (Druid)
**Clubs**
- **Types**: Melee and Magic. **One-handed**. **Base damage**: 12.5.
- **Move set** (**Proposed**): today's Club swings for the light and medium; heavy a swing whose impact makes roots burst from the ground in front of it (Magic); LT a parry.
- **Built**: **Thornroot Cudgel** (2026-10-15, the Druid preset): Melee and Magic, base damage 13, Str 60 / Int 60 on both types, weight 5, on the Club's move set.

**Spears**
- **Types**: Melee and Magic. **Two-handed**, no shield or second weapon. **Base damage**: 15.
- **Move set**: **medium a spear swipe**, slower but good against groups. **Proposed**: light a quick thrust, heavy a long thrust ending in a burst of thorns at its tip (Magic); LT a parry.
- **Built**: **Elderthorn Spear** (2026-10-15, the Druid preset): Melee and Magic, two-handed, base damage 15, Str 60 / Int 60 on both types, weight 6, on the Spear's move set.

### Intelligence / Dexterity (Assassin)
A **magic assassin** (decided 2026-10-15): magic and cunning to kill their targets, with blades that cast magic.

**Spellblades** (two-handed, decided 2026-10-15; the only swords in the game)
- **Types**: Magic and Ranged. **Two-handed**. **Base damage**: 12.
- **Move set** (**Proposed**): light a quick slash, medium a thrust, heavy a slash that fires a blade wave of magic; LT a parry.
- Built: Gloamfrost Spellblade (2026-10-15, the Assassin preset; builds the family's move set).

**Ritual Daggers** (one-handed, decided 2026-10-15; replace Crystal Knives)
- **Types**: Magic and Ranged. **One-handed**. **Base damage**: 10.
- **Move set** (**Proposed**): the fastest weapon. Light a quick stab, medium a thrown magic dagger, heavy a stab that bursts with a spell at the target; LT a parry with a short window and fast recovery.
- Built: Rimeblood Kris (2026-10-15, the Assassin preset; builds the family's move set).

### Intelligence / Spirit (Scholar)

**Tomes** (the Scholar's two-handed weapon, decided 2026-10-15)
- **Types**: Magic and Holy. **Two-handed**. **Base damage**: 9.
- **Move set** (**Proposed**): light a page flick (short melee), medium a short arcane bolt (Magic), heavy a sacred glyph that bursts around the user (Holy); LT a parry.
- Built: **Codex of Ages** (2026-10-15, the Scholar preset's set 2; builds the Tomes' move set: Glyph Flick (was Page Flick), Footnote Bolt, Sacred Glyph, Codex Parry).

**Scrolls** (the Scholar's one-handed weapon, decided 2026-10-15)
- **Types**: Magic and Holy. **One-handed**. **Base damage**: 7.5.
- **Move set** (**Proposed**): light a scroll swat, medium a mid-range sacred burst, heavy a long, slow-starting beam (multi-hit projectile); LT a parry.
- Built: **Litany Scroll** (2026-10-15, base damage 8, the Scholar preset's set 1, one in each hand; builds the Scrolls' move set: Psalm Spark (was Scroll Swat), Verse Burst, Illuminated Ray, Scroll Parry).

### Dexterity / Spirit (Monk)
**Spirit Fists** (decided 2026-10-15, replace Fist Weapons)
- **Types**: Ranged and Holy. **One-handed**. **Base damage**: 12.5.
- **Move set**: **shoots waves of light as projectiles** (decided). **Proposed**: light a jab, medium a hook, heavy a palm strike that releases a wave of light (each projectile with its melee hitbox); LT a parry.
- **Built** (2026-10-15): **Dawnfist Wraps** (the Monk preset's set 1, one in each hand): base damage 13, Ranged and Holy Dex 60 / Spirit 60, weight 2. Its move set (Spirit Jab, Spirit Hook, Palm of Dawn, Spirit Parry) is the family's, in `data/weapons/dawnfist_wraps/`.

**Scythes** (moved to the Monk from the Wizard, decided 2026-10-15; they keep the move set decided for the Monk's two-handed weapon)
- **Types**: Ranged and Holy. **Two-handed** (**Proposed**). **Base damage**: 15.
- **Move set**: **shoots waves of wind as projectiles** (decided). **Proposed**: light a quick reaping cut, medium a spinning sweep that sends a wave of wind forward, heavy a leaping reap that moves forward and releases a big gust; LT a parry.
- **Built** (2026-10-15): **Windreaper** (the Monk preset's set 2): base damage 15, Ranged and Holy Dex 60 / Spirit 60, weight 8, two-handed. Its move set (Reaping Cut, Gale Sweep, Leaping Reap, Scythe Parry) is the family's, in `data/weapons/windreaper/`.
