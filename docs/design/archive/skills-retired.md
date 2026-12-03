# Skills (retired chapters)

> Retired, kept for history. Moved out of [skills.md](../skills.md); never build from it.

## Acquisition (roguelike offers)
- At each unlock, the player is **offered 3 random choices and picks 1** (3 is a variable). Offers are drawn from a pool, and each option's chance to appear comes from a **formula based on the character's stats**.

| Unlock | Every | Total by level 30 | Rerolls (whole character life) |
|---|---|---|---|
| **Special** | 3 levels | 10 | 5 |
| **Super** | 5 levels | 6 | 2 |
| **Ultimate** | 10 levels | 3 | 1 |

The cadence stayed the same when the max level went from 60 to 30 (2026-10-16), so the totals halved; still enough to fill both weapon sets (6 Specials, 4 Supers, 2 Ultimates). **Proposed**: keeping the cadence and the rerolls.

### The offer raffle (decided 2026-10-16, reworked 2026-10-18, built on the Characters screen)
The user's formula for which Skills appear in an offer (`scripts/game/skill_offers.gd`). Think of it as a **raffle**:
1. List every Skill of the kind (Special, Super or Ultimate), in the catalog's order, leaving out the ones already learned.
2. Each Skill gets **raffle tickets**: the character's points in the stats it requires, added up, **minus 2 for every point the character is short** of its requirements (`StatRules.offer_missing_point_penalty`). The missing points of a two-stat Skill add up (Str 18 / Int 15 against Str 20 / Int 20 is 2 + 5 = 7 short).
3. A Skill **more than 9 points short** (`StatRules.offer_lookahead_points`: the next 3 levels, spending 3 points a level on its stats) or left with **0 tickets or fewer** can't be drawn.
4. Going down the list, each Skill takes the next tickets: a first Skill of 20 tickets holds 1 to 20, a second of 10 holds 21 to 30, and so on. Draw a number from 1 to the total; the Skill holding it is offered. Draw again without it until the offer has 3 (`StatRules.offer_choices`), so no Skill appears twice.

Examples with Int 21: an Int 10 Skill gets 21 tickets; an Int 30 Skill is 9 short, 21 − 18 = **3 tickets**; an Int 31 Skill is 10 short and can't be drawn. With Int 15, an Int 24 Skill (15 − 18) can't be drawn either, so the look-ahead mostly helps characters already invested in a stat.

**Skills on the cusp** (the user asked, 2026-10-18): a Skill whose requirements aren't met yet can be offered and **learned**; it stays **locked** (not equipped, not pickable on a weapon set: `CharacterSheet.usable` with the character's stats) until the character meets them. Its offer card shows how many points it still needs. Replaces the 2026-10-16 rule that only Skills whose requirements are met are offered.

