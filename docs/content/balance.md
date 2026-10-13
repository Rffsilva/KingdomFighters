# Content Balance Guidelines

Benchmarks and **soft** guardrails for new content, taken from what is already in the game. They aren't hard rules: new content can go past them when the user wants it to, but the content skills point it out when it does.

The numbers below are the current prototype values. When content is retuned, update this page.

## Design rules that always apply
These come from the design docs. Breaking one is a design change: ask the user, and log it in [decisions.md](../decisions.md) if they agree.

- **Everything except movement is an Action** with SF / AF / RF.
- **Every weapon has 3 attacks** (light RB, medium LB, heavy RT) **and 1 defense** (LT: a parry; a shield's parry can be held into a block).
- **Weapon attacks** sit in the gatling chain (light = 1, medium = 2, heavy = 3) with light, medium and heavy poise. Only lights have a proximity lock (`auto_face_range`).
- **Specials** cost Mana and Stamina, have light, medium or heavy poise and no gatling slot. A heavy cancels into them on contact.
- **Supers** cost 1 bar and no Stamina, have SUPER poise and are **invulnerable during SF** (`invulnerable_from` 0, `invulnerable_frames` = `startup`).
- **Ultimates** cost 3 bars and no Stamina, have ULTIMATE poise, **cancel anything** and are **invulnerable during SF and AF** (`invulnerable_frames` = `startup + active`).
- Follow-ups (`next_action`) of a Super or Ultimate are also `is_gauge_move` with the same poise.
- **All attacks dodge-cancel on hit** (`dodge_cancel_on_hit` stays `true`).
- **Armor rarity only sets gem slots.** It never changes defense or weight.
- **Integers only.** Every tunable number is data.
- **Symmetric**: nothing is player-only. Any fighter (the Brigand included) can use any content.
- **Every weapon has a class** (Melee, Magic, Holy, Ranged) and stat `scaling`. **Every Special, Super and Ultimate has a class** (`required_class`: Martial, Magic, Incantation, Ranged) or is Neutral; its follow-ups share it.

## Combo rules to check
- **Gatlings must combo.** After a weapon attack hits, the next attack in the chain must land before hitstun ends: `hitstun ≥ next attack's startup + 2` (light → medium, medium → heavy). Fists: light hitstun 10 vs medium SF 8. Club: medium hitstun 26 vs heavy SF 22. Spear: medium hitstun 26 vs heavy SF 23 (the tightest).
- **Heavy → Special cancel.** A heavy's hitstun should be longer than the SF of most Specials (Fists heavy hitstun 32: covers Fireball 14, Dragon Punch 3).
- **Supers after a heavy.** A melee Super should combo after a heavy hit: its SF stays under the heavy's hitstun.
- **Frame advantage**: after a hit, the attacker recovers `active - 1 + recovery` frames after the first active frame, the target `hitstun` frames after it (hitstop freezes both, so it cancels out). Advantage on hit ≈ `hitstun - (active - 1 + recovery)`, on parry ≈ `blockstun - (active - 1 + recovery)` (the parrier is held in the attack's blockstun). A move at −N can be punished by any attack with SF < N that reaches.
- **Links** (a new attack after the previous one ends) are optional, and only where the frame data allows them.

## Weapon attacks

| | Fists | Club | Spear | Soft range |
|---|---|---|---|---|
| **Light** SF / AF / RF | 4 / 3 / 6 | 7 / 3 / 12 | 8 / 3 / 13 | SF 3–8, AF 2–4, RF 6–14 |
| Stamina, damage | 12, 8 | 14, 7 | 14, 7 | 10–15, 6–10 |
| Hitstun / blockstun | 10 / 5 | 16 / 6 | 18 / 6 | 10–18 / 4–8 |
| Hitstop, reach, push | 8, 35, 8 | 8, 40, 8 | 8, 58, 8 | 8, 30–60, 6–10 |
| Proximity lock | 45 | 50 | 55 | 40–60 |
| **Medium** SF / AF / RF | 8 / 6 / 9 | 12 / 5 / 16 | 13 / 4 / 17 | SF 7–14, AF 4–7, RF 9–18 |
| Stamina, damage | 16, 12 | 18, 12 | 18, 11 | 14–20, 10–15 |
| Hitstun / blockstun | 15 / 5 | 26 / 8 | 26 / 8 | 15–28 / 5–10 |
| Hitstop, reach, push | 10, 50, 12 | 10, 55, 14 | 10, 75, 14 | 10, 45–75, 10–16 |
| **Heavy** SF / AF / RF | 12 / 6 / 20 | 22 / 6 / 28 | 23 / 6 / 30 | SF 12–26, AF 5–8, RF 18–32 |
| Stamina, damage | 22, 18 | 24, 20 | 26, 20 | 20–28, 16–26 |
| Hitstun / blockstun | 32 / 16 | 30 / 14 | 30 / 14 | 28–36 / 12–18 |
| Hitstop, reach, push | 12, 65, −10 | 12, 70, 30 | 12, 90, 24 | 12–14, 60–95, −15 to 40 |
| **Parry** SF / AF / RF | 2 / 10 / 4 | 2 / 10 / 6 | 3 / 9 / 7 | SF 2–3, AF 8–12, RF 4–8 |
| Stamina | 10 | 10 | 10 | 8–12 |

Trade-offs that keep weapons distinct:
- **Slower means stronger**: more damage, reach and push for more SF and RF. A weapon faster than the Fists should hit for less.
- **Reach costs speed**: a long reach (a spear) pays in SF, RF or damage.
- **Heavier weapons** lean on push back (Club heavy +30), lighter ones on push in to keep combos going (Fists heavy −10).
- **One-handed weapons' medium and parry are also their off-hand moves** when dual wielding (see [equipment-and-loot.md](../design/equipment-and-loot.md)), so they should make sense next to any main-hand weapon.

### Class weapons (Magic, Holy, Ranged)

| | Staff (Magic, 2H) | Sacred Mace (Holy, 1H) | Hunting Bow (Ranged, 2H) |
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
| Stamina, damage | 20, 16 | 24, 18 | 22, 18 |
| Hitstun / blockstun | 30 / 14 | 32 / 15 | 30 / 14 |
| Reach, push | bolt 288 px, 20 | all around (radius 56), 30 | arrow 533 px, 40 |
| **Parry** SF / AF / RF | 3 / 9 / 7 | 2 / 10 / 5 | 3 / 8 / 8 |

### Preset weapons (Barbarian and Wizard)

| | War Hammer (Melee, 1H) | Greatmaul (Melee, 2H) | Wand (Magic, 1H) | Catalyst (Magic, 1H) |
|---|---|---|---|---|
| **Light** SF / AF / RF | 8 / 3 / 13 | 11 / 4 / 16 | 5 / 3 / 10 | 6 / 3 / 11 |
| Stamina, damage | 15, 9 | 18, 12 | 11, 5 | 12, 5 |
| Hitstun / blockstun | 18 / 7 | 22 / 9 | 15 / 5 | 16 / 6 |
| **Medium** SF / AF / RF | 14 / 5 / 18 | 18 / 5 / 22 | 10 / 4 / 14 | 11 / 4 / 16 |
| Stamina, damage | 20, 14 | 24, 18 | 15, 9 | 16, 9 |
| Hitstun / blockstun | 28 / 9 | 34 / 12 | 26 / 8 | 26 / 8 (area, radius 52) |
| **Heavy** SF / AF / RF | 20 / 6 / 30 | 30 / 7 / 36 | 18 / 2 / 24 | 20 / 2 / 26 |
| Stamina, damage | 26, 22 | 32, 30 | 20, 16 | 20, 15 |
| Hitstun / blockstun | 32 / 15 | 40 / 20 | 30 / 14 (bolt 400 px) | 30 / 14 (lance 300 px) |
| **Parry** SF / AF / RF | 3 / 9 / 8 | 4 / 9 / 9 | 2 / 10 / 5 | 3 / 9 / 6 |

The Greatmaul goes past the soft ranges on purpose (Colossal Weapons are the slowest and hit hardest).

- Class weapons that aren't Melee hit for **less in melee** than Melee weapons of the same speed: their strength is their class's Skills and their range.
- A **projectile heavy** in a gatling: the medium's hitstun must also cover the projectile's travel to the target (Staff Sweep hitstun 30 vs bolt SF 20 + about 6 frames of flight).
- **Projectiles don't gatling** (no melee contact), so a bow's three attacks are separate shots.

### Stat scaling (**Proposed** weights, per weapon)
| Class | Weights (100 = +1% damage per point) |
|---|---|
| Melee | Strength 100 |
| Magic | Intelligence 100, Precision 20 |
| Holy | Strength 50 + Endurance 50, or Endurance 50 + Intelligence 50 (the better one) |
| Ranged | Precision 100, Dexterity 30 |

A weapon of a class keeps its class's total weight (100–130) unless it's meant to stand out.

### Shields
| | Round Shield | Soft range |
|---|---|---|
| Block SF / AF (minimum) / RF | 3 / 10 / 16 | SF 3–4, AF 8–12, RF 12–20 (heavier than a parry's 4–6) |
| Stamina to start, drain per second held | 8, 12 | 6–12, 8–20 |
| Block arc | 1 (front 3 of 8 directions) | 1 |
| Guard cancel window | 5 frames | 4–6 |
| Guard counter | Shield Bash with 10 invulnerable frames | Invulnerable for its SF |
| Bash (LB) | 10 / 4 / 14, 9 damage, hitstun 24, push 24 | Hitstun ≥ the main hand's heavy SF + 2 |

- A shield's moves must combo **with any main-hand weapon**: main light hitstun ≥ bash SF + 2, bash hitstun ≥ main heavy SF + 2. Check against the Fists, the Club and the Arming Sword.

## Specials

| Special | SF / AF / RF | Mana | Stamina | Damage | Poise | Notes |
|---|---|---|---|---|---|---|
| Fireball | 14 / 2 / 16 | 25 | 10 | 10 | Light | Projectile 330 px/s, 100 frames (550 px) |
| Lightning Dash | 6 / 12 / 14 | 30 | 15 | 12 | Medium | Moves 132 px through enemies; hitstun 34 to link a light |
| Dragon Punch | 3 / 8 / 40 | 35 | 18 | 26 | Heavy | Invulnerable during SF; push 90; RF 40 = punishable even on hit |
| Ground Slam | 18 / 4 / 24 | 32 | 18 | 24 | Heavy | Leaps 64 px in SF, wide hit (reach 40, half-width 36), push 50; combos after a heavy; −13 on parry |
| Lunge (Martial) | 8 / 4 / 16 | 20 | 12 | 12 | Medium | Moves 90 px, stops on contact; hitstun 26 = +7 on hit, links a light |
| Cyclone Slash (Martial) | 12 / 6 / 22 | 30 | 18 | 18 | Heavy | Area around the user (radius 60), push 40; −15 on parry |
| Arcane Orb (Magic) | 18 / 2 / 20 | 30 | 10 | 3 × 6 | Light | Projectile 150 px/s, 150 frames (375 px), 3 hits every 10 frames |
| Arcane Nova (Magic) | 4 / 4 / 36 | 35 | 15 | 16 | Medium | Area (radius 64), invulnerable during SF, push 70; RF 36 |
| Holy Pillar (Incantation) | 16 / 6 / 18 | 30 | 12 | 14 | Medium | Stationary strike 100 px ahead (radius 22); hitstun 32 |
| Heal (Incantation) | 24 / 4 / 24 | 40 | 10 | | | Restores 20 Health on its first AF (scales); no hitbox |
| Retreating Shot (Ranged) | 10 / 2 / 14 | 20 | 14 | 10 | Light | Moves 70 px back in SF, then an arrow (650 px/s, 488 px) |
| Pinning Shot (Ranged) | 22 / 2 / 18 | 32 | 16 | 14 | Heavy | Arrow 700 px/s (583 px); hitstun 44 links a Quick Shot |
| Shoulder Charge (Martial) | 10 / 6 / 20 | 25 | 15 | 14 | Medium | Moves 120 px, stops on contact, push 60 |
| War Cry (Martial) | 20 / 4 / 20 | 35 | 10 | | | No hitbox; 8 s buff: +1 poise, +10% movement |
| Skull Splitter (Martial) | 20 / 4 / 26 | 30 | 20 | 26 | Heavy | Leaps 110 px, reach 50, push 40 |
| Earthquake (Martial) | 16 / 6 / 30 | 40 | 18 | 14 | Medium | Area (radius 96), hitstun 40 |
| Magic Missile (Magic) | 8 / 2 / 14 | 20 | 8 | 7 | Light | Projectile 720 px/s (480 px) |
| Blink (Magic) | 3 / 6 / 14 | 25 | 10 | | | Moves 160 px through fighters, invulnerable SF + AF, no hitbox |
| Arcane Rune (Magic) | 18 / 2 / 18 | 30 | 12 | 14 | Medium | Stationary trap 120 px ahead (radius 20), lasts 120 frames; hitstun 34 |

Fireball is Magic, Dragon Punch and Ground Slam are Martial, Lightning Dash is Neutral.

Soft ranges: Mana 20–40, Stamina 10–20, damage 8–28. Stronger effects pay more Mana or more RF:
- **Invulnerable frames** on a Special come with a big RF (Dragon Punch: RF 40).
- **Projectiles** are slow to start (SF 12+) or weak (light poise, 10 damage).
- **Movement through enemies** keeps damage low.

## Supers (1 bar, no Stamina, SUPER poise, invulnerable during SF)

| Super | SF / AF / RF | Total damage | Notes |
|---|---|---|---|
| Super Fireball | 18 / 2 / 30 | 35 (5 × 7) | Beam: 600 px/s, 45 frames, radius 22, 5 hits every 4 frames, carries the target (push 40 over 4, hitstop 0) |
| Barrage | 8 / 24 / 0 → 3 / 4 / 28 | 38 (6 × 3 + 20) | Steps in 20 px; re-hits every 4 frames, then a finisher with push 110 |
| Earthsplitter | 16 / 2 / 30 | 36 (3 × 12) | Ground quake: 360 px/s, 50 frames, radius 24, 3 hits every 5 frames |
| Bone Crusher | 10 / 4 / 0 → 6 / 4 / 0 → 8 / 5 / 32 | 40 (10 + 10 + 20) | Three blows chained by follow-ups; the last pushes 100 |
| Mountain Breaker | 22 / 6 / 30 | 34 | Leaps 120 px through fighters, area (radius 80), push 60 |
| Arcane Barrage | 14 / 2 / 4 → 4 / 2 / 4 → 4 / 2 / 26 | 35 (11 + 11 + 13) | Three bolts, 540 px/s, 50 frames |
| Meteor | 24 / 8 / 26 | 40 | Stationary strike 180 px ahead (radius 48), push 50 |
| Arcane Storm | 10 / 24 / 26 | 35 (5 × 7) | Area (radius 90), re-hits every 5 frames |
| Whirlwind | 8 / 20 / 24 | up to 35 (5 × 7) | Spins 100 px through the target (from frame 8 over 20); re-hits every 4 frames, push +6 per hit carries it along; hitstun 30: +2 on hit, ends behind the target |

Soft ranges: SF 6–20, total damage 30–45, RF 20–35 after the last hit (punishable if blocked, but not by everything).

## Ultimates (3 bars, no Stamina, ULTIMATE poise, invulnerable during SF and AF, cancels anything)

| Ultimate | SF / AF / RF | Damage | Notes |
|---|---|---|---|
| Thunder God | 14 / 6 / 26 | 20 | Lightning strikes the user: area hit around them (radius 110), push 60 outward, hitstun 40; then a 20 s buff (hit or miss): +30% movement, attacks and Specials 30% faster (SF and RF), +4 lightning damage per hit |
| Titan's Wrath | 12 / 8 / 28 | 30 | Area (radius 120), pulls in (−20), hitstun 56; then a 15 s buff (hit or miss): +2 poise, costs × 50%, +15% movement, Stamina refilled |
| Singularity | 16 / 30 / 0 → 2 / 4 / 30 | 45 (5 × 3 + 30) | Area pull (radius 140, −12 every 6 frames), then a burst (radius 120, push 120) |
| Archmage | 12 / 6 / 24 | 22 | Area (radius 110), push 70; then a 20 s buff (hit or miss): costs × 50%, attacks and Specials 20% faster, Mana refilled |
| Rage Grab | 6 / 16 / 12 | 22 | Dash-in up to 176 px, stops on contact, pulls in (−30), hitstun 52 for a heavy follow-up; Enraged on contact |

Soft ranges: damage 20–60 (direct or with its follow-up), and a **game-changing effect** (a buff, a long hitstun, a transformation). The only move that makes Bosses flinch.

**Enraged** (buff): 1200 frames, +1 poise, costs × 25%, refills Stamina and Mana.

## Armor

| Piece (Leather, Normal) | Slot | Defense | Weight |
|---|---|---|---|
| Leather Cap | Helm | 2 | 2 |
| Leather Gloves | Gloves | 1 | 1 |
| Leather Jerkin | Chest | 4 | 5 |
| Leather Trousers | Pants | 3 | 3 |
| Brigand Chief's Iron Helm (Rare, iron) | Helm | 6 | 8 |
| Wizard Hat (Normal, cloth) _Proposed_ | Helm | 1 | 1 |
| Arcane Robe (Normal, cloth) _Proposed_ | Chest | 3 | 3 |
| Fur Mantle (Normal, fur) _Proposed_ | Chest | 5 | 6 |

- Damage taken × `100 / (100 + total defense)`. The full leather set (10) cuts about 9%.
- Slot weighting: **chest > pants > helm > gloves**.
- **Proposed** material tiers (until the user sets real ones): light (leather) ≈ 1× leather, medium (chain, scale) ≈ 2× defense for 2.5× weight, heavy (plate) ≈ 3× defense for 4× weight. A full plate set (~30 defense) cuts about 23%.
- Boss or unique pieces (not part of a set) follow the same tiers. What makes them special is their rarity (gem slots) and, for Legendaries, unique enchants (not in the game yet).

## Gem slots by rarity

| Rarity | Gem slots |
|---|---|
| Normal | 0 |
| Uncommon | 1 |
| Rare | 3 |
| Legendary | 1 open slot + up to 3 unique enchants fixed to the item |
