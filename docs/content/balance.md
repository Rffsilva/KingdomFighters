# Content Balance Guidelines

Benchmarks and **soft** guardrails for new content, taken from what is already in the game. They aren't hard rules: new content can go past them when the user wants it to, but the content skills point it out when it does.

The numbers below are the current prototype values. When content is retuned, update this page.

## Design rules that always apply
These come from the design docs. Breaking one is a design change: ask the user, and log it in [decisions.md](../decisions.md) if they agree.

- **Everything except movement is an Action** with SF / AF / RF.
- **Every weapon has 3 attacks** (light RB, medium LB, heavy RT) **and 1 defense** (LT: a parry; a shield's parry can be held into a block).
- **Weapon attacks** sit in the gatling chain (light = 1, medium = 2, heavy = 3) with light, medium and heavy poise. Only lights set a proximity lock range (`auto_face_range`); every other attack and Skill uses it.
- **Specials** cost Mana and Stamina, have light, medium or heavy poise and no gatling slot. A heavy cancels into them on contact.
- **Supers** cost 1 bar and no Stamina, have SUPER poise and are **invulnerable during SF** (`invulnerable_from` 0, `invulnerable_frames` = `startup`).
- **Ultimates** cost 3 bars and no Stamina, have ULTIMATE poise, **cancel anything** and are **invulnerable during SF and AF** (`invulnerable_frames` = `startup + active`).
- Follow-ups (`next_action`) of a Super or Ultimate are also `is_gauge_move` with the same poise.
- **All attacks dodge-cancel on hit** (`dodge_cancel_on_hit` stays `true`).
- **Armor rarity only sets gem slots.** It never changes defense or weight.
- **Integers only.** Every tunable number is data.
- **Symmetric**: nothing is player-only. Any fighter (the Brigand included) can use any content.
- **Every weapon has one or more types** (Melee, Ranged, Magic, Holy: the flags `melee`, `ranged`, `magic`, `holy`), **one** `scaling` and a `weight`. **Every Special, Super and Ultimate has a type** (`required_class`: Melee, Magic, Holy, Ranged) or is Neutral (with its own `own_scaling`, or none); its follow-ups share it. Attacks and typed Skills scale with Power, both hands' scalings stat-weighted, whatever their types.
- **Every Special, Super and Ultimate has stat requirements** (`requires_*`, see [archetypes.md](../design/soft-classes/archetypes.md#requirement-tiers) for the tiers). Shown, not enforced by the sim yet.

## Combo rules to check
- **Gatlings must combo.** After a weapon attack hits, the next attack in the chain must land before hitstun ends: `hitstun ≥ next attack's startup + 2` (light → medium, medium → heavy). Fists: light hitstun 10 vs medium SF 8. Club: medium hitstun 26 vs heavy SF 22. Spear: medium hitstun 26 vs heavy SF 23 (the tightest).
- **Heavy → Special cancel.** A heavy's hitstun should be longer than the SF of most Specials (Fists heavy hitstun 32: covers Fireball 14, Dragon Punch 3).
- **Supers after a heavy.** A melee Super should combo after a heavy hit: its SF stays under the heavy's hitstun.
- **Frame advantage**: after a hit, the attacker recovers `active - 1 + recovery` frames after the first active frame, the target `hitstun` frames after it (hitstop freezes both, so it cancels out). Advantage on hit ≈ `hitstun - (active - 1 + recovery)`, on parry ≈ `blockstun - (active - 1 + recovery)` (the parrier is held in the attack's blockstun). A move at −N can be punished by any attack with SF < N that reaches.
- **Links** (a new attack after the previous one ends) are optional, and only where the frame data allows them.

## Weapon attacks
- **Base damage and percents** (2026-10-14): a weapon has a base damage (`WeaponData.damage`) and each attack a percent of it (`damage_percent`). Defaults were light 60%, medium 100%, heavy 150%. **Since 2026-10-21 the percent follows the attack's commitment** (the [weapon attack design](../design/weapon-attack-design.md)): a slower attack hits harder. Starting point (**Proposed**): 60% × (frames / 22)^0.75 for a light, 100% × (frames / 32)^0.75 for a medium, 150% × (frames / 50)^0.75 for a heavy, where frames = SF + AF + RF; ×0.8 for an area attack (a circle around the user), ×0.85 for a projectile flying past 200 px; then tune the move set with `tools/weapon_sim.gd` toward a 50% duel win rate. The damage numbers in the table below are older. Caster weapons keep a **low** base damage (their spells carry their own, higher damage); Melee and Ranged weapons a **higher** one, since their Skills inherit it.
- **Melee and Ranged Skills** set a percent of the held weapon's damage too (Lunge 100%, Dragon Punch 217%): check the result on the weapons that will use it (12 with Fists, 18 with the Greatmaul at 100%).


| | Fists | Club | Spear | Soft range |
|---|---|---|---|---|
| **Light** SF / AF / RF | 4 / 3 / 6 | 7 / 3 / 12 | 8 / 3 / 13 | SF 3–8, AF 2–4, RF 6–14 |
| Stamina, damage | 12, 8 | 14, 7 | 14, 7 | 10–15, 6–10 |
| Hitstun / blockstun | 10 / 5 | 16 / 6 | 18 / 6 | 10–18 / 4–8 |
| Hitstop, reach, push | 6, 35, 8 | 6, 40, 8 | 6, 58, 8 | 6, 30–60, 6–10 |
| Proximity lock | 45 | 50 | 55 | 40–60 |
| **Medium** SF / AF / RF | 8 / 6 / 9 | 12 / 5 / 16 | 13 / 4 / 17 | SF 7–14, AF 4–7, RF 9–18 |
| Stamina, damage | 16, 12 | 18, 12 | 18, 11 | 14–20, 10–15 |
| Hitstun / blockstun | 15 / 5 | 26 / 8 | 26 / 8 | 15–28 / 5–10 |
| Hitstop, reach, push | 6, 50, 12 | 6, 55, 14 | 6, 75, 14 | 6, 45–75, 10–16 |
| **Heavy** SF / AF / RF | 12 / 6 / 20 | 22 / 6 / 28 | 23 / 6 / 30 | SF 12–26, AF 5–8, RF 18–32 |
| Stamina, damage | 22, 18 | 24, 20 | 26, 20 | 20–28, 16–26 |
| Hitstun / blockstun | 32 / 16 | 30 / 14 | 30 / 14 | 28–36 / 12–18 |
| Hitstop, reach, push | 10, 65, −10 | 10, 70, 30 | 10, 90, 24 | 10, 60–95, −15 to 40 |
| **Parry** SF / AF / RF | 2 / 10 / 4 | 2 / 10 / 6 | 3 / 9 / 7 | SF 2–3, AF 8–12, RF 4–8 |
| Stamina | 10 | 10 | 10 | 8–12 |

Trade-offs that keep weapons distinct:
- **Slower means stronger**: more damage, reach and push for more SF and RF. A weapon faster than the Fists should hit for less.
- **Reach costs speed**: a long reach (a spear) pays in SF, RF or damage. Every melee attack now reaches the same range per button (see Attack range below); a long weapon gets there with its hitbox instead of a step-in, so it hits from range without moving.
- **Heavier weapons** lean on push back (Club heavy +30), lighter ones on push in to keep combos going (Fists heavy −10).
- **One-handed weapons' medium and parry are also their off-hand moves** when dual wielding (see [equipment-and-loot.md](../design/equipment-and-loot.md)), so they should make sense next to any main-hand weapon.

### Attack range (2026-10-17)
Melee weapon attacks reach a set **range by button** (a human's; other sizes scale it, see [races.md](../design/races.md)), in **body lengths** (a fighter is about 90 px tall), measured from the front of the attacker's body: **light 1 (90 px), medium 1.5 (135 px), heavy 2 (180 px)**. The hitbox (`reach`) goes as far as the weapon art does; when the art is shorter than the range, the attack **steps in** the rest (`move_distance` over its SF, `stop_in_range`): the step stops as soon as the target is inside the hitbox, so up close it doesn't move at all. **Every weapon attack follows it** (2026-10-17): an attack that fires a projectile gets a melee hitbox reaching the full range with no step (the shot shows the reach, and still flies farther), and an area attack's circle reaches 1 body length past the body all around, whatever the button (`area_radius` 114; 159 and 204 until 2026-10-24, too big for a hit on every side). The test `test_every_weapon_attack_reaches_its_range` checks every weapon. The reach numbers in the tables below are older and show the hitbox only; this table has the steps:

| Weapons | Attack | Hitbox reach | Step-in | Range |
|---|---|---|---|---|
| Bloodsand Axe | Light | 59 | 31 | 90 |
| Bloodsand Axe | Medium | 52 | 83 | 135 |
| Censer Flail, Sacred Mace | Light | 73 | 17 | 90 |
| Censer Flail, Sacred Mace | Medium | 56 | 79 | 135 |
| Club, Thornroot Cudgel | Light | 61 | 29 | 90 |
| Club, Thornroot Cudgel | Medium | 55 | 80 | 135 |
| Club, Thornroot Cudgel | Heavy | 70 | 110 | 180 |
| Codex of Ages | Light | 64 | 26 | 90 |
| Colosseum Halberd | Light | 90 | — | 90 |
| Colosseum Halberd | Medium | 97 | 38 | 135 |
| Dawnbreaker | Light | 90 | — | 90 |
| Dawnbreaker | Medium | 84 | 51 | 135 |
| Dawnfist Wraps | Light | 36 | 54 | 90 |
| Dawnfist Wraps | Medium | 46 | 89 | 135 |
| Elderthorn Spear, Spear | Light | 90 | — | 90 |
| Elderthorn Spear, Spear | Medium | 103 | 32 | 135 |
| Elderthorn Spear, Spear | Heavy | 103 | 77 | 180 |
| Fists | Light | 35 | 55 | 90 |
| Fists | Medium | 50 | 85 | 135 |
| Fists | Heavy | 65 | 115 | 180 |
| Gloamfrost Spellblade | Light | 75 | 15 | 90 |
| Gloamfrost Spellblade | Medium | 85 | 50 | 135 |
| Greatmaul | Light | 90 | — | 90 |
| Greatmaul | Medium | 80 | 55 | 135 |
| Greatmaul | Heavy | 94 | 86 | 180 |
| Litany Scroll | Light | 50 | 40 | 90 |
| Litany Scroll | Medium | 64 | 71 | 135 |
| Penitent's Lash | Light | 90 | — | 90 |
| Penitent's Lash | Medium | 84 | 51 | 135 |
| Penitent's Lash | Heavy | 112 | 68 | 180 |
| Rimeblood Kris | Light | 44 | 46 | 90 |
| Round Shield | Light | 32 | 58 | 90 |
| Round Shield | Medium | 55 | 80 | 135 |
| Round Shield | Heavy | 40 | 140 | 180 |
| Sceptre of the Last Rite | Light | 90 | — | 90 |
| Sceptre of the Last Rite | Medium | 99 | 36 | 135 |
| Staff | Light | 90 | — | 90 |
| Staff | Medium | 81 | 54 | 135 |
| Wand | Light | 44 | 46 | 90 |
| Wand | Medium | 64 | 71 | 135 |
| War Hammer | Light | 74 | 16 | 90 |
| War Hammer | Medium | 57 | 78 | 135 |
| War Hammer | Heavy | 62 | 118 | 180 |
| Wasp Hand Crossbow | Light | 34 | 56 | 90 |
| Windreaper | Light | 78 | 12 | 90 |
| Bows (Hunting Bow, Galewing Recurve) | Light, Medium, Heavy | 90, 135, 180 (and the arrow) | — | 90, 135, 180 |
| Throwing Weapons (Kestrel Throwing Knives) | Light, Medium, Heavy | 90, 135, 180 (and the thrown blade) | — | 90, 135, 180 |
| Rimeblood Kris | Heavy (the Rime Lunge) | 100 | 80 (the lunge) | 180 |
| Catalyst | Light, Heavy | 90, 180 (and the bolt) | — | 90, 180 |
| Catalyst | Medium | area radius 114 | — | 90 all around |
| Codex of Ages | Medium | 135 (and the bolt) | — | 135 |
| Codex of Ages, Dawnbreaker, Censer Flail, Sacred Mace | Heavy | area radius 114 | — | 90 all around |
| Sunward Seal | Light, Heavy | 90, 180 (and the shot) | — | 90, 180 |
| Sunward Seal | Medium | area radius 114 | — | 90 all around |
| Wasp Hand Crossbow, Rimeblood Kris, Windreaper | Medium | 135 (and the shot) | — | 135 |
| Bloodsand Axe, Colosseum Halberd, Dawnfist Wraps, Gloamfrost Spellblade, Litany Scroll, Sceptre of the Last Rite, Staff, Sunward Seal, Wand, Wasp Hand Crossbow | Heavy | 180 (and the shot) | — | 180 |
| Windreaper | Heavy | 130 (and the wave) | 50 (its leap) | 180 |


### Magic, Holy and Ranged weapons

| | Staff (Magic, 2H) | Sacred Mace (Melee and Holy, 1H) | Hunting Bow (Ranged, 2H) |
|---|---|---|---|
| **Light** SF / AF / RF | 6 / 3 / 11 | 6 / 3 / 10 | 9 / 2 / 12 |
| Stamina, damage | 12, 6 | 13, 7 | 12, 6 |
| Hitstun / blockstun | 16 / 6 | 15 / 6 | 18 / 6 |
| Reach, push, lock | 52, 8, 50 | 38, 8, 45 | arrow 400 px, 6, 50 |
| **Medium** SF / AF / RF | 11 / 5 / 15 | 10 / 5 / 14 | 14 / 2 / 16 |
| Stamina, damage | 16, 9 | 17, 11 | 16, 10 |
| Hitstun / blockstun | 30 / 8 | 24 / 8 | 24 / 8 |
| Reach, push | 62 (half width 24), 14 | 45, 14 | arrow 525 px, 12 |
| **Heavy** SF / AF / RF | 20 / 2 / 26 | 20 / 5 / 26 | 20 / 2 / 24 |
| Stamina, damage | 20, 16 | 24, 18 | 22, 15 |
| Hitstun / blockstun | 30 / 14 | 32 / 15 | 30 / 14 |
| Reach, push | bolt 288 px, 20 | all around (radius 56), 30 | arrow 533 px, 40 |
| **Parry** SF / AF / RF | 3 / 9 / 7 | 2 / 10 / 5 | 3 / 8 / 8 |

### Preset weapons (Barbarian and Wizard)

| | War Hammer (Melee, 1H) | Greatmaul (Melee, 2H) | Wand (Magic, 1H) | Catalyst (Magic, 1H) |
|---|---|---|---|---|
| **Light** SF / AF / RF | 8 / 3 / 13 | 11 / 4 / 16 | 5 / 3 / 10 | 9 / 2 / 14 (bolt 140 px) |
| Stamina, damage | 15, 9 | 18, 12 | 11, 5 | 12, 5 |
| Hitstun / blockstun | 18 / 7 | 22 / 9 | 15 / 5 | 16 / 6 |
| **Medium** SF / AF / RF | 14 / 5 / 18 | 18 / 5 / 22 | 10 / 4 / 14 | 14 / 4 / 18 |
| Stamina, damage | 20, 14 | 24, 18 | 15, 9 | 16, 9 |
| Hitstun / blockstun | 28 / 9 | 34 / 12 | 26 / 8 | 26 / 8 (area, radius 52) |
| **Heavy** SF / AF / RF | 20 / 6 / 30 | 30 / 7 / 36 | 18 / 2 / 24 | 22 / 2 / 28 |
| Stamina, damage | 26, 22 | 32, 30 | 20, 16 | 20, 15 |
| Hitstun / blockstun | 32 / 15 | 40 / 20 | 30 / 14 (bolt 400 px) | 30 / 14 (lance 300 px) |
| **Parry** SF / AF / RF | 3 / 9 / 8 | 4 / 9 / 9 | 2 / 10 / 5 | 3 / 9 / 6 |

### Monk weapons (Spirit Fists and Scythes, **Proposed** 2026-10-15)

| | Dawnfist Wraps (Ranged and Holy, 1H) | Windreaper (Ranged and Holy, 2H) |
|---|---|---|
| **Light** SF / AF / RF | 4 / 3 / 6 | 8 / 3 / 12 |
| Stamina, damage | 11, 8 | 14, 9 |
| Hitstun / blockstun | 14 / 5 | 18 / 6 |
| Reach, push, lock | 36, 8, 45 | 62, 8, 55 |
| **Medium** SF / AF / RF | 8 / 5 / 9 | 13 / 5 / 17 |
| Stamina, damage | 15, 13 | 18, 15 |
| Hitstun / blockstun | 26 / 6 | 28 / 8 |
| Reach, push | 46 (steps in 89), 12 | wind wave 240 px, melee 56 (half width 26), 14 |
| **Heavy** SF / AF / RF | 13 / 4 / 20 | 20 / 5 / 26 |
| Stamina, damage | 20, 20 | 24, 23 |
| Hitstun / blockstun | 32 / 15 | 32 / 15 |
| Reach, push | wave of light 280 px, melee 30, 24 | leaps 50, gust 220 px, melee 60, 30 |
| **Parry** SF / AF / RF | 2 / 10 / 5 | 3 / 9 / 7 |

Scaling: Ranged and Holy, Dex 60 / Spirit 60 each (the hybrid default); weights 2 and 8. The Dawnfist Wraps are as fast as the Fists (one frame faster on the hook and the heavy, retuned after the balance check); the Windreaper's Gale Sweep keeps a long melee sweep (56) next to its wave, past the usual 24–32 for a move that fires a projectile.

The Greatmaul goes past the soft ranges on purpose (Colossal Weapons are the slowest and hit hardest). The Catalyst is fully magical and slower than the Wand on every attack (decided 2026-10-14); its light is a bolt, which starts a gatling only with its short melee hitbox.

### Scholar weapons (2026-10-15, **Proposed**)

| | Litany Scroll (Scroll: Magic and Holy, 1H) | Codex of Ages (Tome: Magic and Holy, 2H) |
|---|---|---|
| **Light** SF / AF / RF | 6 / 3 / 11 | 7 / 3 / 12 |
| Stamina, damage | 12, 5 | 13, 5 |
| Hitstun / blockstun | 16 / 6 | 17 / 6 |
| Reach, push, lock | 40, 8, 50 | 44, 8, 50 |
| **Medium** SF / AF / RF | 12 / 4 / 16 | 12 / 2 / 16 |
| Stamina, damage | 16, 8 | 16, 9 |
| Hitstun / blockstun | 30 / 8 | 28 / 8 |
| Reach, push | 64 (half width 22), 12 | bolt 176 px, melee 32, 14 |
| **Heavy** SF / AF / RF | 20 / 2 / 28 | 20 / 5 / 26 |
| Stamina, damage | 22, 3 × 4 | 22, 14 |
| Hitstun / blockstun | 30 / 14 | 32 / 15 |
| Reach, push | ray 240 px (3 hits; up close its melee hitbox 40 is the first), 30 per hit | all around (radius 60), 30 |
| **Parry** SF / AF / RF | 2 / 10 / 6 | 3 / 9 / 7 |

The Illuminated Ray has a melee hitbox like every attack (since 2026-10-16; it was the one exception): up close the melee hit counts as the ray's first hit and the ray deals the other 2, so the 3-hit total holds. It still cancels into Skills on the ray's contact.

- Weapons that aren't Melee hit for **less in melee** than Melee weapons of the same speed: their strength is their type's Skills and their range.
- A **projectile heavy** in a gatling: the medium's hitstun must also cover the projectile's travel to the target (Staff Sweep hitstun 30 vs bolt SF 20 + about 6 frames of flight).
- **Projectiles don't gatling**, but every weapon attack that fires one has a short melee hitbox (reach 24 to 40) that does. Each melee reach must still cover the previous attack's push, or the chain breaks up close (Bow: Quick Shot reach 24 + push 6, so Aimed Shot's reach is 32).

### Ranger weapons (Throwing Knives, Crossbow: Ranged, 1H, base damage 15)

| | Kestrel Throwing Knives | Wasp Hand Crossbow |
|---|---|---|
| **Light** SF / AF / RF | 6 / 2 / 9 (knife 216 px) | 5 / 3 / 8 |
| Stamina, damage | 10, 60% | 11, 9 |
| Hitstun / blockstun | 16 / 5 | 14 / 5 |
| Reach, push, lock | 90, 6, 50 | 34, 6, 45 |
| **Medium** SF / AF / RF | 11 / 2 / 14 (two knives side by side, 234 px, radius 28) | 8 / 2 / 12 (bolt 450 px) |
| Stamina, damage | 15, 100% | 14, 15 |
| Hitstun / blockstun | 22 / 7 | 22 / 7 |
| **Heavy** SF / AF / RF | 16 / 2 / 22 (knife 330 px) | 16 / 2 / 22 (bolt 533 px) |
| Stamina, damage | 20, 145% | 20, 23 |
| Hitstun / blockstun | 30 / 12 | 30 / 14 |
| **Parry** SF / AF / RF | 3 / 9 / 7 | 3 / 9 / 7 |

The Throwing Knives (2026-10-21, replaced the Silverthorn Rapier) throw quicker than any bow or crossbow shot but fly shorter; the medium's pair of knives is the widest weapon projectile, the heavy knocks back. Star chart: light 67, medium 76, heavy 92 (targets 62 / 78 / 88). Battle test (8 rounds per matchup): the first pass at 50 / 90 / 135% won **27%** of its weapon-only duels, so each throw got +10 points of damage (60 / 100 / 145%): **46%** (the rest 42% Wasp Hand Crossbow to 58% War Hammer), mob pack 16.5 s. The other Throwing Weapons (2026-10-21, own move sets; same test, 28 move sets): **Nightfang Kunai 55%**, **Ironleaf Shuriken 53%**, **Moonring Chakram 49%**, Kestrel Throwing Knives 45% (mob pack 23 s, 16 s, 15 s, 16.5 s); the rest 39% (Wasp Hand Crossbow, which lost a few points to the new weapons) to 57% (War Hammer). Star charts: Shuriken 66 / 77 / 92, Chakram 67 / 81 / 96, Kunai 60 / 79 / 95.

### Cleric weapons (Holy, 2026-10-15, **Proposed**)

| | Penitent's Lash (Ceremonial Whip, 1H) | Sunward Seal (Seal, 1H) | Sceptre of the Last Rite (Sceptre, 2H) |
|---|---|---|---|
| **Light** SF / AF / RF | 8 / 3 / 13 | 9 / 2 / 14 (spark 168 px) | 7 / 3 / 12 |
| Stamina, damage | 13, 6 | 12, 6 | 13, 7 |
| Hitstun / blockstun | 18 / 6 | 16 / 6 | 17 / 6 |
| Reach, push, lock | 72, 8, 55 | 24, 8, 45 | 60, 8, 50 |
| **Medium** SF / AF / RF | 13 / 5 / 17 | 14 / 4 / 18 | 12 / 4 / 16 |
| Stamina, damage | 18, 10 | 16, 10 | 16, 12 |
| Hitstun / blockstun | 27 / 8 | 26 / 8 | 28 / 8 |
| Reach, push | 80 (half width 30), 14 | all around (radius 64), 16 | 70 (half width 34), 16 |
| **Heavy** SF / AF / RF | 22 / 5 / 30 | 22 / 2 / 28 | 20 / 2 / 26 |
| Stamina, damage | 24, 15 | 20, 15 | 20, 18 |
| Hitstun / blockstun | 31 / 14 | 32 / 14 | 32 / 14 |
| Reach, push | 112, 26 | column 90 px ahead (radius 26), 24 | orb 300 px, 24 |
| **Parry** SF / AF / RF | 3 / 9 / 7 | 3 / 9 / 6 | 3 / 9 / 7 |

The Lash goes past the reach soft range on purpose (whips are the long-reach family), paying with Spear-like SF and low damage.

### Assassin weapons (Ritual Daggers and Spellblades, **Proposed** 2026-10-15)

| | Rimeblood Kris (Ritual Dagger, 1H, base 10) | Gloamfrost Spellblade (2H, base 12) |
|---|---|---|
| **Light** SF / AF / RF | 3 / 2 / 5 | 6 / 3 / 11 |
| Stamina, damage | 10, 6 | 13, 7 |
| Hitstun / blockstun | 12 / 4 | 17 / 6 |
| Reach, push, lock | 30, 6, 45 | 52, 8, 50 |
| **Medium** SF / AF / RF | 8 / 2 / 11 | 11 / 4 / 15 |
| Stamina, damage | 14, 10 | 17, 12 |
| Hitstun / blockstun | 22 / 6 | 26 / 8 |
| Reach, push | knife 360 px (melee 36), 10 | 66, 12 |
| **Heavy** SF / AF / RF | 14 / 3 / 18 | 18 / 4 / 24 |
| Stamina, damage | 18, 15 | 22, 18 |
| Hitstun / blockstun | 28 / 12 | 30 / 14 |
| Reach, push | 46, burst 70 px ahead (radius 22), 18 | 80, wave 288 px, 22 |
| **Parry** SF / AF / RF | 2 / 8 / 3 | 3 / 9 / 6 |

The Ritual Daggers are the fastest family (light SF and RF below the Fists'): the stab is +6 on hit, paid for with the lowest damage and the shortest reach.

### Stat scaling and weight (**Proposed**, per weapon)
| Weapon | Scaling, one per weapon (100 = +1% damage per effective point) | Weight |
|---|---|---|
| Fists, Club, Spear, Round Shield, War Hammer, Greatmaul | Melee: Str 100 | 0, 5, 6, 5, 6, 14 |
| Staff | Magic: Int 100, Dex 20 | 4 |
| Wand | Magic: Int 100, Dex 20 | 1 |
| Catalyst | Magic: Int 100, Dex 20 | 2 |
| Sacred Mace | Melee and Holy: Str 50, Spirit 50 | 5 |
| Hunting Bow | Ranged: Dex 100, Spd 30 | 3 |
| Kestrel Throwing Knives, Wasp Hand Crossbow, Galewing Recurve | Ranged: Dex 100, Spd 30 | 3, 4, 3 |
| Penitent's Lash, Sunward Seal, Sceptre of the Last Rite | Holy: Spirit 80, 120, 100 | 2, 1, 5 |
| Litany Scroll, Codex of Ages | Magic and Holy: Int 60, Spirit 60 | 1, 2 |
| Rimeblood Kris (Ritual Dagger) | Ranged and Magic: Int 60, Dex 60 | 1 |
| Gloamfrost Spellblade (Spellblade, 2H) | Ranged and Magic: Int 60, Dex 60 | 7 |

- A weapon's scaling keeps a total weight of about 100–130 unless the weapon is meant to stand out. Two-handed weapons get **+20%** on top (the Staff's 120 counts as 144), and dual wielding **averages** the two hands (weighted by the wielder's points in each weapon's stats), so two one-handers never out-scale their better hand.
- Weight grows with size: light one-handers 1–4, one-handed weapons and shields 5–6, Colossal Weapons 14.
- Every attack and typed Skill scales with the wielder's **Power**: both hands' scalings, stat-weighted (2026-10-16).
- Neutral Skills that deal damage scale with their own `own_scaling` (Stomp, Boulder Toss, Rage Grab: Str 100); Neutral Skills without it don't scale.
- The **Neutral body Skills** (punches, kicks, shouts, ki: [skills.md](../design/skills.md#neutral-body-skills-2026-10-16)) belong to no archetype: no requirements, `own_scaling` of 30 in every stat but Carry Weight (a third of a weapon's usual 100), damage set directly (`damage`), so they carry an early character and fall behind focused builds.

### Shields
| | Round Shield | Soft range |
|---|---|---|
| Block SF / AF (minimum) / RF | 3 / 10 / 16 | SF 3–4, AF 8–12, RF 12–20 (heavier than a parry's 4–6) |
| Stamina to start, drain per second held | 8, 12 | 6–12, 8–20 |
| Block arc | 1 (front 3 of 8 directions) | 1 |
| Guard cancel window | 5 frames | 4–6 |
| Guard counter | Shield Bash with 10 invulnerable frames | Invulnerable for its SF |
| Bash (LB) | 10 / 4 / 14, 9 damage, hitstun 24, push 24 | Hitstun ≥ the main hand's heavy SF + 2 |

- A shield's moves must combo **with any main-hand weapon**: main light hitstun ≥ bash SF + 2, bash hitstun ≥ main heavy SF + 2. Check against the Fists, the Club and the War Hammer.

### Weapon attacks battle test (2026-10-21)
`tools/weapon_sim.gd` (`godot --headless --path . --script res://tools/weapon_sim.gd -- 10`, split with `part=1/4` to `part=4/4` and added up by `tools/weapon_sim_sum.py`) plays every move set against every other, AI vs AI, with **weapon attacks only**: the same base damage for every weapon (15, two-handed +20% as in the family table), no stats, no armor, no Skills. It also times how fast each move set KOs a **mob pack** (6 mobs of 60 Health standing around a point). The chart ([weapon-charts.md](weapon-charts.md), `tools/weapon_chart.py`) judges variety and the design rules; this test judges power.
- Before the rework (6 rounds per matchup): duel win rates from **2%** (Greatmaul) to **86%** (Silverthorn Rapier): every weapon dealt about the same percent per button whatever its speed, so fast weapons (Fists, Rapier, Rimeblood Kris, Dawnfist Wraps) out-damaged slow ones (Greatmaul, War Hammer, Dawnbreaker, Penitent's Lash) two to one per frame.
- After (8 rounds per matchup): **41%** (Catalyst) to **56%** (Gloamfrost Spellblade, Silverthorn Rapier). Mob pack: 6 s (Sacred Mace, Censer Flail, Dawnbreaker: area heavies) to 32 s (Spear): area weapons clear crowds, duelists don't, as intended.
- Presets (`balance_sim.gd -- 20 passive=0`, with their Skills): set 1 from 8–80% to 6–78%, set 2 from 20–80% to 16–82%, mean rounds 38 s to 35 s, gauge 4.9 to 4.7 bars a round. The presets' gaps come from their Skills and armor, not their weapons: the Wizard and Assassin are still at the bottom of set 1, the Cleric of set 2.

## Specials

_The tables below are from when each Skill was built; the star chart redo (2026-10-16) retuned most of them. Current numbers are in the data and [skill-charts.md](skill-charts.md)._

| Special | SF / AF / RF | Mana | Stamina | Damage | Poise | Notes | Requires |
|---|---|---|---|---|---|---|---|
| Fireball | 14 / 2 / 16 | 25 | 10 | 10 | Light | Projectile 330 px/s, 100 frames (550 px) | Str 5 / Spirit 5 |
| Lightning Dash | 6 / 12 / 14 | 30 | 15 | 12 | Medium | Moves 132 px through enemies; hitstun 34 to link a light | Dex 5 / Spirit 5 |
| Dragon Punch | 3 / 8 / 40 | 35 | 18 | 26 | Heavy | Invulnerable during SF; push 90; RF 40 = punishable even on hit | Dex 10 / Spirit 10 |
| Ground Slam | 18 / 4 / 24 | 32 | 18 | 24 | Heavy | Leaps 64 px in SF, wide hit (reach 40, half-width 36), push 50; combos after a heavy; −13 on parry | Str 10 |
| Lunge (Melee) | 8 / 4 / 16 | 20 | 12 | 12 | Medium | Moves 90 px, stops on contact; hitstun 26 = +7 on hit, links a light | Dex 10 |
| Cyclone Slash (Melee) | 12 / 6 / 22 | 30 | 18 | 18 | Heavy | Area around the user (radius 60), push 40; −15 on parry | Str 10 / Dex 10 |
| Arcane Orb (Magic) | 18 / 2 / 20 | 30 | 10 | 3 × 11 | Light | Projectile 150 px/s, 150 frames (375 px), 3 hits every 10 frames | Int 10 |
| Arcane Nova (Magic) | 4 / 4 / 36 | 35 | 15 | 16 | Medium | Area (radius 64), invulnerable during SF, push 70; RF 36 | Int 30 |
| Holy Pillar (Holy) | 16 / 6 / 18 | 30 | 12 | 14 | Medium | Stationary strike 100 px ahead (radius 22); hitstun 32 | Spirit 20 |
| Heal (Holy) | 24 / 4 / 24 | 40 | 10 | | | Restores 20 Health on its first AF (scales); no hitbox | Spirit 10 |
| Retreating Shot (Ranged) | 10 / 2 / 14 | 20 | 14 | 7 | Light | Moves 70 px back in SF, then an arrow (650 px/s, 488 px) | Dex 15 |
| Pinning Shot (Ranged) | 22 / 2 / 18 | 32 | 16 | 14 | Heavy | Arrow 700 px/s (583 px); hitstun 44 links a Quick Shot | Dex 15 |
| Shoulder Charge (Melee) | 10 / 6 / 20 | 25 | 15 | 14 | Medium | Moves 120 px, stops on contact, push 60 | Str 25 |
| War Cry (Melee) | 20 / 4 / 20 | 35 | 10 | | | No hitbox; 8 s buff: +1 poise, +10% movement | Str 25 |
| Skull Splitter (Melee) | 20 / 4 / 26 | 30 | 20 | 33 | Heavy | Leaps 110 px, reach 50, push 40 | Str 45 |
| Earthquake (Melee) | 16 / 6 / 30 | 40 | 18 | 18 | Medium | Area (radius 96), hitstun 40 | Str 45 |
| Magic Missile (Magic) | 8 / 2 / 14 | 20 | 8 | 12 | Light | Projectile 720 px/s (480 px) | Int 10 |
| Blink (Magic) | 3 / 6 / 14 | 25 | 10 | | | Moves 160 px through fighters, invulnerable SF + AF, no hitbox | Int 25 |
| Arcane Rune (Magic) | 18 / 2 / 18 | 30 | 12 | 14 | Medium | Stationary trap 120 px ahead (radius 20), lasts 120 frames; hitstun 34 | Int 25 |
| Stomp (Neutral) | 8 / 3 / 16 | 20 | 12 | 10 | Medium | Area (radius 44), push 30; own scaling Str 100 | Str 10 |
| Boulder Toss (Neutral) | 20 / 2 / 22 | 30 | 20 | 20 | Heavy | Projectile 300 px/s, 60 frames (300 px), radius 14, push 40; own scaling Str 100 | Str 25 |
| Leap Slam (Melee) | 16 / 5 / 26 | 35 | 25 | 25 | Heavy | Leaps 140 px, area (radius 56), push 40 | Str 25 |
| Iron Skin (Neutral) | 16 / 4 / 18 | 40 | 10 | | | No hitbox; 6 s buff: +2 poise | Str 45 |
| Spark (Magic) | 6 / 2 / 12 | 12 | 5 | 4 | Light | Projectile 820 px/s, 24 frames (328 px) | Int 10 |
| Repulse (Magic) | 10 / 3 / 20 | 30 | 10 | 6 | Medium | Area (radius 64), push 80 | Int 25 |
| Mana Surge (Magic) | 18 / 4 / 18 | 20 | 8 | | | No hitbox; 6 s buff: costs × 60% | Int 40 |
| Arcane Beam (Magic) | 14 / 4 / 22 | 40 | 12 | 4 × 5 | Medium | Projectile 500 px/s, 30 frames (250 px), radius 12, 4 hits every 6 frames | Int 45 |
| Arcane Lance (Magic) | 22 / 2 / 26 | 55 | 15 | 2 × 22 | Heavy | Projectile 520 px/s, 50 frames (433 px), pierces: up to 2 hits 12 frames apart, push 36 | Int 60 |
| Ascending Dragon (Ranged) | 3 / 8 / 40 | 35 | 18 | 300% (39 with the Dawnfist Wraps) | Heavy | The Monk's dragon punch: invulnerable during SF, push 90 | Dex 15 / Spirit 10 |
| Thunderclap Palm (Holy) | 8 / 4 / 24 | 30 | 14 | 30 | Medium | Area (radius 56), push 70 | Dex 10 / Spirit 15 |
| Reaping Gale (Ranged) | 16 / 2 / 18 | 25 | 14 | 120% (18 with the Windreaper) | Medium | Wind crescent 480 px/s, 50 frames (436 px), radius 14 | Dex 5 / Spirit 5 |
| Whirling Reap (Ranged) | 12 / 12 / 22 | 30 | 18 | 2 × 75% (2 × 11) | Heavy | Area (radius 70), 2 hits 6 frames apart, push 10 | Dex 15 / Spirit 10 |
| Zephyr Step (Neutral) | 3 / 8 / 16 | 20 | 10 | | | Moves 110 px back, invulnerable SF + AF, no hitbox | Dex 15 / Spirit 10 |
| Flèche (Ranged) | 7 / 3 / 16 | 15 | 10 | 60% | Medium | Moves 100 px, stops on contact; hitstun 26 = +8, links a light | Dex 10 |
| Riposte (Ranged) | 4 / 3 / 30 | 25 | 14 | 100% | Heavy | Invulnerable during SF (5 frames), reach 46, push 60; RF 30 | Dex 25 |
| Passata Sotto (Ranged) | 6 / 10 / 18 | 30 | 14 | 75% | Medium | Moves 120 px through fighters, invulnerable frames 4 to 11; hitstun 32 | Dex 25 |
| Snap Shot (Ranged) | 6 / 2 / 12 | 12 | 8 | 70% | Light | Bolt 900 px/s (450 px) | Dex 10 |
| Feint Step (Neutral) | 2 / 8 / 10 | 15 | 8 | | | Moves 90 px back, invulnerable SF + AF, no hitbox | Dex 25 |
| En Garde (Neutral) | 14 / 4 / 14 | 35 | 10 | | | No hitbox; 8 s buff: action speed 120%, movement 115% | Dex 45 |
| Heartseeker (Ranged) | 20 / 2 / 24 | 40 | 15 | 2 × 60% | Heavy | Arrow 780 px/s (585 px), pierces: up to 2 hits 4 frames apart, push 30 | Dex 45 |
| Arrow Rain (Ranged) | 18 / 2 / 20 | 30 | 12 | 3 × 30% | Medium | Stationary strike 150 px ahead (radius 34), 3 hits every 8 frames | Dex 25 |
| Lumen Shard (Holy) | 10 / 2 / 14 | 20 | 10 | 8 | Light | Projectile 480 px/s, 50 frames (400 px) | Spirit 10 |
| Chains of Penance (Holy) | 14 / 2 / 20 | 30 | 12 | 20 | Medium | Projectile 540 px/s (324 px), pulls in 90 px; hitstun 34 links a Lash Crack | Spirit 25 |
| Benediction (Holy) | 16 / 4 / 22 | 35 | 12 | 12 | Medium | Area (radius 60), heals 12, push 60 | Spirit 25 |
| Aegis of Faith (Holy) | 18 / 4 / 18 | 30 | 10 | | | No hitbox; 8 s buff: +1 poise | Spirit 25 |
| Consecrated Ground (Holy) | 18 / 2 / 20 | 35 | 12 | 3 × 4 | Light | Stationary zone 40 px ahead (radius 56), 120 frames, up to 3 hits 40 frames apart | Spirit 45 |
| Sacred Rebuke (Holy) | 5 / 4 / 36 | 35 | 15 | 16 | Medium | Area (radius 64), invulnerable during SF, push 80; RF 36 | Spirit 45 |
| Pillar of Judgment (Holy) | 22 / 6 / 24 | 38 | 15 | 15 | Heavy | Stationary strike 150 px ahead (radius 32); hitstun 36, push 30 | Spirit 45 |
| Miracle of Mending (Holy) | 30 / 4 / 30 | 55 | 15 | | | No hitbox; heals 40 | Spirit 70 |
| Glyph Bolt (Magic) | 10 / 2 / 14 | 22 | 10 | 2 × 6 | Light | Projectile 480 px/s, 50 frames (400 px), 2 hits 6 frames apart | Int 5 / Spirit 5 |
| Sacred Rune (Holy) | 14 / 2 / 16 | 25 | 10 | 10 | Medium | Stationary trap 110 px ahead (radius 22), lasts 180 frames; hitstun 30 | Int 5 / Spirit 5 |
| Inscribed Ward (Holy) | 14 / 4 / 20 | 35 | 12 | 8 | Medium | Area (radius 56), push 40; 8 s buff (hit or miss): +1 poise | Int 10 / Spirit 15 |
| Creeping Sigil (Magic) | 16 / 2 / 18 | 30 | 12 | 2 × 12 | Medium | Slow projectile 75 px/s, 240 frames (300 px), radius 18, 2 hits 30 frames apart | Int 15 / Spirit 10 |
| Circle of Warding (Holy) | 12 / 4 / 20 | 35 | 14 | 3 × 11 | Medium | Stationary ward around the user (radius 52), 100 frames, 3 hits 30 frames apart | Int 20 / Spirit 25 |
| Rime Knife (Ranged) | 10 / 2 / 14 | 25 | 10 | 70% | Light | Thrown knife 780 px/s, 24 frames (312 px) | Int 5 / Dex 5 |
| Shadow Step (Magic) | 4 / 10 / 18 | 30 | 12 | 8 | Medium | Moves 150 px through fighters, hits on the way, invulnerable frames 0–5; hitstun 24 | Int 15 / Dex 10 |
| Hoarfrost Sigil (Magic) | 16 / 2 / 18 | 30 | 12 | 9 | Medium | Stationary trap 110 px ahead (radius 20), 90 frames; hitstun 34, no push | Int 15 / Dex 10 |
| Frost Crescent (Magic) | 14 / 2 / 18 | 28 | 12 | 2 × 7 | Medium | Projectile 480 px/s, 40 frames (320 px), radius 16, 2 hits 8 frames apart | Int 15 / Dex 10 |
| Wraith Thrust (Ranged) | 8 / 4 / 22 | 30 | 14 | 160% | Medium | Moves 150 px, stops on contact, invulnerable during SF, push 40 | Int 20 / Dex 25 |
| Shatter (Magic) | 12 / 4 / 24 | 35 | 14 | 22 | Heavy | Area (radius 60), push 50 | Int 25 / Dex 20 |

Fireball is Magic, Dragon Punch and Ground Slam are Melee, Lightning Dash is Neutral. Leap Slam (Stamina 25) and Arcane Lance (Mana 55) go past the soft ranges: they're higher-tier Skills (requirements Str 25 and Int 60).

Soft ranges: Mana 20–40, Stamina 10–20, damage 8–28. Stronger effects pay more Mana or more RF:
- **Invulnerable frames** on a Special come with a big RF (Dragon Punch: RF 40).
- **Projectiles** are slow to start (SF 12+) or weak (light poise, 10 damage).
- **Movement through enemies** keeps damage low.

## Supers (1 bar, no Stamina, SUPER poise, invulnerable during SF)

_The tables below are from when each Skill was built; the star chart redo (2026-10-16) retuned most of them. Current numbers are in the data and [skill-charts.md](skill-charts.md)._

| Super | SF / AF / RF | Total damage | Notes | Requires |
|---|---|---|---|---|
| Super Fireball | 18 / 2 / 30 | 35 (5 × 7) | Beam: 600 px/s, 45 frames, radius 22, 5 hits every 4 frames, carries the target (push 40 over 4, hitstop 0) | Str 15 / Spirit 15 |
| Barrage | 8 / 24 / 0 → 3 / 4 / 28 | 38 (6 × 3 + 20) | Steps in 20 px; re-hits every 4 frames, then a finisher with push 110 | Dex 15 / Spirit 15 |
| Earthsplitter | 16 / 2 / 30 | 36 (3 × 12) | Ground quake: 360 px/s, 50 frames, radius 24, 3 hits every 5 frames | Str 25 |
| Bone Crusher | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 32 | 44 (14 + 10 + 20) | Three blows chained by follow-ups; the last pushes 100 | Str 45 |
| Mountain Breaker | 22 / 6 / 30 | 45 | Leaps 120 px through fighters, area (radius 80), push 60 | Str 45 |
| Arcane Barrage | 14 / 2 / 4 → 4 / 2 / 4 → 4 / 2 / 26 | 39 (15 + 11 + 13) | Three bolts, 540 px/s, 50 frames | Int 25 |
| Meteor | 24 / 8 / 26 | 40 | Stationary strike 180 px ahead (radius 48), push 50 | Int 45 |
| Arcane Storm | 10 / 24 / 26 | 35 (5 × 7) | Area (radius 90), re-hits every 5 frames | Int 45 |
| Whirlwind | 8 / 20 / 24 | up to 35 (5 × 7) | Spins 100 px through the target (from frame 8 over 20); re-hits every 4 frames, push +6 per hit carries it along; hitstun 30: +2 on hit, ends behind the target | Str 15 / Dex 15 |
| Avalanche | 14 / 2 / 30 | 36 (3 × 12) | Rolling rocks: 240 px/s, 70 frames (280 px), radius 24, 3 hits every 8 frames | Str 50 |
| Berserker Rush | 8 / 30 / 24 | up to 30 (5 × 6) | Charges 200 px (from frame 8 over 30), re-hits every 6 frames (reach 30), carries the target | Str 40 / Dex 15 |
| Prismatic Ray | 12 / 2 / 34 | 66 (6 × 11) | Beam: 700 px/s, 40 frames (467 px), radius 20, 6 hits every 4 frames | Int 55 |
| Mirror Step | 12 / 4 / 24 | 26 | Blinks 180 px through fighters during SF, then an area (radius 70), push 50 | Int 35 / Dex 10 |
| Time Slip | 10 / 4 / 14 | | No hitbox; 8 s buff: attacks and Specials 40% faster (SF and RF), +25% movement | Int 50 / Spd 20 |
| Hundred Hands of Heaven (Ranged) | 8 / 24 / 0 → 3 / 4 / 28 | 62 (6 × 7 + 20, Dawnfist Wraps) | Barrage for Ranged weapons: 50% per flurry hit, finisher 150% with push 110 | Dex 15 / Spirit 10 |
| Sunfall Palm (Holy) | 16 / 2 / 30 | 60 (5 × 12) | Beam: 600 px/s, 45 frames, radius 22, 5 hits every 4 frames, carries the target | Dex 20 / Spirit 25 |
| Reaper's Tempest (Ranged) | 8 / 20 / 24 | 40 (5 × 8, Windreaper) | Spins 120 px through the target, re-hits every 4 frames, push +6 carries it | Dex 25 / Spirit 20 |
| Gale of the Ninth Heaven (Holy) | 18 / 2 / 30 | 54 (6 × 9) | Tornado: 210 px/s, 90 frames (355 px), radius 30, 6 hits every 8 frames, push 28 per hit carries the target | Dex 15 / Spirit 30 |
| Skyward Dragon (Ranged) | 6 / 10 / 32 | 32 (2 × 16, Dawnfist Wraps) | Two-hit rising uppercut, 5 frames apart, steps in 16 px | Dex 15 / Spirit 10 |
| Mantra of the Thunder King (Holy) | 20 / 6 / 28 | 36 | Stationary strike 140 px ahead (radius 44), hitstun 40, push 40 | Dex 20 / Spirit 25 |
| Thousand Cuts (Ranged) | 8 / 24 / 0 → 3 / 4 / 30 | 33 (6 × 3 + 15 with 15-damage weapons) | Steps in 30 px; re-hits every 4 frames, then a finisher with push 100 | Dex 45 |
| Afterimage (Ranged) | 8 / 18 / 24 | up to 33 (3 × 11) | Dashes 140 px through the target, re-hits every 6 frames | Dex 25 |
| Bolt Storm (Ranged) | 14 / 2 / 30 | 36 (6 × 6) | Bolt stream 800 px/s, 40 frames, radius 14, 6 hits every 3 frames, push 40 | Dex 40 |
| Twin Fangs (Ranged) | 10 / 2 / 4 → 4 / 2 / 26 | 36 (2 × 18) | Two arrows, 800 px/s, 40 frames | Dex 25 |
| Arrow Storm (Ranged) | 16 / 2 / 28 | 25 (5 × 5 with the bow) | Stationary strike 170 px ahead (radius 56), 5 hits every 6 frames | Dex 45 |
| Gale Arrow (Ranged) | 12 / 2 / 32 | 28 (4 × 7 with the bow) | Arrow beam 700 px/s, 45 frames, radius 18, 4 hits every 4 frames, push 60 | Dex 55 |
| Flagellant's Fury (Holy) | 8 / 24 / 0 → 3 / 4 / 28 | 64 (6 × 8 + 16) | Steps in 24 px; lashes every 4 frames (reach 70), then the Final Lash (reach 80, push 110) | Spirit 45 |
| Ray of Absolution (Holy) | 16 / 2 / 30 | 50 (5 × 10) | Beam: 640 px/s, 42 frames (448 px), radius 22, 5 hits every 4 frames, carries the target | Spirit 25 |
| Sanctuary (Holy) | 10 / 6 / 26 | 18 | Area (radius 96), heals 8, push 80 | Spirit 70 |
| Triune Pillars (Holy) | 14 / 2 / 0 → 6 / 2 / 0 → 6 / 2 / 28 | up to 36 (10 + 12 + 14) | Three stationary strikes 70, 130, 190 px ahead (radius 30); each target is in one or two | Spirit 45 |
| Hymn of the Faithful (Holy) | 12 / 4 / 16 | | No hitbox; 10 s buff: +1 poise, costs × 60%, Stamina refilled | Spirit 25 |
| Seraph's Descent (Holy) | 16 / 6 / 30 | 34 | Leaps 150 px through fighters, area (radius 80), push 60 | Spirit 45 |
| Thousand Verses | 14 / 2 / 30 | 48 (6 × 8) | Beam: 360 px/s, 78 frames (468 px), radius 20, 6 hits every 5 frames, carries the target (push 30 over 5, hitstop 0) | Int 25 / Spirit 20 |
| Binding Litany | 8 / 24 / 0 → 3 / 4 / 28 | 44 (6 × 5 + 14) | Steps in 20 px; re-hits every 4 frames (reach 44), then Amen with push 100 | Int 15 / Spirit 30 |
| Sigil of Judgment | 20 / 6 / 28 | 51 (3 × 17) | Stationary strike 170 px ahead (radius 48), 3 hits 10 frames apart | Int 20 / Spirit 25 |
| Scripture | 10 / 20 / 24 | 36 (4 × 9) | Area (radius 84), re-hits every 6 frames; 10 s buff (hit or miss): costs × 50%, +2 damage per hit | Int 25 / Spirit 30 |
| Frost Flurry | 6 / 20 / 0 → 3 / 4 / 28 | 35 with the Kris (5 × 4 + 15) | Steps in 30 px; re-hits every 4 frames (40%), then a finisher (150%) with push 100 | Int 10 / Dex 15 |
| Hail of Knives | 14 / 2 / 30 | 36 (6 × 6) | Beam: 640 px/s, 42 frames (448 px), radius 18, 6 hits every 4 frames, carries the target | Int 25 / Dex 20 |
| Frozen Waltz | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 30 | 39 with the Spellblade (11 + 10 + 18) | Steps in 40 px; three cuts chained by follow-ups, the last pushes 100 | Int 20 / Dex 25 |
| Winter Moon | 16 / 2 / 32 | 40 (4 × 10) | Wave: 520 px/s, 48 frames (416 px), radius 28, 4 hits every 5 frames | Int 40 / Dex 30 |

Soft ranges: SF 6–20, total damage 30–45, RF 20–35 after the last hit (punishable if blocked, but not by everything).

## Ultimates (3 bars, no Stamina, ULTIMATE poise, invulnerable during SF and AF, cancels anything)

_The tables below are from when each Skill was built; the star chart redo (2026-10-16) retuned most of them. Current numbers are in the data and [skill-charts.md](skill-charts.md)._

| Ultimate | SF / AF / RF | Damage | Notes | Requires |
|---|---|---|---|---|
| Thunder God | 14 / 6 / 26 | 20 | Lightning strikes the user: area hit around them (radius 110), push 60 outward, hitstun 40; then a 20 s buff (hit or miss): +30% movement, attacks and Specials 30% faster (SF and RF), +4 lightning damage per hit | Dex 30 / Spirit 30 |
| Titan's Wrath | 12 / 8 / 28 | 30 | Area (radius 120), pulls in (−20), hitstun 56; then a 15 s buff (hit or miss): +2 poise, costs × 50%, +15% movement, Stamina refilled | Str 55 |
| Singularity | 16 / 30 / 0 → 2 / 4 / 30 | 45 (5 × 3 + 30) | Area pull (radius 140, −12 every 6 frames), then a burst (radius 120, push 120) | Int 55 |
| Archmage | 12 / 6 / 24 | 22 | Area (radius 110), push 70; then a 20 s buff (hit or miss): costs × 50%, attacks and Specials 20% faster, Mana refilled | Int 60 |
| Rage Grab | 6 / 16 / 12 | 22 | Dash-in up to 176 px, stops on contact, pulls in (−30), hitstun 52 for a heavy follow-up; Enraged on contact | Str 60 |
| Cataclysm | 16 / 30 / 30 | 50 (5 × 10) | Area (radius 140), pulls in (−10), re-hits every 6 frames | Str 60 |
| Starfall | 16 / 36 / 30 | 54 (6 × 9) | Area (radius 150), re-hits every 6 frames, push 4 | Int 65 |
| Eye of the Storm (Holy) | 14 / 30 / 0 → 2 / 4 / 30 | 50 (5 × 4 + 30) | Area pull (radius 140, −12 every 6 frames), then Harvest of Heaven (radius 120, push 120) | Dex 35 / Spirit 35 |
| Nirvana Rush (Ranged) | 6 / 20 / 30 | 35 (5 × 7, Dawnfist Wraps) | Dash-in up to 180 px, stops on contact, re-hits every 4 frames; Nirvana on contact (600 frames, +1 poise, costs × 75%) | Dex 25 / Spirit 20 |
| Perfect Duel (Ranged) | 6 / 14 / 0 → 2 / 30 / 0 → 4 / 4 / 30 | 57 (9 + 6 × 5 + 18) | Dash-in up to 170 px, stops on contact, hitstun 60; a flurry every 5 frames, then a finisher with push 120 | Dex 65 |
| Deadeye (Ranged) | 12 / 4 / 24 | 16 (with the bow) | Arrow 1000 px/s, hitstun 50, push 80; then a 20 s buff (hit or miss): costs × 50%, attacks and Specials 25% faster, +10% movement, +3 damage per hit | Dex 60 |
| Arrow Eclipse (Ranged) | 16 / 4 / 30 | 54 (6 × 9 with the bow) | Stationary area 160 px ahead (radius 100), 6 hits every 6 frames | Dex 60 |
| Divine Intervention (Holy) | 10 / 8 / 28 | 20 | Area (radius 130), push 100, heals 20; then a 20 s buff (hit or miss): +1 poise, costs × 50%, Stamina and Mana refilled | Spirit 70 |
| Heaven's Verdict (Holy) | 14 / 6 / 30 | 60 (6 × 10) | Stationary column 130 px ahead (radius 60), 36 frames, 6 hits; on contact a 20 s buff: attacks and Specials 20% faster, +3 damage a hit | Spirit 60 |
| Requiem of Light (Holy) | 16 / 30 / 30 | 45 (5 × 9) | Area (radius 130), pulls in (−8), re-hits every 6 frames | Spirit 45 |
| The Forbidden Chapter | 16 / 8 / 30 | 45 (5 × 9) | Stationary seal 150 px ahead (radius 72), 5 hits 10 frames apart, hitstun 40; Enlightened on contact | Int 35 / Spirit 35 |
| Time Warp | 14 / 6 / 28 | 22 | Slips 40 px back in SF, area (radius 110), push 60, hitstun 40, heals 40; then a 10 s buff (hit or miss): Stamina and Mana refilled, attacks and Specials 25% faster, +20% movement | Int 50 / Spirit 50 |
| Absolute Zero | 12 / 6 / 22 | 28 + a full gatling | Area (radius 130), no push, hitstun 70: 43 frames of advantage, a full gatling from up close | Int 35 / Dex 35 |
| Nightfall Execution | 6 / 14 / 14 | 250% (Spellblade 30) + a heavy | Dash-in up to 220 px, stops on contact, pulls in (−20), hitstun 52; Wraith Veil on contact (15 s: action speed 125%, movement 130%, costs × 60%) | Int 30 / Dex 40 |

Soft ranges: damage 20–60 (direct or with its follow-up), and a **game-changing effect** (a buff, a long hitstun, a transformation). The only move that makes Bosses flinch.

**Enraged** (buff): 1200 frames, +1 poise, costs × 50%, refills Stamina and Mana. Buff numbers in this file may predate the buff tiers (2026-10-18): every buff now sits on a tier of `data/buff_tiers.tres`, see [skills.md](../design/skills.md#buff-tiers-decided-2026-10-18).

Ranger buffs: **En Garde** 480 frames, action speed 120%, movement 115%. **Deadeye** 1200 frames, costs × 50%, action speed 125%, movement 110%, +3 damage per hit.

Special and Super buffs: **War Cry** 480 frames, +1 poise, +10% movement. **Iron Skin** 360 frames, +2 poise. **Mana Surge** 360 frames, costs × 60%. **Time Slip** 480 frames, action speed 140%, movement 125%.

Cleric buffs (2026-10-15, **Proposed**): **Aegis of Faith** 480 frames, +1 poise. **Hymn of the Faithful** 600 frames, +1 poise, costs × 60%, refills Stamina. **Divine Grace** 1200 frames, +1 poise, costs × 50%, refills Stamina and Mana. **Zealous Fervor** 1200 frames, action speed 120%, +3 damage a hit.

Scholar buffs (**Proposed**): **Inscribed Ward** 480 frames, +1 poise. **Scripture** 600 frames, costs × 50%, +2 damage per hit. **Enlightened** (The Forbidden Chapter, on contact) 1200 frames, costs × 50%, action speed 115%, +2 damage per hit, Mana refilled. **Time Warp** 600 frames, action speed 125%, movement 120%, Stamina and Mana refilled.

Requirements in the tables are **Proposed**; they follow the tiers in [archetypes.md](../design/soft-classes/archetypes.md#requirement-tiers) (Specials I to IV, Supers II to V, Ultimates III to V).

## Armor

| Piece | Type | Slot | Requires | Defense | Barrier | Glancing | Health / regen | Weight |
|---|---|---|---|---|---|---|---|---|
| Leather Cap (Normal) | Untyped | Helm | | 2 | | | | 2 |
| Leather Gloves (Normal) | Untyped | Gloves | | 1 | | | | 1 |
| Leather Jerkin (Normal) | Untyped | Chest | | 4 | | | | 5 |
| Leather Trousers (Normal) | Untyped | Pants | | 3 | | | | 3 |
| Brigand Chief's Iron Helm (Rare, iron) | Untyped | Helm | | 6 | | | | 8 |
| Horned Helm (Warlord, Normal) _Proposed_ | Plate | Helm | Str 20 | 6 | | | | 8 |
| Iron Bracers (Warlord, Normal) _Proposed_ | Plate | Gloves | Str 10 | 3 | | | | 4 |
| Fur Mantle (Warlord, Normal) _Proposed_ | Plate | Chest | Str 40 | 12 | | | | 16 |
| Iron Greaves (Warlord, Normal) _Proposed_ | Plate | Pants | Str 30 | 9 | | | | 12 |
| Wizard Hat (Arcane, Normal) _Proposed_ | Arcane | Helm | Int 15 | | 40 | | | 2 |
| Spellweave Gloves (Arcane, Normal) _Proposed_ | Arcane | Gloves | Int 10 | | 25 | | | 1 |
| Arcane Robe (Arcane, Normal) _Proposed_ | Arcane | Chest | Int 40 | | 100 | | | 6 |
| Arcane Leggings (Arcane, Normal) _Proposed_ | Arcane | Pants | Int 25 | | 60 | | | 3 |
| Pilgrim's Headwrap (Pilgrim, Normal) _Proposed_ | Pilgrim Wraps | Helm | Dex 10 / Spirit 10 | | | 3% | +6 / +0.5/s | 1 |
| Prayer-Bead Wraps (Pilgrim, Normal) _Proposed_ | Pilgrim Wraps | Gloves | Dex 5 / Spirit 5 | | | 2% | +4 / +0.25/s | 1 |
| Pilgrim's Wraps (Pilgrim, Normal) _Proposed_ | Pilgrim Wraps | Chest | Dex 30 / Spirit 30 | | | 4% | +12 / +0.75/s | 4 |
| Pilgrim's Trousers (Pilgrim, Normal) _Proposed_ | Pilgrim Wraps | Pants | Dex 20 / Spirit 20 | | | 3% | +8 / +0.5/s | 2 |
| Duelist's Plumed Hat (Duelist, Normal) _Proposed_ | Duelist | Helm | Dex 10 | | | 5% | | 1 |
| Duelist's Fencing Gloves (Duelist, Normal) _Proposed_ | Duelist | Gloves | Dex 5 | | | 3% | | 1 |
| Duelist's Doublet (Duelist, Normal) _Proposed_ | Duelist | Chest | Dex 30 | | | 10% | | 4 |
| Duelist's Breeches (Duelist, Normal) _Proposed_ | Duelist | Pants | Dex 20 | | | 6% | | 2 |
| Mitre of the Dawn (Dawn Vestments, Normal) _Proposed_ | Vestments | Helm | Spirit 15 | | | | +15 / +1/s | 3 |
| Votive Gloves (Dawn Vestments, Normal) _Proposed_ | Vestments | Gloves | Spirit 10 | | | | +10 / +0.5/s | 2 |
| Chasuble of the Dawn (Dawn Vestments, Normal) _Proposed_ | Vestments | Chest | Spirit 35 | | | | +45 / +2.5/s | 8 |
| Hallowed Cassock (Dawn Vestments, Normal) _Proposed_ | Vestments | Pants | Spirit 25 | | | | +30 / +2/s | 6 |
| Runescribe Cowl (Scholar, Normal) _Proposed_ | Runecloth | Helm | Int 10 / Spirit 10 | | 10 | | +6 / +0.5/s | 1 |
| Inkbound Gloves (Scholar, Normal) _Proposed_ | Runecloth | Gloves | Int 5 / Spirit 5 | | 5 | | +4 / +0.25/s | 1 |
| Runescribe Robe (Scholar, Normal) _Proposed_ | Runecloth | Chest | Int 30 / Spirit 30 | | 35 | | +12 / +0.75/s | 5 |
| Runescribe Breeches (Scholar, Normal) _Proposed_ | Runecloth | Pants | Int 20 / Spirit 20 | | 20 | | +8 / +0.5/s | 2 |
| Shadowweave Cowl (Shadowweave, Normal) _Proposed_ | Shadowweave | Helm | Int 10 / Dex 10 | | 15 | 3% | | 1 |
| Shadowweave Wraps (Shadowweave, Normal) _Proposed_ | Shadowweave | Gloves | Int 5 / Dex 5 | | 10 | 2% | | 1 |
| Shadowweave Coat (Shadowweave, Normal) _Proposed_ | Shadowweave | Chest | Int 30 / Dex 30 | | 45 | 7% | | 4 |
| Shadowweave Leggings (Shadowweave, Normal) _Proposed_ | Shadowweave | Pants | Int 20 / Dex 20 | | 30 | 5% | | 2 |

- **Plate** gives defense and needs Strength; **Arcane** gives Barrier and needs Intelligence; **Duelist** gives Delayed damage and needs Dexterity; **Vestments** gives Health and needs Spirit. A **hybrid** piece needs its requirement in both of its stats and gives both defenses at about half strength each (Shadowweave about 70% of each, to make up for Delayed damage not counting what the Barrier soaks). A piece below its requirement gives nothing. The requirement grows with the piece's weight (gloves lowest, chest highest).
- The Warlord set is the heavy tier: 30 defense for 40 weight (3× leather's defense for about 3.6× its weight). The Arcane set gives 225 Barrier for 12 weight (about a third of a level 30 fighter's Health).
- **Delayed damage tiers** (**Proposed**, 2026-10-16): a full light Duelist set 24%, medium about 32%, heavy 40%. **Vestments tiers** (**Proposed**): a full light set +60 Health and +4 Health a second, scaling with weight like Plate (the Dawn Vestments, about 1.7×, give +100 and +6, a little less regeneration since the Cleric heals). Hybrids take half of each parent at their tier.
- **Delayed damage** rules (`StatRules`, reworked 2026-10-16): the share of a hit's Health damage goes to Delayed damage; every 60 ticks 10% of it (at least 10) is taken, Barrier first, then Health; dealing damage takes 100% of it (after the target's armor) off. Health regeneration and heals don't touch it.
- **Balance check after the Delayed damage armor** (2026-10-16, `balance_sim.gd -- 40`, duel win rates before → after): Assassin 65% → 66%, Ranger 61% → 60%, Monk 29% → 31%, **Gladiator 34% → 28%** (Brigandine halves its old Plate stand-in's 20 defense, and the AI doesn't press to win gray health back); everyone else within 2 points. Mean round lengths moved by 3 s or less.
- **Balance check after the remaining sets** (2026-10-16, `balance_sim.gd -- 40 passive=0`, duel win rates before → after): **Crusader 57% → 76%**, **Cleric 49% → 64%** (Health regeneration outlasts chip damage; their rounds run 2 to 15 s longer), Scholar 47% → 37%, Druid 46% → 39%, Assassin 48% → 42%, Barbarian 59% → 54%, Gladiator 40% → 36%; the rest within 1 point. Not retuned yet: the user may rework Delayed damage first.
- **Balance check after Delayed damage** (2026-10-16, `balance_sim.gd -- 40 passive=0`, duel win rates before → after the Delayed damage rework): Gladiator 36% → 32%, Ranger 62% → 59%, Scholar 37% → 40%, Crusader 76% → 78%; the rest within 1 point. Mean round lengths moved by 1.5 s or less (Assassin matchups up to 5 s shorter). Not retuned.
- **Barrier** rules (`StatRules`): refills after 240 ticks without damage, from empty to full in 120 ticks; the hit that breaks it passes 100% of the rest into Health.
- Damage taken × `50 / (50 + total defense)` (`SimConfig.defense_scale`). The full leather set (10) cuts about 17%.
- Slot weighting: **chest > pants > helm > gloves**.
- **Proposed** material tiers (until the user sets real ones): light (leather) ≈ 1× leather, medium (chain, scale) ≈ 2× defense for 2.5× weight, heavy (plate) ≈ 3× defense for 4× weight. A full plate set (~30 defense) cuts about 38%.
- Boss or unique pieces (not part of a set) follow the same tiers. What makes them special is their rarity (gem slots) and, for Legendaries, unique enchants (not in the game yet).

## Crusader preset content (2026-10-15, **Proposed**)

| | Dawnbreaker (Morning Star: Melee and Holy, 2H) |
|---|---|
| **Light** SF / AF / RF | 10 / 4 / 15 |
| Stamina, damage | 16, 11 (60% of 18) |
| Hitstun / blockstun | 20 / 8 |
| Reach, push, lock | 66 (half width 20), 10, 55 |
| **Medium** SF / AF / RF | 14 / 5 / 20 |
| Stamina, damage | 22, 18 |
| Hitstun / blockstun | 32 / 11 |
| Reach, push | 70 (half width 32), 18 |
| **Heavy** SF / AF / RF | 26 / 6 / 32 |
| Stamina, damage | 28, 27 |
| Hitstun / blockstun | 36 / 17 |
| Reach, push | all around (radius 72), 40 |
| **Parry** SF / AF / RF | 3 / 9 / 8 |

Morning Stars sit between the War Hammer and the Greatmaul on every move. Scaling and weight: **Censer Flail** (Flail) Melee and Holy Str 60 / Spirit 60, base 15, weight 5; **Dawnbreaker** Melee and Holy Str 60 / Spirit 60, base 18, weight 10.

| Skill | Kind | Type | SF / AF / RF | Cost | Damage | Notes | Requires |
|---|---|---|---|---|---|---|---|
| Burning Charge | Special | Melee | 10 / 6 / 20 | 25 Mana, 15 Stamina | 100% | Charges 130 px, stops on contact, push 50 | Str 15 / Spirit 10 |
| Censer Storm | Special | Melee | 12 / 18 / 22 | 32 Mana, 18 Stamina | 3 × 60% | Area (radius 60), re-hits every 6 frames | Str 25 / Spirit 20 |
| Hallowed Embers | Special | Holy | 16 / 2 / 18 | 30 Mana, 12 Stamina | 3 × 8 | Burning ground 90 px ahead (radius 34), 90 frames, a hit every 30 | Str 20 / Spirit 25 |
| Falling Star | Special | Melee | 18 / 5 / 26 | 34 Mana, 22 Stamina | 210% | Leaps 130 px, area (radius 60), push 40 (Stamina 22: tier III) | Str 25 / Spirit 20 |
| Zealot's Fury | Super | Melee | 8 / 24 / 0 → 3 / 4 / 28 | 1 bar | 6 × 27% + 107% (40 with a Flail) | Steps in 24 px, re-hits every 4 frames, finisher push 110 | Str 25 / Spirit 20 |
| Aegis of Flame | Super | Holy | 8 / 20 / 24 | 1 bar | 4 × 8 | Area (radius 70), re-hits every 5; 8 s buff hit or miss: +1 poise, +2 burn per hit | Str 20 / Spirit 25 |
| Cleansing Fire | Super | Holy | 16 / 2 / 30 | 1 bar | 4 × 16 | Wave 420 px/s, 60 frames (420 px), radius 28, 4 hits every 5 frames | Str 20 / Spirit 25 |
| Divine Verdict | Super | Melee | 12 / 4 / 0 → 4 / 4 / 30 | 1 bar | 160% + 117% (50 with Dawnbreaker) | Steps in 30 px, pulls in, then a burst (radius 90, push 90) | Str 35 / Spirit 35 |
| Crusade | Ultimate | Melee | 6 / 16 / 14 | 3 bars | 160% (24 with a Flail) | Dash-in up to 180 px, stops on contact, hitstun 50; 20 s buff on contact: +1 poise, costs × 50%, +3 burn per hit, Stamina refilled | Str 35 / Spirit 35 |
| Pyre | Ultimate | Holy | 14 / 36 / 18 | 3 bars | 6 × 14 | Area (radius 130), re-hits every 6; heals 30 (scaled) on its first AF frame | Str 50 / Spirit 50 |
| Sunfall | Ultimate | Holy | 16 / 2 / 30 | 3 bars | 4 × 11 | Column 150 px ahead (radius 50), 4 hits every 6 frames, hitstun 40 | Str 20 / Spirit 25 |

**Crusade** buff: 1200 frames, +1 poise, costs × 50%, +3 hit damage, refills Stamina. **Aegis of Flame** buff: 480 frames, +1 poise, +2 hit damage.

| Piece | Type | Slot | Requires | Defense | Health | Health regen | Weight |
|---|---|---|---|---|---|---|---|
| Templar Great Helm (Templar, Normal) | Templar Mail | Helm | Str 15 / Spirit 15 | 3 | +15 | +1/s | 6 |
| Templar Gauntlets (Templar, Normal) | Templar Mail | Gloves | Str 10 / Spirit 10 | 2 | +10 | +0.5/s | 4 |
| Templar Tabard (Templar, Normal) | Templar Mail | Chest | Str 35 / Spirit 35 | 5 | +30 | +2/s | 13 |
| Templar Greaves (Templar, Normal) | Templar Mail | Pants | Str 25 / Spirit 25 | 3 | +20 | +1.5/s | 9 |

The Templar set (Templar Mail since 2026-10-16): 13 defense, +75 Health and +5 Health a second for 32 weight, between the medium and heavy tiers (Plate with 25 defense before).

Balance smoke test (2026-10-15, `balance_sim.gd -- 10`): Barbarian vs Crusader 32 s (6 / 4), Wizard vs Crusader 38 s (0 / 10), Crusader mirror 32 s; no timeouts. The Crusader builds 6 to 10 bars a round (Spirit 50 raises gauge gain and capacity), about twice the others: watch it if Spirit builds feel Super-heavy.

## Gladiator preset (2026-10-15, **Proposed**)

### Gladiator weapons (Axes and Halberds)
| | Bloodsand Axe (Melee and Ranged, 1H) | Colosseum Halberd (Melee and Ranged, 2H) |
|---|---|---|
| Base damage, weight | 18, 5 | 21, 10 |
| Scaling | Melee and Ranged: Str 60, Dex 60 | Melee and Ranged: Str 60, Dex 60 (+20% two-handed) |
| **Light** SF / AF / RF | 6 / 3 / 11 | 9 / 3 / 14 |
| Stamina, damage | 13, 11 | 15, 13 |
| Hitstun / blockstun | 17 / 6 | 19 / 6 |
| Reach, push, lock | 48, 8, 50 | 70, 8, 55 |
| **Medium** SF / AF / RF | 11 / 5 / 15 | 14 / 5 / 18 |
| Stamina, damage | 17, 18 | 19, 21 |
| Hitstun / blockstun | 26 / 8 | 28 / 8 |
| Reach, push | 52 (half width 30), 14 | 80 (half width 30), 14 |
| **Heavy** SF / AF / RF | 18 / 2 / 24 (throw) | 22 / 2 / 30 (throw) |
| Stamina, damage | 22, 27 | 26, 32 |
| Hitstun / blockstun | 30 / 14 | 32 / 14 |
| Reach, push | axe 320 px (melee 32), 24 | halberd 450 px (melee 40), 30 |
| **Parry** SF / AF / RF | 2 / 10 / 6 | 3 / 9 / 7 |

The heavies are throws (`scaling_type` Ranged). The Axe is the fastest one-hander after the Fists and Wand; the Halberd pays for its reach with SF. Both hit harder than the older weapons, whose base damages predate the 2026-10-15 table.

### Gladiator preset Skills
| Skill | Kind | Type | SF / AF / RF | Cost | Damage | Notes | Requires |
|---|---|---|---|---|---|---|---|
| Hurled Hatchet | Special | Ranged | 12 / 2 / 16 | 20 Mana, 12 Stamina | 100% | Projectile 450 px/s (450 px), medium poise | Str 5 / Dex 5 |
| Crowd's Roar | Special | Neutral | 24 / 4 / 20 | 30 Mana, 10 Stamina | | 8 s buff: action speed 115%, movement 115% | Str 10 / Dex 15 |
| Reaping Hook | Special | Melee | 14 / 4 / 18 | 25 Mana, 14 Stamina | 60% | Reach 110, pulls in 50, hitstun 34 (+13) | Str 10 / Dex 15 |
| Crimson Gash | Special | Melee | 12 / 9 / 20 | 30 Mana, 16 Stamina | 3 × 40% | Reach 75, re-hits every 4 frames | Str 15 / Dex 10 |
| Headsman's Cleave | Special | Melee | 20 / 4 / 26 | 35 Mana, 20 Stamina | 140% | Leaps 90 px, heavy poise, push 40 | Str 25 / Dex 20 |
| Axe Storm | Super | Ranged | 14 / 2 / 30 | 1 bar | 5 × 45% | Beam 420 px/s (378 px), radius 20, every 5 frames | Str 20 / Dex 20 |
| Impaler | Super | Melee | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 4 / 32 | 1 bar | 60 + 50 + 70% | Reach 100 then 60; the last pushes 110 | Str 25 / Dex 20 |
| Execution | Ultimate | Melee | 8 / 14 / 0 → 16 / 4 / 30 | 3 bars | 60 + 220% | Dash 160 px, stops on contact, hitstun 60; Crowd's Favor on contact | Str 35 / Dex 35 |
| Pollice Verso | Ultimate | Ranged | 14 / 2 / 34 | 3 bars | 6 × 45% | Beam 540 px/s (450 px), radius 24; Crowd's Favor on contact | Str 30 / Dex 40 |

**Crowd's Roar** buff: 480 frames, action speed 115%, movement 115%. **Crowd's Favor** buff: 900 frames, +1 poise, costs × 50%, action speed 115%, movement 115%, Stamina refilled.

### Gladiator armor
| Piece | Type | Slot | Requires | Defense | Delayed damage | Weight |
|---|---|---|---|---|---|---|
| Crested Galea (Gladiator, Normal) _Proposed_ | Brigandine | Helm | Str 15 / Dex 15 | 2 | 3% | 5 |
| Gladiator's Manica (Gladiator, Normal) _Proposed_ | Brigandine | Gloves | Str 10 / Dex 10 | 1 | 2% | 3 |
| Gladiator's Half-Plate (Gladiator, Normal) _Proposed_ | Brigandine | Chest | Str 30 / Dex 30 | 4 | 6% | 12 |
| Gladiator's Greaves (Gladiator, Normal) _Proposed_ | Brigandine | Pants | Str 20 / Dex 20 | 3 | 5% | 8 |

The medium tier, half of each parent: 10 defense and 16% Delayed damage for 28 weight (Plate as a stand-in before 2026-10-16: 20 defense).

### Gladiator balance check
`tools/balance_sim.gd -- 10` on 2026-10-15 (AI vs AI, mean round length): Gladiator mirror 34 s (5 / 5), Barbarian vs Gladiator 29 s (the Barbarian wins 10 / 10, keeping 34% Health), Wizard vs Gladiator 48 s (the Wizard wins 7 / 10). Against a passive target the Gladiator takes 30 to 33 s (the Barbarian 21 to 25 s, the Wizard 38 to 43 s). No timeouts. Most of its damage comes from weapon attacks (about 70%).

## Druid preset (2026-10-15, **Proposed**)
The Druid's weapons, Skills and armor, for comparing later content against. Full descriptions in [skills.md](../design/skills.md#druid-preset-strength--intelligence) and [equipment-and-loot.md](../design/archive/equipment-and-loot-retired.md#druid-weapons-thornroot-cudgel-and-elderthorn-spear).

| Weapon | Scaling (one per weapon) | Weight |
|---|---|---|
| Thornroot Cudgel (Club move set, 1H, base 13) | Melee and Magic: Str 60, Int 60 | 5 |
| Elderthorn Spear (Spear move set, 2H, base 15) | Melee and Magic: Str 60, Int 60 | 6 |

| Special | SF / AF / RF | Mana | Stamina | Damage | Poise | Notes | Requires |
|---|---|---|---|---|---|---|---|
| Thorn Lash (Magic) | 12 / 3 / 16 | 25 | 10 | 7 | Light | Vine 720 px/s, 14 frames (168 px), pull −30; hitstun 22 | Str 5 / Int 5 |
| Entangling Roots (Magic) | 16 / 4 / 20 | 35 | 12 | 8 | Medium | Ground roots 300 px/s, 44 frames (220 px), radius 20; hitstun 36 links a Thorn Lash | Str 10 / Int 15 |
| Briar Ward (Magic) | 8 / 13 / 24 | 35 | 16 | 3 × 6 | Medium | Area (radius 80), re-hits every 6 frames, strides 40 px; hitstun 24 | Str 20 / Int 25 |
| Feral Pounce (Melee) | 8 / 5 / 20 | 25 | 15 | 65% | Medium | Leaps 110 px, stops on contact, push 30; hitstun 28 = +4 on hit | Str 15 / Int 10 |
| Blightspore (Magic) | 16 / 2 / 18 | 30 | 10 | 4 × 4 | Light | Cloud 120 px/s, 150 frames (300 px), radius 20, 4 hits every 12 frames | Str 10 / Int 15 |
| Barkskin (Magic) | 14 / 4 / 16 | 35 | 10 | | | No hitbox; 8 s buff: +1 poise, 90% movement | Str 25 / Int 20 |

| Super | SF / AF / RF | Total damage | Notes | Requires |
|---|---|---|---|---|
| Bear Form (Magic) | 12 / 6 / 22 | 16 | Area (radius 64), push 50; then a 10 s buff (hit or miss): +1 poise, +3 damage per hit, 90% movement | Str 25 / Int 20 |
| Strangling Briars (Magic) | 14 / 2 / 30 | 35 (5 × 7) | Stationary thicket 130 px ahead (radius 56), 5 hits every 6 frames, pull −6 per hit | Str 35 / Int 35 |
| Spirit Stampede (Magic) | 14 / 2 / 30 | 24 (4 × 6) | Herd 420 px/s, 50 frames (350 px), radius 26, 4 hits every 5 frames, carries (push 30 over 4, hitstop 0) | Str 20 / Int 25 |
| Heartwood Impaler (Melee) | 10 / 4 / 0 → 4 / 13 / 30 | 70% + 3 × 60% (38 with the spear) | Lunge 80 px, stops on contact, hitstun 40; Thornburst reach 100, re-hits every 6 frames | Str 15 / Int 10 |

| Ultimate | SF / AF / RF | Damage | Notes | Requires |
|---|---|---|---|---|
| Wrath of the Wild (Magic) | 16 / 36 / 30 | 54 (6 × 9) | Area (radius 160), re-hits every 6 frames, pull −6; Wild Heart on contact | Str 50 / Int 50 |
| Primal Hunt (Melee) | 6 / 18 / 14 | 85% (13 with the spear) | Dash-in up to 200 px, stops on contact, pull −20, hitstun 52 for a heavy; Alpha's Fury on contact | Str 40 / Int 30 |
| Rebirth of the Grove (Magic) | 12 / 6 / 26 | 22 | Area (radius 110), push 70, heals 40 | Str 20 / Int 25 |

Buffs: **Barkskin** 480 frames, +1 poise, movement 90%. **Bear Form** 600 frames, +1 poise, +3 damage per hit, movement 90%. **Wild Heart** 900 frames, +1 poise, costs × 50%, refills Stamina and Mana. **Alpha's Fury** 1200 frames, movement 125%, action speed 120%, +2 damage per hit.

| Armor (Barkhide) | Type | Slot | Requires | Defense | Barrier | Weight |
|---|---|---|---|---|---|---|
| Antler Crown | Barkhide | Helm | Str 15 / Int 15 | 3 | 15 | 6 |
| Rootbound Gloves | Barkhide | Gloves | Str 10 / Int 10 | 2 | 10 | 1 |
| Barkhide Hauberk | Barkhide | Chest | Str 35 / Int 35 | 6 | 30 | 12 |
| Mossweave Leggings | Barkhide | Pants | Str 30 / Int 30 | 4 | 25 | 4 |

Balance sim (20 rounds each, 2026-10-15): Barbarian vs Druid 35 s (12 / 8), Wizard vs Druid 42 s (the Druid wins 19 of 20, like the Barbarian against the Wizard), Druid mirror 38 s; against a passive target the Druid takes 41 to 45 s (the Wizard 39 to 43, the Barbarian 23 to 25). The first pass had a melee-range Thorn Lash, a fixed-spot Entangling Roots and a standing Briar Ward: the balance sim's random Specials whiffed so often that rounds against passive targets ran to 99 s, so the lash became a short vine projectile, the roots a ground wave and the ward a striding ring.

## Fight length and the Super gauge
Targets set by the user (2026-10-14): a round lasts **30 to 60 seconds** on average, up to **99** when both sides turtle, and **10 to 15** in a blowout (low defense, no blocking). The Super gauge (2026-10-18): the average duel round of the level 30 presets, without Supers and Ultimates, builds **3 to 4 bars** at 0 Spirit, dealing damage filling twice as fast as taking it (replaces 80% of Health each way for 3 bars).
- Check them with `tools/balance_sim.gd` (`godot --headless --path . --script res://tools/balance_sim.gd -- 40`): it plays Versus rounds AI vs AI with the presets (plus Specials, which the AI doesn't cast on its own) and prints each matchup's round length, wins, Health left, gauge built and where the damage came from, then each preset against one that never fights back.
- Results on 2026-10-14 (40 rounds each, mean): Barbarian mirror 33 s, Barbarian vs Wizard 42 s (the Barbarian wins about 3 in 4), Wizard mirror 77 s. Each side builds 3 to 5 bars a round. The AI never blocks, so human rounds run longer.
- Cleric (2026-10-15, 10 rounds each, mean): Barbarian vs Cleric 33 s (the Barbarian wins 9 in 10), Wizard vs Cleric 60 s (the Cleric wins 8 in 10), Cleric mirror 58 s. Spirit 80 gives the Cleric a 6.2-bar gauge and 7 to 13 bars built a round; Supers and Ultimates deal about 37% of its damage (9% for the Barbarian).
- Scholar results on 2026-10-15 (10 rounds each, mean): Barbarian vs Scholar 43 s (the Barbarian wins 7 in 10), Wizard vs Scholar 54 s (the Scholar wins 9 in 10), Scholar mirror 92 s (7 of 10 rounds time out: both sides out-heal and re-Barrier each other's chip damage, and the AI idles once beams push it past its 500 px aggro range). The Scholar builds 9 to 12 bars a round (Spirit 60) and kills a passive target in about 60 s (Barbarian 20 s, Wizard 35 to 43 s): it wins on gauge and attrition, not burst.
- Options (after the rounds, as key=value): `set=1` starts both sides on weapon set 2, `only=Monk` plays only that preset's matchups, `passive=0` skips the blowouts, `gauge=0` turns Supers and Ultimates off, `level=15` plays the presets at that level (stats scaled down to that level's points, same gear). It ends with each preset's **duel win rate** (mirrors left out) and the gauge-filling damage (weapon attacks and Specials) a fighter deals and takes in an average duel round, winners' and losers' apart, with the gauge built. The AI plays its own Versus profile (`data/ai/versus.tres`), the one Versus uses; the tool's Specials skip a heal at full Health and wait until the target is on one of the 8 lines a projectile flies along.
- Duel win rates after the 2026-10-15 balance pass (20 rounds per matchup): set 1 from 27% (Wizard) to 73% (Ranger); set 2 from 25% (Barbarian, Monk) to 73% (Druid), apart from the **Ranger's bow set at 92%** (before the pass: set 1 from 14% to 77%, set 2 from 8% to 98%). Mean rounds 31 to 55 s. Still open: the bow set beats this AI (which walks into arrows), and Cleric, Wizard and Scholar mirrors often time out (heals and Barrier outlast chip damage).
- After the status effects (2026-10-15, 20 rounds per matchup, no number retuned): set 1 from 22% (Monk) to 71% (Assassin); set 2 from 25% (Barbarian, Monk) to 87% (Ranger). The chills lift the Assassin's set 1 (63% to 71%) and the burns the Crusader's (57% to 65%); everyone else moved 4 points or less. Mean rounds 29 to 52 s. The Cleric, Wizard and Scholar mirrors still time out.
- After dash attacks (2026-10-15, 40 rounds per matchup, no number retuned): duel rounds average 40.2 s (42.2 s before); the slow matchups shortened most (Cleric vs Scholar 63 to 51 s, Gladiator vs Scholar 59 to 50 s, Cleric mirror 48 to 38 s, Scholar mirror 96 to 86 s). Gauge built per round moved by less than half a bar.
- After the star chart Skill rebalance (2026-10-16, 10 rounds per matchup, `passive=0`): set 1 from 22% (Wizard) to 70% (Druid), Assassin 75% → 68%; set 2 from 24% (Scholar) to 83% (Druid), every preset within 3 points of before. The new CC and the small Skill buffs don't lift the Wizard, Gladiator and Monk: the Gladiator and Monk deal 50 to 70% of their damage with weapons, and the Wizard, which already deals about 60% with Specials, suffers from an AI that doesn't kite or zone.
- After the star chart redo (2026-10-16, 10 rounds per matchup, `passive=0`): set 1 from 32% (Scholar) to 60% (Barbarian), set 2 from 28% (Assassin) to 80% (Ranger); before it, 22% to 75% and 25% to 82%. Mean rounds 38 s on both sets. Damage was tuned per archetype and weapon set (Skills only one archetype learns) toward 50%; the Ranger's bow set stays on top, as before, and 10 rounds per matchup move a rate by about 5 points from run to run.
- **Balance pass of 2026-10-24** (the user asked to tune the presets and the big area attacks; 20 rounds per matchup, `passive=0`). Before: set 1 from 3% (Wizard) to 82% (Crusader), mean rounds 32 s with 25 of 55 matchups under 30 s. Changes: `health_per_level` 16 → 22 (838 Health at level 30), weapon area attacks back to 1 body length all around (`area_radius` 114), the gauge rates recalibrated for the longer rounds (D = 942: dealt 242, taken 121), Templar armor Health halved (75 → 38), the Arcane set's Barrier ×1.5 (225 → 338), Skills only one preset uses scaled (Wizard ×1.5, Scholar ×1.6, Crusader ×0.8, Assassin ×0.9) and weapon base damage per set (Wand, Catalyst 9 → 23, Staff 9 → 17, Codex 9 → 13, Scroll 8 → 11, Dawnbreaker 18 → 10, Censer Flail 15 → 14, War Hammer 14 → 11, Greatmaul 18 → 11, Spellblade 12 → 10, Kris 10 → 22, Axe 18 → 13, Halberd 21 → 20, Spirit Fists 13 → 19, Scythe 15 → 17, Recurve 18 → 14, Sceptre 12 → 20, Cudgel 13 → 15). After: set 1 from 41% (Wizard) to 56% (Assassin, Crusader, Druid), set 2 from 44% (Ranger, Cleric) to 58% (Barbarian); mean rounds 42 s on both sets, 4 to 5 matchups under 30 s (Gladiator mirrors and quick weapons); the Cleric's set 2 mirror still times out (heals). Without Supers and Ultimates a round builds 3.9 bars with the presets' Spirit.
- The knobs: Health per level (`StatRules.health_per_level`) and base Health (`max_health` on the fighters and presets) for fight length; `SimConfig.defense_scale` and the armor pieces for defense; `super_gain_milli_per_damage` and `super_taken_milli_per_damage` for the gauge (`StatRules.super_gain_percent_at_first_level` for low levels): to recalibrate, run `gauge=0`, read the damage per fighter per round on the last lines (D), and set the taken rate to 350 000 / (3 × D) thousandths and the dealt rate to twice that.

## Gem slots by rarity

| Rarity | Gem slots |
|---|---|
| Normal | 0 |
| Uncommon | 1 |
| Rare | 3 |
| Legendary | 1 open slot + up to 3 unique enchants fixed to the item |

## Balance sweep of 2026-11-13 (Ricardo "Lets do all of them", by simulation; no number changed)
Measured: `balance_sim -- 20` duel rounds average **4.6 s** (target 30 to 60 s), blowouts 4.7 s (target 10 to 15 s), gauge 3.45 bars (in band); at level 1 the rounds are 5.7 s, at 15 3.8 s, so it is not the damage growth rework. Duel win rates 16% to 76%. `weapon_sim -- 1` (after a repair: a weapon with no light attack crashed it and `weapon_chart.py`) times out every duel at 1 round a matchup, so its ranking is not trusted. `race_chart --check` ok, `pacing_sim` and the chest tier table in band, `god_sim` meets 900 s in regions 3 and 5. **Open: find why Versus rounds are 10x shorter than the band before any Health or damage number moves** (**Proposed** next step). Table: project files `todo-sweep/balance/before-after.md`.
