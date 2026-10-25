# Weapon Charts

Every weapon attack's **star chart** values (see the [weapon attack design](../design/weapon-attack-design.md)), so a new weapon can be compared with the built ones. Weapons that share a move set share a row.

Axes: **Reach**, **Area**, **Hit** Hitstun, **SF** Startup, **AF** Active, **RF** Recovery, **Dmg** Damage, **Disp** Displacement. **Budget** is the sum.

Scale: each axis is 0 to 20 (**Proposed**, so the design document's budgets fit). Budget targets on this scale: light **62**, medium **78**, heavy **88**, within 10%.

**Generated**: `python3 tools/weapon_chart.py` scores every weapon from its data and rewrites this page. Run it after adding or changing a weapon. The scales are at the top of the script (**Proposed**):

- **Reach**: px from the body's front (hitbox plus step-in, or the projectile's flight); 0 scores 0, 360 scores 20.
- **Area**: the hitbox's size in px² (rectangle, circle around the user, or projectile), on a log scale: 1000 px² scores 0, 120000 px² scores 20.
- **Hitstun**: frames of hitstun; 0 scores 0, 40 scores 20.
- **Startup**: frames of startup; 32 scores 0, 0 scores 20.
- **Active**: active frames; 0 scores 0, 10 scores 20.
- **Recovery**: frames of recovery; 44 scores 0, 0 scores 20.
- **Damage**: percent of the weapon's base damage, every hit counted; 0 scores 0, 200 scores 20.
- **Displacement**: px of push back or pull in; 0 scores 0, 50 scores 20.

Rules checked (flags): budget within 10% of the target; one hit per target; a melee hitbox; SF at most 10 / 16 / 24 (no attack really slow); SF and RF go up from light to medium to heavy; the hitstun covers the next attack's SF + 2 (the gatling).

## Lights

| Weapon | Reach | Area | Hit | SF | AF | RF | Dmg | Disp | Budget | Flags |
|---|---|---|---|---|---|---|---|---|---|---|
| Bloodsand Axe | 5 | 3 | 8 | 16 | 6 | 15 | 7 | 3 | **64** | — |
| Bone Bow | 14 | 3 | 9 | 14 | 4 | 13 | 5 | 2 | **64** | — |
| Bone Halberd | 5 | 4 | 9 | 15 | 6 | 14 | 8 | 4 | **66** | — |
| Catalyst | 8 | 3 | 8 | 14 | 4 | 14 | 8 | 3 | **62** | — |
| Censer Flail, Sacred Mace | 5 | 3 | 8 | 16 | 6 | 16 | 6 | 3 | **62** | — |
| Club, Thornroot Cudgel | 5 | 3 | 8 | 16 | 6 | 14 | 8 | 3 | **63** | — |
| Codex of Ages | 5 | 2 | 8 | 16 | 6 | 14 | 6 | 3 | **61** | — |
| Colosseum Halberd | 5 | 2 | 10 | 14 | 6 | 14 | 8 | 3 | **62** | — |
| Dawnbreaker | 5 | 5 | 9 | 14 | 8 | 13 | 9 | 3 | **67** | — |
| Dawnfist Wraps | 5 | 0 | 7 | 18 | 6 | 17 | 5 | 3 | **61** | — |
| Elderthorn Spear, Spear | 5 | 2 | 9 | 15 | 6 | 14 | 7 | 3 | **62** | — |
| Fists | 5 | 0 | 5 | 18 | 6 | 17 | 5 | 3 | **59** | — |
| Galewing Recurve, Hunting Bow | 14 | 3 | 9 | 14 | 4 | 14 | 6 | 2 | **68** | — |
| Gloamfrost Spellblade | 5 | 4 | 8 | 16 | 6 | 15 | 6 | 3 | **64** | — |
| Goblin Cleaver | 5 | 3 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Grave Blade | 5 | 3 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Greatmaul | 5 | 6 | 10 | 14 | 8 | 13 | 10 | 3 | **68** | — |
| Ironleaf Shuriken | 12 | 2 | 7 | 17 | 4 | 16 | 6 | 2 | **66** | — |
| Kestrel Throwing Knives | 12 | 2 | 8 | 16 | 4 | 16 | 6 | 2 | **67** | — |
| Litany Scroll | 5 | 1 | 8 | 16 | 6 | 15 | 7 | 3 | **62** | — |
| Moonring Chakram | 9 | 4 | 9 | 15 | 6 | 15 | 6 | 2 | **67** | — |
| Nightfang Kunai | 5 | 0 | 7 | 17 | 6 | 16 | 6 | 2 | **60** | — |
| Notched Cleaver | 5 | 3 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Penitent's Lash | 5 | 2 | 9 | 15 | 6 | 14 | 8 | 3 | **62** | — |
| Rimeblood Kris | 5 | 0 | 6 | 18 | 4 | 18 | 4 | 2 | **58** | — |
| Round Shield | 5 | 1 | 7 | 16 | 6 | 16 | 7 | 4 | **61** | — |
| Rusted Sword | 5 | 3 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Sceptre of the Last Rite | 5 | 3 | 8 | 16 | 6 | 14 | 6 | 3 | **62** | — |
| Scrap Bow | 14 | 3 | 9 | 14 | 4 | 13 | 5 | 2 | **64** | — |
| Staff | 5 | 2 | 8 | 16 | 6 | 15 | 5 | 3 | **61** | — |
| Sunward Seal | 9 | 3 | 8 | 14 | 4 | 14 | 8 | 3 | **64** | — |
| Wand | 5 | 0 | 8 | 17 | 6 | 16 | 6 | 2 | **59** | — |
| War Hammer | 5 | 4 | 9 | 15 | 6 | 14 | 8 | 4 | **66** | — |
| Warcleaver | 5 | 4 | 9 | 15 | 6 | 14 | 8 | 4 | **66** | — |
| Wasp Hand Crossbow | 5 | 0 | 7 | 17 | 6 | 16 | 6 | 2 | **60** | — |
| Windreaper | 5 | 4 | 9 | 15 | 6 | 14 | 6 | 3 | **64** | — |

