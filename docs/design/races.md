# Races and Unit Types

Races add variety to enemies, missions and dungeons (decided 2026-10-24, from the user's Races definition document). The **humans** are who the player is: the first race, **100% on every stat**, jacks of all trades and the frame of reference for every other race. For now races are **enemy only**: the player is a human. They can be unlocked later.

Built so far (2026-10-24): the race data, the star chart and its budget tracker, the multipliers in the sim, the **Goblins** and the **Skeletons**, the soldier unit types (**Grunt, Champion, Elite**) and a race and unit picker for the Training Room's dummy. Soldiers have their own weapons and armor since 2026-10-25 (see Soldier gear). Race Fighters were built 2026-10-28 (see Race Fighters below). Civilians and the humans' soldier weapons are built since (see line on Civilians below).

## The race star chart

A race is **8 multipliers on a human** of the same level, stats and gear, in percent (`RaceData`, `data/races/`):

| Stat | What it multiplies |
|---|---|
| **Health** | the amount of Health |
| **Mana** | the amount of Mana and its regeneration |
| **Stamina** (called Endurance until 2026-10-27) | the amount of Stamina and its regeneration |
| **Spirit** | the Super gauge's capacity and how fast it fills |
| **Damage** | all damage dealt (attacks, Skills, projectiles) |
| **Speed** | movement speed and action speed, on top of Speed |
| **Size** | the hitbox, the drawn body, and the **reach of attacks and Skills** |
| **Carry Weight** | carry capacity: how heavy an armor the race can carry |

**Size changes reach** (decided 2026-10-24): a weapon attack's reach, an area attack's circle and a hitbox's width scale with the body, so a goblin (80%) reaches 72 px where a human reaches 90, and an Elite human (130%) reaches 117. Humans keep the fixed **90 / 135 / 180 px** rule ([combat.md](combat.md)). Projectiles (their flight, size and where they start) don't scale.

**Speed** is a straight multiplier on movement and action speed that stacks with Speed (0 Speed times 120% would be nothing, so it is read as a multiplier on the total, **Proposed**). A faster action skips startup and recovery frames, a slower one plays them again (the same mechanism as Speed and Slow).

### The budget

The budget is **flexible** (decided 2026-10-24): the stats are not worth the same, so each has a weight in points per percent away from 100%, a race's **net** is the sum, and the net stays within a tolerance of the humans' 0. Every benefit has a con: a race with any stat over 100% needs a stat under 100%. The weights and the tolerance are **Proposed** and live in `data/races/budget.tres` (`RaceBudget`); the tracker is the generated page [race-charts.md](../content/race-charts.md) (`python3 tools/race_chart.py`, `--check` fails on a race out of budget) and `tests/test_races.gd`, which checks every race in `data/races/`.

### Passives

Each race has one **passive**, a unique ability that is flavor and sits **outside** the budget (decided 2026-10-24). The goblins' is **Slippery**: their dash (the dodge) goes 20% farther in the same frames (`RaceData.dodge_distance_percent`). The Skeletons' is **Rattling Bones**, code in the sim (see Skeletons); later passives can be code too.

## Goblins

Faster, smaller and frailer than humans, with more Mana: **Health 90%, Mana 130%, Stamina 100%, Spirit 80%, Damage 90%, Speed 120%, Size 80%, Carry Weight 100%** (**Proposed** numbers, net -20 points, in budget).

### The goblin look

Goblins are drawn on the humans' body, arms and legs (so every armor and weapon fits them) with **green skin**, **brown leather clothes**, and a head of their own: a flat, wide skull with a pointed chin, long pointed ears, a hooked nose, heavy brows, big yellow slit-pupil eyes, a wide mouth with two tusks and a tuft of coarse hair, drawn 20% bigger than a human's head. The head is a low-poly model (`tools/lowpoly/goblin.py`, rendered into `art/human/goblin/` by `python3 tools/gen_lowpoly_art.py goblin`); the colors and the head size are the goblin's `RaceLook` in `art/style/races.tres` (`RaceLooks`, read by `CharacterPainter`). A race with no look is drawn as a human. Helms and hats go over the goblin head, with the ears sticking out. Art only: the sim never reads it. **Proposed** (Claude's design).

![A goblin bare-headed from three sides](../screenshots/races/goblin_head.png)

![Goblins in the Barbarian, Ranger and Wizard armor](../screenshots/races/goblin_armored.png)

## Skeletons

