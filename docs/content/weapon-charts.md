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
| Bloodsand Axe | 4 | 4 | 8 | 16 | 6 | 15 | 7 | 3 | **64** | — |
| Bone Bow, Kingdom Longbow | 14 | 3 | 9 | 14 | 4 | 13 | 5 | 2 | **64** | — |
| Bone Halberd, Knight's Halberd | 5 | 6 | 9 | 15 | 6 | 14 | 8 | 4 | **67** | — |
| Boulder Maul | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Catalyst | 8 | 3 | 8 | 14 | 4 | 14 | 8 | 3 | **62** | — |
| Censer Flail, Sacred Mace | 4 | 4 | 8 | 16 | 6 | 16 | 6 | 3 | **63** | — |
| Cinder Blade | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Club, Thornroot Cudgel | 4 | 4 | 8 | 16 | 6 | 14 | 8 | 3 | **63** | — |
| Codex of Ages | 4 | 4 | 8 | 16 | 6 | 14 | 6 | 3 | **62** | — |
| Colosseum Halberd | 6 | 6 | 10 | 14 | 6 | 13 | 8 | 3 | **66** | — |
| Dawnbreaker | 4 | 4 | 9 | 14 | 8 | 13 | 9 | 3 | **65** | — |
| Dawnfist Wraps | 3 | 0 | 7 | 18 | 6 | 17 | 5 | 3 | **59** | — |
| Drake Fang | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Drake Recurve | 18 | 3 | 9 | 14 | 4 | 13 | 4 | 2 | **67** | — |
| Elderthorn Spear, Spear | 5 | 6 | 9 | 15 | 6 | 14 | 7 | 3 | **64** | — |
| Fists | 3 | 0 | 5 | 18 | 6 | 17 | 5 | 3 | **57** | — |
| Galewing Recurve, Hunting Bow | 4 | 4 | 9 | 14 | 4 | 14 | 6 | 2 | **59** | — |
| Gloamfrost Spellblade | 4 | 4 | 8 | 16 | 6 | 15 | 6 | 3 | **63** | — |
| Goblin Cleaver | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Grave Blade, Sergeant's Blade | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Greatmaul | 6 | 6 | 10 | 14 | 8 | 12 | 10 | 3 | **68** | over budget (68, target 62) |
| Hellblade | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Hellbow | 15 | 3 | 9 | 14 | 4 | 13 | 4 | 2 | **65** | — |
| Infernal Glaive | 5 | 6 | 9 | 15 | 6 | 14 | 8 | 4 | **67** | — |
| Kestrel Throwing Knives | 4 | 2 | 8 | 16 | 4 | 16 | 6 | 2 | **59** | — |
| Knobbed Club | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Levy's Sword, Rusted Sword | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Litany Scroll | 4 | 2 | 8 | 16 | 6 | 15 | 7 | 3 | **62** | — |
| Notched Cleaver | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Orc Greataxe | 5 | 6 | 9 | 15 | 6 | 14 | 8 | 4 | **67** | — |
| Orc Hatchet | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Orc Hornbow | 13 | 3 | 9 | 14 | 4 | 13 | 6 | 2 | **64** | — |
| Orc Waraxe | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Penitent's Lash | 6 | 6 | 9 | 15 | 6 | 14 | 8 | 3 | **68** | — |
| Rimeblood Kris | 4 | 2 | 6 | 18 | 4 | 18 | 4 | 2 | **58** | — |
| Round Shield | 5 | 1 | 7 | 16 | 6 | 16 | 7 | 4 | **61** | — |
| Sceptre of the Last Rite | 4 | 4 | 8 | 16 | 6 | 14 | 6 | 3 | **62** | — |
| Scrap Bow | 14 | 3 | 9 | 14 | 4 | 13 | 5 | 2 | **64** | — |
| Staff | 5 | 6 | 8 | 16 | 6 | 14 | 5 | 3 | **64** | — |
| Sunward Seal | 9 | 3 | 8 | 14 | 4 | 14 | 8 | 3 | **64** | — |
| Troll Stakebow | 11 | 3 | 9 | 14 | 4 | 13 | 8 | 2 | **64** | — |
| Uprooted Tree | 5 | 6 | 9 | 15 | 6 | 14 | 8 | 4 | **67** | — |
| Wand | 4 | 2 | 8 | 17 | 6 | 16 | 6 | 2 | **60** | — |
| War Hammer | 4 | 4 | 9 | 15 | 6 | 14 | 8 | 4 | **65** | — |
| Warcleaver | 5 | 6 | 9 | 15 | 6 | 14 | 8 | 4 | **67** | — |
| Windreaper | 5 | 6 | 9 | 15 | 6 | 14 | 6 | 3 | **65** | — |
| Wyrm Saber | 4 | 4 | 8 | 15 | 6 | 14 | 8 | 3 | **63** | — |
| Wyrmspear | 5 | 6 | 9 | 15 | 6 | 14 | 8 | 4 | **67** | — |

