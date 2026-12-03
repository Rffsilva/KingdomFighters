# The Skill cut (trinity step 6a, approved 2026-12-02)

The approved list, kept as the record (Ricardo, 2026-12-02: "Yes"; Revision 2 wins over the class tables below it). Source: `tools/skill_chart.py` pools (`tools/gen_skill_pools.py`), `tools/skill_purposes.py` purposes, the Skill `.tres` files, `docs/design/roles-and-stats.md`. Generated from a script, so ids, names, requirements and purposes are the data's own.


## Revision 2 (2026-11-28): 5 Supers per class
Ricardo: 3 Supers is not enough, go to 5. Each class keeps the 3 below plus 2 brought back from its cut list, picked so every class has a Super for each role it can play and each parent school has its own. The tables further down still show the first 3; the Cut lists lose these 2. Totals: 50 Supers kept of 152. Specials stay at 12 per class.

| Class | Kept (rev 1) | Brought back | Why |
|---|---|---|---|
| Barbarian | Raging Bull, Unbreakable, Ragnarok Cleave | Tectonic Slam (Str 30), Headsman (Str 84) | an early crowd control for tanking, a late damage finisher for the two-hander build |
| Wizard | Fire Carpet, Blizzard, Apocalypse Dragon | Parliament of Owls (Int 30), Hyper Beam (Int 72) | a familiar Super (Intelligence's signature), a late beam |
| Ranger | Arrow Storm, Wolf Pack Volley, Perfect Kill | Hunter's Verdict (Prec 30), Vanishing Assault (Prec 66) | a mid mark payoff, a movement Super |
| Cleric | Hammer of Dawn, Sanctuary, Divine Resurrection | Angelic Descent (Spi 48, heals 20), Judgment Day (Spi 108) | a second party heal, an offensive pinnacle for damage Clerics |
| Gladiator | Spinning Titan, Arena Quake, Ave Imperator | Rain of Spears (Prec 30), Titan of the Arena (Str 50) | its first Ranged Super, a tank Super |
| Crusader | Sacred Flames, Holy Crusade, The Last Crusade | Templar Storm (Str 61), Seraph's Wrath (Spi 50) | a tank Super, an offensive Incantation |
| Druid | Stampede, Hurricane, The World Tree | Call of the Pack (Int 30), Feral Rampage (Str 50) | a familiar Super for the Spells side, a wolf-form damage Super |
| Assassin | Shadow Dance, Final Contract, Eclipse | Raven Storm (Int 30), Thousand Shadows (Prec 50) | an early Spells Super, a Shades Super |
| Scholar | Hymn of Dawn, Last Rites, Apocrypha | Court of Owls (Int 30), Bullet Hell (Int 50) | the Spells side had no Super; both serve the damage build |
| Monk | Moon Reaver, Temple of Dawn, Samsara | Black Moon (Prec 50), Heaven's Thunder (Spi 50) | a mid mark damage Super, an offensive Incantation |

Requirements here are today's data; with the Skill budget (2026-11-27) they become base costs.

## How to read it
- **School** comes from the requirement stat: Strength = Melee, Precision (`dexterity` in data) = Ranged, Intelligence = Spells, Spirit = Incantations. A Skill with two requirements is a hybrid Skill.
- **Requirement** is the stat points in the data today (6 to 108). Points are in stat points, not levels; 108 is the pinnacle tier. Hybrid Skills top out around 60 to 61 in today's data, so hybrid classes have no 108 Skill.
- **Role**: tank, heal, damage or move, my read of what the Skill is for in a party. **REWORK** = the existing Skill is kept and needs a change to carry the signature; **NEW** = nothing existing fits.
- **Starter shelf**: the data holds 4 starter Specials per class (the first kit picks from them). All 4 are kept for every class that fits, so nobody loses a starter. The 3 Skill slots (LB, RB, LT) take any 3 of them.
- **Supers**: 3 per class (one early, one mid, the pinnacle). The generic shelf Supers (`spirit_cannon`, `giant_swing`, `lightning_legs`, `iron_body`, `pressure_points`, `meteor_drop_kick`, `hundred_hand_slap`, `lions_roar`, `spinning_bird_kick`) have no requirement and are shared across classes; the early class Super replaces them as the level 1 Super. Counted below as cut.
- Specials are listed by requirement, lowest first.

## Barbarian (Tank)

Starter shelf: skull_cracker, stone_fling, bull_rush, gut_hook. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `skull_cracker` | Skull Cracker | Melee | Str 6 | Control | tank | control; starter |
| 2 | `stone_fling` | Stone Fling | Melee | Str 6 | Displacement | damage | starter |
| 3 | `bull_rush` | Bull Rush | Melee | Str 12 | Mobility | move | starter, hyperarmor charge |
| 4 | `gut_hook` | Gut Hook | Melee | Str 12 | Combo extender | damage | starter, pulls in |
| 5 | `reaver_spin` | Reaver Spin | Melee | Str 24 | Crowd clear | damage | crowd, hyperarmor |
| 6 | `mountain_shove` | Mountain Shove | Melee | Str 24 | Displacement | tank | peel: pushes a pack off the party |
| 7 | `war_stomp` | War Stomp | Melee | Str 30 | Control | tank | TAUNT |
| 8 | `earthrender` | Earthrender | Melee | Str 30 | Control | tank | control |
| 9 | `juggernaut` | Juggernaut | Melee | Str 54 | Buff | tank | hyperarmor buff |
| 10 | `titan_drop` | Titan Drop | Melee | Str 54 | Combo finisher | damage | leaping finisher |
| 11 | `avalanche_charge` | Avalanche Charge | Melee | Str 72 | Combo finisher | move | 320 px charge |
| 12 | `colossus_fist` | Colossus Fist | Melee | Str 108 | Combo finisher | damage | pinnacle |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `raging_bull` | Raging Bull | Melee | Str 24 | Combo starter | move | early, 380 px |
| `unbreakable` | Unbreakable | Melee | Str 60 | Buff | tank | buff |
| `ragnarok_cleave` | Ragnarok Cleave | Melee | Str 108 | Combo finisher | damage | pinnacle |

### Cut

- **Specials: 7** (Bloodfang Rend, Boulder Hurl, Iron Gut, Piledriver, Suplex Quake, Throat Crusher, Worldbreaker Swing)
- **Supers: 10** from the class pool (Bloodstorm, Earthquake Rampage, Final Atomic Drop, Godhand Strike, Headsman, Hundred-Ton Hold, Mountain Breaker, Tectonic Slam, Giant Swing, Wrath of the Mountain), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 2 (bull_rush, avalanche_charge); heals 0; taunts 1; marked Skills 0; NEW 0

## Wizard (Damage)

Starter shelf: ember_motes, arcane_bolt, spirit_owl, frost_circle. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `ember_motes` | Ember Motes | Spells | Int 6 | Zoning | damage | starter |
| 2 | `arcane_bolt` | Arcane Bolt | Spells | Int 6 | Zoning | damage | starter |
| 3 | `spirit_owl` | Spirit Owl | Spells | Int 12 | Zoning | damage | starter |
| 4 | `frost_circle` | Frost Circle | Spells | Int 12 | Control | damage | starter, control |
| 5 | `flame_stride` | Flame Stride | Spells | Int 24 | Mobility | move | blink-step |
| 6 | `chain_lightning` | Chain Lightning | Spells | Int 24 | Burst | damage | burst |
| 7 | `force_push` | Force Push | Spells | Int 24 | Displacement | damage | peel, displacement |
| 8 | `gravity_well` | Gravity Well | Spells | Int 30 | Crowd clear | damage | crowd |
| 9 | `glacier_spikes` | Glacier Spikes | Spells | Int 48 | Burst | damage | burst |
| 10 | `blink_nova` | Blink Nova | Spells | Int 54 | Reversal | move | reversal with 150 px blink |
| 11 | `prism_lance` | Prism Lance | Spells | Int 84 | Combo finisher | damage | finisher |
| 12 | `black_hole` | Black Hole | Spells | Int 108 | Combo extender | damage | pinnacle |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `fire_carpet` | Fire Carpet | Spells | Int 24 | Mobility | move | early, 360 px |
| `blizzard` | Blizzard | Spells | Int 48 | Control | damage | control |
| `apocalypse_dragon` | Apocalypse Dragon | Spells | Int 108 | Combo finisher | damage | pinnacle |

### Cut

- **Specials: 7** (Arcane Funnels, Meteor Shower, Orbital Shards, Phoenix, Salamander, Storm Crow, Thunder Dome)
- **Supers: 9** from the class pool (Arcane Tempest, Frost Wyrm, Grand Meteor, Hyper Beam, Parliament of Owls, Sea of Flames, Seven Stars, Storm Halo, Summoning Circle), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 2 (flame_stride, blink_nova); heals 0; taunts 0; marked Skills 0; NEW 0

## Ranger (Damage)

Starter shelf: hunters_mark, backflip_shot, snare_wire, hunters_shadow_step. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `hunters_mark` | Hunter's Mark | Ranged | Prec 6 | Zoning | damage | MARK, starter |
| 2 | `backflip_shot` | Backflip Shot | Ranged | Prec 6 | Reversal | move | starter, hop back |
| 3 | `snare_wire` | Snare Wire | Ranged | Prec 12 | Zoning | damage | starter |
| 4 | `hunters_shadow_step` | Shadow Step | Ranged | Prec 12 | Mobility | move | starter, 180 px |
| 5 | `fan_of_blades` | Fan of Blades | Ranged | Prec 24 | Crowd clear | damage | crowd |
| 6 | `mark_for_death` | Mark for Death | Ranged | Prec 24 | Zoning | damage | MARK |
| 7 | `rolling_volley` | Rolling Volley | Ranged | Prec 24 | Reversal | move | reversal roll |
| 8 | `hamstring_bolt` | Hamstring Bolt | Ranged | Prec 30 | Control | damage | control + MARK |
| 9 | `afterimage_strike` | Afterimage Strike | Ranged | Prec 48 | Reversal | move | reversal, 240 px |
| 10 | `thousand_needles` | Thousand Needles | Ranged | Prec 54 | Zoning | damage | MARK |
| 11 | `dead_aim` | Dead Aim | Ranged | Prec 78 | Combo finisher | damage | finisher + MARK |
| 12 | `moment_of_the_hunt` | Moment of the Hunt | Ranged | Prec 108 | Reversal | damage | pinnacle, MARK, 220 px |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `storm_of_arrows` | Arrow Storm | Ranged | Prec 24 | Control | damage | early, control |
| `wolf_pack_volley` | Wolf Pack Volley | Ranged | Prec 54 | Zoning | damage | MARK |
| `perfect_kill` | Perfect Kill | Ranged | Prec 108 | Combo finisher | damage | pinnacle, MARK |

### Cut

- **Specials: 7** (Chakram Storm, Falcon Dive, Ghost Feint, Hunting Ground, Poison Cloud, Tempest Step, Venom Trap)
- **Supers: 9** from the class pool (Ballista Shot, Blade Dancer, The Final Hunt, Hunter's Moon, Hunter's Verdict, Infinite Blades, Needle Rain, Rain of Hooks, Vanishing Assault), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 4 (backflip_shot, hunters_shadow_step, rolling_volley, afterimage_strike); heals 0; taunts 0; marked Skills 6; NEW 0

## Cleric (Healer)

Starter shelf: mending_light, holy_spark, consecrate, shove_of_faith. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `mending_light` | Mending Light | Incantations | Spi 6 | Sustain | heal | HEAL, starter |
| 2 | `holy_spark` | Holy Spark | Incantations | Spi 6 | Zoning | damage | offensive, starter |
| 3 | `consecrate` | Consecrate | Incantations | Spi 12 | Crowd clear | damage | offensive, starter |
| 4 | `shove_of_faith` | Shove of Faith | Incantations | Spi 12 | Sustain | heal | HEAL, starter |
| 5 | `lightwing_dash` | Lightwing Dash | Incantations | Spi 24 | Mobility | move | 170 px |
| 6 | `renewing_aura` | Renewing Aura | Incantations | Spi 24 | Sustain | heal | HEAL |
| 7 | `martyrs_stand` | Martyr's Stand | Incantations | Spi 30 | Sustain | heal | HEAL, big |
| 8 | `pillar_of_dawn` | Pillar of Dawn | Incantations | Spi 30 | Combo starter | damage | offensive starter |
| 9 | `wings_of_mercy` | Wings of Mercy | Incantations | Spi 48 | Sustain | heal | HEAL, damage |
| 10 | `radiant_lance` | Radiant Lance | Incantations | Spi 54 | Burst | damage | offensive burst |
| 11 | `sacred_heart` | Sacred Heart | Incantations | Spi 78 | Sustain | heal | HEAL + burst |
| 12 | `miracle` | Miracle | Incantations | Spi 108 | Sustain | heal | pinnacle HEAL |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `hammer_of_dawn` | Hammer of Dawn | Incantations | Spi 30 | Combo finisher | damage | early |
| `sanctuary` | Sanctuary | Incantations | Spi 54 | Sustain | heal | HEAL |
| `divine_resurrection` | Divine Resurrection | Incantations | Spi 108 | Sustain | heal | pinnacle, heal 120 |

### Cut

- **Specials: 7** (Chains of Light, Column of Judgment, Halo of Light, Judgment Bell, Sanctified Ground, Seraph Guard, Vigil Flame)
- **Supers: 9** from the class pool (Angelic Descent, Choir of Halos, Exorcism, Hallowed Circle, Heaven's Gate, Host of Angels, Judgment Day, Rain of Light, Second Life), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 1 (lightwing_dash); heals 7; taunts 0; marked Skills 0; NEW 0

## Gladiator (Tank)

Starter shelf: arena_rush, hatchet_toss, net_throw, gut_cleave. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `arena_rush` | Arena Rush | Melee | Str 6 | Mobility | move | Melee starter |
| 2 | `hatchet_toss` | Hatchet Toss | Ranged | Prec 6 | Zoning | damage | Ranged starter, MARK |
| 3 | `gut_cleave` | Gut Cleave | Melee | Str 12 | Displacement | damage | Melee starter |
| 4 | `net_throw` | Retiarius Net | Ranged | Prec 12 | Zoning | damage | Ranged starter |
| 5 | `sand_kick` | Sand Kick | Ranged | Prec 24 | Control | move | Ranged control + MARK, hop back 80 px |
| 6 | `whirling_halberd` | Whirling Halberd | Melee | Str 30 | Crowd clear | damage | Melee crowd |
| 7 | `javelin_pin` | Javelin Pin | Ranged | Prec 30 | Zoning | damage | Ranged MARK |
| 8 | `arena_champion` | Champion's Gambit | Melee+Ranged | Str 30, Prec 30 | Combo finisher | tank | SIGNATURE Challenge (REWORK: add the duel and party damage rider); TAUNT |
| 9 | `caltrop_ring` | Caltrop Ring | Ranged | Prec 48 | Control | tank | Ranged control + MARK |
| 10 | `colossus_overhead` | Colossus Overhead | Melee | Str 52 | Combo finisher | damage | Melee finisher |
| 11 | `unyielding_gladiator` | Unyielding | Melee | Str 59 | Buff | tank | Melee buff |
| 12 | `emperors_decree` | Emperor's Decree | Melee+Ranged | Str 60, Prec 54 | Combo finisher | damage | SIGNATURE mark and execute (REWORK: execute rider); MARK, 300 px dash |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `spinning_titan` | Spinning Titan | Melee | Str 24 | Mobility | move | early, 240 px |
| `arena_quake` | Arena Quake | Melee | Str 50 | Control | tank | control |
| `ave_imperator` | Ave Imperator | Melee+Ranged | Str 61, Prec 61 | Combo finisher | damage | pinnacle, MARK |

### Cut

- **Specials: 7** (Bloodsand Maelstrom, Crowd Pleaser, Executioner Drop, Hurricane Throw, Thumbs Down, Trident Hook, Volley of Axes)
- **Supers: 9** from the class pool (Colosseum Finale, Death From Above, Glory Charge, Hundred Cuts, Hunt of the Beasts, Lion Tamer, Net and Trident, Rain of Spears, Titan of the Arena), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 2 (arena_rush, sand_kick); heals 0; taunts 1; marked Skills 6; NEW 0

## Crusader (Tank / Healer)

Starter shelf: iron_march, ember_censer, penitent_prayer, chain_snap. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `iron_march` | Iron March | Melee | Str 6 | Mobility | tank | Melee starter, move |
| 2 | `ember_censer` | Ember Censer | Incantations | Spi 6 | Zoning | damage | Incantation offensive, starter |
| 3 | `chain_snap` | Chain Snap | Melee | Str 12 | Combo extender | tank | Melee starter, pulls (control) |
| 4 | `penitent_prayer` | Penitent Prayer | Incantations | Spi 12 | Sustain | heal | Incantation HEAL, starter |
| 5 | `burning_ground` | Burning Ground | Incantations | Spi 24 | Crowd clear | tank | SIGNATURE Consecration (REWORK: the ground also TAUNTS, heals allies, gives hyperarmor) |
| 6 | `crusaders_charge` | Crusader's Charge | Melee | Str 30 | Mobility | move | Melee 240 px |
| 7 | `morning_star_crush` | Morning Star Crush | Melee | Str 30 | Combo starter | damage | Melee starter |
| 8 | `blessed_armor` | Blessed Armor | Incantations | Spi 30 | Sustain | heal | Incantation HEAL |
| 9 | `judgment_smite` | Judgment Smite | Incantations | Spi 30 | Combo starter | damage | Incantation offensive |
| 10 | `vow_of_the_martyr` | Vow of the Martyr | Melee+Incantations | Str 48, Spi 36 | Sustain | tank | SIGNATURE: TAUNT + heal, hyperarmor |
| 11 | `hammer_of_faith` | Hammer of Faith | Melee | Str 50 | Combo finisher | damage | Melee finisher, 200 px |
| 12 | `avatar_of_dawn` | Avatar of Dawn | Melee+Incantations | Str 54, Spi 60 | Sustain | heal | Incantation HEAL 30, hybrid |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `sacred_flames` | Sacred Flames | Incantations | Spi 30 | Sustain | heal | early HEAL |
| `holy_crusade` | Holy Crusade | Melee | Str 24 | Combo finisher | move | finisher, 280 px |
| `last_crusade` | The Last Crusade | Melee+Incantations | Str 61, Spi 61 | Sustain | heal | pinnacle, heal 80 |

### Cut

- **Specials: 7** (Flame Halo, Holy Flail Spin, Iron Saint, Pyre of Faith, Sacred Brand, Shatter the Wicked, Worldsplitter Flail)
- **Supers: 9** from the class pool (Dawn of the Crusade, Hellfire Slam, Holy Inferno, March of the Righteous, Meteor Flail, Rapture, Seraph's Wrath, Templar Storm, Unbroken Vow), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 1 (crusaders_charge); heals 4; taunts 1; marked Skills 0; NEW 0

## Druid (Tank)

Starter shelf: wolf_companion, oak_bash, bramble_snare, spear_lunge_beast. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `oak_bash` | Oak Bash | Melee | Str 6 | Control | tank | Melee starter, control |
| 2 | `wolf_companion` | Wolf Companion | Spells | Int 6 | Burst | damage | Spells starter, familiar |
| 3 | `spear_lunge_beast` | Beast Lunge | Melee | Str 12 | Mobility | move | Melee starter |
| 4 | `bramble_snare` | Bramble Snare | Spells | Int 12 | Control | tank | Spells starter, control |
| 5 | `mauling_frenzy` | Mauling Frenzy | Melee | Str 24 | Combo finisher | damage | Melee finisher |
| 6 | `thorn_carpet` | Thorn Carpet | Spells | Int 24 | Mobility | move | Spells 170 px |
| 7 | `bear_form_charge` | Bear Charge | Melee | Str 30 | Combo starter | tank | Melee starter, 200 px |
| 8 | `swarm_of_wasps` | Swarm of Wasps | Spells | Int 30 | Control | tank | Spells control |
| 9 | `primal_roar` | Primal Roar | Melee | Str 50 | Control | tank | Melee TAUNT |
| 10 | `grizzly_familiar` | Spirit Grizzly | Spells | Int 50 | Combo finisher | damage | Spells finisher, familiar |
| 11 | `primal_avatar` | Primal Avatar | Melee+Spells | Str 60, Int 54 | Buff | tank | SIGNATURE Wild shape: bear (REWORK: becomes a form) |
| 12 | wolf_form | **NEW** | signature | by design, about Skill level 30 | - | damage | SIGNATURE Wild shape: wolf or raptor, the damage form (NEW: nothing swaps the fighter into a damage shape; pack_leader only summons wolves) |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `stampede` | Stampede | Melee | Str 24 | Combo starter | move | early, 380 px |
| `hurricane` | Hurricane | Spells | Int 54 | Control | tank | control |
| `world_tree` | The World Tree | Melee+Spells | Str 61, Int 61 | Combo finisher | damage | pinnacle |

### Cut

- **Specials: 8** (Earth Spike, Heartwood Slam, Overgrowth, Pack Leader, Storm of Leaves, Vine Whip, Wildcat, Worldtree Spear)
- **Supers: 9** from the class pool (Avalanche Spear, Call of the Pack, Earthshaper, Feral Rampage, Gaia's Wrath, Grizzly Rampage, Moon and Claw, Spirit Menagerie, Tempest of Thorns), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 2 (spear_lunge_beast, thorn_carpet); heals 0; taunts 1; marked Skills 0; NEW 1

## Assassin (Damage only)

Starter shelf: viper_knife, shadow_cat, knifepoint_rush, black_frost. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `viper_knife` | Viper Knife | Ranged | Prec 6 | Control | damage | Ranged starter, MARK |
| 2 | `shadow_cat` | Shadow Cat | Spells | Int 6 | Burst | damage | Spells starter, familiar |
| 3 | `knifepoint_rush` | Knifepoint Rush | Ranged | Prec 12 | Reversal | move | Ranged starter, reversal 140 px |
| 4 | `black_frost` | Black Frost | Spells | Int 12 | Reversal | damage | Spells starter |
| 5 | `serpent_coil` | Serpent Coil | Spells | Int 24 | Zoning | damage | Spells |
| 6 | `ghost_kunai` | Ghost Kunai | Ranged | Prec 30 | Zoning | damage | Ranged MARK |
| 7 | `umbral_step` | Umbral Step | Spells | Int 30 | Mobility | move | SIGNATURE blink to your shade (REWORK: rises at a shade); 220 px |
| 8 | `nightmare_cat` | Nightmare Cat | Spells | Int 48 | Control | damage | Spells control |
| 9 | `shadow_clones` | Shadow Clones | Spells+Ranged | Int 48, Prec 36 | Reversal | damage | SIGNATURE Shades (REWORK: the clones hunt the Marked target); MARK |
| 10 | `death_lotus` | Death Lotus | Ranged | Prec 50 | Crowd clear | damage | Ranged crowd MARK |
| 11 | `viper_nest` | Viper Nest | Spells | Int 59 | Control | damage | Spells control |
| 12 | `assassinate` | Assassinate | Ranged | Prec 61 | Reversal | damage | Ranged finisher MARK, 160 px |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `shadow_dance` | Shadow Dance | Spells+Ranged | Int 30, Prec 30 | Mobility | move | early, 360 px, MARK |
| `final_contract` | Final Contract | Ranged | Prec 61 | Combo finisher | damage | finisher, MARK |
| `eclipse` | Eclipse | Spells+Ranged | Int 61, Prec 61 | Combo extender | damage | pinnacle |

### Cut

- **Specials: 7** (Izuna Drop, Kunai Rain, Mist Veil, Night Incarnate, Raven Scout, Thousand Cuts, Wire Trap)
- **Supers: 10** from the class pool (Blade Tornado, Frozen Hour, Hidden Blade Barrage, Hunting Wires, Hydra Venom, Moonless Night, Nine Tails, Raven Storm, Night Parade, Thousand Shadows), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 2 (knifepoint_rush, umbral_step); heals 0; taunts 0; marked Skills 5; NEW 0

## Scholar (Healer)

Starter shelf: page_wisp, warding_word, ink_bolt, psalm_of_mending. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `page_wisp` | Page Wisp | Spells | Int 6 | Zoning | damage | Spells starter, familiar |
| 2 | `warding_word` | Warding Word | Incantations | Spi 6 | Sustain | heal | Incantation HEAL, starter |
| 3 | `ink_bolt` | Ink Bolt | Spells | Int 12 | Control | damage | Spells starter, control |
| 4 | `margin_notes` | Margin Notes | Spells+Incantations | Int 12, Spi 12 | Mobility | move | Spells+Incantations dash, 150 px |
| 5 | `psalm_of_mending` | Psalm of Mending | Incantations | Spi 12 | Sustain | heal | Incantation HEAL, starter |
| 6 | `hunting_owl` | Hunting Owl | Spells | Int 30 | Burst | damage | Spells |
| 7 | `sacred_seal` | Sacred Seal | Incantations | Spi 30 | Crowd clear | damage | Incantation offensive |
| 8 | `benediction` | Benediction | Incantations | Spi 48 | Sustain | heal | Incantation HEAL 22 |
| 9 | `familiar_tome` | Familiar Tome | Spells+Incantations | Int 48, Spi 36 | Sustain | heal | SIGNATURE healing familiar (REWORK: it follows an ALLY and mends them) |
| 10 | `cathedral_beam` | Cathedral Beam | Incantations | Spi 59 | Sustain | damage | Incantation offensive burst, heals |
| 11 | `lexicon_storm` | Lexicon Storm | Spells | Int 61 | Combo finisher | damage | Spells finisher |
| 12 | burning_familiar | **NEW** | signature | by design, about Skill level 30 | - | damage | SIGNATURE familiar that burns with holy light, the damage build (NEW: no ally-following or holy familiar exists) |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `hymn_of_dawn` | Hymn of Dawn | Incantations | Spi 24 | Sustain | heal | early HEAL 30 |
| `last_rites` | Last Rites | Incantations | Spi 57 | Sustain | heal | HEAL + burst |
| `apocrypha` | Apocrypha | Spells+Incantations | Int 60, Spi 60 | Sustain | heal | pinnacle |

### Cut

- **Specials: 8** (Chapter and Verse, Erratum, Grand Grimoire, Lantern Verse, Owl Flight, Spell Card, Sunlit Page, Vow of Silence)
- **Supers: 9** from the class pool (Bullet Hell, Infinite Library, Living Library, Omniscience, Court of Owls, Revelation, Sanctum Circle, Stop the Clock, Wisp Choir), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 1 (margin_notes); heals 5; taunts 0; marked Skills 0; NEW 1

## Monk (Healer)

Starter shelf: crane_hook, temple_bell, chain_sash, saffron_ember. All kept.

### Specials (12)

| # | Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|---|
| 1 | `crane_hook` | Crane's Hook | Ranged | Prec 6 | Displacement | damage | Ranged starter, MARK, pulls |
| 2 | `temple_bell` | Temple Bell | Incantations | Spi 6 | Sustain | heal | Incantation HEAL, starter |
| 3 | `chain_sash` | Chain Sash Lash | Ranged | Prec 12 | Control | damage | Ranged starter, control + MARK |
| 4 | `saffron_ember` | Saffron Ember | Incantations | Spi 12 | Zoning | damage | Incantation offensive, starter |
| 5 | `harvest_moon` | Harvest Moon | Ranged+Incantations | Prec 12, Spi 12 | Sustain | heal | SIGNATURE Mark of Life (REWORK: hits on the mark heal the hitter); MARK |
| 6 | `moon_fang` | Moon Fang | Ranged | Prec 24 | Zoning | damage | Ranged MARK |
| 7 | `incense_trail` | Incense Trail | Incantations | Spi 24 | Sustain | heal | SIGNATURE dash heals the ally you pass through (REWORK); 150 px |
| 8 | `scythe_vault` | Scythe Vault | Ranged | Prec 30 | Combo starter | move | Ranged starter, 180 px |
| 9 | `storm_lotus` | Storm Lotus | Incantations | Spi 30 | Control | damage | Incantation offensive control |
| 10 | `heavens_tether` | Heaven's Tether | Incantations | Spi 48 | Sustain | heal | Incantation HEAL 10 + 26 damage |
| 11 | `thousand_prayers` | Thousand Prayers | Incantations | Spi 59 | Sustain | heal | Incantation HEAL 16 |
| 12 | `crescent_moon_flash` | Crescent Moon Flash | Ranged | Prec 61 | Reversal | move | Ranged reversal MARK, 160 px |

### Supers (3)

| Id | Name | School | Requirement | Purpose | Role | Note |
|---|---|---|---|---|---|---|
| `moon_reaver` | Moon Reaver | Ranged | Prec 24 | Combo finisher | damage | early, MARK |
| `temple_of_dawn` | Temple of Dawn | Incantations | Spi 30 | Sustain | heal | HEAL 30 |
| `samsara` | Samsara | Ranged+Incantations | Prec 61, Spi 61 | Sustain | heal | pinnacle, heal 6, MARK |

### Cut

- **Specials: 7** (Bell of Judgment, Death Sentence, Enlightenment, Lotus Breath, Reaper's Waltz, Soul Lantern, Sunrise Wheel)
- **Supers: 9** from the class pool (Black Moon, Palm of Heaven, Chain of Heaven, Final Judgment, Harvest of Souls, Heaven's Thunder, Hundred Hand Prayer, Nirvana Wheel, Reaping Season), plus the 3 generic shelf Supers (Spirit Cannon / Giant Swing / Lightning Legs, or Iron Body / Pressure Points / Meteor Drop Kick, or Hundred Hand Slap / Lion's Roar / Spinning Bird Kick) that are not class Supers; the early Super above replaces them as the level 1 Super
- Coverage: movement 2 (scythe_vault, crescent_moon_flash); heals 5; taunts 0; marked Skills 5; NEW 0

## Count table

| Class | Specials today (pool) | Specials kept | Supers today (pool + 3 shelf) | Supers kept | Specials cut | NEW | Heals | Taunts | Marks | Move |
|---|---|---|---|---|---|---|---|---|---|---|
| Barbarian | 19 | 12 | 16 | 3 | 7 | 0 | 0 | 1 | 0 | 2 |
| Wizard | 19 | 12 | 15 | 3 | 7 | 0 | 0 | 0 | 0 | 2 |
| Ranger | 19 | 12 | 15 | 3 | 7 | 0 | 0 | 0 | 6 | 4 |
| Cleric | 19 | 12 | 15 | 3 | 7 | 0 | 7 | 0 | 0 | 1 |
| Gladiator | 19 | 12 | 15 | 3 | 7 | 0 | 0 | 1 | 6 | 2 |
| Crusader | 19 | 12 | 15 | 3 | 7 | 0 | 4 | 1 | 0 | 1 |
| Druid | 19 | 12 | 15 | 3 | 8 | 1 | 0 | 1 | 0 | 2 |
| Assassin | 19 | 12 | 16 | 3 | 7 | 0 | 0 | 0 | 5 | 2 |
| Scholar | 19 | 12 | 15 | 3 | 8 | 1 | 5 | 0 | 0 | 1 |
| Monk | 19 | 12 | 15 | 3 | 7 | 0 | 5 | 0 | 5 | 2 |

Specials: 190 in the pools today, 120 kept (118 existing + 2 NEW), 72 cut. Supers: 30 kept of 152 today (pool plus the 3 shelf Supers per class). Counts of heals, taunts and marks only count existing Skills whose data says so (heal field, taunt_ticks, mark text); NEW slots are not counted.

## Gaps and risks
- **NEW Skills needed: 2.** Druid: a wolf or raptor Wild shape (the damage form). Scholar: a holy familiar that burns, the damage build (the existing `familiar_tome` is reworked into the healing one that follows an ally).
- **Reworks needed, no new Skill**: Crusader `burning_ground` becomes Consecration (taunt, heal, hyperarmor on the ground); Druid `primal_avatar` becomes the bear shape; Gladiator `arena_champion` gets the duel and party-damage rider, `emperors_decree` the execute; Assassin `shadow_clones` hunts the mark and `umbral_step` blinks to a shade; Monk `harvest_moon` heals the hitter on the mark and `incense_trail` heals an ally dashed through.
- **Crusader has no pure Strength control Skill** in its pool. Its 2 taunt or control Skills are `vow_of_the_martyr` and `burning_ground` (Consecration taunts), plus `chain_snap` (pulls). If Consecration is not built as a taunt, the Crusader falls to 1.
- **Barbarian, Gladiator, Crusader, Druid taunts**: only the 4 existing taunts exist (War Stomp, Primal Roar, Vow of the Martyr, Arena Champion); each class keeps exactly its own, and the second Strength requirement is met by control Skills (Barbarian: Skull Cracker, Earthrender; Gladiator: Sand Kick, Caltrop Ring; Druid: Oak Bash, Bramble Snare, Swarm of Wasps).
- **Cleric** has no hyperarmor or taunt; it heals only (matches the design). **Healer classes with 2 heals**: all four Spirit classes have 3 or more existing heals.
- **Marks**: every Precision class has at least 5 Skills whose data marks (Ranger 6, Gladiator 6, Assassin 5, Monk 5); the Marks column counts text that says Mark, so it includes Skills that only apply the status.
- **Hybrid pinnacle**: hybrid Skills stop near 61 requirement, so the top of a hybrid kit sits well below the pure classes' 108 pinnacle Special. The design doc says nothing on this; decide whether hybrids get a high-tier Skill.
- **Movement**: every class has 1 to 4 movement Skills (Cleric, Crusader and Scholar only 1: Lightwing Dash, Crusader's Charge, Margin Notes); no Wizard, Cleric, Scholar or Monk movement Skill is usable at level 1 (first at 12 to 30).
- Some Skills have no `required_class` (e.g. `stone_fling`, `shove_of_faith`); the weapon-class gate disappears with the school rule, so these are fine.
- Skills that are Marked for cut were only judged on pool data and purpose; no balance sim was run.

## As built (2026-12-02)

- **Pools** (`tools/skill_pools/<class>.py`, `data/skill_pools.json`): exactly 12 Specials and 5 Supers per class (the Druid's and the Scholar's 12th Special are the two NEW Skills below). 144 Skills cut: 72 Specials and 72 Supers; their `.tres` files, effect looks and arm motions are deleted. The 3 projectile files `chakram_storm_projectile`, `column_of_judgment_projectile` and `sunrise_wheel_projectile` are **kept**: the forms `wild_hunt_unique`, `avatar_of_light_unique` and `thousand_palms_unique` still use them. The boss move `hellfire_slam` (Malphas, the Pit Warden) is a separate file and stays.
- **Generic shelf Supers** (spirit_cannon, giant_swing, lightning_legs, iron_body, pressure_points, meteor_drop_kick, hundred_hand_slap, lions_roar, spinning_bird_kick): out of the training catalog and deleted. `tools/gen_starter_kits.py` now gives each class its own lowest-requirement 1-bar Supers as the starter shelf, so the early class Super is the level 1 Super.
- **Swap table**: `data/skill_swaps.json` (cut id to kept id, written by `tools/gen_skill_swaps.py`, read by `SkillSwaps`). Same kind, then the same school, then the same purpose, then the nearest requirement. Applied when a saved character is read (`CharacterSheet._load`): learned, equipped, starter; upgrade picks and Super modifier picks of a cut Skill are dropped; two cut Skills swapped to one take one slot. No save version bump: a character saved after the swap holds only kept Skills.
- **Presets, Race Fighters and quests**: `tools/gen_presets.py` rebuilt the 20 presets from the new pools; the Race Fighters' kit lists in `tools/gen_race_fighters.py` were swapped through the same table (a duplicate takes the next closest kept Skill) and their files written; `data/skill_quests.json`, `super_modifiers.json`, `skill_charts.json`, `skill_purposes.json`, `skill_stages_inventory.json` and `hit_look_audit.json` were regenerated or trimmed. The Skill quests of the cut Skills are retired. Not touched: the view-side stage tables in `scripts/game/stages/` keep entries for ids that no longer exist (harmless), and the ~100 non-pool Neutral body Skills (Battle Cry, Second Wind, the monster `_skill` moves) the draft did not list.

### Signatures built (REWORKs)

| Skill | Name now | What it does now | New rule |
|---|---|---|---|
| `burning_ground` | Consecration | taunts the enemies on it (180 f), heals the allies on it (8 a second), hyperarmor 40% for its owner while it stands on it | `ProjectileData.hyperarmor_percent`; taunt and heal zone existed |
| `primal_avatar` | Bear Shape | 10 s, +50% max Health, a roar that taunts (300 f), poise 2 | `BuffData.max_health_percent` |
| `arena_champion` | Champion's Gambit | taunt 360 f and a 25% Mark for 360 f (the party hits it harder) | none (taunt and Mark existed) |
| `emperors_decree` | Emperor's Decree | the Mark plus +50% damage on an enemy under 30% Health | `ActionData.execute_percent` |
| `shadow_clones` | Shades | 3 Shades that hunt the Marked enemy first | `ProjectileData.shade` |
| `umbral_step` | Umbral Step | rises at the farthest Shade within twice its dash, else dashes | `ActionData.blink_to_shade` |
| `harvest_moon` | Harvest Moon | Mark of Life: a hit on the mark heals the hitter by 30% of the damage | `ActionData.mark_heal_percent` |
| `incense_trail` | Incense Trail | the dash mends every ally it passes through, once each | `ActionData.pass_heal` |
| `familiar_tome` | Familiar Tome | circles the most hurt ally and mends it every second | `ProjectileData.follows_ally` |

### The two NEW Skills (Proposed numbers, star chart in [skill-charts.md](skill-charts.md))

- **Wolf Form** (`wolf_form`, Druid, Melee + Spells, Str 54 / Int 48, Neutral Special): 10 s, +30% walking speed, +20% Attack and Special speed, +4 damage on every hit. The damage shape; the bear is the tank.
- **Burning Familiar** (`burning_familiar`, Scholar, Spells + Incantations, Int 54 / Spirit 48, Special): a hunting familiar of holy light, 7 s, 9 hits of 14 that burn. The damage build; the Familiar Tome is the healing one. A CAST Skill (cast time from the cast-shape rule).

### The swap table

| Cut Skill | Class | Swapped for |
|---|---|---|
| `arcane_funnels` | wizard | `spirit_owl` |
| `arcane_tempest` | wizard | `hyperbeam` |
| `avalanche_spear` | druid | `feral_rampage` |
| `ballista_shot` | ranger | `vanishing_assault` |
| `bell_of_judgment` | monk | `storm_lotus` |
| `blade_dancer` | ranger | `wolf_pack_volley` |
| `blade_tornado` | assassin | `thousand_shadows` |
| `bloodfang_rend` | barbarian | `titan_drop` |
| `bloodsand_maelstrom` | gladiator | `arena_rush` |
| `bloodstorm` | barbarian | `unbreakable` |
| `boulder_hurl` | barbarian | `titan_drop` |
| `buddhas_palm` | monk | `temple_of_dawn` |
| `chain_of_heaven` | monk | `black_moon` |
| `chains_of_light` | cleric | `radiant_lance` |
| `chakram_storm` | ranger | `thousand_needles` |
| `chapter_and_verse` | scholar | `familiar_tome` |
| `choir_of_halos` | cleric | `hammer_of_dawn` |
| `colosseum_finale` | gladiator | `ave_imperator` |
| `column_of_judgment` | cleric | `consecrate` |
| `crowd_pleaser` | gladiator | `unyielding_gladiator` |
| `dawn_of_the_crusade` | crusader | `last_crusade` |
| `death_from_above` | gladiator | `rain_of_spears` |
| `death_sentence` | monk | `crescent_moon_flash` |
| `earth_spike` | druid | `primal_avatar` |
| `earthquake_rampage` | barbarian | `headsman` |
| `earthshaper` | druid | `feral_rampage` |
| `enlightenment` | monk | `harvest_moon` |
| `erratum` | scholar | `ink_bolt` |
| `executioner_drop` | gladiator | `whirling_halberd` |
| `exorcism` | cleric | `judgment_day` |
| `falcon_dive` | ranger | `rolling_volley` |
| `final_atomic_drop` | barbarian | `headsman` |
| `final_hunt` | ranger | `perfect_kill` |
| `final_judgment` | monk | `black_moon` |
| `flame_halo` | crusader | `blessed_armor` |
| `frost_wyrm` | wizard | `owl_parliament` |
| `frozen_hour` | assassin | `raven_storm` |
| `gaias_wrath` | druid | `world_tree` |
| `ghost_feint` | ranger | `thousand_needles` |
| `glory_charge` | gladiator | `titan_of_the_arena` |
| `godhand_strike` | barbarian | `ragnarok_cleave` |
| `grand_grimoire` | scholar | `familiar_tome` |
| `grand_meteor` | wizard | `hyperbeam` |
| `grizzly_rampage` | druid | `world_tree` |
| `hallowed_circle` | cleric | `hammer_of_dawn` |
| `halo_of_light` | cleric | `holy_spark` |
| `harvest_of_souls` | monk | `samsara` |
| `heartwood_slam` | druid | `bear_form_charge` |
| `heavens_gate` | cleric | `divine_resurrection` |
| `hellfire_slam` | crusader | `templar_storm` |
| `hidden_blade_barrage` | assassin | `thousand_shadows` |
| `holy_flail_spin` | crusader | `vow_of_the_martyr` |
| `holy_inferno` | crusader | `sacred_flames` |
| `host_of_angels` | cleric | `judgment_day` |
| `hundred_cuts` | gladiator | `ave_imperator` |
| `hundred_hand_prayer` | monk | `samsara` |
| `hundred_ton_hold` | barbarian | `tectonic_slam` |
| `hunt_of_the_beasts` | gladiator | `rain_of_spears` |
| `hunters_moon` | ranger | `wolf_pack_volley` |
| `hunting_ground` | ranger | `hunters_shadow_step` |
| `hunting_wires` | assassin | `thousand_shadows` |
| `hurricane_throw` | gladiator | `caltrop_ring` |
| `hydra_venom` | assassin | `raven_storm` |
| `infinite_blades` | ranger | `vanishing_assault` |
| `infinite_library` | scholar | `owl_parliament_court` |
| `iron_gut` | barbarian | `reaver_spin` |
| `iron_saint` | crusader | `vow_of_the_martyr` |
| `izuna_drop` | assassin | `assassinate` |
| `judgment_bell` | cleric | `consecrate` |
| `kunai_rain` | assassin | `shadow_clones` |
| `lantern_verse` | scholar | `psalm_of_mending` |
| `lion_tamer` | gladiator | `rain_of_spears` |
| `living_library` | scholar | `apocrypha` |
| `lotus_breath` | monk | `harvest_moon` |
| `march_of_the_righteous` | crusader | `templar_storm` |
| `meteor_flail` | crusader | `templar_storm` |
| `meteor_shower` | wizard | `gravity_well` |
| `mist_veil` | assassin | `nightmare_cat` |
| `moon_and_claw` | druid | `call_of_the_pack` |
| `moonless_night` | assassin | `raven_storm` |
| `mountain_sunderer` | barbarian | `tectonic_slam` |
| `needle_rain` | ranger | `storm_of_arrows` |
| `net_and_trident` | gladiator | `rain_of_spears` |
| `night_incarnate` | assassin | `shadow_clones` |
| `nine_tails` | assassin | `eclipse` |
| `nirvana_wheel` | monk | `temple_of_dawn` |
| `omniscience` | scholar | `apocrypha` |
| `orbital_shards` | wizard | `frost_circle` |
| `overgrowth` | druid | `grizzly_familiar` |
| `pack_leader` | druid | `primal_avatar` |
| `parliament_flight` | scholar | `ink_bolt` |
| `phoenix_familiar` | wizard | `glacier_spikes` |
| `piledriver` | barbarian | `titan_drop` |
| `poison_cloud` | ranger | `hamstring_bolt` |
| `pyre_of_faith` | crusader | `blessed_armor` |
| `rain_of_hooks` | ranger | `vanishing_assault` |
| `rain_of_light` | cleric | `sanctuary` |
| `rapture` | crusader | `sacred_flames` |
| `raven_scout` | assassin | `shadow_clones` |
| `reapers_waltz` | monk | `crescent_moon_flash` |
| `reaping_season` | monk | `black_moon` |
| `revelation` | scholar | `last_rites` |
| `sacred_brand` | crusader | `burning_ground` |
| `salamander` | wizard | `chain_lightning` |
| `sanctified_ground` | cleric | `consecrate` |
| `sanctum_circle` | scholar | `last_rites` |
| `sea_of_flames` | wizard | `blizzard` |
| `second_life` | cleric | `sanctuary` |
| `seraph_guard` | cleric | `sacred_heart` |
| `shatter_the_wicked` | crusader | `hammer_of_faith` |
| `soul_lantern` | monk | `harvest_moon` |
| `spell_card` | scholar | `hunting_owl` |
| `spirit_menagerie` | druid | `hurricane` |
| `spirit_menagerie_night` | assassin | `raven_storm` |
| `star_familiars` | wizard | `owl_parliament` |
| `stop_the_clock` | scholar | `bullet_hell` |
| `storm_crow` | wizard | `glacier_spikes` |
| `storm_halo` | wizard | `owl_parliament` |
| `storm_of_leaves` | druid | `grizzly_familiar` |
| `summoning_circle` | wizard | `owl_parliament` |
| `sunlit_page` | scholar | `sacred_seal` |
| `sunrise_wheel` | monk | `heavens_tether` |
| `suplex_quake` | barbarian | `gut_hook` |
| `tempest_of_thorns` | druid | `hurricane` |
| `tempest_step` | ranger | `moment_of_the_hunt` |
| `thousand_cuts` | assassin | `knifepoint_rush` |
| `throat_crusher` | barbarian | `earthrender` |
| `thumbs_down` | gladiator | `arena_champion` |
| `thunder_dome` | wizard | `gravity_well` |
| `titan_swing` | barbarian | `tectonic_slam` |
| `trident_hook` | gladiator | `sand_kick` |
| `unbroken_vow` | crusader | `last_crusade` |
| `venom_trap` | ranger | `hamstring_bolt` |
| `vigil_flame` | cleric | `wings_of_mercy` |
| `vine_whip` | druid | `grizzly_familiar` |
| `volley_of_axes` | gladiator | `javelin_pin` |
| `vow_of_silence` | scholar | `psalm_of_mending` |
| `wildcat` | druid | `wolf_companion` |
| `wire_trap` | assassin | `death_lotus` |
| `wisp_choir` | scholar | `bullet_hell` |
| `worldbreaker_swing` | barbarian | `avalanche_charge` |
| `worldsplitter_flail` | crusader | `hammer_of_faith` |
| `worldtree_spear` | druid | `mauling_frenzy` |
| `wrath_of_the_mountain` | barbarian | `headsman` |


## Skill file audit (2026-12-03)

Ricardo's card after the coherence review: delete the Skill files no class, enemy or boss uses, no rule changes. `tools/skill_audit.py` builds the reference graph (`--list` prints the unused, `--check` exits 1 if any exist, `--dangling` finds paths to missing files; `tests/test_skill_audit.gd` runs both). Roots: the 170 Skill trees, the `to` side of `data/skill_swaps.json`, and every file under `data/` and `scripts/` that names a Skill by `res://` path or quoted id (units, bosses, fighters, presets' equipped Skills, Skill quests, trophy Skills, tutorial, weapons, scripts). Edges: a Skill file's `ext_resource` paths and quoted ids, followed transitively. Not roots (catalogues, pruned instead): `skill_charts`, `skill_pools`, `skill_purposes`, `skill_swaps` (the `from` side), `hit_look_audit`, `sound_map`, `packs`, `training_catalog.tres` (the Training Room picker lists every file), the Skill stage tables in `scripts/game/stages/`, and a preset's `learned_*` lines (only its equipped `specials` and `supers` count).

| | Before | Deleted | After |
|---|---|---|---|
| Skill actions (Specials and Supers with `is_special` or a bar cost) | 419 | 93 | 326 |
| Helpers (follow-ups, pieces) | 68 | 20 | 48 |
| Projectiles | 182 | 39 | 143 |
| Buffs | 115 | 60 | 55 |

About 125 KB of `.tres`; the tables lost about 256 KB (`skill_charts`, `skill_purposes`, `hit_look_audit`, the Skill stage, preset kit and Super modifier tables, `cast_shapes_base`, the rig motions, `effects.tres`, `training_catalog.tres` and the presets' learned lists). Skill icons are drawn per effect shape (`art/icons/skills/<shape>.png`), not per Skill, so no icon went; the sound bank and its recipes were not touched. Saves: a deleted Skill had no owner (none is in a pool, quest or kit), so a saved path to one is dropped on load (`SkillSwaps.is_gone`, `is_retired`: learned, slots, Skill XP and tree points), `tests/test_skill_cut.gd` checks a save with three. `data/skill_swaps.json` is unchanged. The per-class tests of the deleted Skills (`test_cleric`, `test_assassin`, `test_crusader`, `test_druid`, `test_gladiator`, `test_monk`, `test_ranger`, `test_scholar`, `test_combat_sim`, `test_impact_sound`, `test_hit_look`) lost the checks that loaded them; `test_zone_multi_hit` was removed with its only subject. The Skill stage groups in `scripts/game/stages/` still hold look entries for ids that no longer exist (harmless).

Deleted Skill actions: `absolute_zero`, `aegis_of_faith`, `aegis_of_flame`, `arcane_barrage`, `arcane_beam`, `arcane_lance`, `arcane_orb`, `arcane_rune`, `arcane_storm`, `archmage`, `arena_impaler`, `arrow_storm`, `ascending_dragon`, `axe_storm`, `barkskin`, `bear_form`, `berserker_rush`, `binding_litany`, `blightspore`, `bolt_storm`, `briar_ward`, `burning_charge`, `censer_storm`, `cleansing_fire`, `consecrated_ground`, `counter_shot`, `crowds_roar`, `crusade`, `cyclone_slash`, `deadeye`, `disengage`, `divine_intervention`, `divine_verdict`, `eagle_eye`, `execution`, `flagellants_fury`, `forbidden_chapter`, `frost_flurry`, `frozen_waltz`, `gale_arrow`, `hail_of_knives`, `headsmans_cleave`, `heartseeker`, `heartwood_impaler`, `hoarfrost_sigil`, `hundred_hands`, `hurled_hatchet`, `hymn_of_the_faithful`, `inscribed_ward`, `iron_skin`, `mana_surge`, `mending_benediction`, `miracle_of_mending`, `mirror_step`, `ninth_heaven_gale`, `nirvana_rush`, `pillar_of_judgment`, `pinning_shot`, `prismatic_ray`, `ray_of_absolution`, `reapers_tempest`, `rebirth_of_the_grove`, `repulse`, `requiem_of_light`, `retreating_shot`, `sacred_rebuke`, `sacred_rune`, `sanctuary_of_light`, `scripture`, `seraphs_descent`, `shadow_step`, `sigil_of_judgment`, `skyward_dragon`, `spirit_stampede`, `stomp`, `strafing_run`, `strangling_briars`, `sunfall`, `sunfall_palm`, `thorn_lash`, `thousand_knives`, `thousand_verses`, `thunder_god`, `thunder_mantra`, `time_slip`, `triune_pillars`, `twin_fangs`, `vaulting_shot`, `whirlwind`, `winter_moon`, `wrath_of_the_wild`, `zealots_fury`, `zephyr_step`.
