# Damage Types

Part of the [Soft Class System](README.md). There are **10 damage types**.

> **Status (decided 2026-10-15)**: **archetypes no longer have a damage type.** Each archetype is defined by its class identity, not an element: e.g. **Wizards cast elemental spells** (fire, ice, lightning, arcane), as they're usually shown in games and media. Damage types are only the look of individual Skills and effects (their colors in the art style). The table below is the earlier proposal, kept for reference.

> **Status (decided 2026-10-14)**: the 10 damage types are now **design identities** (the fantasy, look and effects of each family and archetype), **not the damage mechanic**. Damage and scaling work through the **4 weapon types** (Melee, Ranged, Magic, Holy), each with its own scaling on the weapon (see [weapons.md](weapons.md#weapon-types-decided-2026-10-14)). The rules and scaling below are kept as the earlier proposal and for reference.

| Damage type | Stat(s) | Archetype |
|---|---|---|
| **Blunt** | Strength | The Barbarian |
| **Arcane** | Intelligence | The Wizard |
| **Pierce** | Precision | The Ranger |
| **Holy** | Spirit | The Cleric |
| **Slash** | Strength / Precision | The Gladiator |
| **Fire** | Strength / Spirit | The Crusader |
| **Nature** | Strength / Intelligence | The Druid |
| **Ice** | Intelligence / Precision | The Assassin |
| **Sacred** | Intelligence / Spirit | The Scholar |
| **Lightning** | Precision / Spirit | The Monk |

## Rules
- **Every damaging action has one damage type**: a weapon attack, a Special, a Super, an Ultimate, a projectile.
- **A damage type scales with its stat(s).** A Blunt hit scales with Strength, a Fire hit with Strength and Spirit. This is what makes a Fire Special a Crusader Special, whoever casts it.
- **Proposed**: a weapon's attacks use the weapon's damage type by default; a single move can override it (e.g. a Staff whose heavy fires an Arcane bolt but whose jab is Blunt).
- **Proposed**: heals have a type too (Holy for the Cleric, Sacred for the Scholar, Nature for the Druid), so they scale the same way.
- The type is data on `ActionData` (and `ProjectileData`), not code.

## Scaling by type
**Proposed** weights (same formula as today: `base × (10000 + Σ stat × weight) / 10000`, weight 100 = +1% per point):

| Type | Weights |
|---|---|
| Pure (Blunt, Arcane, Pierce, Holy) | Its stat 100 |
| Hybrid (Slash, Fire, Nature, Ice, Sacred, Lightning) | Each of its two stats 70 |

- A pure build at 100 in one stat gets +100% on its pure type and +70% on a hybrid type that includes it.
- A 50 / 50 hybrid build gets +70% on its hybrid type and +50% on each pure parent.
- So each build is best at its own types, and hybrids are true middle grounds. 70 is a variable.

## Identity effects
**Proposed**, not decided. Each type could carry a small built-in effect that matches its fantasy and its stat's play style. The user hasn't asked for this; it's here to decide on.

| Type | Possible effect |
|---|---|
| Blunt | Extra blockstun and Stamina damage on block (breaks guards) |
| Arcane | Extra damage to Barrier |
| Pierce | Ignores part of armor |
| Holy | Bonus against undead and demons |
| Slash | Bleed: a short damage-over-time |
| Fire | Burn: damage-over-time, area effects linger |
| Nature | Root or poison; heals over time |
| Ice | Chill: slows the target's movement |
| Sacred | Heals or shields allies hit by the same area |
| Lightning | Chains to a nearby second target |

## Existing content by type
**Proposed** classification of what's in the prototype today:

| Content | Type |
|---|---|
| Fists, Round Shield | Blunt |
| Club | Nature |
| Sacred Mace (as a Flail) | Fire |
| Spear, Hunting Bow arrows, Pinning Shot, Retreating Shot, Lunge | Pierce |
| Cyclone Slash, Whirlwind | Slash |
| Staff's Arcane Bolt, Arcane Orb, Arcane Nova | Arcane |
| Fireball, Super Fireball | Fire |
| Lightning Dash, Dragon Punch, Barrage, Thunder God | Lightning |
| Holy Pillar, Heal | Holy |
| Ground Slam, Rage Grab | Blunt |

## Open questions
1. **Resistances**: do enemies (and armor) resist or are weak to damage types (e.g. a skeleton weak to Blunt and Holy)? Or are types only about scaling?
2. **Identity effects**: should types have built-in effects like the table above, or stay pure scaling labels?
3. **Hybrid weight**: is 70 per stat on hybrid types the right middle ground?
4. **Fireball**: it's Fire, which makes it a Crusader (Strength / Spirit) Special, not a Wizard one. Keep it Fire, or turn it into an Arcane bolt for the Wizard?
5. **Physical vs elemental**: Blunt, Pierce and Slash are physical; should armor be better against physical types and the Barrier better against elemental ones?