## Mediums

| Weapon | Reach | Area | Hit | SF | AF | RF | Dmg | Disp | Budget | Flags |
|---|---|---|---|---|---|---|---|---|---|---|
| Bloodsand Axe | 5 | 4 | 13 | 13 | 10 | 13 | 12 | 6 | **76** | — |
| Bone Bow, Kingdom Longbow | 20 | 5 | 12 | 11 | 4 | 11 | 9 | 5 | **77** | — |
| Bone Halberd, Knight's Halberd | 6 | 6 | 14 | 11 | 10 | 11 | 15 | 6 | **80** | — |
| Boulder Maul | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Catalyst | 5 | 16 | 13 | 11 | 6 | 12 | 10 | 4 | **77** | — |
| Censer Flail, Sacred Mace | 5 | 4 | 12 | 14 | 10 | 14 | 11 | 6 | **74** | — |
| Cinder Blade | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **76** | — |
| Club, Thornroot Cudgel | 5 | 4 | 13 | 12 | 10 | 13 | 13 | 6 | **76** | — |
| Codex of Ages | 4 | 4 | 14 | 12 | 4 | 13 | 9 | 6 | **67** | under budget (67, target 78) |
| Colosseum Halberd | 6 | 6 | 14 | 11 | 10 | 11 | 13 | 6 | **77** | — |
| Dawnbreaker | 5 | 4 | 16 | 11 | 10 | 11 | 14 | 7 | **78** | — |
| Dawnfist Wraps | 5 | 0 | 13 | 15 | 10 | 16 | 9 | 5 | **73** | — |
| Drake Fang | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **76** | — |
| Drake Recurve | 20 | 5 | 12 | 11 | 4 | 11 | 8 | 5 | **76** | — |
| Elderthorn Spear, Spear | 6 | 6 | 13 | 12 | 8 | 12 | 11 | 6 | **74** | — |
| Fists | 5 | 0 | 8 | 15 | 12 | 16 | 9 | 5 | **69** | under budget (69, target 78) |
| Galewing Recurve, Hunting Bow | 4 | 4 | 12 | 11 | 4 | 13 | 10 | 5 | **63** | under budget (63, target 78) |
| Gloamfrost Spellblade | 5 | 4 | 13 | 13 | 8 | 13 | 10 | 5 | **71** | — |
| Goblin Cleaver | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **76** | — |
| Grave Blade, Sergeant's Blade | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Greatmaul | 6 | 6 | 17 | 10 | 10 | 10 | 16 | 8 | **82** | — |
| Hellblade | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Hellbow | 20 | 5 | 12 | 11 | 4 | 11 | 8 | 5 | **76** | — |
| Infernal Glaive | 6 | 6 | 14 | 11 | 10 | 11 | 15 | 6 | **80** | — |
| Kestrel Throwing Knives | 3 | 2 | 11 | 13 | 4 | 14 | 10 | 6 | **63** | under budget (63, target 78) |
| Knobbed Club | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Levy's Sword, Rusted Sword | 6 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **76** | — |
| Litany Scroll | 4 | 2 | 15 | 12 | 8 | 13 | 13 | 5 | **73** | — |
| Notched Cleaver | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Orc Greataxe | 6 | 6 | 14 | 11 | 10 | 11 | 15 | 6 | **79** | — |
| Orc Hatchet | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **76** | — |
| Orc Hornbow | 20 | 5 | 12 | 11 | 4 | 11 | 11 | 5 | **79** | — |
| Orc Waraxe | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Penitent's Lash | 8 | 6 | 14 | 12 | 10 | 12 | 14 | 6 | **81** | — |
| Rimeblood Kris | 3 | 2 | 11 | 15 | 4 | 15 | 8 | 4 | **63** | under budget (63, target 78) |
| Round Shield | 8 | 6 | 12 | 14 | 8 | 14 | 12 | 10 | **82** | — |
| Sceptre of the Last Rite | 5 | 4 | 14 | 12 | 8 | 13 | 10 | 6 | **72** | — |
| Scrap Bow | 20 | 5 | 12 | 11 | 4 | 11 | 9 | 5 | **77** | — |
| Staff | 7 | 6 | 15 | 13 | 10 | 13 | 9 | 6 | **78** | — |
| Sunward Seal | 5 | 16 | 13 | 11 | 6 | 12 | 11 | 4 | **77** | — |
| Troll Stakebow | 20 | 5 | 12 | 11 | 4 | 11 | 14 | 5 | **81** | — |
| Uprooted Tree | 6 | 6 | 14 | 11 | 10 | 11 | 15 | 6 | **79** | — |
| Wand | 4 | 2 | 13 | 14 | 8 | 14 | 10 | 6 | **71** | — |
| War Hammer | 5 | 4 | 14 | 11 | 10 | 12 | 15 | 6 | **77** | — |
| Warcleaver | 6 | 6 | 14 | 11 | 10 | 11 | 15 | 6 | **79** | — |
| Windreaper | 6 | 6 | 14 | 12 | 8 | 12 | 11 | 6 | **74** | — |
| Wyrm Saber | 5 | 4 | 13 | 12 | 10 | 12 | 14 | 6 | **75** | — |
| Wyrmspear | 6 | 6 | 14 | 11 | 10 | 11 | 15 | 6 | **79** | — |

