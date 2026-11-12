# Class identity and the Skill chart (decided and built 2026-10-31, numbers Proposed)

Decided by Ricardo on 2026-10-31 (the identities, the chart change, Hyperarmor at 50% to start, Familiars, party-wide Mark, hybrids). Numbers are Proposed. Build order: chart tool and data, sim rules, then the full Skill pool redo.

Protected and kept as they are: one damage type (elements are flavor), no Skill tags or Resonance, ground casts use a spell range (nearest enemy in the held direction), player poise only from poise buffs, pools of 40 / 24-25 / 12 per archetype, buff tiers, the stat-weighted raffle.

## 1. The chart change

**Eight axes stay eight.** CC leaves the chart and Duration takes its place; CC moves into Utility.

| Axis | Before | After |
|---|---|---|
| Damage, Cast time, Range, Area, Hitstun, Displacement | as now | as now |
| CC | status strength x seconds | **gone as an axis** |
| Utility | buffs, heal, i-frames, pass-through | **everything that is not damage**: CC, buffs, heal, i-frames, pass-through |
| **Duration** | does not exist | **how long the Skill itself stays in the world and keeps acting after the cast** |

### Duration
What it measures: zones that burn the floor, a fire carpet laid along a dash, energy balls that orbit you, a pillar that stays, a summoned thing. A one-hit strike scores 0.

