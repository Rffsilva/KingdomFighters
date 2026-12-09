# Roles, stats and Skills (the trinity rework)

> **Decided 2026-11-26** (Ricardo, thread "Design roles, stats and Kingdom wars"). Numbers are **Proposed** unless marked decided. Nothing here is built yet: see [Build steps](#build-steps). Where this file and [soft-classes/stats.md](soft-classes/stats.md), [combat.md](combat.md), [archive/combat-rework.md](archive/combat-rework.md), [archive/parry-and-dual-wield.md](archive/parry-and-dual-wield.md), [skill-rework.md](skill-rework.md) or [class-identity.md](class-identity.md) disagree, this file wins. The discussion: https://claude.ai/artifact/JvMeJZQF9PY19azBoYfAQS

> **Naming note:** Agility is stored in data and code under the old key `dexterity` (saves, `.tres` files, `StatRules`); the player-facing name is Agility.

## Why
Ricardo wants WoW's holy trinity (tanks, healers, damage) with roles that come from stats, fewer bars on screen, and character choices that matter: "simplicity but still complexity". Playing with friends is the hook after level 30.

## Rules in short
1. **Five stats**: Strength, Agility, Intelligence, Spirit, Carry Weight. **Dexterity and Speed merge into Agility** (named Precision until 2026-12-09) (decided). Carry Weight stays its own stat so armor is a real stat choice (decided).
2. **Four schools, each scaled by one stat** (decided): Melee = Strength, Ranged = Agility, Spells = Intelligence, Incantations = Spirit. Scaling comes from the stat, **not per-weapon scaling weights** (decided). Melee and Ranged take weapon damage; Spells and Incantations never do (decided).
3. **Stamina goes, then comes back small; Mana comes back** (Mana returned 2026-12-03, Stamina 2026-12-09, numbers Proposed; see [combat.md](combat.md)): attacks cost no Stamina, but a new, small **Stamina** bar (base 100, +2 per point of Agility, empty to full in 8 s, time only) pays the dodge (25), a weapon Unique (35) and Block (10 to start, then 10 / 20 / 30 a blocked hit); bosses and gods are tireless. Specials cost Mana again, Combo and Unique hits and time refill it, Intelligence is the bar's size and nothing else; only control Specials (Stun, Root, Knockback, Interrupt) keep a short flat cooldown. Health, the Super gauge (SG) and poise stay.
4. **Block and Unique share Y** (decided; **2026-12-09: tap Y strikes, hold Y blocks**, see [combat.md](combat.md#defense-block-y-with-a-shield)): a shield weapon's tap is its Unique and holding Y raises the guard (it stays up while held, half walking speed, no Stamina refill); any other weapon uses its Unique. **Parry is removed**; Block is today's parry window. Shields are for Strength only and come **attached to the weapon** (one item, decided). Most weapons are two-handed.
5. **Three Skills plus the Super** (decided): LB, RB and LT are Skills, RT the Super.
6. **Aimed casting** (decided): Skills fire on **button release**; holding shows a cast indicator. Heals are aimed or area: no direction held heals yourself, a held direction sends the heal that way.
7. **Roles like WoW** (decided): every Strength class can tank, every Spirit class can heal, every class can deal damage. Any class that can tank or heal can be the **main** tank or healer: no class is best, only different flavors (equal strength, different shape). The Assassin is damage only (decided).
8. **12 Skills per class** (Ricardo: 10 to 15), which **grow the more you use them**, like Last Epoch (decided; the details are Proposed).
9. **Wars are parked** (decided): the sketch below waits until the rest is built.

## The stats
| Stat | School | Second effect | Proposed numbers |
|---|---|---|---|
| **Strength** | Melee (weapon damage) | **Poise and threat, linked** (decided): more max poise, more poise damage dealt | +0.5% Melee damage per point (as today's Combo bonus), +1% max poise and +1% poise damage per point |
| **Agility** (was Precision, 2026-12-09; key `dexterity`) | Ranged (weapon damage) | **A bigger Stamina bar** (the flat amplifier on all damage and healing was deleted 2026-12-09, no replacement damage) | +0.5% Ranged damage per point and +2 max Stamina per point |
| **Intelligence** | Spells (no weapon damage) | **Bigger Mana bar** (Ricardo, 2026-12-03: only the bar's size, not the refill speed nor the Mana from hits) | +0.5% Spell damage, +4 max Mana per point; never cast time, never the Super |
| **Spirit** | Incantations (no weapon damage) | Bigger SG (as today) | +0.5% Incantation damage and healing per point, +4 gauge points per point |
| **Carry Weight** | none | Armor capacity (as today) | +1 capacity per point |

- **No diminishing returns** (decided 2026-12-02): a point is a point, at any amount; every effect reads raw points. **Pure actions** (one school) grow by one stat at `school_damage_tenths_per_point` = 34 (+3.4% a point in the build: the rate is in tenths of a percent). **Hybrid actions** (a hybrid weapon's own Combo and Unique, a Skill with two nonzero requirements) grow by both stats: base x `hybrid_base_percent` (126) x (1 + (stat A + stat B) x `hybrid_damage_tenths_per_point` (25, +2.5% a point)). Lower scaling, higher base: a hybrid is ahead of a pure build below about 100 points in all (60 total: x3.15 against x3.04) and behind above (120: x5.04 against x5.08), so a hybrid plays between the two pure styles and stays competitive. Pure Skills of a hybrid class (one requirement) stay pure; heals follow the same rule (Spirit for a pure heal, the two stats for a hybrid one); the Skill budget (step 6) is the plain sum of the school stats. Spec: specs/trinity-no-dr-hybrid-scaling.md (its 0.40% and 0.25% a point read as the same numbers in the tenths unit the field already used, and its base 112 was raised to 143 so the crossover stays near 100 points at that unit; Ricardo cut the pure rate to 34 the same day, so the base is 126 and the two cross at about 104 points). Calibration: [trinity-stats-calibration.md](../content/trinity-stats-calibration.md).
- **Spell power** (decided): caster weapons (staff, catalyst, seal, sceptre, tome, scroll) carry a Spell power number by tier (10 / 20 / 30 / 40 pure, 6 / 12 / 18 / 24 hybrid; built 2026-12-04) that makes Spells, Incantations and heals stronger by 1.5% a point (x (1 + Spell power x 1.5%)); the upgrade level multiplies the result, so casters keep the loot loop. Menus say it as a sentence.
- **Respec**: every character's points are reset once when this ships, as on 2026-11-01.

## Bars and defense
| Today | Becomes |
|---|---|
| Mana for Specials | **Mana is back (2026-12-03)**: each Special costs 20 to 40, Combo and Unique hits and time (empty to full in 30 s, a share of the bar) refill it; a control Special also waits 6 to 8 s |
| Stamina for attacks, dodge, parry, block | Attacks and parry are gone from it: attacks are limited by their frames. **2026-12-09:** a small Stamina bar pays the dodge (25, the 2-charge rule is gone), the weapon Unique (35) and Block (Proposed). |
| Parry (everyone) | Gone. Block is for shield weapons only: **held** on Y since 2026-12-09 ("Tap Y strikes, hold Y blocks"), a tap is the weapon's Unique; its recovery is the only cost of a miss, and each blocked hit takes Stamina (decided) |
| Held shield block, Seal / Catalyst / Buckler blocks | Gone |
| Perfect parry rewards | **Removed 2026-12-03** (Ricardo: it doesn't fit the new slow play style). Block is one plain timed defense: the hit is negated, the attacker takes poise damage, the Super gauge fills. No Perfect tier, no stun from a Block, no bonus hit |
| AI backs off when tired | AI backs off on a timer after an attack string (a number in its profile) |

## Threat and roles
**Built 2026-11-26 (step 5a):** threat, taunts, boss party damage, the role icon and the Glossary entries; see docs/status.md.
- **Threat is damage times poise damage** (decided by Ricardo 2026-11-27): every hit adds its damage times its poise damage to the attacker's threat on the target, accumulated per attacker (not whoever broke the poise last); a heavy hit (100 poise) makes its own damage in threat, a hit with no poise makes none. Shield weapons double their threat; taunts set it outright. Bosses follow threat too (they are still never stunned or moved). It only changes whom the AI picks, so the sim stays symmetric.
- **The weapon picks the tank role** (decided): every Strength class has two-handers (damage, Unique on Y) and shield weapons (tank, Block on Y).
- **Skills pick the healer role** (decided): Spirit classes have offensive Incantations too.
- **Party scaling**: from 3 players up, boss hits grow with the party so roles matter; solo never asks for a role, and sworn fighters fill missing roles (Proposed).
- A small **role icon** (shield, cross, sword) is read from the equipped weapon and Skills, never picked in a menu (Proposed).

| Role | Class | Flavor |
|---|---|---|
| Tank | Barbarian | Soaks: hyperarmor, takes the big hits |
| Tank | Crusader | Holds ground: Consecration, heals itself |
| Tank | Druid | Bear form: the most Health, swaps shape to deal damage |
| Tank | Gladiator | Duelist: Challenge pins the one big threat |
| Healer | Cleric | Direct: big aimed heals and party bursts |
| Healer | Scholar | Helpers: healing familiars |
| Healer | Crusader | Ground: heals whoever stands in its circle |
| Healer | Monk | In the fight: heals by hitting the marked enemy, dashing through allies |

## Hybrid signatures
A hybrid fuses its parents' uniques (Strength Hyperarmor and taunts, Intelligence Familiars, Agility Mark, Spirit Heal). Scholar's is Ricardo's; the rest are Claude's, agreed as direction.

| Hybrid | Schools | Signature | Role build | Damage build |
|---|---|---|---|---|
| Scholar | Spells + Incantations | Healing familiars that follow an ally | Healer | Familiars that burn with holy light |
| Crusader | Melee + Incantations | Consecration: taunts enemies on it, heals allies on it, hyperarmor while it burns | Tank or healer | The ground burns instead |
| Druid | Melee + Spells | Wild shape: become your familiar (bear tanks, wolf hits) | Tank | Wolf or raptor form |
| Gladiator | Melee + Ranged | Challenge: a marked duel, the target must attack you, hyperarmor against it, the party hits it harder | Tank | Mark and execute with thrown weapons |
| Assassin | Ranged + Spells | Shades hunt the marked target; blink to your shade | none | Damage only |
| Monk | Ranged + Incantations | Mark of Life: hits on the mark heal the hitter; dashing through an ally heals them | Healer | The mark makes the enemy take more damage |

## Skills: fewer, growing with use
- **12 Skills per class**, pure and hybrid; a hybrid's are about 5 per parent school plus 2 signatures. Every Strength class keeps taunts and control, every Spirit class heals and offensive Incantations, every class a movement Skill.
- **Skill levels by use**: a Skill earns its own experience when it hits or heals, levels 1 to 20, one point per level in its own tree of about 8 nodes that change how it plays. The Super's six modifiers move into its tree.
- **Skill budget, not requirements** (decided by Ricardo 2026-11-27): every Skill opens at a low base requirement, and each active tree node costs the same number of stat points (linear, no rising price) from **one budget shared across all Skills**, so a player can overload a favourite Skill and run others at their base version. The budget is a threshold, not spent stat: it never lowers damage. Proposed: the budget is the class's school stats added up, 3 points per node, about 8 nodes per Skill; a hybrid's two stats feed the same budget.
- **Zero configuration**: unspent points follow a default path by themselves; trees reset for free.
- **Built in 6b (2026-12-02)**: levels cost 1000 x level in damage and healing done (a Survivor run a quarter), 19 points, trees of 7 or 8 nodes with ranks, the budget 8 points a node from the four school stats, the nodes past it inactive last-taken first. Details in [skill-upgrades.md](skill-upgrades.md).
- The Skill book and Skill quests stay with fewer entries; the starter kit gives the first three. Cut Skills are retired with their quests; an equipped cut Skill is swapped for its closest kept one.
- **Built in 6a (2026-12-02)**: 12 Specials and 5 Supers per class (Ricardo's Revision 2: 5 Supers, not 3; the early class Super is the level 1 Super and the nine generic shelf Supers are gone); the swap table is `data/skill_swaps.json`. The signatures use existing taunts, heal zones, Marks, familiars and buffs plus seven small rules: a zone's hyperarmor for its owner, a buff of more max Health (Bear Shape), an execute rider (Emperor's Decree), Shades that hunt the Marked and a blink to a shade (Umbral Step), the Mark of Life (a hit on the mark heals the hitter), a dash that mends the allies it passes (Incense Trail) and a familiar that follows and mends the most hurt ally (Familiar Tome). Wolf Form (Druid) and Burning Familiar (Scholar) are the two new Skills. Cast shapes come from `tools/gen_cast_shapes.py`.

## Kingdom wars (parked)
One war over one realm territory in a set window, many fronts at once, each a fight for one party (5 seats, test 8) plus the Kingdom's soldiers; any number of parties fight the same front in their own copies; wins add to a shared war score on a board in the great hall. Fronts ask for roles: the gate (tanks), the siege camp (damage), the field hospital (healers), the god (a full party). One giant shared fight would need server-run fights (against the cloud-save decision of 2026-11-13) and is a separate project.

## Build steps
Each step is its own PR, merged and hand-checked before the next.
1. **Docs** (this file, decisions log, status, to-do).
2. **Stats**: Agility (Dexterity + Speed), school scaling by stat, Spell power, poise and threat numbers on Strength, Intelligence cooldown cut, the amplifier; reset points.
3. **Mana to cooldowns**: cooldown per Special, Combo hits shave them, the Mana bar leaves the HUD.
4. **Stamina out**: Stamina, Block and Unique on Y, parry and off-hand blocks removed, shield weapons, third Skill on LT, AI retreat timer, tutorial and Glossary.
5. **Threat and roles**: attention from poise damage, taunts, role icon, party scaling of boss hits, cast on release and aimed heals.
6. **Skills**: **6a built 2026-12-02** (the cut to 12 Specials and 5 Supers per class, the hybrid signatures and the two new Skills: [content/skill-cut.md](../content/skill-cut.md), `data/skill_swaps.json`); **6b built 2026-12-02** (Skill experience by use, a tree per Skill, the Skill budget: [skill-upgrades.md](skill-upgrades.md#skill-trees-built-2026-12-02-numbers-proposed); node cost 8, base requirement a quarter of today's, at least 3).