Skills with **no requirements** (the [Neutral body Skills](#neutral-body-skills-2026-10-16)) are always in the list with **1 ticket** (`StatRules.free_skill_weight`, the user asked, 2026-10-16), so every offer can be filled even with no points in a Skill stat; they stay rare next to Skills that share the character's stats. An offer can still hold fewer than 3 Skills when fewer can be drawn.

**Every character starts with them** (the user asked, 2026-10-25): a character knows all the Skills with no requirements (the 12 Specials, 9 Supers and 6 Ultimates of the Neutral body Skills) from level 1, granted by `CharacterSheet.start_as`; saved characters (local files and the server's vaults) get the ones they lack when they are loaded (`CharacterSheet.grant_free_skills`, after the Skills they had, none twice). They are no longer offered, a pending offer drops them, and the automatic loadout equips Skills with requirements first.

**Descriptions and star charts** (built 2026-10-16): every Skill has a `description` (`ActionData.description`, a sentence or two written from its data), and the Characters screen's offers show it with the Skill's **star chart** ([skill-design-guide.md](../skill-design-guide.md)), drawn from `data/skill_charts.json`, which `tools/skill_chart.py` writes along with [skill-charts.md](../../content/skill-charts.md).

**Rerolls** (built 2026-10-16): the table's counts, per kind, for the character's whole life (`StatRules.special_rerolls`, `super_rerolls`, `ultimate_rerolls`). A reroll replaces the offer with 3 Skills rolled the same way, leaving out the ones just shown (unless nothing else is left). **Proposed** (built): an offer is saved as soon as it is rolled, and a reroll as soon as it is spent, so leaving the level and coming back shows the same offer and doesn't give rerolls back.


#### Body Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)

| Skill | What it does | SF / AF / RF | Damage | Cost | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Raging Demon | Glides forward and seizes the first enemy it reaches, unleashing a storm of blows that ends in a staggering final strike. | 8 / 20 / 0 + 2 / 30 / 0 + 4 / 3 / 20 | 10 + 2×10 + 20 | 3 bars | 8 | 7 | 5 | 6 | 10 | 7 | 6 | 4 | 53 |
| Inner Awakening | Releases your inner energy in a burst that blasts enemies around you away, staggered; if it touches one, you awaken: refilled Stamina and Mana, faster attacks and movement, more poise and cheaper costs for a long while. | 12 / 6 / 20 | 14 | 3 bars | 3 | 6 | 0 | 8 | 7 | 4 | 8 | 10 | 46 |
| One-Inch Finale | A point-blank punch with the whole body behind it, launching the target across the arena, staggered, with a huge hitstun. | 10 / 3 / 24 | 40 | 3 bars | 7 | 5 | 0 | 3 | 10 | 4 | 10 | 2 | 41 |
| Cyclone Ascension | Rises in a whirlwind of spinning kicks that hits everything around you six times, ending in a kick that sends the target flying. | 8 / 30 / 0 + 3 / 4 / 24 | 5×6 + 16 | 3 bars | 8 | 6 | 1 | 6 | 7 | 2 | 10 | 5 | 45 |
| Heaven-Splitting Roar | A roar that shakes the whole arena, blasting away and staggering every enemy in a huge area around you. | 20 / 8 / 30 | 18 | 3 bars | 4 | 1 | 0 | 10 | 7 | 7 | 10 | 4 | 43 |
| Phoenix Dive | Leaps high and far, crashing down in a burst of ki that hits everything around the landing and binds enemies in place. | 10 / 20 / 0 + 2 / 4 / 24 | 10 + 30 | 3 bars | 7 | 5 | 6 | 8 | 8 | 7 | 7 | 5 | 53 |

### Preset Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | Type | SF / AF / RF | Damage | What it does |
|---|---|---|---|---|
| **Titan's Wrath** | Melee | 12 / 8 / 28 | 30 | A giant slam **all around** (radius 120) that **pulls targets in** (−20) with **hitstun 56** for a follow-up. Then the **Titan** buff, hit or miss: 15 s, **+2 poise** (lights and mediums don't flinch), costs −50%, +15% movement, Stamina refilled. |
| **Cataclysm** | Melee | 16 / 30 / 30 | 5 × 10 | The ground breaks in a **huge area** around the user (radius 140), hitting every 6 frames and **pulling targets in** (−10). |
| **Singularity** | Magic | 16 / 30 / 0, then the burst 2 / 4 / 30 | 5 × 3 + 30 | A void **pulls everything in** (radius 140, every 6 frames), then **explodes** (radius 120, push 120), **Rooting** whoever it hits. |
| **Archmage** | Magic | 12 / 6 / 24 | 22 | An arcane burst **all around** (radius 110, push 70), then the **Archmage** buff, hit or miss: 20 s, costs −50%, attacks and Specials 20% faster, Mana refilled. |
| **Starfall** | Magic | 16 / 36 / 30 | 6 × 9 | Stars rain on a **huge area** around the Wizard (radius 150), hitting every 6 frames. |

#### Crusader Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | Type | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|---|
| **Crusade** | Melee | 6 / 16 / 14 | 160% (24 with a Flail) | Charges up to **180 px**, stops on contact, pulls in (−20), **hitstun 50** (a light links after it). On contact, the **Crusade** buff: 20 s, **+1 poise**, costs −50%, **+3 burn damage** on weapon attacks and Specials, Stamina refilled. | Str 35 / Spirit 35 |
| **Pyre** | Holy | 14 / 36 / 18 | 6 × 12 | The Crusader becomes a **pyre**: holy fire burns a **huge area** around them (radius 130), hitting every 6 frames and setting targets **Burning**, and **heals** them 30 Health on its first AF frame (scaled by Holy scaling: about 53 at the preset's stats). The closest fit to "heals the Crusader inside it" (one heal, not a heal over time). | Str 50 / Spirit 50 |
| **Sunfall** | Holy | 16 / 2 / 30 | 4 × 11 | A column of holy fire falls on a spot **150 px ahead** (radius 50) and burns 4 times (every 6 frames), hitstun 40, leaving targets **Burning**. Misses anything close. | Str 20 / Spirit 25 |

#### Cleric Ultimates (3 bars, ultimate poise, invulnerable during SF and AF, cancel anything)
| Ultimate | SF / AF / RF | Damage | What it does | Requires |
|---|---|---|---|---|
| **Divine Intervention** | 10 / 8 / 28 | 20 | The heavens answer: a burst **all around** (radius 130, push 100), **heals 20** (scales), then the **Divine Grace** buff, hit or miss: 20 s, +1 poise, costs −50%, Stamina and Mana refilled. | Spirit 70 |
| **Heaven's Verdict** | 14 / 6 / 30 | 6 × 10 | A column of judgment **130 px ahead** (radius 60) for 36 frames, 6 hits; **on contact**, the **Zealous Fervor** buff: 20 s, attacks and Specials 20% faster, +3 holy damage a hit. | Spirit 60 |