The second enemy race after the goblins (chosen by the user 2026-10-25). Brittle, with little Mana or Spirit, but they never tire, hit hard and carry a lot: **Health 70%, Mana 60%, Stamina 140%, Spirit 60%, Damage 115%, Speed 100%, Size 100%, Carry Weight 130%** (**Proposed** numbers, net -35 points, in budget). Their cons are real for a soldier only in Health (a Grunt has no Mana or Spirit), so the passive does the rest of the work.

**Passive: Rattling Bones** (outside the budget). A defeated skeleton **falls in a pile of bones** (`FighterState.bones_ticks`, `RaceData.revive_ticks` = 300, 5 seconds) and **gets up after 5 seconds** with half its Health (`revive_health_percent` 50, a full Barrier and Stamina), **unless the bones are hit first**:

- Any hit on the pile **breaks the bones for good**: a melee hitbox, an area attack or a projectile that reaches it, from an enemy (a fighter of the pile's own team leaves it alone). There is no defense roll and no damage: the bones just break (`bones_broken`) and the loot drops then, not on the first defeat. A pile has no hitstop, combo or Super gauge for the attacker.
- A pile can't act, can't be pushed and lets fighters walk over it. It is a living monster for a dungeon's rooms (`DungeonRunner`): a room is not cleared until its bones are broken or risen and beaten again.
- The Training Room's dummy refills when defeated as always, but a skeleton leaves its bones first, and a refilled one stands up whole when they are broken.
- The view draws a pile of bones (`pile`, a skull and crossbones) with a ring over it that fills as the 5 seconds run out, and the pile trembles in its last second. Sounds: the death clatter, `bones_rise` and `bones_broken` (see [audio.md](audio.md)).

**Look** (`tools/lowpoly/skeleton.py`, rendered into `art/human/skeleton/` by `python3 tools/gen_lowpoly_art.py skeleton`): a skull with deep sockets lit cold blue and a row of teeth, a spine and ribcage with a dark hollow behind the ribs, collar bones, thin arm and leg bones with knobbed joints and a ragged cloth at the waist and over the hips. It is a body of its own (`RaceLook.own_body`) with the humans' sizes and places, so every armor and weapon still fits; bone is tinted from the race look (ivory) and rags (grey). Art only. **Proposed** (Claude's design).

![A bare skeleton Grunt, Champion and Elite, from the front and the side](../screenshots/races/skeleton_look.png)