## Heavys

| Weapon | Reach | Area | Hit | SF | AF | RF | Dmg | Disp | Budget | Flags |
|---|---|---|---|---|---|---|---|---|---|---|
| Bloodsand Axe | 4 | 4 | 15 | 9 | 4 | 9 | 15 | 10 | **70** | under budget (70, target 88) |
| Bone Bow, Kingdom Longbow | 20 | 6 | 15 | 8 | 4 | 8 | 13 | 16 | **90** | — |
| Bone Halberd, Knight's Halberd | 8 | 6 | 16 | 8 | 12 | 6 | 20 | 14 | **90** | — |
| Boulder Maul | 6 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **83** | — |
| Catalyst | 17 | 7 | 15 | 6 | 4 | 7 | 16 | 10 | **82** | — |
| Censer Flail, Sacred Mace | 4 | 4 | 16 | 8 | 8 | 8 | 14 | 8 | **70** | under budget (70, target 88) |
| Cinder Blade | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Club, Thornroot Cudgel | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Codex of Ages | 4 | 4 | 16 | 8 | 8 | 8 | 12 | 8 | **68** | under budget (68, target 88) |
| Colosseum Halberd | 5 | 6 | 16 | 6 | 4 | 6 | 16 | 12 | **71** | under budget (71, target 88) |
| Dawnbreaker | 4 | 4 | 18 | 5 | 10 | 6 | 17 | 10 | **75** | under budget (75, target 88) |
| Dawnfist Wraps | 4 | 0 | 16 | 12 | 8 | 11 | 12 | 10 | **73** | under budget (73, target 88) |
| Drake Fang | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Drake Recurve | 20 | 6 | 15 | 8 | 4 | 8 | 12 | 16 | **88** | — |
| Elderthorn Spear, Spear | 8 | 6 | 15 | 6 | 12 | 6 | 18 | 10 | **81** | — |
| Fists | 6 | 0 | 16 | 12 | 12 | 11 | 14 | 4 | **75** | under budget (75, target 88) |
| Galewing Recurve, Hunting Bow | 4 | 4 | 15 | 8 | 4 | 9 | 14 | 16 | **74** | under budget (74, target 88) |
| Gloamfrost Spellblade | 5 | 4 | 15 | 9 | 8 | 9 | 13 | 9 | **72** | under budget (72, target 88) |
| Goblin Cleaver | 8 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Grave Blade, Sergeant's Blade | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Greatmaul | 8 | 6 | 20 | 5 | 12 | 4 | 20 | 16 | **91** | — |
| Hellblade | 6 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **83** | — |
| Hellbow | 20 | 6 | 15 | 8 | 4 | 8 | 12 | 16 | **88** | — |
| Infernal Glaive | 8 | 6 | 16 | 8 | 12 | 6 | 20 | 14 | **90** | — |
| Kestrel Throwing Knives | 4 | 2 | 15 | 10 | 4 | 10 | 14 | 14 | **74** | under budget (74, target 88) |
| Knobbed Club | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Levy's Sword, Rusted Sword | 8 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Litany Scroll | 4 | 2 | 15 | 8 | 4 | 7 | 17 | 12 | **69** | under budget (69, target 88) |
| Notched Cleaver | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Orc Greataxe | 8 | 6 | 16 | 8 | 12 | 6 | 20 | 14 | **90** | — |
| Orc Hatchet | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **84** | — |
| Orc Hornbow | 20 | 6 | 15 | 8 | 4 | 8 | 16 | 16 | **92** | — |
| Orc Waraxe | 7 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **83** | — |
| Penitent's Lash | 8 | 6 | 16 | 8 | 10 | 7 | 19 | 12 | **87** | — |
| Rimeblood Kris | 6 | 2 | 14 | 11 | 6 | 12 | 15 | 7 | **73** | under budget (73, target 88) |
| Round Shield | 10 | 3 | 15 | 10 | 10 | 9 | 18 | 16 | **92** | — |
| Sceptre of the Last Rite | 6 | 4 | 16 | 8 | 4 | 8 | 12 | 10 | **68** | under budget (68, target 88) |
| Scrap Bow | 20 | 6 | 15 | 8 | 4 | 8 | 13 | 16 | **90** | — |
| Staff | 8 | 7 | 15 | 8 | 8 | 8 | 12 | 8 | **73** | under budget (73, target 88) |
| Sunward Seal | 10 | 7 | 16 | 9 | 6 | 9 | 17 | 10 | **84** | — |
| Troll Stakebow | 20 | 6 | 15 | 8 | 4 | 8 | 20 | 16 | **96** | — |
| Uprooted Tree | 8 | 6 | 16 | 8 | 12 | 6 | 20 | 14 | **90** | — |
| Wand | 6 | 5 | 15 | 9 | 4 | 9 | 13 | 9 | **70** | under budget (70, target 88) |
| War Hammer | 7 | 4 | 16 | 8 | 12 | 6 | 20 | 14 | **87** | — |
| Warcleaver | 8 | 6 | 16 | 8 | 12 | 6 | 20 | 14 | **90** | — |
| Windreaper | 8 | 6 | 16 | 8 | 10 | 8 | 14 | 12 | **81** | — |
| Wyrm Saber | 6 | 4 | 15 | 6 | 12 | 7 | 20 | 12 | **83** | — |
| Wyrmspear | 8 | 6 | 16 | 8 | 12 | 6 | 20 | 14 | **90** | — |