## Mediums

| Weapon | Reach | Area | Hit | SF | AF | RF | Dmg | Disp | Budget | Flags |
|---|---|---|---|---|---|---|---|---|---|---|
| Bloodsand Axe | 8 | 5 | 13 | 13 | 10 | 13 | 12 | 6 | **80** | — |
| Bone Bow | 20 | 5 | 12 | 11 | 4 | 11 | 9 | 5 | **77** | — |
| Bone Halberd | 8 | 4 | 14 | 11 | 10 | 12 | 15 | 6 | **80** | — |
| Catalyst | 5 | 16 | 13 | 11 | 6 | 12 | 10 | 4 | **77** | — |
| Censer Flail, Sacred Mace | 8 | 3 | 12 | 14 | 10 | 14 | 11 | 6 | **76** | — |
| Club, Thornroot Cudgel | 8 | 4 | 13 | 12 | 10 | 13 | 13 | 6 | **78** | — |
| Codex of Ages | 10 | 6 | 14 | 12 | 4 | 13 | 9 | 6 | **74** | — |
| Colosseum Halberd | 8 | 7 | 14 | 11 | 10 | 12 | 13 | 6 | **81** | — |
| Dawnbreaker | 8 | 7 | 16 | 11 | 10 | 11 | 14 | 7 | **84** | — |
| Dawnfist Wraps | 8 | 2 | 13 | 15 | 10 | 16 | 9 | 5 | **78** | — |
| Elderthorn Spear, Spear | 8 | 4 | 13 | 12 | 8 | 12 | 11 | 6 | **74** | — |
| Fists | 8 | 3 | 8 | 15 | 12 | 16 | 9 | 5 | **75** | — |
| Galewing Recurve, Hunting Bow | 20 | 5 | 12 | 11 | 4 | 13 | 10 | 5 | **79** | — |
| Gloamfrost Spellblade | 8 | 2 | 13 | 13 | 8 | 13 | 10 | 5 | **72** | — |
| Goblin Cleaver | 8 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **78** | — |
| Grave Blade | 8 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **78** | — |
| Greatmaul | 8 | 7 | 17 | 10 | 10 | 10 | 16 | 8 | **85** | — |
| Ironleaf Shuriken | 16 | 5 | 11 | 14 | 4 | 14 | 9 | 4 | **77** | — |
| Kestrel Throwing Knives | 13 | 6 | 11 | 13 | 4 | 14 | 10 | 6 | **76** | — |
| Litany Scroll | 8 | 4 | 15 | 12 | 8 | 13 | 13 | 5 | **78** | — |
| Moonring Chakram | 12 | 7 | 12 | 12 | 6 | 13 | 11 | 7 | **81** | — |
| Nightfang Kunai | 18 | 4 | 11 | 14 | 4 | 14 | 10 | 4 | **79** | — |
| Notched Cleaver | 8 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **78** | — |
| Penitent's Lash | 8 | 7 | 14 | 12 | 10 | 12 | 14 | 6 | **81** | — |
| Rimeblood Kris | 20 | 5 | 11 | 15 | 4 | 15 | 8 | 4 | **82** | — |
| Round Shield | 8 | 6 | 12 | 14 | 8 | 14 | 12 | 10 | **82** | — |
| Rusted Sword | 8 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **78** | — |
| Sceptre of the Last Rite | 8 | 8 | 14 | 12 | 8 | 13 | 10 | 6 | **79** | — |
| Scrap Bow | 20 | 5 | 12 | 11 | 4 | 11 | 9 | 5 | **77** | — |
| Staff | 8 | 6 | 15 | 13 | 10 | 13 | 9 | 6 | **79** | — |
| Sunward Seal | 5 | 16 | 13 | 11 | 6 | 12 | 11 | 4 | **77** | — |
| Wand | 8 | 2 | 13 | 14 | 8 | 14 | 10 | 6 | **74** | — |
| War Hammer | 8 | 4 | 14 | 11 | 10 | 12 | 15 | 6 | **80** | — |
| Warcleaver | 8 | 4 | 14 | 11 | 10 | 12 | 15 | 6 | **80** | — |
| Wasp Hand Crossbow | 20 | 5 | 11 | 15 | 4 | 14 | 8 | 4 | **81** | — |
| Windreaper | 11 | 8 | 14 | 12 | 8 | 12 | 11 | 6 | **82** | — |