![A skeleton's pile of bones, with its ring filling, then it gets up](../screenshots/races/skeleton_bones.png)

**Soldier weapons** (**Proposed**, the goblins' frame data under new names and looks, soldiers only, out of the training catalog): Grunt **Rusted Sword** (one hand, the Goblin Cleaver's moves) or **Bone Bow** (two hands, Ranged, the Scrap Bow's slow weak arrows); Champion **Grave Blade** (the Notched Cleaver's); Elite **Bone Halberd** (two hands, the Warcleaver's). Armor follows the rank, like everyone's.

![Humans, goblins and skeletons, Grunt, Champion and Elite, in their soldier gear](../screenshots/races/lineup_skeletons.png)

## Orcs, Trolls, Demons and Dragonkin (built 2026-10-27, numbers Proposed)
The four races of the dungeons from level 11 to 30, each with a passive built from small generic race fields (`RaceData.rage_damage_percent` / `rage_below_health_percent`, `regen_percent_per_second`, `touch_status`, `damage_taken_percent`), kept in budget by `RaceBudget`; weapons in `data/weapons/` (`orc_*`, `troll_*`, `demon_*`, `drake_*`), heads in `tools/lowpoly/race_heads.py`, written by `tools/gen_new_races.py`.
- **Orc**, passive **Bloodrage**: under half Health, deals 25% more damage.
- **Troll**, passive **Regeneration**: regains 1% of its Health every second.
- **Demon**, passive **Searing Touch**: its hits set the target on fire (unless the attack has a status or the target already has one).
- **Dragonkin**, passive **Dragon Scales**: takes 10% less damage from every hit.

### Bodies and soldier armor (built 2026-10-27)
Every new race, and the goblins, has a body of its own (`tools/lowpoly/race_bodies.py`, `RaceLook.own_body`, art in `art/human/<race>/`): the humans' sizes and places, so every armor piece fits, with the race's build. **Goblin**: wiry in a patched vest, big clawed feet. **Orc**: a barrel chest in a studded harness, knuckle spikes, fur boots. **Troll**: a great belly, warts and moss, bare knobbly feet. **Demon**: a lean ridged torso, shoulder spikes, a spiked tail, hooves. **Dragonkin**: rows of scales, a pale belly, a ridge of fins, a thick tail, claws.
Orcs, trolls, demons and dragonkin also have **soldier armor of their own**: 4 pieces for each of the Grunt, Champion and Elite (48, `tools/lowpoly/race_soldier_armor.py`, data `data/armor/soldier/races/`, `tools/gen_race_soldier_gear.py`, `RaceData.soldier_armor`, `ArmorData.soldier_unit`), as tough as the shared pieces. A boss keeps its own armor. Goblins and skeletons got pieces of their own too (2026-10-28, 24 more; humans keep the shared ones).

## Unit types

Each race can have 4 categories of units (`UnitData`, `data/units/`). A unit's modifiers are **inside the race** and **stack** with it: an Elite human is 130% of a human's size, an Elite goblin 130% of a goblin's.

**Soldiers** are the basic units, the brunt of an army (the mobs of Diablo). They have **no Mana and no Spirit gauge**, so no Skills and no Super gauge, and they fight with weapon attacks (and wear armor like anyone). Armor still counts; "can't defend" means they **can't block or parry**.

| Unit | Size | Speed | Health | Poise breaks on | Attacks | Defense |
|---|---|---|---|---|---|---|
| **Grunt** | 85% | 80% (still the quickest of the three, so it stays the one that closes in) | 50% | any attack (staggered by all) | lights only, no gatling | can't block, can't dodge |
| **Champion** | 115% | 75% | 150% | mediums and up | light, medium, heavy, with gatlings | dodges, can't block |
| **Elite** | 130% | 70% (slowest) | 300% (a big Health pool) | heavies and up | all attacks | blocks and dodges |

**Easier soldier packs** (Ricardo: "Mobs are way too hard, they attack too often ... way too fast to move", 2026-10-25, numbers **Proposed**): unit speeds 110 / 100 / 80 became 80 / 75 / 70 (movement and action speed, so the telegraphs are longer too: a goblin Grunt runs at about 115 px/s, a bit under the player's 150). Soldiers have their own AI profiles (`data/ai/soldier_grunt.tres`, `soldier_champion.tres`, `soldier_elite.tres`): the wait between attacks grew from 40 to 90 ticks to 110-200 (Grunt), 90-160 (Champion) and 60-110 (Elite), gatlings from 50% to 20 / 30 / 40%, reaction frames 8 to 12 / 10 / 8, dash-ins 25% to 0 / 10 / 25%, and `max_attackers = 2`: at most two soldiers of a pack attack the same target at once (counted from the sim's state, nothing to roll back), the others hold 150 px away and circle until a slot is free. Rooms hold fewer soldiers (combat 3-5 to 2-4, ambush 4-6 to 3-5). The Brigand profile, Fighters and bosses are unchanged.

**Second pass, same day** (Ricardo: "add more cooldown to the mobs ... attacks from soldiers need to be way more telegraphed"): the wait between attacks grew to 150-260 ticks (Grunt), 130-220 (Champion) and 90-150 (Elite); **shortened 2026-11-07** (Ricardo, after the faster swings) to 90-160, 75-135 and 50-90 (archers keep their 5 s shot cooldown); a new `UnitData.attack_speed_percent` (Grunt 45%, Champion 50%, Elite 65%, others 100%) plays attack startup and recovery frames again on top of the speed, so a Grunt's swing winds up about 2 to 3 times longer; **eased 2026-11-07** (Ricardo: "this is way too slow") to Grunt 70%, Champion 75%, Elite 85%, so a troll Grunt's light winds up 15 frames instead of 29 and a troll Champion's heavy 39 instead of 71; and the view draws the zone a soldier's attack will hit while it winds up (the boss telegraph, now for every soldier attack: `ArenaView._draw_telegraph`).

The Grunt, Champion and size numbers come from the document; the Health numbers, the Elite's poise and the Elite's defenses are **Proposed** (the document doesn't say). Damage is 100% for all three (the knob is there, `UnitData.damage_percent`). The poise levels reuse the fighter rank (`FighterStats.Rank`: Normal, Champion, Elite), so statuses also wear off faster on tougher units.

How a unit is held back: `UnitData` flags (`allow_medium`, `allow_heavy`, `can_block`, `can_dodge`, `uses_skills`, `has_mana`, `has_super_gauge`) are read by the sim, whatever the loadout: a Grunt with a spear and shield still only has the light, and the AI never presses what a unit can't do. Data in `data/units/`.

**Fighters** are the same as players: they have stats, Skills and the archetypes of their race, are named and show their resources. The unit is `data/units/fighter.tres` (everything on at 100%); the **named Fighters** of each race are built, see Race Fighters below.

**Civilians**: each land's own race works its camps (`WorldRegion.civilian_figure`, work gear by job, 2026-11-07 to 11-08), and **the Kingdom's folk** keep every land's outpost with the Quartermaster (built 2026-11-12, view only): a farrier at his anvil, a healer at a cot and a farmer at a hay bale, in outfits of their own (`tools/lowpoly/npc_armor.py` `farrier`, `healer`, `farmer`, legs borrowed from the courtyard NPCs to save art budget; tools `farrier_hammer`, `healer_censer`, `farmer_pitchfork`; `WorldAlive.FOLK`, cast ids `folk_*`); they never flee and glance at the player. The humans' soldier weapons (levy sword, sergeant blade, halberd, longbow) came with Battles (#953). **Bosses** are a class of their own with their own sizes, abilities and definition; each is built on its own. The Crypt's three goblin bosses are built (2026-10-25), see [bosses.md](bosses.md); the goblin god, a huge goblin with floor-wide area attacks and rocks to hide behind, is an idea for later.

### Race Fighters (decided and built 2026-10-28, numbers Proposed)

A Fighter may wear a dye color of its own (`armor_dye_color`, the creator's Custom color, 2026-11-12) in place of a named dye: Mizzle's fuse orange, Mammon's ledger gold, Ilvane's frost blue (`LOOKS[...]['dye_color']` in `tools/gen_race_fighters.py`).

Ricardo: "A fighter unit is an AI fighter from that race. You can create 4 of them per race with the archetypes and skills you see more fit for that race. Also, since monsters levels change you should do a level and item progression for them. This way each time the player's see the fighters they are also evolving as the player does. Give them names and a bit of character as well."

**What a Fighter is.** A named AI fighter of a race (unit type Fighter, 100% of its race) built **like a player**: an archetype (its stat, its weapon family, its Skill pool, its armor), the stat points a player of its level has (6 a level, split by `stat_weights`; heavy armor is held to what its Carry Weight can carry), real gear with gems and an Upgrade level, 2 Specials, a Super and an Ultimate with their Skill upgrades baked in. It has a **name**, an **epithet** and a **bio** (a few lines of character; they are also in the Glossary). It uses the Brigand's AI and the normal sim rules: nothing special in the sim, so Versus-style symmetry and rollback are unchanged. `FighterStats.race_fighter` is its id and `title()` shows its name.

**24 Fighters, 4 a race, 4 different archetypes in a race** (all 10 archetypes are used; `tools/gen_race_fighters.py` writes `data/race_fighters/<race>/<id>.tres` and `rules.tres`):

| Race | Fighters (archetype) |
|---|---|
| Goblins | Nix Knifewhisper, the Ratcatcher (Assassin) · Brindle Longshot, Eyes-of-the-Marsh (Ranger) · Mizzle Sparkfinger, the Fuse-Witch (Wizard) · Grubnok Pitbrawler, Ten-Teeth (Gladiator) |
| Skeletons | Sir Vael Hollowheart, the Oathless (Crusader) · Sister Mourn, Bride of Bells (Cleric) · Archivist Ossian, the Last Reader (Scholar) · Wen Dusthand, Silent Reaper (Monk) |
| Orcs | Rukka Skullsplitter, Blood-Drum (Barbarian) · Dagmar Redsand, the Pit Champion (Gladiator) · Gorlag Barkspeaker, Shaman of the Three Fires (Druid) · Taz Ironfist, Fist of the Horde (Monk) |
| Trolls | Boulderhand Tuk, the Mountain's Son (Barbarian) · Mossmother Gurl, Hag of the Bog (Druid) · Old Knobb, the Riddler (Scholar) · Brom Ridgehunter, the Cave-Stalker (Ranger) |
| Demons | Zel'thara Cindermind, Mistress of the Pyre (Wizard) · Vex Silkblade, the Pact-Breaker (Assassin) · Karzul Oathbreaker, the Hellbound Knight (Crusader) · Mammon Ledgerhorn, the Collector of Debts (Scholar) |
| Dragonkin | Syrah Windtalon, Skyshot (Ranger) · Drakkon Scalewarden, Wyrm-Shield (Barbarian) · Sunjael Dawnscale, the Flame-Priest (Cleric) · Ilvane Frostbrand, the Winter Wyrmling (Wizard) |

**Where they appear.** The Fighter that ends a dungeon's **second floor** (dungeon level 3) is one of its race's four, **drawn from the dungeon's seed** (`DungeonGenerator._spawn` gives the spawn a `fighter` id from a random stream of its own, so nothing else on the map moves; a co-op party and the server see the same one). Floor 1 ends with an Elite and floor 3 with the boss, so those have none. The wave **Arena** takes its Fighters (round 2's hard wave, round 3's waves) from the chosen race's four **in turn**. The Training Room dummy has a **Dummy Fighter** pick (Plain, or the race's 1st to 4th).

**Rewards** (decided 2026-10-28, numbers Proposed). Ricardo: Fighters are the hardest enemies besides bosses, so meeting one should be rewarding; he was not sure about dropping a piece of their own gear, because that makes drops very archetype based. So a Fighter drops **nothing of its own kit**. It pays: **150% of the Fighter rank's XP** (90 per enemy level, `XpConfig.race_fighter_percent`), **3 gold coins** worth 3 gold per level each and **2 potions** besides the potion its unit type drops (`LootConfig.fighter_*`, set by `DungeonRunner.named_fighter_stats`, so the dungeon floor and the Arena both pay), and, for the floor it guards, **+1 gear, +1 jewel and +1 gem roll in every player's end chest** (`ChestConfig.fighter_*`, `ChestRoller.roll`'s `fighters_beaten`, drawn from the normal tables so the tiers and rarities follow the dungeon level; `DungeonTheme.fighters_guarding`). The Arena adds the same rolls to its walk-out chest for each Fighter beaten (at most `fighter_rolls_max`, 4). XP, coins and potions grow with the monster level; the chest rolls do not (the dungeon level moves their odds).

**Progression** (`RaceFighterRules`, `data/race_fighters/rules.tres`; the monster level the dungeon or the Arena round sets, so a Fighter is as strong as the party it meets, and the same four Fighters are met again and again, each time more evolved). A Fighter at level L has:
- **Stat points** 6 × L, as a player.
- **Gear tier** 1 to 4 from level 1 / 5 / 10 / 15 (where a player's points reach each tier's requirement: 30 points at level 5, 60 at 10, 90 at 15), its weapon family and off hand (or two hands) and the whole armor set of the tier.
- **Rarity** Normal, Uncommon from level 8, Rare from level 16 (1, 2, 3 gem slots), each slot a gem of the Fighter's picks (`weapon_attributes` in the weapon, `armor_attributes` in every armor piece), **small, medium from level 10, large from level 20**.
- **Upgrade level** +0 until level 5, then up to **+12 at level 30**.
- **Skills**: it learns the Specials in its list at levels 1, 1, 8, 14, 20, 26, the Supers at 1, 12, 24 and the Ultimates at 1, 20, and fights with the **newest** 2 Specials, Super and Ultimate (its early Skills are weaker, the late ones are the capstones).
- **Skill upgrades**: tier I from level 10, tier II from 18, the Mutation from 26, down its own path (`upgrade_path`, "a1m", "b2n"...), on every equipped Skill, baked into a copy of the Skill like a player's (`SkillUpgrades.bake_kit`), so Resonance counts too.

The builder is `RaceFighters.build` (`scripts/sim/race_fighters.gd`); `DungeonRunner.named_fighter_stats` puts a Fighter on the monsters' team. A level 1 Fighter equals a new character; a level 30 one equals a fully geared level 30 character in a (weaker than the best) Rare +12 tier 4 kit. Rarity stops at Rare (no Legendary exists).

**Looks** (built 2026-10-28, Claude's designs, **Proposed**). Each Fighter is drawn on its race's body with a face of its own: `RaceFighterData.face` and `hair` are its place (1 to 4) in the race's roster, so the art is `art/human/<race>/head_<n>_<dir>.png` (the race's head with something on it) and `hair_<n>_<dir>.png` (a hair piece of its own, or none), made by `tools/lowpoly/fighter_looks.py` (`python3 tools/gen_lowpoly_art.py fighters`; the plain `head_0` / `hair_0` stay for soldiers). The same data holds the skin, eye, hair, clothes and mark (war paint) colors that replace the race's (alpha 0 keeps it), an `armor_dye` and an `intro` line. `CharacterPainter` reads them through `FighterStats.race_fighter`, so nothing is sent online and the sim never sees them. When the floor's Fighter wakes, its name card ("Name, epithet: line") shows in the message line (`fighter_wakes` event, `RaceFighters.name_card`), and the Gatekeeper's Fighter floor lists the race's four by first name. Look at them with `art_shots.gd fighters races=goblin,orc level=30`. Tests: `test_race_fighters.gd` (`_test_looks`).

Tests: `tests/test_race_fighters.gd`.

### Soldier levels

Soldiers have no stat points and no Skills, so their level scales them **on a straight line** (decided 2026-10-25, the user: "for the soldiers, probably is better that we have linear scaling with the level of them", then "Lets start with the 5%, we can change it later"): **Health** grows by `health_per_level` (22) per level past 1, as for everyone, and **damage** by **+5% of the base per level past 1** (`StatRules.soldier_damage_per_level_percent`), so a level 11 soldier deals 150% and a level 30 one 245%. Armor stays flat. Only soldiers get the damage line (`StatRules.soldier_level_damage_percent`): Fighters and unit-less fighters scale with their stats and the diminishing-returns curve. The Training Room's **Dummy level** picks the dummy's level (1 to 30). **Proposed** (the 5% is a starting point to tweak; Health's line is untouched). In a dungeon, a soldier's level comes from the **monster level set when the dungeon starts, which defaults to the average of the players' levels** (decided 2026-10-25, see [dungeons.md](dungeons.md)).

### Soldier gear

Soldiers have **weapons and armor of their own** (decided 2026-10-25, the user: "have a set of dedicated weapons and armors for the soldiers so they are easy to identify. Fighters will use our weapons and armor"), so a mob reads at a glance. There is no new weapon type: a soldier weapon is an ordinary `WeaponData` (3 attacks and a defense, a Melee or Ranged type, a base damage), so the sim, the AI and the weapon rules treat it like anyone's. What makes it soldier gear is a tag: `WeaponData.soldier_unit` names the unit type that carries it (`&"grunt"`, `&"champion"`, `&"elite"`; empty for a normal weapon) and `ArmorData.soldier_gear` marks armor. Soldier gear stays **out of the training catalog**, so the gear chest, Presets and level-up pools never offer it (a test checks it); drop the tag and list it in the catalog to let players have it later. **Fighters** wear and carry normal gear.

- **Weapons follow the race and the rank.** A race lists its soldiers' weapons (`RaceData.soldier_weapons`); the unit type picks from them. Goblins (**Proposed** numbers, frames in `data/weapons/`):

| Unit | Weapon | Hands | Type | Notes |
|---|---|---|---|---|
| Grunt | **Goblin Cleaver** | one | Melee | the Club's reach, a sharper chop (light 8 / 3 / 12) |
| Grunt | **Scrap Bow** | two | Ranged | slow, weak arrows: the light is 10 / 2 / 16 for 50%, the arrow flies at 420 (a Hunting Bow's flies at 600) |
| Champion | **Notched Cleaver** | one | Melee | the same chops from a bigger blade (base damage 14) |
| Elite | **Warcleaver** | two | Melee | the War Hammer's shape (base damage 16) |

  A Grunt only ever uses its light, so its weapons mostly need one good light; the Champion's and Elite's need a full set. The **Scrap Bow** is why a pack of Grunt archers stays fair: the light's startup is the longest a light may be (10), its arrow is slow enough to see and sidestep, its recovery is long, and it hits weakly. **Archers are back since 2026-11-06 (see Archers below); they were off in dungeons from 2026-10-25** (Ricardo: they were a problem): `WeaponData.spawns_in_dungeons` is false on the Scrap Bow and the Bone Bow, and the dungeon runner picks soldier weapons with `equipped_as_soldier(variant, true)`, which skips them; the Training Room dummy can still carry them. When they return, the mob spawner should keep archers to about one in three or four of a pack, and enemy arrows fly through the soldiers on their team (decided 2026-10-25, built: a projectile only hits fighters that are `CombatSim.hostile` to its shooter, so a pack of one `FighterStats.team` never shoots itself and archers behind melee soldiers stay a threat; fighters with team 0 are everyone's enemy, so there an arrow stops at the first body; `test_dungeon_run`).
- **Armor follows the rank**, whatever the race (`UnitData.helm`, `gloves`, `chest`, `pants`), untyped, so the rank shows at a glance and a human Grunt and a goblin Grunt share the outfit: the **Grunt** wears rags (a rag cap, a patched vest, cloth wraps, ragged trousers: defense 5 in all, weight 5), the **Champion** scrap iron (a riveted half helm, scrap mail with one huge pauldron and a bandolier, bracers, greaves: defense 11, weight 14), the **Elite** black war plate (a closed spiked war helm with bone tusks, layered plate with spiked pauldrons and a red cape, spiked gauntlets and greaves: defense 18, weight 23). The defense is a small first pass: it takes about 9%, 18% and 26% off hits (the defense scale is 50).
- **Art** is the same low-poly pipeline as the heroes' gear (`tools/lowpoly/armor.py` sets `grunt`, `champion`, `elite`; `tools/lowpoly/weapons.py`), on the same sprite contract, so it draws on any race's body. Soldier armor is never dyed.

### Archers (built 2026-11-06, numbers Proposed)

Every race has one Grunt archer, built from the Scrap Bow's moves (`tools/gen_race_archers.py`, models in `tools/lowpoly/weapons.py`): goblins **Scrap Bow**, skeletons **Bone Bow**, orcs **Orc Hornbow** (horn and hide, a bit harder and slower), trolls **Troll Stakebow** (a bent sapling, the slowest and hardest arrow), demons **Hellbow** (black horn, a quick weak arrow) and dragonkin **Drake Recurve** (drake bone, the fastest arrow). Two rules (Ricardo, 2026-11-06):

- **At most one archer to a pack.** A dungeon room with 3 soldiers or more gives its last Grunt the race's bow (`spawn.archer`, `DungeonGenerator._assign_archers`, read by `DungeonRunner.monster_stats`); the Open World's camps and patrols have one archer each by their own rule (`WorldGenerator.ARCHERS_PER_PACK`), which now picks the goblins' bow like any race's. No random numbers, so maps keep their layout. Hordes (Survivor mode), patrols and bosses' soldiers have none.
- **At least 5 seconds between two shots** (`WeaponData.archer`, `shot_cooldown_ticks` 300, `EnemyAi._start_attack`), and an archer keeps 260 px from its target while the bow reloads (`EnemyAi.ARCHER_SPACING`). `tests/test_race_archers.gd`.

`FighterStats.equipped_as_soldier(variant)` gives a copy wearing a soldier's gear: the unit type's armor and the `variant`th weapon of the race for the unit type in both hands (a Grunt's cleaver, then its bow). A fighter with no unit, a unit with no armor set (Fighter) or a race with no soldier weapon (the humans, for now) keeps that part as it is. The Training Room dummy uses it, so a Goblin Grunt wears rags and carries a cleaver.

![A goblin Grunt with a cleaver and with a bow, a Champion and an Elite, from five sides](../screenshots/races/soldier_gear.png)

## A mark of each god on its race's soldiers (built 2026-11-12, Ricardo)

Ricardo, 2026-11-12: "Please add the element of all the gods a bit into each race. we will have more gods in the future but let's start with these." Each race worships its god and copies it. Every soldier rank of every race wears one small mark of its god, modelled into its existing armor pieces (view only: no new pieces, data, saves or sim change; `echo_extra` in `tools/lowpoly/race_soldier_armor.py`, art by `gen_lowpoly_art.py`, icons by `gen_item_icons.py`). Strength rises with the rank: a Grunt has it painted, a Champion a made piece in its armor's own tones, an Elite the clearest one in the god's color.

| Race (god) | Where | Grunt | Champion | Elite |
|---|---|---|---|---|
| Goblins (Skrabba's gold hand) | belt | whitewash hand print | riveted scrap-iron hand | gold hand |
| Skeletons (Morwen's Hollow clock) | helm | dial painted on the brow | bone arc of the ring beside the head | broken arc in two pieces, ice-blue hour ticks |
| Orcs (Gor'Thak, the Horned Maw) | helm and belt | painted maw on the belt | short iron horns | bone horns, blood-red maw belt plate |
| Trolls (Ulgrim, the capped Cave Toad) | helm and back | pale painted spots | small brown cap with bone spots | indigo cap, cyan crystal on the back |
| Demons (Zul'Vahar's upright eye) | brow and chest | painted on the brow | bone-lidded eye on the brow | the eye on the chest |
| Dragonkin (Aurelion's sun) | back of the cap or back | painted on the cap's back | iron and bone sun on the back | gold sun on the back |

**Beyond the soldiers (built 2026-11-12, Ricardo "Do the to do stuff please", view only, spec `god-echoes.md` step 2).** The same motifs show in three more places. **Camp civilians** of every land: crowd variants 0, 3 and 4 (about half) wear a painted token of the god at the belt (`tools/lowpoly/god_tokens.py`, `art/armor/echo_<race>_paint`, `"echo"` in `data/kingdom/npc_cast.json`, `NpcFigures.VARIANTS` `devout`, the painter's `echo` field); the Ember Marches had goblin civilians by mistake and now has demon ones (`demon`, `demon_kid`). **Shrines**: one low-poly shrine per land (`tools/lowpoly/god_shrines.py`, `python3 tools/gen_terrain_art.py shrines`, `art/terrain/prop_shrine_<race>.png`, drawn by `WorldPainter._draw_shrine` with a cast shadow) in each region's `decor` table against two camp purposes, so two a map; not solid; every shrine carries a small light (gold for the goblin hand, a low ember for the orc skull, cyan for the troll crystal, sun gold for the dragonkin disc, candles and the demons' eye as before, off with Reduced effects). **Wayside shrines (2026-11-12, step 3):** besides the camps', each map has one at the outpost (south west of the square, inside its carts) and two by the roads between camps, made in view code from the map seed with a generator of its own (`WorldPainter.wayside_shrines`; the sim's stream and `map.decor` are untouched), clear of water, mud, obstacles, camps, boss yards and the roads themselves; shots `tools/world_shots.gd -- wayside0 | wayside1`. Goblins: a gold hand on a scrap pole; skeletons: a broken clock arc with candles; orcs: a horned bull skull on a post over teeth; trolls: a cairn under a mushroom cap with a crystal; demons: an eye stele; dragonkin: a sun disc on a perch. **Race Fighters**: each of the 24 wears a small charm of its race's god at the belt (`CharacterPainter._echo_of`, `ECHO_CHARMS`, art `echo_<race>_charm`), drawn when its `race_fighter` is set; players never wear one. Check: `tests/test_race_fighters.gd` (`_test_god_echoes`). The rule for future gods extends to all of it: a new god also brings its civilians' token, its shrine and its Race Fighters' charm.

**The rule for future gods:** when a god is added or redesigned, its race's soldiers get its echo in the same pass: one motif taken from the god's one bold shape, made in the race's crude materials (paint, bone, scrap), three strengths by rank. Rank and race read first, the echo is the second look. Marks go on the helm, belt or back because the guard pose's arms cover the chest; both gloves share art, so there is no single-glove mark; never make a soldier look like a boss (no back item as big as a god's, no glow or gold on Grunts). Not built: echoes for camp civilians, shrines of the god in its land's camps and Race Fighters (docs/todo.md). Sheet: project files `art-revamp/review-characters-2026-11-10/god_echoes_final.png`.

## In the game

![The player (Barbarian), then a Human Grunt, Champion and Elite, then a Goblin Grunt, Champion and Elite](../screenshots/races/lineup.png)

In the **Training Room** menu's Training tab, **Dummy race** (Human, Goblin) and **Dummy unit** (Fighter, Grunt, Champion, Elite) change the dummy, whatever its type (Standing, every 2 seconds, or the Brigand's full AI). The dummy is drawn at its size, its bar shows "Goblin Grunt" and its poise, and the Super gauge shows only on units that have one. **Dummy weapon** hands the dummy any soldier weapon (the default is its unit's own: the Goblin Grunt's cleaver, then pick the Scrap Bow to fight an archer). **Dummy rank** still works for a dummy with no unit.

In the sim a fighter's `FighterStats.race` and `unit` hold them (empty is a human Fighter); the totals come out of `FighterStats` (`size_percent()`, `damage_percent()`, `speed_percent()`...), `StatRules` (Health, Mana, Stamina, carry capacity) and `CombatSim` (damage, speed, Super gauge, reach and hitboxes).

## Voices

Each race has a cry for Super and Ultimate hits and a death cry (`pain_<race>`, `death_<race>`, see [audio.md](audio.md)): humans grunt low and breathy, goblins screech high with a fast wobble; a bigger body (Champion, Elite) plays its voice lower. Skeletons have no voice: a dry clatter of bones and a hollow moan. A new race needs its voice in `tools/audio/sfx_lib.py` and in `voiced_races` (`data/audio/sound_map.tres`); `tests/test_sound.gd` fails until it has one.
