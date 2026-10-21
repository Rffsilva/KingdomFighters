# Making a Skill from an Archetype

The rules the Skill skills share (`create-special`, `create-super`, `create-ultimate` in `.claude/skills/`) for turning "a Druid Super where roots grab the enemy" into a Skill with the right type, stat requirements, power and look. Each skill keeps its own tier rules (costs, poise, invulnerability); this file covers the archetype side. The design is in [archetypes.md](../design/soft-classes/archetypes.md) and [weapons.md](../design/soft-classes/weapons.md) (source of truth: if they and this file disagree, the docs win and this file should be fixed).

An archetype is a **fantasy direction**, not a class the player picks: a fighter plays like an archetype because of their stats, and a Skill's stat requirements tie it to its archetype.

## 1. Pick the archetype
- Use the one the user names. If they don't name one, infer it from the idea (roots and thorns: Druid; holy light: Cleric; a counter out of a dodge: Ranger) and say which in the proposal.
- An idea that fits none (or two equally) is a question for the user: offer the two closest.

## 2. Pick the Skill's type
A Skill's type decides what it needs in hand and what it scales with. **Pick it from the archetype's weapon types, or Neutral**, so the archetype's own weapons can use it:

| Archetype | Stats | Weapons | Skill types it uses |
|---|---|---|---|
| Barbarian | Strength | Colossal Weapons, Hammers, Shields | Melee, Neutral |
| Wizard | Intelligence | Staves, Wands, Catalysts | Magic, Neutral |
| Ranger | Precision | Crossbows, Throwing Weapons, Bows | Ranged, Neutral |
| Cleric | Spirit | Sceptres, Seals, Ceremonial Whips | Holy, Neutral |
| Gladiator | Strength / Precision | Axes, Halberds | Melee, Ranged, Neutral |
| Crusader | Strength / Spirit | Flails, Morning Stars | Melee, Holy, Neutral |
| Druid | Strength / Intelligence | Clubs, Spears | Melee, Magic, Neutral |
| Assassin | Intelligence / Precision | Spellblades, Ritual Daggers | Magic, Ranged, Neutral |
| Scholar | Intelligence / Spirit | Tomes, Scrolls | Magic, Holy, Neutral |
| Monk | Precision / Spirit | Spirit Fists, Scythes | Ranged, Holy, Neutral |

- **Melee / Ranged** Skills are **attacks**: they use the held weapon's damage (`damage_percent`, e.g. 120), scaled by the wielder's Power. A weapon technique, a shot, a throw.
- **Magic / Holy** Skills are **spells**: their own base `damage`, scaled by the wielder's Power. A spell, a prayer, holy light.
- **Neutral** Skills need no weapon and scale with their own `own_scaling` (a `StatScaling`): use the archetype's stats (pure: its stat at 100; hybrid: 60 and 60). A shout, a stomp, a body move, a dash.
- A hybrid's Skill can be either of its types: pick the one the idea is (a Druid's thorn lash is Magic, a Druid's charging tackle is Melee).
- Follow-ups (`next_action`) keep the Skill's type.
- Stat → type: **Strength → Melee, Precision → Ranged, Intelligence → Magic, Spirit → Holy.** Some built Skills predate this (Fireball is a Crusader Magic Special); new ones follow the table.

## 3. Set the stat requirements
Requirements are a minimum in the archetype's stat (pure) or both stats (hybrid), on `requires_strength`, `requires_intelligence`, `requires_precision`, `requires_spirit` (and `requires_dexterity`, only if the user asks: it's an open question). The sim doesn't enforce them yet; the Character tab shows them.

**Proposed** tiers, by the total of the requirements:

| Tier | Total | What the Skill is like |
|---|---|---|
| I. Initiate | 10 | Simple and cheap: a bolt, a dash, a strike |
| II. Adept | 25 | A clear twist: multi-hit, a status, a short buff |
| III. Expert | 45 | Defined effects: areas, zones, transformations of a move |
| IV. Master | 70 | Extreme: big areas, long buffs, heavy Mana cost, high risk |
| V. Legend | 100 | Unique, game-changing (mostly Ultimates) |