- Raw value: seconds the Skill's own hitbox, projectile or zone stays active after the cast starts (longest stage), minus a short grace of 15 frames so a long swing does not count.
- Breakpoints (Proposed, seconds for points 1 to 10): 0.5, 1, 1.5, 2, 3, 4, 5, 6, 8, 10.
- **Not double counted**: a buff's or status's own length already counts in Utility (strength x seconds, as `buff_value` and `cc_value` do today). Duration is about the Skill being a threat or a help on the field, not about a status wearing off. Damage over time keeps scoring in Damage.
- Today the pool has almost none of this (a Special's hitbox lives for its active frames, a ground cast for a short lifetime). Duration is the thin category Ricardo named.

### Utility
Utility raw value = old utility value (i-frames 1 per 5, heal 1 per 2, buffs 2 x buff value, pass-through 2) **plus the old CC value x 1.5**. Breakpoints rescaled (Proposed): 1, 3, 5, 8, 12, 17, 24, 32, 42, 55. They are refit against the current pool at the redo so the average Utility is about the old CC and Utility averages added (about 4.8). The Skill card and the Glossary show Utility with three small parts, **CC / Buff / Heal**, so a Skill that scores 6 from a Root reads differently from one that scores 6 from a heal.

### Knock-ons (done in the redo, not now)
- `tools/skill_chart.py`, `data/skill_charts.json`, `skill-charts.md`, the star chart image and the in-game chart view swap the CC axis for Duration and merge CC into Utility.
- `tools/skill_purposes.py` reads CC for the control purpose: it will read the CC part of Utility. A zone / area denial purpose fits Duration.
- **Sim needs for Duration Skills** (listed so the redo knows): ground zones with a lifetime exist; a **carpet** (zones laid along a path) and **orbiting projectiles** (anchored to the caster, integer angle steps, deterministic) are new projectile modes. Both go in `docs/todo.md` at close, status ask.

## 2. The four identities

How to read these: **main** and **secondary** are the axes the archetype's Skills lean on (their sway on the chart), the **flaw** is what the pool is weak at on purpose, and the **unique** is something only this archetype's Skills may do. Every other archetype's pool is checked against the unique at the redo.

### Barbarian (Strength): Impact
- **Main: Damage and Hitstun.** The hardest hits and the longest hitstun. Big, committed Skills.
- **Secondary: Displacement and Poise.** It throws things around and keeps swinging through hits (heavy Skill poise on Specials, rage buffs that give poise).
- **Flaw: short Range, slow Cast, no Duration, almost no Utility.** If you are not in front of it, it does nothing.
- **Unique: Hyperarmor** (decided; the damage Decreased starts at **50%**, tunable per Skill). Only Barbarian Skills go through hits: while the Skill is active the hit does not interrupt it **and the damage taken is Decreased** by a set percent (the data already has `guard_cut_percent` for the boss Shield Wall, so the rule has a base). Charges, slams, rage buffs and spins carry it; it is what makes the Barbarian an unstoppable force. Plain Skill poise (light / medium / heavy on a Special, which only stops flinching) stays shared by everyone and does not reduce damage. Player poise on the character is untouched: still only poise buffs. Grab and Poise Break are dropped as uniques.

### Wizard (Intelligence): Control of space
- **Main: Range and Area.** Spells reach far and cover ground.
- **Secondary: Duration.** The home of the new axis: fire carpets, orbiting energy balls, lingering zones, storms.
- **Flaw: slow Cast and no self-protection in the Skill itself.** No i-frames, little poise, almost no Displacement of itself; big Mana cost. A Wizard caught is a dead Wizard (the armor's Barrier soaks pokes, not big hits; Barrier stays an armor thing, not a Skill unique).
- **Unique: Familiars** (decided: a Skill with a will of its own that stays on the battlefield for a while doing one specific task; Blink dropped because only about 5 of 40 Skills could carry it, and Familiars carry about 10 to 12). Only Skills of this kind summon a magic animal that fights beside you for a while: summon, command (attack, guard), buff or detonate it, swap it. It is the Duration axis made into a character (a living orb of flame, a spirit owl). Limits to protect performance and clarity: **a familiar's hit adds only 10% of the poise damage its level says (`SimConfig.familiar_poise_percent`, 2026-10-31: they are damage sources, not crowd control, and would be a nightmare in PvP; Health damage unchanged)**, at most 2 familiars alive per player, one look each, they use the existing summon machinery (`summon_unit`), team-allied like a party member and never attackable as a player. **Alternative: Blink**, which fewer Skills can carry; or Mana Siphon.

### Ranger (Dexterity): Tempo
- **Main: Cast time and Range, with i-frames.** Fast, cheap, from a distance, always moving. Reversal Specials with invulnerability exist for everyone (that is their purpose), but the Ranger has the most of them and the only ones that chain (dodge into shot).
- **Secondary: Utility through snares.** Rooted, Slowed, damage over time, pinning: it controls where you can go, not where you are hit.
- **Flaw: low Area, low damage per hit, low Hitstun, no sustain.** It needs many hits and has no heal. Mistakes cost the most because it has the least health buffer in the Skills.
- **Unique: Mark.** Only Ranger Skills mark a target (a new status): marked targets take Increased damage from **every party member's** hits for a few seconds (so it is a support tool in co-op as well as a Ranger boost), and some Skills refresh or spend marks. The mark does not stack with another Mark on the same target. It rewards the active, offensive play the Dexterity armor asks for.

### Cleric (Spirit): Clutch support
- **Main: Utility and Area.** Big effects at big moments: area heals, team buffs, sanctified ground.
- **Secondary: Duration.** Auras and holy ground that stay (the support side of the axis, where the Wizard's is offensive), plus the Super gauge economy.
- **Flaw: low Damage, slow Cast, short reach.** It wins by lasting and by Supers and Ultimates, not by trading Specials.
- **Unique: Heal.** Only Cleric Skills heal. Spirit hybrids (Crusader, Scholar, Monk) carry Cleric Skills too, at full strength. Hybrids without Spirit (Druid, Gladiator, Assassin) have no heals.

### Sway table (target averages for Specials, 0 to 10, Proposed)
Sway, not a budget: budgets stay equal per category and the redo balances them.

| | Damage | Cast | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Barbarian | **7** | 3 | 2 | 4 | **7** | 1 | 6 | 2 |
| Wizard | 5 | 3 | **6** | **6** | 2 | **6** | 2 | 3 |
| Ranger | 4 | **7** | **6** | 2 | 3 | 2 | 3 | 5 |
| Cleric | 3 | 3 | 3 | **7** | 3 | **5** | 3 | **7** |

(Supers and Ultimates keep the same shape at larger values.)

### Where each status lives (soft guidance, not a lock)
Staggered: Barbarian. Slowed and Burning: Wizard. Rooted, Poisoned and Bleeding: Ranger. Cleric applies almost none. Hybrids borrow from both parents.

## 3. Hybrids and the rules around uniques
- The identity lives in the Skills. Every hybrid Skill is one parent's kind; a hybrid's pool is drawn from **both parents at full strength** (Melee, Ranged, Magic or Holy as that side's Skills are). The half rule stays only for armor.
- **A hybrid gets only its two parents' uniques; every other unique is absent from its pool**, the same rule as heal.

| Hybrid | Parents | Uniques it can have | Has none of |
|---|---|---|---|
| Gladiator | Barbarian / Ranger | Hyperarmor, Mark | Familiars, Heal |
| Crusader | Barbarian / Cleric | Hyperarmor, Heal | Familiars, Mark |
| Druid | Barbarian / Wizard | Hyperarmor, Familiars | Mark, Heal |
| Assassin | Wizard / Ranger | Familiars, Mark | Hyperarmor, Heal |
| Scholar | Wizard / Cleric | Familiars, Heal | Hyperarmor, Mark |
| Monk | Ranger / Cleric | Mark, Heal | Hyperarmor, Familiars |

- Pools stay 40 / 24-25 / 12. Proposed: at least a quarter of a pure archetype's pool carries its unique; a hybrid's pool is split between its two parents' Skills. Existing Skills that break the table (heals in Druid, Gladiator and Assassin, for example) are converted in the redo.
- Familiars fit the Druid (bear and cat familiars) and the Scholar well; the Assassin gets shadow familiars.

- **Hybrid skew** (Ricardo, 2026-10-31): a hybrid's offers are not always 50 / 50. The pool holds an even number of Skills for each parent's side, every Skill requires its side's stat, and the existing stat-weighted raffle does the rest: a Monk who invests in Spirit sees more Holy Skills, one who invests in Dexterity more Ranged. Balanced builds exist, but choosing the type you want must never be easier than investing in it.

## 4. Build order
1. Chart: Duration and Utility in `tools/skill_chart.py`, data, in-game chart, purposes, Glossary.
2. Sim rules: Hyperarmor (damage cut while a Skill is active), party-wide Mark, Familiars, carpet zones, orbiting projectiles, with tests and Online (`StateUtil`, rollback) safe.
3. The Skill pool redo for all 10 archetypes, to the sway table and uniques above.

### Built (2026-10-31)
1. **Chart** (PR #571): `tools/skill_chart.py` has the Duration axis (seconds a hitbox, projectile, orbit, familiar or carpet stays on the field) and Utility made of CC, buffs and heals; the in-game chart says Duration.
2. **Sim rules** (PR #572): `ActionData.hyperarmor_percent`, `mark_percent` / `mark_frames`, `trail_action` / `trail_interval` (carpets); `ProjectileData.motion` (straight, orbit, seek), `orbit_*`, `seek_range`, `familiar` / `familiar_look` (owl, raven, wisp, serpent, bear, cat, wolf); `SimConfig.familiars_per_player` (2). Tests: `tests/test_class_identity.gd`.
3. **The pool redo**: every archetype's pool in `tools/skill_pools/<archetype>.py` was rewritten (19 Specials, 9 or 10 Supers, 3 Ultimates each, plus the hand-made and Neutral body Skills), with fighting game and anime flair: orbiting embers, owl and wolf familiars, fire carpets, Hyperarmored charges, party Marks, crescent ki slashes. Hybrids put about two in five Skills on each side with a single-stat requirement and the rest balanced (both stats, may carry both uniques). Hand-made Skills that broke the rule: Rebirth of the Grove no longer heals; Second Wind needs Spirit 6. `tests/test_class_identity.gd` checks the gating on every catalog Skill stage and the hybrid skew. Starter kits, presets, race Fighters, upgrades, charts and purposes are regenerated from it.
4. **Art and party heals** (Ricardo, 2026-10-31: "full art for the new skills... Heals can be either to the player or aoe"): familiars are low-poly models (`tools/lowpoly/familiars.py`, rendered by `tools/gen_familiar_art.py` to `art/familiars/<look>.png`, 5 facings x 4 frames of wing beat or stride, tinted with the Skill's glow by `ArenaView._draw_familiar_model`); five new looks join the seven (phoenix, dragon, fox, salamander and a flying tome, used by Phoenix Familiar, Frost Wyrm, Apocalypse Dragon, Nine Tails, Salamander, Familiar Tome, Living Library and Infinite Library), and each look has its own Skill icon (`familiar_<look>`). Orbits draw their path round the owner and a comet tail; planted projectiles living 1.5 s or more (zones, carpet tiles) draw a glowing pool under the fighters. **Heals come in two kinds**: self heals (`heal`) and **party heals**: `ActionData.heal_radius` heals every ally within it by the same amount (Martyr's Stand, Miracle, Divine Resurrection, Benediction, Last Rites, Unbroken Vow, Nirvana Wheel; icon `heal_wave`), and **healing zones**, `ProjectileData.heal_pulse` / `heal_interval`, heal the owner and allies standing in them every second (Hallowed Circle, Sanctuary; a zone with no damage strikes nobody). Both need Spirit (the gating test checks it). Numbers **Proposed**.

**AI cast distance (built 2026-11-12, Proposed):** the enemy AI and Race Fighters cast an orbiting Skill when an opponent is in its ring (`orbit_radius` + radius) and a seeking one when it is within the ring plus `seek_range`, instead of from speed x lifetime away like a straight shot; `ProjectileData.ai_cast_range` overrides it (`EnemyAi.reach_of`, `tests/test_class_identity.gd`).