## Heavys

| Weapon | Reach | Area | Hit | SF | AF | RF | Dmg | Disp | Budget | Flags |
|---|---|---|---|---|---|---|---|---|---|---|
| Bloodsand Axe | 18 | 7 | 15 | 9 | 4 | 9 | 15 | 10 | **86** | — |
| Bone Bow | 20 | 6 | 15 | 8 | 4 | 8 | 13 | 16 | **90** | — |
| Bone Halberd | 10 | 5 | 16 | 8 | 12 | 6 | 20 | 14 | **92** | — |
| Catalyst | 17 | 7 | 15 | 6 | 4 | 7 | 16 | 10 | **82** | — |
| Censer Flail, Sacred Mace | 5 | 16 | 16 | 8 | 8 | 8 | 14 | 8 | **82** | — |
| Club, Thornroot Cudgel | 10 | 5 | 15 | 6 | 12 | 7 | 20 | 12 | **88** | — |
| Codex of Ages | 5 | 16 | 16 | 8 | 8 | 8 | 12 | 8 | **80** | — |
| Colosseum Halberd | 20 | 7 | 16 | 6 | 4 | 6 | 16 | 12 | **88** | — |
| Dawnbreaker | 5 | 16 | 18 | 5 | 10 | 6 | 17 | 10 | **86** | — |
| Dawnfist Wraps | 16 | 7 | 16 | 12 | 8 | 11 | 12 | 10 | **92** | — |
| Elderthorn Spear, Spear | 10 | 4 | 15 | 6 | 12 | 6 | 18 | 10 | **82** | — |
| Fists | 10 | 5 | 16 | 12 | 12 | 11 | 14 | 4 | **84** | — |
| Galewing Recurve, Hunting Bow | 20 | 6 | 15 | 8 | 4 | 9 | 14 | 16 | **91** | — |
| Gloamfrost Spellblade | 17 | 9 | 15 | 9 | 8 | 9 | 13 | 9 | **88** | — |
| Goblin Cleaver | 10 | 5 | 15 | 6 | 12 | 7 | 20 | 12 | **88** | — |
| Grave Blade | 10 | 5 | 15 | 6 | 12 | 7 | 20 | 12 | **88** | — |
| Greatmaul | 10 | 8 | 20 | 5 | 12 | 4 | 20 | 16 | **95** | — |
| Ironleaf Shuriken | 20 | 6 | 14 | 11 | 4 | 11 | 14 | 12 | **92** | — |
| Kestrel Throwing Knives | 18 | 6 | 15 | 10 | 4 | 10 | 14 | 14 | **92** | — |
| Litany Scroll | 14 | 7 | 15 | 8 | 4 | 7 | 17 | 12 | **84** | — |
| Moonring Chakram | 14 | 9 | 16 | 8 | 6 | 9 | 16 | 18 | **96** | — |
| Nightfang Kunai | 20 | 5 | 16 | 10 | 4 | 10 | 14 | 16 | **95** | — |
| Notched Cleaver | 10 | 5 | 15 | 6 | 12 | 7 | 20 | 12 | **88** | — |
| Penitent's Lash | 10 | 6 | 16 | 8 | 10 | 8 | 19 | 12 | **88** | — |
| Rimeblood Kris | 10 | 5 | 14 | 11 | 6 | 12 | 15 | 7 | **80** | — |
| Round Shield | 10 | 3 | 15 | 10 | 10 | 9 | 18 | 16 | **92** | — |
| Rusted Sword | 10 | 5 | 15 | 6 | 12 | 7 | 20 | 12 | **88** | — |
| Sceptre of the Last Rite | 17 | 7 | 16 | 8 | 4 | 8 | 12 | 10 | **81** | — |
| Scrap Bow | 20 | 6 | 15 | 8 | 4 | 8 | 13 | 16 | **90** | — |
| Staff | 16 | 7 | 15 | 8 | 8 | 8 | 12 | 8 | **82** | — |
| Sunward Seal | 10 | 7 | 16 | 9 | 6 | 9 | 17 | 10 | **84** | — |
| Wand | 20 | 6 | 15 | 9 | 4 | 9 | 13 | 9 | **85** | — |
| War Hammer | 10 | 5 | 16 | 8 | 12 | 6 | 20 | 14 | **92** | — |
| Warcleaver | 10 | 5 | 16 | 8 | 12 | 6 | 20 | 14 | **92** | — |
| Wasp Hand Crossbow | 20 | 6 | 15 | 10 | 4 | 10 | 13 | 14 | **93** | — |
| Windreaper | 13 | 7 | 16 | 8 | 10 | 8 | 14 | 12 | **88** | — |