- **Tier ranges**: Specials I to IV, Supers II to V, Ultimates III to V.
- Pick the tier from how strong and extreme the idea is ("a simple bolt": I; "a huge screen-wide storm": IV or V). The user may name it ("a tier 3 Special", "a Master Super").
- **Pure**: the whole total in its stat (a Wizard tier II: Int 25).
- **Hybrid**: split evenly, rounded to 5 (a Druid tier III: Str 25 / Int 20, or 20 / 25 if the idea leans to Intelligence). An idea that clearly leans one way can go 60 / 40.
- **What grows with the tier**: power (damage, healing, Barrier), extremity (areas, reach, duration, hits), cost (Mana, RF, commitment) and identity. A higher-tier Skill should beat a lower one of the same kind on at least one of those, and pay for it.
- Compare with the built Skills' requirements in [balance.md](balance.md) and the mapped table in [archetypes.md](../design/soft-classes/archetypes.md#existing-skills-mapped). The built ones don't all follow the tiers yet; say where yours sits next to them.

## 4. Give it the archetype's flavor
How each stat leans, and the archetype's own Skills:

- **Strength**: few Specials, more weapon-based moves; brutish Supers and Ultimates: grabs, slams, hyperarmor, charges.
- **Intelligence**: the Special user: many Specials, ranged, high Mana, zoning; Supers and Ultimates are big spells.
- **Precision**: cheap, fast, frequent: mobility, counters, i-frames, follow-ups after a dodge, low Mana costs.
- **Spirit**: big effects for clutch moments: large areas, heals, team buffs; strong Supers and Ultimates.

| Archetype | Skills (fantasy direction) | Examples (built in bold) |
|---|---|---|
| Barbarian | Ground slams, earthquakes, grabs and throws, war cries, hyperarmor charges, rage states | **Ground Slam**, **Shoulder Charge**, **Earthsplitter**, **Rage Grab** |
| Wizard | Elemental spells (fire, ice, lightning, arcane): bolts, orbs, novas, blinks, walls, slows; huge Mana costs high up | **Arcane Orb**, **Blink**, **Arcane Nova**, **Arcane Barrage**, **Singularity** |
| Ranger | Thrown knives, chakrams, shurikens and kunai, quick shots, snares, volleys, shots fired point-blank while rolling or dashing past, counters, cheap repeatable moves | **Skirmish Throw**, **Pinning Shot**, Counter Shot, Thousand Knives, Hunt's End |
| Cleric | AoE heals, holy pillars, sanctified ground, clutch saves | **Heal**, **Holy Pillar**, Sanctuary, Judgment, Divine Intervention |
| Gladiator | Spinning slashes, cleaves, bleeds, axe throws, executions | **Cyclone Slash**, **Whirlwind**, Axe Throw, Execution |
| Crusader | Fire-charged swings, burning ground, holy fire shields, auras | **Fireball**, **Super Fireball**, Burning Charge, Pyre |
| Druid | Roots, thorn walls, poison, shapeshifts, summoned vines | Thorn Lash, Entangling Roots, Bear Form, Wrath of the Wild |
| Assassin | Magic assassin: thrown ice knives, chilling slows, teleport strikes, shatter | Ice Knife, Shadow Step, Frost Flurry, Absolute Zero |
| Scholar | Written wards, sacred runes, buffs and debuffs, delayed spells | Sacred Rune, Ward, Scripture, Time Warp |
| Monk | Rushes, uppercuts, lightning dashes, scythe sweeps, flurries, waves of light and wind | **Lightning Dash**, **Dragon Punch**, **Barrage**, **Thunder God** |

- The **look** (damage type: Blunt, Fire, Ice, Lightning, Holy, ...) is cosmetic: pick the one the idea shows, from [damage-types.md](../design/soft-classes/damage-types.md) and the colors in the `ArtStyle`. It isn't tied to the archetype and changes no numbers.
- Many fantasy effects (summons, teleports, statuses like freeze, poison or bleed, transformations, delayed traps, team buffs) are **new mechanics**: follow workflow step 2 (stop, explain, offer the closest version that fits today's data).

## 5. In the proposal
Add to the tier skill's proposal: the archetype, the Skill type and why, the tier and its requirements, and which of the archetype's weapons can use it. In the docs, add the Skill to the mapped table in [archetypes.md](../design/soft-classes/archetypes.md#existing-skills-mapped) (type, archetype, requirement) and its requirement to its row in [balance.md](balance.md).
