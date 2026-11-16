# Skill stages: the inventory

Every Super and Special a player can carry, with what draws it today and its stage (stage every Skill,
2026-11-12, project files `specs/skill-stages-all.md`; the stages are in `scripts/game/stages/`, guide
`scripts/game/stages/README.md`). Written by `godot --headless --path . --script res://tools/stage_inventory.gd`
(also `data/skill_stages_inventory.json`); do not edit by hand, rerun it after adding a stage.

- **Archetype**: `SkillShapes.archetype_of` (the Skill's stat requirements); none is *neutral* (Neutral body
  Skills) or *trophy* (race, boss and deed trophies). A Skill several archetypes carry is listed once.
- **Rung**: `ImpactWeight.rung` (3 Special, 4 Super, 5 big Super of 2 or 3 bars). **Bars**: Super gauge bars.
- **Drawn today**: what shows it besides the shared cast mark (`SkillStaging.look_kind`). **Stage**: its look
  in `SuperStages` (none yet for most).
- Follow-ups (the actions a Skill chains into) are listed under their parent, indented.

| Group | Supers | staged | Specials | staged |
|---|---|---|---|---|
| might | 44 | 44 | 59 | 59 |
| arcane | 47 | 47 | 61 | 61 |
| hunt | 47 | 47 | 63 | 63 |
| faith | 46 | 46 | 62 | 62 |
| wild | 59 | 59 | 84 | 84 |
| **all** | **243** | | **329** | |

Follow-ups: 83.

## Might: Barbarian and Gladiator (`stages/group_might.gd`)

### Supers

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Cataclysm (`cataclysm`) | barbarian | blunt | 5 | 2 | area (quake) | might_maelstrom | Unleashes a sustained storm of destruction around you that drags enemies in, hits them repeatedly and leaves them staggered. Invulnerable throughout. |
| Feral Rampage (`feral_rampage`) | barbarian | nature | 5 | 2 | strike shape (rush) | might_charge | Becomes the beast: a long rampage of claws and blows, then a crushing leap. |
| &nbsp;&nbsp;then Feral Rampage Leap (`feral_rampage_leap`) |  | nature | 5 |  | area (quake) | might_charge | Hits everything around you and leaves the target Staggered. |
| Godhand Strike (`godhand_strike`) | barbarian | blunt | 5 | 2 | area (quake) | might_godhand | Stops time with a war cry and lands one fist of a god: everything in front is crushed and thrown off the screen. |
| Hundred-Ton Hold (`hundred_ton_hold`) | barbarian | blunt | 5 | 2 | strike shape (slam) | might_grapple | Grabs the enemy and does it all: a knee, a body slam and a giant swing that hurls them into the crowd. |
| &nbsp;&nbsp;then Hundred-Ton Slam (`hundred_ton_hold_slam`) |  | blunt | 5 |  | area (quake) | might_grapple | Hits everything around you. |
| &nbsp;&nbsp;then Hundred-Ton Throw (`hundred_ton_hold_slam_throw`) |  | blunt | 5 |  | area (spin) | might_grapple | Hits everything around you and leaves the target Staggered. |
| Jotun Wrath (`jotun_wrath`) | barbarian | blunt | 5 | 3 | area (shockwave) | might_mantle | You grow into a frost giant's fury: your Combo swings a greatmaul's chain and your Unique is Worldbreaker Swing, for Stamina. |
| March of the Righteous (`march_of_the_righteous`) | barbarian | fire | 5 | 2 | strike shape (rush) | might_march | An unstoppable march: crushing everything in your path and leaving it burning behind. |
| &nbsp;&nbsp;then March of the Righteous End (`march_of_the_righteous_end`) |  | fire | 5 |  | area (quake) | might_march | Hits everything around you and leaves the target Staggered. |
| Rage Grab (`rage_grab`) | barbarian | blunt | 5 | 2 | strike shape (rush) | might_grapple | Charges forward and grabs the first enemy it reaches for a brutal, bleeding hit, then Enrages you: refilled Stamina and Mana, extra poise and much cheaper costs for a long while. |
| Titan of the Arena (`titan_of_the_arena`) | barbarian | slash | 5 | 2 | area (spin) | might_spin | Becomes a titan: a long rampage of spins across the sand, then a quake. |
| &nbsp;&nbsp;then Titan Quake (`titan_of_the_arena_quake`) |  | slash | 5 |  | area (quake) | might_spin | Hits everything around you and leaves the target Staggered. |
| Titan's Wrath (`titans_wrath`) | barbarian | blunt | 5 | 2 | area (quake) | might_crater | Slams the ground in a huge area, dragging foes in for massive damage and bleeding, then grants Titan: refilled Stamina, much more poise, cheaper costs and faster movement. |
| Wrath of the Mountain (`wrath_of_the_mountain`) | barbarian | blunt | 5 | 2 | strike shape (rush) | might_march | Charges across the whole arena, leaving a canyon of shattered rock, then erupts in a quake. |
| &nbsp;&nbsp;then Wrath of the Mountain Eruption (`wrath_of_the_mountain_eruption`) |  | blunt | 5 |  | area (quake) | might_march | Hits everything around you and leaves the target Staggered. |
| Arena Quake (`arena_quake`) | barbarian | blunt | 4 | 1 | area (quake) | might_crater | Slams the halberd into the sand: a quake throws everyone around you away. |
| Avalanche (`avalanche`) | barbarian | blunt | 4 | 1 | projectile (boulder) | might_rockfall | Sends a rolling wave of rocks forward that hits several times and makes the target bleed. Invulnerable at the start. |
| Avalanche Spear (`avalanche_spear`) | barbarian | pierce | 4 | 1 | strike shape (rush) | might_lance | A dash with the spear lowered that skewers everything, then a quake at the end. |
| &nbsp;&nbsp;then Avalanche Spear Quake (`avalanche_spear_quake`) |  | pierce | 4 |  | area (quake) | might_lance | Hits everything around you and leaves the target Staggered. |
| Berserker Rush (`berserker_rush`) | barbarian | blunt | 4 | 1 | strike shape (rush) | might_charge | Charges a long way forward, hitting many times and causing bleeding; landing it briefly boosts your poise and speed. |
| Bloodstorm (`bloodstorm`) | barbarian | slash | 4 | 1 | area (vortex) | might_maelstrom | A frenzy of spinning slashes that drags enemies in and leaves them bleeding. |
| Bone Crusher (`bone_crusher`) | barbarian | blunt | 4 | 1 | strike shape (slam) | might_flurry | A three-swing combo of a heavy strike, a backswing and a finisher that knocks the target far back and makes them bleed. |
| &nbsp;&nbsp;then Bone Crusher Backswing (`bone_crusher_second`) |  | blunt | 4 |  | strike shape (slam) | might_flurry | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Bone Crusher Finisher (`bone_crusher_finisher`) |  | blunt | 4 |  | strike shape (slam) | might_flurry | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Earthquake Rampage (`earthquake_rampage`) | barbarian | blunt | 4 | 1 | area (quake) | might_march | Pounds the floor again and again as you walk forward, each stomp a quake around you. |
| Earthshaper (`earthshaper`) | barbarian | nature | 4 | 1 | projectile (fissure) | might_fissure | Smashes the floor: three stone spikes race out ahead and launch whatever they hit. |
| Earthsplitter (`earthsplitter`) | barbarian | blunt | 4 | 1 | projectile (fissure) | might_fissure | Smashes the ground to send a multi-hit quake wave forward that makes the target bleed; landing it boosts your poise and speed briefly. |
| Final Atomic Drop (`final_atomic_drop`) | barbarian | blunt | 4 | 1 | strike shape (slam) | might_grapple | Grabs the enemy, carries them up into the sky and drives them into the floor with a blast that hits all around. |
| &nbsp;&nbsp;then Final Atomic Drop Impact (`final_atomic_drop_drop`) |  | blunt | 4 |  | area (quake) | might_grapple | Hits everything around you and leaves the target Staggered. |
| Giant Swing (`titan_swing`) | barbarian | blunt | 4 | 1 | strike shape (slam) | might_grapple | Grabs the enemy by the legs and spins, hammering everyone near with them, then lets go across the arena. |
| &nbsp;&nbsp;then Giant Swing Spin (`titan_swing_spin`) |  | blunt | 4 |  | area (spin) | might_grapple | Hits everything around you. |
| Glory Charge (`glory_charge`) | barbarian | blunt | 4 | 1 | melee shape (crash) | might_charge | Charges across the arena, carrying the first enemy and slamming them into the wall. |
| Headsman (`headsman`) | barbarian | slash | 4 | 1 | melee shape (crash) | might_execution | Lifts the weapon high and brings it down in one execution stroke that cleaves a deep, bleeding wound. |
| Hellfire Slam (`hellfire_slam`) | barbarian | fire | 4 | 1 | area (quake) | might_meteor | Leaps and slams down in a wave of fire that rolls out ahead and burns everything. |
| &nbsp;&nbsp;then Hellfire Wave (`hellfire_slam_wave`) |  | fire | 4 |  | projectile (fireball) | might_meteor | Fires a shot down the line and leaves the target Burning. |
| Holy Crusade (`holy_crusade`) | barbarian | holy | 4 | 1 | melee shape (crash) | might_march | A march across the arena, each step a blow that crushes the line. |
| Meteor Flail (`meteor_flail`) | barbarian | fire | 4 | 1 | area (spin) | might_meteor | Swings the flail around and around, then hurls it down like a meteor. |
| &nbsp;&nbsp;then Meteor Flail Impact (`meteor_flail_meteor`) |  | fire | 4 |  | area (quake) | might_meteor | Hits everything around you and leaves the target Burning. |
| Mountain Breaker (`mountain_sunderer`) | barbarian | blunt | 4 | 1 | area (quake) | might_crater | Leaps across the arena and lands in a crater, then a second quake throws everyone in it far away. |
| &nbsp;&nbsp;then Mountain Breaker Aftershock (`mountain_sunderer_aftershock`) |  | blunt | 4 |  | area (shockwave) | might_crater | Hits everything around you and leaves the target Staggered. |
| Mountain Breaker (`mountain_breaker`) | barbarian | blunt | 4 | 1 | area (quake) | might_crater | Charges far forward through enemies into a huge area slam that causes bleeding; landing it boosts poise and speed for about 15 seconds. |
| Raging Bull (`raging_bull`) | barbarian | blunt | 4 | 1 | melee shape (crash) | might_charge | A long stampede across the arena that runs through every foe in its path; nothing touches you while it charges. |
| Ragnarok Cleave (`ragnarok_cleave`) | barbarian | slash | 4 | 1 | projectile (crescent) | might_volley | A cleave so big it splits the arena: a wave of force rolls from the weapon through everything ahead. |
| Spinning Titan (`spinning_titan`) | barbarian | slash | 4 | 1 | area (spin) | might_spin | A spinning advance across the arena that shreds everything it passes. |
| Stampede (`stampede`) | barbarian | nature | 4 | 1 | melee shape (stampede) | might_charge | A stampede across the arena that tramples everything in its path. |
| Tectonic Slam (`tectonic_slam`) | barbarian | blunt | 4 | 1 | projectile (fissure) | might_fissure | Smashes the floor and splits it in three cracks that fan out ahead, staggering everything they reach. |
| Templar Storm (`templar_storm`) | barbarian | blunt | 4 | 1 | strike shape (slam) | might_flurry | A storm of flail blows on one enemy, the last one blasting them off the screen. |
| &nbsp;&nbsp;then Templar Storm Blast (`templar_storm_blast`) |  | blunt | 4 |  | melee shape (crash) | might_flurry | Strikes whatever is close in front of you and leaves the target Staggered. |
| Unbreakable (`unbreakable`) | barbarian | blunt | 4 | 1 | cast only | might_mantle | Roars and turns to iron: a long stretch of big poise and hard hits. |
| Ave Imperator (`ave_imperator`) | gladiator | slash | 5 | 2 | projectile (spear) | might_imperial | Salutes the emperor and puts on the show of a lifetime: a Marking javelin, a dash and a final beheading cleave. |
| &nbsp;&nbsp;then Ave Imperator Dash (`ave_imperator_dash`) |  | slash | 5 |  | strike shape (rush) | might_imperial | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Ave Imperator Cleave (`ave_imperator_dash_cleave`) |  | slash | 5 |  | melee shape (crash) | might_imperial | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Champion of the Sands (`champion_of_the_sands`) | gladiator | slash | 5 | 3 | area (shockwave) | might_mantle | The crowd roars your name: your Combo swings an axe's chain and your Unique spins a Bloodsand Maelstrom, for Stamina. |
| Execution (`execution`) | gladiator | slash | 5 | 2 | strike shape (rush) | might_execution | Rushes the enemy and, on contact, delivers a devastating death blow that knocks them away and makes them bleed; also grants Crowd's Favor, boosting speed, poise and costs. |
| &nbsp;&nbsp;then Execution: Death Blow (`execution_blow`) |  | slash | 5 |  | strike shape (arc) | might_execution | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Pollice Verso (`pollice_verso`) | gladiator | pierce | 5 | 2 | projectile (spear) | might_imperial | Hurls a multi-hit projectile that staggers the target; landing it grants Crowd's Favor: refilled Stamina, extra poise, cheaper costs and faster movement and attacks. |
| Axe Storm (`axe_storm`) | gladiator | slash | 4 | 1 | projectile (axe) | might_volley | Hurls a spinning storm of axes that hits several times and causes bleeding; landing it speeds up your movement and attacks for about 19 seconds. |
| Colosseum Finale (`colosseum_finale`) | gladiator | slash | 4 | 1 | area (spin) | might_imperial | The crowd roars: a triple spin, then one great Marking cleave. |
| &nbsp;&nbsp;then Colosseum Finale Cleave (`colosseum_finale_cleave`) |  | slash | 4 |  | melee shape (crash) | might_imperial | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Hundred Cuts (`hundred_cuts`) | gladiator | slash | 4 | 1 | strike shape (arc) | might_flurry | A blur of axe cuts on one enemy, then a throw that Marks it as it flies. |
| &nbsp;&nbsp;then Hundred Cuts Throw (`hundred_cuts_throw`) |  | slash | 4 |  | projectile (axe) | might_flurry | Fires a shot down the line. |
| Impaler (`arena_impaler`) | gladiator | pierce | 4 | 1 | strike shape (lance) | might_lance | Impales the target from long range and drags them in, lifts them up, then hurls them far away bleeding. |
| &nbsp;&nbsp;then Impaler: Lift (`arena_impaler_lift`) |  | pierce | 4 |  | strike shape (lance) | might_lance | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Impaler: Hurl (`arena_impaler_hurl`) |  | pierce | 4 |  | strike shape (lance) | might_lance | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Whirlwind (`whirlwind`) | gladiator | slash | 4 | 1 | strike shape (rush) | might_spin | Spins forward through enemies, hitting many times and leaving them staggered and slowed. Invulnerable at the start. |

### Specials

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Arena Rush (`arena_rush`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_charge | Charges shoulder first, Hyperarmored, and knocks the enemy off balance (Staggered). |
| Avalanche Charge (`avalanche_charge`) | barbarian | blunt | 3 |  | strike shape (rush) | might_sp_charge | Charges through the whole crowd, Hyperarmored, trampling each foe and leaving a trail of shattered stone. |
| Bear Charge (`bear_form_charge`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_charge | Charges like a grizzly, Hyperarmored, bowling over everything in the way. |
| Beast Lunge (`spear_lunge_beast`) | barbarian | pierce | 3 |  | strike shape (rush) | might_sp_charge | Lunges like a hunting cat, spear first, and drives the enemy back. |
| Bloodfang Rend (`bloodfang_rend`) | barbarian | slash | 3 |  | strike shape (arc) | might_sp_slash | Two savage rending cuts, the second a rising tear that opens a deep wound (Bleeding). |
| &nbsp;&nbsp;then Bloodfang Tear (`bloodfang_rend_tear`) |  | slash | 1 |  | strike shape (arc) | might_sp_slash | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Bloodsand Maelstrom (`bloodsand_maelstrom`) | barbarian | slash | 3 |  | area (vortex) | might_sp_spin | A walking whirlwind of axe blades, Hyperarmored, that drags foes in and leaves them bleeding. |
| Boulder Hurl (`boulder_hurl`) | barbarian | blunt | 3 |  | projectile (boulder) | might_sp_throw | Tears a boulder out of the ground and heaves it: slow, huge and crushing through three hits. |
| Boulder Toss (`boulder_toss`) | barbarian | blunt | 3 |  | projectile (boulder) | might_sp_throw | Heaves a boulder forward as a projectile that makes the target bleed. |
| Bull Rush (`bull_rush`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_charge | Lowers your head and charges, Hyperarmored, flattening whatever stands in the way. |
| Chain Snap (`chain_snap`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_crater | Snaps the flail's chain out at mid range and yanks the enemy into reach. |
| Colossus Fist (`colossus_fist`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_crater | Winds up a single world-ending blow, Hyperarmored, that sends the enemy flying the length of the arena. |
| Colossus Overhead (`colossus_overhead`) | barbarian | slash | 3 |  | melee shape (crash) | might_sp_crater | A huge overhead chop, Hyperarmored, that splits the floor in front of you. |
| Crowd Pleaser (`crowd_pleaser`) | barbarian | blunt | 3 |  | cast only | might_sp_stance | Raises your weapon to the crowd and roars: harder hits and steadier footing for a while. |
| Crusader's Charge (`crusaders_charge`) | barbarian | fire | 3 |  | strike shape (rush) | might_sp_charge | A long Hyperarmored charge that tramples through the line, leaving a trail of holy fire. |
| Earthquake (`earthquake`) | barbarian | blunt | 3 |  | area (quake) | might_sp_stomp | Shakes the ground in a wide area around you, making everyone it hits bleed. |
| Earthrender (`earthrender`) | barbarian | blunt | 3 |  | projectile (fissure) | might_sp_throw | Drives the weapon into the ground and rips a crack along the floor that staggers what it crosses. |
| Executioner Drop (`executioner_drop`) | barbarian | slash | 3 |  | melee shape (crash) | might_sp_crater | Jumps and brings the halberd down from above, Hyperarmored, in a crushing chop. |
| Ground Slam (`ground_slam`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_crater | Lunges forward into a heavy slam with strong poise that knocks the target back. |
| Gut Cleave (`gut_cleave`) | barbarian | slash | 3 |  | strike shape (arc) | might_sp_slash | A rising cleave that opens a bleeding wound and lifts the enemy off their feet. |
| Gut Hook (`gut_hook`) | barbarian | slash | 3 |  | strike shape (arc) | might_sp_grab | Hooks the weapon into the enemy and drags them in close, bleeding, for the next blow. |
| Hammer of Faith (`hammer_of_faith`) | barbarian | blunt | 3 |  | area (quake) | might_sp_crater | Leaps and brings the morning star down far ahead, Hyperarmored, a crater that staggers everyone. |
| Heartwood Slam (`heartwood_slam`) | barbarian | nature | 3 |  | area (thorns) | might_sp_crater | Leaps and slams the club down far ahead, Hyperarmored: roots erupt around the crater (Rooted). |
| Iron Gut (`iron_gut`) | barbarian | blunt | 3 |  | area (roar) | might_sp_stomp | Plants your feet and flexes: a long Hyperarmor stance that ends in a roar pushing everyone back. |
| Iron March (`iron_march`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_charge | Marches forward behind the flail, Hyperarmored, and smashes whoever stands in the way. |
| Iron Skin (`iron_skin`) | barbarian | blunt | 3 |  | cast only | might_sp_stance | Hardens your body, granting a large poise boost for about ten seconds so attacks don't make you flinch. |
| Juggernaut (`juggernaut`) | barbarian | blunt | 3 |  | cast only | might_sp_stance | Becomes unstoppable: for a while you take hits without flinching and hit harder. |
| Leap Slam (`leap_slam`) | barbarian | blunt | 3 |  | area (quake) | might_sp_crater | Leaps forward and slams down, hitting an area around the landing spot and staggering foes (slowed movement and actions). |
| Mauling Frenzy (`mauling_frenzy`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_crater | A savage flurry of club blows, Hyperarmored, the last one sending the enemy flying. |
| &nbsp;&nbsp;then Mauling Frenzy Finish (`mauling_frenzy_finish`) |  | blunt | 1 |  | melee shape (crash) | might_sp_crater | Strikes whatever is close in front of you. |
| Morning Star Crush (`morning_star_crush`) | barbarian | blunt | 3 |  | area (quake) | might_sp_crater | Steps in with a two-handed overhead crush, Hyperarmored, that staggers everything under it. |
| Mountain Shove (`mountain_shove`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_crater | A two-handed shove that launches the enemy across the floor into a wall. |
| Oak Bash (`oak_bash`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_crater | A heavy, Hyperarmored swing of the club that knocks the enemy off balance (Staggered). |
| Piledriver (`piledriver`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_grab | Seizes the enemy, leaps and spikes them head-first into the floor, a shockwave knocking everyone near away. |
| &nbsp;&nbsp;then Piledriver Spike (`piledriver_spike`) |  | blunt | 1 |  | area (quake) | might_sp_grab | Hits everything around you and leaves the target Staggered. |
| Primal Roar (`primal_roar`) | barbarian | blunt | 3 |  | area (roar) | might_sp_stomp | Roars like a beast, Hyperarmored: everyone near is thrown back and Staggered. |
| Reaver Spin (`reaver_spin`) | barbarian | slash | 3 |  | area (spin) | might_sp_spin | Whirls the weapon around you three times, Hyperarmored, cutting every foe in reach open (Bleeding). |
| Shatter the Wicked (`shatter_the_wicked`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_crater | Two crushing blows, the second Hyperarmored, that knock the enemy across the floor. |
| &nbsp;&nbsp;then Shatter the Wicked Second (`shatter_the_wicked_second`) |  | blunt | 1 |  | melee shape (crash) | might_sp_crater | Strikes whatever is close in front of you and leaves the target Staggered. |
| Shoulder Charge (`shoulder_charge`) | barbarian | blunt | 3 |  | strike shape (rush) | might_sp_charge | Charges forward shoulder-first and stops on contact; contact grants brief extra poise and movement speed. |
| Skull Cracker (`skull_cracker`) | barbarian | blunt | 3 |  | melee shape (crash) | might_sp_crater | Grabs the enemy's head and brings it down on your knee: a short, brutal hit that leaves them Staggered. |
| Skull Splitter (`skull_splitter`) | barbarian | blunt | 3 |  | strike shape (rush) | might_sp_charge | Leaps forward into a crushing overhead blow that deals heavy damage and makes the target bleed. |
| Stomp (`stomp`) | barbarian | blunt | 3 |  | area (quake) | might_sp_stomp | Stomps the ground, hitting foes close around you; contact grants brief extra poise and movement speed. |
| Stone Fling (`stone_fling`) | barbarian | blunt | 3 |  | projectile (boulder) | might_sp_throw | Kicks up a chunk of the floor and punts it at the enemy: a heavy rock that knocks them back. |
| Suplex Quake (`suplex_quake`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_grab | Grabs the enemy, arches back and slams them behind you so hard the floor ripples outward. |
| &nbsp;&nbsp;then Suplex Quake Slam (`suplex_quake_slam`) |  | blunt | 1 |  | area (shockwave) | might_sp_grab | Hits everything around you and leaves the target Staggered. |
| Throat Crusher (`throat_crusher`) | barbarian | blunt | 3 |  | strike shape (slam) | might_sp_grab | Grabs the enemy by the throat, lifts them high and smashes them into the floor three times. |
| &nbsp;&nbsp;then Throat Crusher Smash (`throat_crusher_smash`) |  | blunt | 1 |  | area (quake) | might_sp_grab | Hits everything around you and leaves the target Staggered. |
| Titan Drop (`titan_drop`) | barbarian | blunt | 3 |  | area (shockwave) | might_sp_crater | Leaps sky-high and crashes down far ahead, Hyperarmored all the way, a crater that staggers everything under it. |
| Unyielding (`unyielding_gladiator`) | barbarian | blunt | 3 |  | cast only | might_sp_stance | Fights through anything: a short Hyperarmor, then harder hits and a big poise for a while. |
| War Cry (`war_cry`) | barbarian | blunt | 3 |  | cast only | might_sp_stance | A battle shout that grants extra poise and faster movement for a long while. |
| War Stomp (`war_stomp`) | barbarian | blunt | 3 |  | area (quake) | might_sp_stomp | Stamps the ground so hard everyone around you is thrown off their feet (Staggered). |
| Whirling Halberd (`whirling_halberd`) | barbarian | slash | 3 |  | area (spin) | might_sp_spin | Spins the halberd around you three times, Hyperarmored, cutting everyone in reach (Bleeding). |
| Worldbreaker Swing (`worldbreaker_swing`) | barbarian | blunt | 3 |  | area (sweep) | might_sp_slash | A full-body, Hyperarmored swing that sweeps everything in front of you away like a wrecking ball. |
| Worldsplitter Flail (`worldsplitter_flail`) | barbarian | blunt | 3 |  | area (sweep) | might_sp_slash | Whips the morning star in one huge Hyperarmored arc that sweeps everything ahead away. |
| Worldtree Spear (`worldtree_spear`) | barbarian | pierce | 3 |  | projectile (spear) | might_sp_throw | A spear thrust so hard it splits the air: a wave of force pierces everything in a line. |
| Champion's Gambit (`arena_champion`) | gladiator | slash | 3 |  | strike shape (rush) | might_sp_charge | A Hyperarmored lunge that Marks the enemy, then a spin that cuts everything near. |
| &nbsp;&nbsp;then Champion's Gambit Spin (`arena_champion_spin`) |  | slash | 1 |  | area (spin) | might_sp_charge | Hits everything around you and leaves the target Bleeding. |
| Crimson Gash (`crimson_gash`) | gladiator | slash | 3 |  | strike shape (arc) | might_sp_slash | A lacerating sweep that cuts several times in quick succession and makes the target bleed. |
| Crowd's Roar (`crowds_roar`) | gladiator | slash | 3 |  | cast only | might_sp_stance | Plays to the crowd, boosting your attack and movement speed for a long while. |
| Cyclone Slash (`cyclone_slash`) | gladiator | slash | 3 |  | area (spin) | might_sp_spin | A spinning slash that hits everything in an area around you. |
| Emperor's Decree (`emperors_decree`) | gladiator | slash | 3 |  | strike shape (rush) | might_sp_charge | A Hyperarmored dash through the whole crowd that Marks every enemy it cuts. |
| Headsman's Cleave (`headsmans_cleave`) | gladiator | slash | 3 |  | strike shape (arc) | might_sp_slash | Leaps forward into a heavy overhead cleave with strong poise that knocks the target back. |
| Hurled Hatchet (`hurled_hatchet`) | gladiator | slash | 3 |  | projectile (axe) | might_sp_throw | Throws a hatchet forward as a hard-hitting projectile. |
| Reaping Hook (`reaping_hook`) | gladiator | slash | 3 |  | strike shape (arc) | might_sp_grab | Hooks the target from long reach with a halberd and yanks them in toward you, making them bleed. |
| Thumbs Down (`thumbs_down`) | gladiator | slash | 3 |  | strike shape (arc) | might_sp_slash | The crowd decides: a Marked enemy is cut down by a rising cleave and a crushing chop. |
| &nbsp;&nbsp;then Thumbs Down Chop (`thumbs_down_chop`) |  | slash | 1 |  | strike shape (arc) | might_sp_slash | Strikes whatever is close in front of you and leaves the target Bleeding. |

## Arcane: Wizard and Scholar (`stages/group_arcane.gd`)

### Supers

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Apocalypse Dragon (`apocalypse_dragon`) | wizard | fire | 5 | 2 | projectile (orb) | arcane_summon | Calls a dragon of pure arcane fire that hunts across the arena for twelve seconds, burning all it bites. |
| Archmage (`archmage`) | wizard | arcane | 5 | 2 | area (sky_bolts) | arcane_ascend | Erupts in an arcane blast around you that blows foes away and roots them, then grants Archmage: refilled Mana, cheaper Skills and faster casting for a long while. |
| Archon (`archon`) | wizard | arcane | 5 | 3 | area (shockwave) | arcane_ascend | You rise as an archon of pure arcana: your Combo casts a staff's chain and your Unique fires Prism Lance, for Stamina. |
| Infinite Library (`infinite_library`) | wizard | arcane | 5 | 2 | projectile (orb) | arcane_summon | Unfolds a library without end: three starlight owls hunt every enemy for twelve seconds. |
| Night Parade (`spirit_menagerie_night`) | wizard | arcane | 5 | 2 | projectile (orb) | arcane_summon | The night parade marches out: two great shadow beasts hunt every enemy for twelve seconds. |
| Sea of Flames (`sea_of_flames`) | wizard | fire | 5 | 2 | projectile (flames) | arcane_fire | Floods the floor around you with fire for six seconds: everything that stands in it burns. |
| Seven Stars (`star_familiars`) | wizard | arcane | 5 | 2 | projectile (orb) | arcane_orbit | Seven stars spin out around you in a great wheel for eight seconds, shredding anything that comes near. |
| Singularity (`singularity`) | wizard | arcane | 5 | 2 | area (vortex) | arcane_vortex | Opens a black hole around you that pulls enemies in and grinds them, then explodes to blast them away and root them. Invulnerable throughout. |
| &nbsp;&nbsp;then Singularity Burst (`singularity_burst`) |  | arcane | 5 |  | area (nova) | arcane_vortex | Hits everything around you and leaves the target Rooted. |
| Spirit Menagerie (`spirit_menagerie`) | wizard | nature | 5 | 2 | projectile (orb) | arcane_summon | Opens the spirit grove: a bear and a wolf come out and fight for you for twelve seconds. |
| Starfall (`starfall`) | wizard | arcane | 5 | 2 | area (meteor_shower) | constellation | Rains falling stars over a wide area around you for a long time, hitting repeatedly and setting foes burning. Invulnerable throughout. |
| Arcane Barrage (`arcane_barrage`) | wizard | arcane | 4 | 1 | projectile (missile) | arcane_beam | Fires three magic bolts in quick succession; the last knocks back, sets the target burning and makes your Skills cheaper for a moment. |
| &nbsp;&nbsp;then Arcane Barrage (2nd bolt) (`arcane_barrage_second`) |  | arcane | 4 |  | projectile (missile) | arcane_beam | Fires a shot down the line. |
| &nbsp;&nbsp;then Arcane Barrage (3rd bolt) (`arcane_barrage_third`) |  | arcane | 4 |  | projectile (missile) | arcane_beam | Fires a shot down the line and leaves the target Burning. |
| Arcane Storm (`arcane_storm`) | wizard | arcane | 4 | 1 | area (spin) | arcane_vortex | Conjures a storm of magic all around you that hits many times and chills enemies, slowing them. Invulnerable at the start. |
| Arcane Tempest (`arcane_tempest`) | wizard | arcane | 4 | 1 | area (vortex) | arcane_vortex | Becomes the eye of a storm: a wide whirl of arcane blades spins around you, dragging foes in. |
| Blizzard (`blizzard`) | wizard | ice | 4 | 1 | projectile (flames) | arcane_weather | A blizzard engulfs the nearest enemy for five seconds, battering and Slowing everyone in a wide area. |
| Bullet Hell (`bullet_hell`) | wizard | arcane | 4 | 1 | projectile (rune) | arcane_seal | A spell card declaration: a storm of glyph bullets fills the space ahead for three seconds. |
| Call of the Pack (`call_of_the_pack`) | wizard | nature | 4 | 1 | projectile (orb) | arcane_summon | Two spirit wolves come bounding out of the woods and hunt for a long while. |
| Court of Owls (`owl_parliament_court`) | wizard | arcane | 4 | 1 | projectile (orb) | arcane_summon | The court of owls is in session: two starlight owls hunt for nine seconds. |
| Fire Carpet (`fire_carpet`) | wizard | fire | 4 | 1 | area (flames) | arcane_fire | Rides a rolling wave of fire across the arena, leaving a long carpet of flames burning behind you. |
| Frost Wyrm (`frost_wyrm`) | wizard | ice | 4 | 1 | projectile (orb) | arcane_summon | A serpent of ice coils out of the floor and hunts the nearest enemy, freezing them in place with each bite. |
| Frozen Hour (`frozen_hour`) | wizard | ice | 4 | 1 | projectile (rune) | arcane_clock | Time seems to freeze: a field of black ice around you holds everyone in it (Rooted) and cuts them for four seconds. |
| Grand Meteor (`grand_meteor`) | wizard | fire | 4 | 1 | projectile (meteor) | arcane_meteor | A colossal meteor falls on the nearest enemy and burns the crater for two seconds after. |
| Hurricane (`hurricane`) | wizard | nature | 4 | 1 | projectile (pillar) | arcane_weather | A hurricane sits on the nearest enemy for four seconds, dragging everyone in and battering them. |
| Hydra Venom (`hydra_venom`) | wizard | nature | 4 | 1 | projectile (orb) | arcane_summon | Three shadow serpents uncoil from the floor and hunt for eight seconds, Poisoning everything they bite. |
| Hyper Beam (`hyperbeam`) | wizard | arcane | 4 | 1 | projectile (beam) | arcane_beam | Charges both hands and fires a beam as wide as a house down the whole arena. |
| Meteor (`meteor`) | wizard | fire | 4 | 1 | projectile (meteor) | arcane_meteor | Calls a meteor down at a distance, crushing and burning the target; landing it makes your Skills much cheaper for about 13 seconds. |
| Mirror Step (`mirror_step`) | wizard | arcane | 4 | 1 | area (nova) | arcane_mirror | Teleports forward through the enemy, then explodes in a burst around you that hits hard and sets enemies burning. |
| Moon and Claw (`moon_and_claw`) | wizard | nature | 4 | 1 | projectile (orb) | arcane_summon | Under a pale moon a spirit wildcat and a wolf join the hunt, fast and merciless, for ten seconds. |
| Moonless Night (`moonless_night`) | wizard | arcane | 4 | 1 | projectile (rune) | arcane_weather | Darkness falls on the nearest enemy for five seconds: everyone inside is Slowed and cut by unseen blades. |
| Parliament of Owls (`owl_parliament`) | wizard | arcane | 4 | 1 | projectile (orb) | arcane_summon | Summons two owls of starlight at once; they hunt on their own for a long while. |
| Prismatic Ray (`prismatic_ray`) | wizard | arcane | 4 | 1 | projectile (beam) | arcane_beam | Fires a fast prismatic beam that hits many times and roots the target in place. Invulnerable at the start. |
| Raven Storm (`raven_storm`) | wizard | arcane | 4 | 1 | projectile (orb) | arcane_summon | A storm of ravens bursts from your cloak: two of them hunt the nearest enemies for eight seconds. |
| Stop the Clock (`stop_the_clock`) | wizard | arcane | 4 | 1 | projectile (rune) | arcane_clock | Turns back the page of time: a vast field around you holds everyone fast (Rooted) for three seconds. |
| Storm Halo (`storm_halo`) | wizard | lightning | 4 | 1 | projectile (spark) | arcane_orbit | Eight balls of lightning orbit you in two rings for five seconds, pinning anything they touch (Rooted). |
| Summoning Circle (`summoning_circle`) | wizard | fire | 4 | 1 | projectile (orb) | arcane_summon | Opens a great circle and calls a phoenix and a storm crow together; both fight for you for ten seconds. |
| Tempest of Thorns (`tempest_of_thorns`) | wizard | nature | 4 | 1 | projectile (vine) | arcane_orbit | Eight thorned vines whip around you for five seconds, poisoning anything that comes near. |
| Time Slip (`time_slip`) | wizard | arcane | 4 | 1 | cast only | arcane_ascend | Bends time to greatly speed up your movement and attacks for about 9 seconds. Invulnerable at the start. |
| Wisp Choir (`wisp_choir`) | wizard | arcane | 4 | 1 | projectile (orb) | arcane_orbit | Six singing wisps circle you for six seconds, burning everything that comes near. |
| Living Grimoire (`living_grimoire`) | scholar | holy | 5 | 3 | area (shockwave) | arcane_ascend | You become the book: your Combo reads a scroll's chain and your Unique opens a Cathedral Beam, for Stamina. |
| Omniscience (`omniscience`) | scholar | arcane | 5 | 2 | projectile (orb) | arcane_orbit | Knows everything at once: a ring of wisps guards you while every word of the book rains on the field, mending you as it lands. |
| &nbsp;&nbsp;then Omniscience Word (`omniscience_word`) |  | sacred | 5 |  | projectile (rune) | arcane_orbit | Heals you and leaves the target Rooted. |
| The Forbidden Chapter (`forbidden_chapter`) | scholar | holy | 5 | 2 | projectile (rune) | arcane_seal | Opens a forbidden seal at range that erupts several times and burns foes; landing it grants Enlightened: refilled Mana, cheaper Skills, faster actions and bonus hit damage. |
| Time Warp (`time_warp`) | scholar | arcane | 5 | 2 | area (clock) | hourglass | Rewinds you a step back with a time blast that heals you a lot, hurls foes away and binds them, then speeds up your movement and actions and refills Stamina and Mana. |
| Apocrypha (`apocrypha`) | scholar | sacred | 4 | 1 | projectile (pillar) | arcane_seal | Reads the forbidden gospel: wings of light and glyph fill the area ahead, burning foes and mending you as they burn. |
| Binding Litany (`binding_litany`) | scholar | holy | 4 | 1 | strike shape (arc) | arcane_litany | Steps in with a chanting flurry of blows that holds the target close, ending in Amen, a strike that knocks them away and roots them. |
| &nbsp;&nbsp;then Amen (`binding_litany_amen`) |  | holy | 4 |  | melee shape (verse) | arcane_litany | Strikes whatever is close in front of you and leaves the target Rooted. |
| Living Library (`living_library`) | scholar | arcane | 4 | 1 | projectile (glyph) | arcane_orbit | The shelves come to life: an owl hunts, and a storm of pages circles you, mending you with each cut. |
| &nbsp;&nbsp;then Living Library Owl (`living_library_owl`) |  | arcane | 4 |  | projectile (orb) | arcane_orbit | Sends out a familiar that fights on its own. |
| Scripture (`scripture`) | scholar | holy | 4 | 1 | area (rune_ring) | arcane_ascend | Unleashes a sustained aura of holy text around you that hits repeatedly and roots foes, then empowers you: cheaper Skills and extra hit damage for a long while. |
| Sigil of Judgment (`sigil_of_judgment`) | scholar | holy | 4 | 1 | projectile (rune) | arcane_seal | Inscribes a sigil at a distance that erupts several times, setting foes burning; landing it grants Inscribed Ward, extra poise for a few seconds. |
| Thousand Verses (`thousand_verses`) | scholar | arcane | 4 | 1 | projectile (glyph) | arcane_beam | Sends out a slow, long-lived beam of verses that hits many times and roots the target. |

### Specials

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Arcane Beam (`arcane_beam`) | wizard | arcane | 3 |  | projectile (beam) | arcane_sp_bolt | Fires a short arcane beam that hits several times in quick succession and roots the target. |
| Arcane Bolt (`arcane_bolt`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_bolt | A quick bolt of raw arcane force that flies the length of the arena. |
| Arcane Funnels (`arcane_funnels`) | wizard | arcane | 3 |  | projectile (spark) | arcane_sp_orbit | Six arcane funnels spin up around you and keep cutting everything near for four seconds. |
| Arcane Lance (`arcane_lance`) | wizard | arcane | 3 |  | projectile (spear) | arcane_sp_bolt | Throws a piercing lance of arcane energy that travels forward and can hit twice. |
| Arcane Nova (`arcane_nova`) | wizard | arcane | 3 |  | area (nova) | arcane_sp_burst | A burst of arcane energy all around you, invulnerable as it starts, that roots anyone it hits in place. |
| Arcane Orb (`arcane_orb`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_bolt | Launches a slow arcane orb that drifts forward and hits up to three times; contact briefly makes your Skills cheaper. |
| Arcane Rune (`arcane_rune`) | wizard | arcane | 3 |  | projectile (rune) | arcane_sp_seal | Places an arcane rune on the ground ahead that lingers for a couple of seconds and roots whoever steps on it. |
| Black Frost (`black_frost`) | wizard | ice | 3 |  | area (frost) | arcane_sp_burst | A ring of black frost bursts around you, untouchable as it starts, and Slows everyone it touches. |
| Black Hole (`black_hole`) | wizard | arcane | 3 |  | projectile (rune) | arcane_sp_blackhole3d | Tears a black hole open on the nearest enemy: for four seconds it drags in and crushes everything around it. |
| Blink (`blink`) | wizard | arcane | 3 |  | strike shape (rush) | arcane_sp_step | Teleports a long way forward, invulnerable and passing through enemies, then makes your Skills cheaper for several seconds. |
| Blink Nova (`blink_nova`) | wizard | arcane | 3 |  | strike shape (rush) | arcane_sp_step | Steps through space a short way forward and bursts in a nova of force on arrival. |
| &nbsp;&nbsp;then Blink Nova Burst (`blink_nova_nova`) |  | arcane | 1 |  | area (nova) | arcane_sp_step | Hits everything around you. |
| Bramble Snare (`bramble_snare`) | wizard | nature | 3 |  | projectile (thorns) | arcane_sp_growth | Brambles burst from the ground at the nearest enemy and hold them fast (Rooted). |
| Chain Lightning (`chain_lightning`) | wizard | lightning | 3 |  | projectile (spark) | arcane_sp_bolt | A crackling bolt that pierces every enemy in a line and pins them for a moment (Rooted). |
| Ember Motes (`ember_motes`) | wizard | fire | 3 |  | projectile (fireball) | arcane_sp_orbit | Three embers spring up and circle you for a few seconds, burning whoever comes close. |
| Erratum (`erratum`) | wizard | arcane | 3 |  | projectile (rune) | arcane_sp_seal | Strikes out a line of the world: the floor around the nearest enemy warps for four seconds, Slowing and tearing. |
| Flame Stride (`flame_stride`) | wizard | fire | 3 |  | strike shape (rush) | arcane_sp_step | Glides forward on a carpet of fire that keeps burning behind you. |
| Force Push (`force_push`) | wizard | arcane | 3 |  | projectile (crescent) | arcane_sp_bolt | Thrusts a wall of force out of your palm that blows the enemy across the arena. |
| Frost Circle (`frost_circle`) | wizard | ice | 3 |  | projectile (rune) | arcane_sp_seal | Draws a ring of frost on the nearest enemy that stays a few seconds, Slowing all who stand in it. |
| Glacier Spikes (`glacier_spikes`) | wizard | ice | 3 |  | projectile (crawl_rune) | arcane_sp_growth | A line of ice spikes erupts along the floor ahead, one after another, freezing what they catch (Rooted). |
| Gravity Well (`gravity_well`) | wizard | arcane | 3 |  | projectile (rune) | arcane_sp_field | Opens a small black hole on the nearest enemy that pulls everyone around it inward for two seconds. |
| Hunting Owl (`hunting_owl`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_beast | An owl of starlight steps out of the book and hunts the nearest enemy, striking from above. |
| Ink Bolt (`ink_bolt`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_bolt | A bolt of living ink that splashes on the enemy and Slows them. |
| Lexicon Storm (`lexicon_storm`) | wizard | arcane | 3 |  | projectile (glyph) | arcane_sp_orbit | Every page tears loose and swirls around you for five seconds, a razor storm of words. |
| Magic Missile (`magic_missile`) | wizard | arcane | 3 |  | projectile (missile) | arcane_sp_bolt | Fires a very fast arcane bolt that roots the target; contact briefly makes your Skills cheaper. |
| Mana Surge (`mana_surge`) | wizard | arcane | 3 |  | cast only | arcane_sp_aura | Channels mana to make your Skills much cheaper for about ten seconds. |
| Meteor Shower (`meteor_shower`) | wizard | fire | 3 |  | projectile (meteor) | arcane_sp_field | Calls small meteors down on the nearest enemy for three seconds, burning everything in the area. |
| Mist Veil (`mist_veil`) | wizard | ice | 3 |  | projectile (flames) | arcane_sp_field | A thick freezing mist sits on the nearest enemy for four seconds: everyone inside is cut and Slowed. |
| Nightmare Cat (`nightmare_cat`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_beast | A great shadow panther pounces on the nearest enemy and mauls them; its bites Poison. |
| Orbital Shards (`orbital_shards`) | wizard | ice | 3 |  | projectile (shard) | arcane_sp_orbit | Four shards of ice wheel around you in a wide ring, cutting and Slowing what they pass. |
| Overgrowth (`overgrowth`) | wizard | nature | 3 |  | projectile (thorns) | arcane_sp_growth | The floor around the nearest enemy bursts into a thicket for five seconds that roots and poisons everyone in it. |
| Owl Flight (`parliament_flight`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_beast | Two starlight owls glide out and hunt the nearest enemies for six seconds. |
| Page Wisp (`page_wisp`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_orbit | A torn page folds itself into a wisp that circles you for four seconds and burns whoever comes near. |
| Phoenix (`phoenix_familiar`) | wizard | fire | 3 |  | projectile (orb) | arcane_sp_beast | Conjures a phoenix that circles you and dives at whatever comes near, burning it. |
| Prism Lance (`prism_lance`) | wizard | arcane | 3 |  | projectile (beam) | arcane_sp_bolt | A thick ray of every color sweeps the arena, hitting four times and hurling the enemy back. |
| Repulse (`repulse`) | wizard | arcane | 3 |  | area (nova) | arcane_sp_burst | A burst all around you that pushes enemies away; used for creating space rather than damage. |
| Salamander (`salamander`) | wizard | fire | 3 |  | projectile (orb) | arcane_sp_beast | Summons a fire salamander that scurries after the nearest enemy, setting them Burning with every bite. |
| Serpent Coil (`serpent_coil`) | wizard | nature | 3 |  | projectile (orb) | arcane_sp_beast | A spirit serpent glides after the nearest enemy, coils around them and holds them fast (Rooted). |
| Shadow Cat (`shadow_cat`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_beast | A cat made of shadow slips out of your cloak and claws at the nearest enemy, fast and relentless. |
| Spark (`spark`) | wizard | arcane | 3 |  | projectile (spark) | arcane_sp_bolt | Flicks a very fast, short-range spark that chills the target, slowing its movement and actions. |
| Spell Card (`spell_card`) | wizard | arcane | 3 |  | projectile (glyph) | arcane_sp_bolt | Flings a spell card that blooms into a spiral of seven glyph bullets in front of you. |
| Spirit Grizzly (`grizzly_familiar`) | wizard | nature | 3 |  | projectile (orb) | arcane_sp_beast | Calls a great spirit bear that lumbers after the nearest enemy and mauls them, slow and heavy. |
| Spirit Owl (`spirit_owl`) | wizard | arcane | 3 |  | projectile (orb) | arcane_sp_beast | Calls an owl of starlight that hunts the nearest enemy on its own for a while, diving at them again and again. |
| Storm Crow (`storm_crow`) | wizard | lightning | 3 |  | projectile (orb) | arcane_sp_beast | A crow of lightning that dives at the nearest foe over and over, pinning them with each strike (Rooted). |
| Storm of Leaves (`storm_of_leaves`) | wizard | nature | 3 |  | projectile (pillar) | arcane_sp_growth | A whirling storm of razor leaves stays on the nearest enemy for three seconds, cutting everything inside. |
| Swarm of Wasps (`swarm_of_wasps`) | wizard | nature | 3 |  | projectile (spark) | arcane_sp_orbit | A cloud of wasps that orbits you for four seconds, stinging and Poisoning whoever comes close. |
| Thorn Carpet (`thorn_carpet`) | wizard | nature | 3 |  | strike shape (rush) | arcane_sp_step | Bounds forward on a carpet of thorns that stays behind you, Poisoning whoever crosses it. |
| Thunder Dome (`thunder_dome`) | wizard | lightning | 3 |  | projectile (lightning) | arcane_sp_field | A dome of lightning stays around the nearest enemy for three seconds, shocking and pinning everyone inside. |
| Umbral Step (`umbral_step`) | wizard | arcane | 3 |  | strike shape (rush) | arcane_sp_step | Sinks into the floor and rises far ahead, untouchable, leaving a pool of shadow that Slows whoever steps in. |
| Vine Whip (`vine_whip`) | wizard | nature | 3 |  | projectile (vine) | arcane_sp_bolt | A long vine lashes out, wraps the enemy, drags them in and holds them (Rooted). |
| Viper Nest (`viper_nest`) | wizard | nature | 3 |  | projectile (orb) | arcane_sp_beast | Two shadow serpents slither out after the nearest enemies, biting and Poisoning for six seconds. |
| Wildcat (`wildcat`) | wizard | nature | 3 |  | projectile (orb) | arcane_sp_beast | A spectral wildcat pounces on the nearest enemy and claws at them fast, leaving them Bleeding. |
| Wolf Companion (`wolf_companion`) | wizard | nature | 3 |  | projectile (orb) | arcane_sp_beast | Calls a spirit wolf that runs down the nearest enemy and bites again and again for a while. |
| Chapter and Verse (`chapter_and_verse`) | scholar | sacred | 3 |  | area (nova) | arcane_sp_burst | A burst of scripture shoves everyone back, mends you, and a little wisp stays to guard you. |
| &nbsp;&nbsp;then Chapter and Verse Wisp (`chapter_and_verse_wisp`) |  | arcane | 1 |  | projectile (orb) | arcane_sp_burst | Sends out a familiar that fights on its own. |
| Circle of Warding (`circle_of_warding`) | scholar | holy | 3 |  | projectile (rune) | arcane_sp_seal | Draws a protective circle around you that hits nearby enemies several times; hitting with it grants a few seconds of extra poise. |
| Creeping Sigil (`creeping_sigil`) | scholar | arcane | 3 |  | projectile (crawl_rune) | arcane_sp_seal | Sends out a slow sigil that crawls along the ground for a long time, hitting up to twice. |
| Familiar Tome (`familiar_tome`) | scholar | sacred | 3 |  | projectile (orb) | arcane_sp_orbit | The book itself flies off your hand and orbits you for six seconds, snapping at foes and mending you when it hits. |
| Glyph Bolt (`glyph_bolt`) | scholar | arcane | 3 |  | projectile (glyph) | arcane_sp_bolt | Shoots a fast runic bolt that hits twice and sets the target burning. |
| Grand Grimoire (`grand_grimoire`) | scholar | arcane | 3 |  | cast only | arcane_sp_aura | Opens the grimoire's last chapter: faster casts, cheaper Skills and a little more on every hit for a while. |
| Inscribed Ward (`inscribed_ward`) | scholar | holy | 3 |  | area (rune_ring) | arcane_sp_seal | Releases a ward around you that pushes enemies away and roots them, while giving you extra poise for about 16 seconds. |
| Margin Notes (`margin_notes`) | scholar | arcane | 3 |  | strike shape (rush) | arcane_sp_step | Scribbles in the air: a line of glowing glyphs stays where you walked, burning whoever crosses them. |
| Sacred Rune (`sacred_rune`) | scholar | holy | 3 |  | projectile (rune) | arcane_sp_seal | Places a rune on the ground ahead that lingers for a few seconds; an enemy who touches it is knocked back and rooted. |

## Hunt: Ranger and Assassin (`stages/group_hunt.gd`)

### Supers

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Arrow Eclipse (`arrow_eclipse`) | ranger | arcane | 5 | 2 | projectile (arrow_rain) | hunt_skyfall | Blots out the sky with a huge volley over a wide area ahead, hitting repeatedly and staggering everything caught in it. |
| Black Moon (`black_moon`) | ranger | ki | 5 | 2 | area (sweep) | hunt_crescent | Releases everything: a black crescent moon falls on the arena, then lingers, cutting and Marking for five seconds. |
| &nbsp;&nbsp;then Black Moon Eclipse (`black_moon_eclipse`) |  | ki | 5 |  | projectile (rune) | hunt_crescent | Calls a strike down in front of you. |
| Deadeye (`deadeye`) | ranger | pierce | 5 | 2 | projectile (arrow) | hunt_aimed | Fires a lightning-fast arrow that blasts the target away and makes them bleed, then grants Deadeye: faster attacks and movement, cheaper costs and bonus hit damage. |
| Hunt of the Beasts (`hunt_of_the_beasts`) | ranger | pierce | 5 | 2 | projectile (arrow_rain) | hunt_skyfall | Releases the arena's hunting nets and javelins: everything nearby is Rooted, Marked and pierced. |
| Hunt's End (`hunts_end`) | ranger | pierce | 5 | 2 | strike shape (rush) | quarry | Dashes at the prey and, on contact, empties your knife belt into them point-blank, ending with a heavy throw that sends them flying and makes them bleed. |
| &nbsp;&nbsp;then Hunt's End Volley (`hunts_end_volley`) |  | pierce | 5 |  | strike shape (lance) | quarry | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Hunt's End Finisher (`hunts_end_finisher`) |  | pierce | 5 |  | strike shape (lance) | quarry | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Hunter's Moon (`hunters_moon`) | ranger | pierce | 5 | 2 | area (sky_bolts) | hunt_ring_rain | Leaps up under a red moon and rains arrows on everything around you, Marking it all. |
| Infinite Blades (`infinite_blades`) | ranger | slash | 5 | 2 | projectile (knife) | hunt_orbit | Hundreds of knives spin around you in three rings for six seconds, cutting and bleeding everything near. |
| The Final Hunt (`final_hunt`) | ranger | slash | 5 | 2 | strike shape (rush) | hunt_blink | Untouchable, you blink through the prey nine times from every side, then a last shot Marks it for the party's kill. |
| &nbsp;&nbsp;then The Final Hunt Shot (`final_hunt_shot`) |  | slash | 5 |  | projectile (arrow) | hunt_blink | Fires a shot down the line. |
| Thousand Shadows (`thousand_shadows`) | ranger | arcane | 5 | 2 | area (spin) | hunt_shadows | A thousand shadows of you strike at once from every side, untouchable, then you reappear and Mark everyone. |
| &nbsp;&nbsp;then Thousand Shadows Mark (`thousand_shadows_mark`) |  | arcane | 5 |  | area (nova) | hunt_shadows | Hits everything around you. |
| Wild Hunt (`wild_hunt`) | ranger | slash | 5 | 3 | area (shockwave) | hunt_form | The hunt takes you: your Combo is a flurry of knives and your Unique throws Chakram Storm, for Stamina. |
| Arrow Storm (`arrow_storm`) | ranger | pierce | 4 | 1 | projectile (arrow_rain) | hunt_skyfall | Rains a volley of arrows on an area ahead, hitting repeatedly and causing bleeding; landing it grants En Garde, boosting movement and attack speed for a long while. |
| Arrow Storm (`storm_of_arrows`) | ranger | pierce | 4 | 1 | projectile (arrow_rain) | hunt_skyfall | Looses a storm of arrows into the sky that rains on the nearest enemy for three seconds. |
| Ballista Shot (`ballista_shot`) | ranger | pierce | 4 | 1 | projectile (spear) | hunt_aimed | A bolt big as a spear that crosses the arena, carries everything through and pins it (Rooted). |
| Blade Dancer (`blade_dancer`) | ranger | slash | 4 | 1 | area (spin) | hunt_dash | Dances through the crowd, untouchable, a whirl of knives cutting everyone you pass (Bleeding). |
| Blade Tornado (`blade_tornado`) | ranger | slash | 4 | 1 | projectile (knife) | hunt_orbit | A whirlwind of knives orbits you for five seconds, shredding and Marking everyone it touches. |
| Bolt Storm (`bolt_storm`) | ranger | pierce | 4 | 1 | projectile (arrow) | hunt_salvo | Fires a rapid stream of crossbow bolts that hits several times and makes the target bleed. Invulnerable during startup. |
| Chain of Heaven (`chain_of_heaven`) | ranger | holy | 4 | 1 | projectile (chain) | hunt_bind | The chain sash flies out and wraps everyone in a line: Rooted, dragged in and Marked. |
| Death From Above (`death_from_above`) | ranger | slash | 4 | 1 | area (sky_bolts) | hunt_ring_rain | Leaps high, untouchable, and throws a storm of axes down in a ring that Marks everything. |
| Final Contract (`final_contract`) | ranger | slash | 4 | 1 | strike shape (rush) | hunt_blink | Seals the contract: a blink, one perfect cut through the enemy and a Mark the whole party feeds on. |
| Final Judgment (`final_judgment`) | ranger | ki | 4 | 1 | melee shape (crescent) | hunt_crescent | One flawless cut, untouchable: the world splits along the scythe's arc and Marks the enemy for long. |
| Gale Arrow (`gale_arrow`) | ranger | pierce | 4 | 1 | projectile (arrow) | hunt_aimed | Fires a gusting arrow that hits several times, knocks back and causes bleeding; landing it briefly boosts your movement and attack speed. |
| Hidden Blade Barrage (`hidden_blade_barrage`) | ranger | slash | 4 | 1 | strike shape (rush) | hunt_blink | Teleports in, a blinding barrage of thrusts from every side, then a final cut that Marks deep. |
| &nbsp;&nbsp;then Hidden Blade Finish (`hidden_blade_barrage_finish`) |  | slash | 4 |  | strike shape (arc) | hunt_blink | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Hunter's Verdict (`hunters_verdict`) | ranger | pierce | 4 | 1 | projectile (arrow) | hunt_salvo | Five fast shots that each Mark the target deeper, then a kick that sends it flying. |
| &nbsp;&nbsp;then Hunter's Verdict Kick (`hunters_verdict_kick`) |  | pierce | 4 |  | melee shape (kick) | hunt_salvo | Strikes whatever is close in front of you. |
| Hunting Wires (`hunting_wires`) | ranger | pierce | 4 | 1 | projectile (chain) | hunt_bind | Lashes razor wire across the arena: it holds the nearest enemy fast (Rooted) and Marks them for long. |
| Lion Tamer (`lion_tamer`) | ranger | pierce | 4 | 1 | projectile (chain) | hunt_bind | A crack of a chain that wraps the enemy, drags them in, Roots and Marks them. |
| &nbsp;&nbsp;then Lion Tamer Slam (`lion_tamer_slam`) |  | pierce | 4 |  | melee shape (crash) | hunt_bind | Strikes whatever is close in front of you and leaves the target Staggered. |
| Moon Reaver (`moon_reaver`) | ranger | ki | 4 | 1 | projectile (crescent) | hunt_crescent | A giant crescent of black ki tears forward across the arena, cutting and Marking everything in its path. |
| Needle Rain (`needle_rain`) | ranger | nature | 4 | 1 | area (sky_bolts) | hunt_ring_rain | Leaps up and throws needles down in a ring around you, Poisoning everyone in it. |
| Net and Trident (`net_and_trident`) | ranger | pierce | 4 | 1 | projectile (chain) | hunt_bind | A wide net that Roots everyone it catches, followed by a javelin that pierces them all. |
| &nbsp;&nbsp;then Net and Trident Javelin (`net_and_trident_javelin`) |  | pierce | 4 |  | projectile (spear) | hunt_bind | Fires a shot down the line. |
| Perfect Kill (`perfect_kill`) | ranger | pierce | 4 | 1 | projectile (arrow) | hunt_aimed | One shot through the heart of the arena: it pierces everything and Marks it for the kill. |
| Rain of Hooks (`rain_of_hooks`) | ranger | pierce | 4 | 1 | area (vortex) | hunt_bind | Throws a ring of hooked chains around you that drag every enemy in close, Rooted and Marked. |
| Rain of Spears (`rain_of_spears`) | ranger | pierce | 4 | 1 | projectile (arrow_rain) | hunt_skyfall | Javelins rain on the nearest enemy for three seconds, pinning and Marking all under them. |
| Reaping Season (`reaping_season`) | ranger | ki | 4 | 1 | projectile (crescent) | hunt_orbit | Crescents of ki orbit you for six seconds, reaping and Marking whoever comes close. |
| Strafing Run (`strafing_run`) | ranger | pierce | 4 | 1 | strike shape (rush) | hunt_dash | Sprints straight through the enemy, flinging knives as you pass and making them bleed; landing it grants Strafing Run, boosting your movement and attack speed for a few seconds. |
| Thousand Knives (`thousand_knives`) | ranger | pierce | 4 | 1 | strike shape (lance) | hunt_flurry | Steps in hurling a rapid stream of knives point-blank that keeps the target close, ending in a heavy throw that knocks them away and leaves them staggered. |
| &nbsp;&nbsp;then Thousand Knives Finisher (`thousand_knives_finisher`) |  | pierce | 4 |  | strike shape (lance) | hunt_flurry | Strikes whatever is close in front of you and leaves the target Staggered. |
| Twin Fangs (`twin_fangs`) | ranger | pierce | 4 | 1 | projectile (arrow) | hunt_salvo | Looses two fast arrows in quick succession; the second knocks the target back and makes them bleed. |
| &nbsp;&nbsp;then Twin Fangs (second) (`twin_fangs_second`) |  | pierce | 4 |  | projectile (arrow) | hunt_salvo | Fires a shot down the line and leaves the target Bleeding. |
| Vanishing Assault (`vanishing_assault`) | ranger | slash | 4 | 1 | strike shape (rush) | hunt_blink | Vanishes, reappears behind the enemy and stabs, three times from three sides, then Marks it. |
| &nbsp;&nbsp;then Vanishing Assault Second (`vanishing_assault_second`) |  | slash | 4 |  | strike shape (rush) | hunt_blink | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Vanishing Assault Third (`vanishing_assault_second_third`) |  | slash | 4 |  | strike shape (rush) | hunt_blink | Strikes whatever is close in front of you. |
| Wolf Pack Volley (`wolf_pack_volley`) | ranger | pierce | 4 | 1 | projectile (arrow) | hunt_salvo | Eight arrows that curve after the nearest enemy one after another, each one Marking it. |
| Absolute Zero (`absolute_zero`) | assassin | ice | 5 | 2 | area (frost) | hunt_frost | Freezes the area around you in a burst of extreme cold that locks foes in long hitstun and chills them, slowing their movement and actions. |
| Eclipse (`eclipse`) | assassin | arcane | 5 | 2 | projectile (rune) | hunt_eclipse | Swallows the sun: a vast black eclipse sits on the arena for six seconds, freezing and cutting everyone, every hit Marking them. |
| Nightfall Execution (`nightfall_execution`) | assassin | arcane | 5 | 2 | strike shape (rush) | new_moon | Vanishes into a very long dash that strikes the first enemy reached for huge damage and poisons them; landing it grants Wraith Veil: faster movement and attacks, cheaper costs. |
| Umbral Ascension (`umbral_ascension`) | assassin | slash | 5 | 3 | area (shockwave) | hunt_form | You melt into shadow: your Combo cuts with a kris's chain and your Unique blooms a Death Lotus, for Stamina. |
| Frost Flurry (`frost_flurry`) | assassin | ice | 4 | 1 | strike shape (arc) | hunt_flurry | Steps in with a quick flurry of cold stabs that holds the target close, finishing with a Shattering Stab that knocks them away and makes them bleed. |
| &nbsp;&nbsp;then Shattering Stab (`frost_flurry_finisher`) |  | ice | 4 |  | strike shape (arc) | hunt_flurry | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Frozen Waltz (`frozen_waltz`) | assassin | ice | 4 | 1 | strike shape (arc) | hunt_flurry | Glides forward into a three-step blade dance; the wide finale knocks the target away and makes them bleed. |
| &nbsp;&nbsp;then Frozen Waltz Turn (`frozen_waltz_second`) |  | ice | 4 |  | strike shape (arc) | hunt_flurry | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Frozen Waltz Finale (`frozen_waltz_finale`) |  | ice | 4 |  | strike shape (arc) | hunt_flurry | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Hail of Knives (`hail_of_knives`) | assassin | ice | 4 | 1 | projectile (knife) | hunt_salvo | Throws a fan of knives that hits several times and makes the target bleed. |
| Nine Tails (`nine_tails`) | assassin | fire | 4 | 1 | projectile (orb) | hunt_orbit | A great shadow fox circles you, its nine tails lashing everything near for six seconds and Marking it. |
| Shadow Dance (`shadow_dance`) | assassin | arcane | 4 | 1 | strike shape (rush) | hunt_dash | Dashes from shadow to shadow across the arena, untouchable, cutting everyone in your path and leaving dark pools. |
| Winter Moon (`winter_moon`) | assassin | ice | 4 | 1 | projectile (crescent) | hunt_crescent | Sends out a crescent wave of frost that hits several times and chills the target, slowing their movement and actions. |

### Specials

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Afterimage Strike (`afterimage_strike`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Dashes through the enemy so fast you leave an afterimage, cutting them on the way (Bleeding). |
| Arrow Rain (`arrow_rain`) | ranger | pierce | 3 |  | projectile (arrow_rain) | hunt_sp_trap | Rains a volley of arrows on an area well ahead of you, hitting several times. |
| Assassinate (`assassinate`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Appears behind the nearest enemy, untouchable, and drives the blade in: a huge hit that Marks for long. |
| Backflip Shot (`backflip_shot`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Backflips out of reach, untouchable, and fires a shot on the way. |
| Caltrop Ring (`caltrop_ring`) | ranger | slash | 3 |  | projectile (thorns) | hunt_sp_trap | Scatters caltrops in a ring around you that stay five seconds, Slowing and Marking whoever steps on them. |
| Chain Sash Lash (`chain_sash`) | ranger | pierce | 3 |  | projectile (chain) | hunt_sp_bind | Whips the chain sash out at a distance; it wraps the target's legs, roots them and Marks them. |
| Chakram Storm (`chakram_storm`) | ranger | slash | 3 |  | projectile (chakram) | hunt_sp_orbit | Two chakrams circle you, cutting anything that comes near for four seconds. |
| Counter Shot (`counter_shot`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Twists aside, invulnerable as it starts, and fires a crossbow bolt point-blank that hits hard with knockback, but is punished if it whiffs. |
| Crane's Hook (`crane_hook`) | ranger | slash | 3 |  | strike shape (arc) | hunt_sp_bind | Hooks the scythe's blade behind the enemy and yanks them right up to you, Marked. |
| Crescent Moon Flash (`crescent_moon_flash`) | ranger | ki | 3 |  | area (sweep) | hunt_sp_crescent | Flash steps behind the enemy, untouchable, and three crescents of ki cross where they stood. |
| Dead Aim (`dead_aim`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Aims for one breath and fires a piercing shot across the arena that Marks everything it goes through. |
| Death Lotus (`death_lotus`) | ranger | slash | 3 |  | area (spin) | hunt_sp_throw | Spins on one heel and lets knives fly in every direction: whoever they hit is Marked. |
| Death Sentence (`death_sentence`) | ranger | ki | 3 |  | projectile (clap) | hunt_sp_crescent | Points the scythe at the nearest enemy and passes sentence: a crescent of ki falls on them and Marks them for long. |
| Disengage (`disengage`) | ranger | pierce | 3 |  | cast only | hunt_sp_buff | Leaps back out of reach, invulnerable, then boosts your attack and movement speed for about ten seconds. |
| Eagle Eye (`eagle_eye`) | ranger | pierce | 3 |  | cast only | hunt_sp_buff | Fixes your eyes on the prey: boosts your attack and movement speed for a long while. |
| Falcon Dive (`falcon_dive`) | ranger | pierce | 3 |  | strike shape (rush) | hunt_sp_dash | Leaps over the enemy and stabs down from above, untouchable in the air, landing behind them. |
| Fan of Blades (`fan_of_blades`) | ranger | slash | 3 |  | projectile (twin_knife) | hunt_sp_throw | Throws five knives in a wide fan that leave everything they cut Bleeding. |
| Ghost Feint (`ghost_feint`) | ranger | arcane | 3 |  | cast only | hunt_sp_buff | A feint that leaves the enemy swinging at nothing: untouchable for a moment, then faster and cheaper for a while. |
| Ghost Kunai (`ghost_kunai`) | ranger | arcane | 3 |  | projectile (knife) | hunt_sp_throw | Throws a kunai that splits in flight and pierces everything in a line, Marking them all. |
| Hamstring Bolt (`hamstring_bolt`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | A low shot at the legs that Slows the target and Marks it for the party. |
| Hatchet Toss (`hatchet_toss`) | ranger | slash | 3 |  | projectile (axe) | hunt_sp_throw | Spins a hatchet at the enemy that Marks it for the crowd. |
| Heartseeker (`heartseeker`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Looses a fast piercing arrow that can hit twice. |
| Hunter's Mark (`hunters_mark`) | ranger | pierce | 3 |  | projectile (knife) | hunt_sp_throw | A fast flicked knife that Marks the target: the whole party hits it harder for six seconds. |
| Hunting Ground (`hunting_ground`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_trap | Scatters caltrops along your dash; the trail stays five seconds, cutting and Slowing whoever crosses it. |
| Hurricane Throw (`hurricane_throw`) | ranger | slash | 3 |  | projectile (axe) | hunt_sp_orbit | Two spinning axes circle you for four seconds, cutting and Marking anything that comes near. |
| Izuna Drop (`izuna_drop`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Blinks onto the enemy, grabs them, spins up into the air and drives them into the floor. |
| &nbsp;&nbsp;then Izuna Drop Slam (`izuna_drop_drop`) |  | slash | 1 |  | area (quake) | hunt_sp_dash | Hits everything around you and leaves the target Staggered. |
| Javelin Pin (`javelin_pin`) | ranger | pierce | 3 |  | projectile (spear) | hunt_sp_bind | Hurls a javelin that pins the target to the ground (Rooted) and Marks it. |
| Knifepoint Rush (`knifepoint_rush`) | ranger | pierce | 3 |  | strike shape (rush) | hunt_sp_dash | Blinks forward blade first, untouchable, slipping through the enemy and cutting as you pass. |
| Lunge (`lunge`) | ranger | pierce | 3 |  | strike shape (lance) | hunt_sp_dash | Darts forward and stops on contact, making the target bleed; landing it boosts your attack and movement speed for a while. |
| Mark for Death (`mark_for_death`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | A slow, careful shot that pins the target (Rooted) and Marks it deep: the whole party hits it much harder. |
| Moment of the Hunt (`moment_of_the_hunt`) | ranger | pierce | 3 |  | strike shape (rush) | hunt_sp_dash | Time slows for you: a dash that Marks the prey deeply and leaves you blindingly fast for a while. |
| Moon Fang (`moon_fang`) | ranger | ki | 3 |  | projectile (crescent) | hunt_sp_crescent | Swings the scythe so fast the arc flies off as a crescent of ki, cutting through everything in a line. |
| Pinning Shot (`pinning_shot`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Fires a fast arrow that roots the target in place; contact briefly boosts your attack and movement speed. |
| Poison Cloud (`poison_cloud`) | ranger | nature | 3 |  | projectile (flames) | hunt_sp_trap | Shoots a gas arrow at the nearest enemy; the cloud stays four seconds, Poisoning and Marking all inside. |
| Reaper's Waltz (`reapers_waltz`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Dances through foes spinning the scythe like a wheel, cutting again and again, then a last cut that Marks. |
| &nbsp;&nbsp;then Reaper's Waltz Mark (`reapers_waltz_mark`) |  | slash | 1 |  | area (sweep) | hunt_sp_dash | Hits everything around you and leaves the target Staggered. |
| Retiarius Net (`net_throw`) | ranger | pierce | 3 |  | projectile (chain) | hunt_sp_bind | Casts a weighted net that tangles the enemy where they stand (Rooted). |
| Retreating Shot (`retreating_shot`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Hops backward while firing a fast arrow, creating space as you shoot. |
| Rolling Volley (`rolling_volley`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_dash | Rolls forward through enemies, untouchable, and shoots three times as you come up. |
| Sand Kick (`sand_kick`) | ranger | blunt | 3 |  | area (gale) | hunt_sp_crescent | Kicks sand in the enemy's eyes and hops back: they're Slowed and Marked. |
| Scythe Vault (`scythe_vault`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Pole-vaults forward on the scythe, untouchable in the air, slicing through everyone in the way. |
| Shadow Step (`hunters_shadow_step`) | ranger | arcane | 3 |  | strike shape (rush) | hunt_sp_dash | Vanishes and reappears a few steps ahead, untouchable the whole way. |
| Skirmish Throw (`skirmish_throw`) | ranger | pierce | 3 |  | projectile (knife) | hunt_sp_throw | Darts forward and flicks a weighted knife as you close in; it staggers the target (slowed movement and actions). |
| Snap Shot (`snap_shot`) | ranger | pierce | 3 |  | projectile (arrow) | hunt_sp_shot | Fires a very fast crossbow bolt that makes the target bleed; contact briefly boosts your attack and movement speed. |
| Snare Wire (`snare_wire`) | ranger | pierce | 3 |  | projectile (chain) | hunt_sp_bind | Throws a weighted wire that wraps the enemy's legs (Rooted). |
| Tempest Step (`tempest_step`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Blinks back and forth through the enemy three times, untouchable, cutting each pass. |
| &nbsp;&nbsp;then Tempest Step Back (`tempest_step_back`) |  | slash | 1 |  | strike shape (rush) | hunt_sp_dash | Strikes whatever is close in front of you. |
| &nbsp;&nbsp;then Tempest Step Last (`tempest_step_back_last`) |  | slash | 1 |  | strike shape (rush) | hunt_sp_dash | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Thousand Cuts (`thousand_cuts`) | ranger | slash | 3 |  | strike shape (rush) | hunt_sp_dash | Vanishes and reappears behind the enemy in a blur of steel: a flurry of cuts, then the Mark. |
| &nbsp;&nbsp;then Thousand Cuts Mark (`thousand_cuts_mark`) |  | slash | 1 |  | strike shape (arc) | hunt_sp_dash | Strikes whatever is close in front of you and leaves the target Bleeding. |
| Thousand Needles (`thousand_needles`) | ranger | pierce | 3 |  | projectile (knife) | hunt_sp_throw | A blur of needles that hits the target eight times in a heartbeat and Marks it. |
| Trident Hook (`trident_hook`) | ranger | pierce | 3 |  | projectile (chain) | hunt_sp_bind | Snags the enemy with a hook on a chain and reels them in for the kill. |
| Vaulting Shot (`vaulting_shot`) | ranger | pierce | 3 |  | strike shape (rush) | hunt_sp_dash | Rolls low through the enemy, briefly invulnerable, and shoots into them point-blank as you pass. |
| Venom Trap (`venom_trap`) | ranger | nature | 3 |  | projectile (thorns) | hunt_sp_trap | Tosses a trap at the nearest enemy that stays five seconds, Poisoning whoever steps in it. |
| Viper Knife (`viper_knife`) | ranger | nature | 3 |  | projectile (knife) | hunt_sp_throw | A flick of a venom-coated knife that Poisons and Marks whoever it hits. |
| Volley of Axes (`volley_of_axes`) | ranger | slash | 3 |  | projectile (axe) | hunt_sp_throw | Throws three axes in a spread that cut everything they cross (Bleeding). |
| Wire Trap (`wire_trap`) | ranger | pierce | 3 |  | projectile (thorns) | hunt_sp_trap | Strings razor wire at the nearest enemy's feet for four seconds: whoever crosses it bleeds and is Marked. |
| Frost Crescent (`frost_crescent`) | assassin | ice | 3 |  | projectile (crescent) | hunt_sp_crescent | Hurls a crescent of frost that hits twice and chills the target, slowing their movement and actions. |
| Hoarfrost Sigil (`hoarfrost_sigil`) | assassin | ice | 3 |  | projectile (rune) | hunt_sp_trap | Places a frost sigil a short way ahead that chills whoever touches it; a hit briefly speeds up your movement and attacks. |
| Kunai Rain (`kunai_rain`) | assassin | pierce | 3 |  | projectile (arrow_rain) | hunt_sp_trap | Leaps up and fans a rain of kunai down on the nearest enemy, Marking them; shadow lingers where they fall. |
| Night Incarnate (`night_incarnate`) | assassin | arcane | 3 |  | cast only | hunt_sp_buff | Becomes the night itself: untouchable for a moment, then much faster on your feet and cheaper to fight. |
| Raven Scout (`raven_scout`) | assassin | arcane | 3 |  | projectile (orb) | hunt_sp_orbit | A raven circles you for five seconds, then dives at whatever comes near and Marks it. |
| Rime Knife (`rime_knife`) | assassin | ice | 3 |  | projectile (knife) | hunt_sp_throw | Throws a very fast, short-range icy knife that chills the target, slowing their movement and actions. |
| Shadow Clones (`shadow_clones`) | assassin | arcane | 3 |  | projectile (twin_knife) | hunt_sp_orbit | Splits into three shadow clones that circle you for five seconds, slashing whoever comes near and Marking them. |
| Shadow Step (`shadow_step`) | assassin | arcane | 3 |  | strike shape (rush) | hunt_sp_dash | Dashes through the enemy while briefly invulnerable, hitting on the way; landing it speeds up your movement and attacks for a while. |
| Shatter (`shatter`) | assassin | ice | 3 |  | area (frost) | hunt_sp_crescent | Smashes the ground around you, hitting nearby enemies hard, knocking them away and making them bleed. |
| Wraith Thrust (`wraith_thrust`) | assassin | arcane | 3 |  | strike shape (rush) | hunt_sp_dash | A long, briefly invulnerable lunging thrust that stops on contact, hits very hard and knocks the target far back. |

## Faith: Cleric and Crusader (`stages/group_faith.gd`)

### Supers

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Avatar of Light (`avatar_of_light`) | cleric | holy | 5 | 3 | area (shockwave) | faith_ascension | You become an avatar of light: your Combo strikes with a sceptre's chain and your Unique calls a Column of Judgment, for Stamina. |
| Divine Intervention (`divine_intervention`) | cleric | holy | 5 | 2 | area (holy_light) | faith_divine | Bursts with divine light around you that heals you, blasts foes away and burns them, then grants Divine Grace: refilled Stamina and Mana, extra poise and cheaper costs. |
| Divine Resurrection (`divine_resurrection`) | cleric | holy | 5 | 2 | area (holy_light) | faith_divine | Heaven answers: you and every ally near are healed to the brim, untouchable for a moment, and a column of light erases everything around you. |
| Heaven's Verdict (`heavens_verdict`) | cleric | holy | 5 | 2 | projectile (pillar) | faith_pillar | Brings down a column of holy fire at range that hits many times and burns; landing it grants Zealous Fervor, faster attacks and bonus hit damage for a long while. |
| Holy Inferno (`holy_inferno`) | cleric | fire | 5 | 2 | projectile (flames) | faith_blaze | A pillar of holy fire swallows the arena around you for eight seconds: it heals you once and burns every enemy. |
| Host of Angels (`host_of_angels`) | cleric | holy | 5 | 2 | projectile (spark) | faith_wheel | Twelve angels of light circle you in a great wheel for eight seconds, striking every enemy that comes near. |
| Palm of Heaven (`buddhas_palm`) | cleric | holy | 5 | 2 | projectile (clap) | faith_descend | A colossal palm of light comes down on the nearest enemy, crushing everything under it, and mends you greatly. |
| Requiem of Light (`requiem_of_light`) | cleric | holy | 5 | 2 | area (holy_light) | faith_divine | Sings a requiem of light that floods the area around you for a long time, pulling foes in, hitting repeatedly and burning them. Invulnerable throughout. |
| Revelation (`revelation`) | cleric | holy | 5 | 2 | projectile (pillar) | faith_divine | The last book opens: heaven's light falls on the whole area for six seconds, burning foes and mending you deeply. |
| Sanctuary (`sanctuary`) | cleric | holy | 5 | 2 | projectile (rune) | faith_sanctum | A dome of light rises around you for eight seconds: it burns every enemy inside, and every second it heals you and every ally under it. |
| Angelic Descent (`angelic_descent`) | cleric | holy | 4 | 1 | area (holy_light) | faith_wings | Rises on wings, untouchable, and comes down far ahead in a pillar of light that heals you. |
| Choir of Halos (`choir_of_halos`) | cleric | holy | 4 | 1 | projectile (crescent) | faith_wheel | Two rings of halos circle you for six seconds, burning and pushing back everything they touch. |
| Exorcism (`exorcism`) | cleric | holy | 4 | 1 | area (nova) | faith_nova | A blinding nova around you that hits over and over and hurls every enemy out of it. |
| Flagellant's Fury (`flagellants_fury`) | cleric | holy | 4 | 1 | strike shape (arc) | faith_strike | Steps in with a long-reaching whip flurry that holds the target in place, finishing with a Final Lash that knocks them away and sets them burning. |
| &nbsp;&nbsp;then Final Lash (`flagellants_fury_finisher`) |  | holy | 4 |  | strike shape (arc) | faith_strike | Strikes whatever is close in front of you and leaves the target Burning. |
| Hallowed Circle (`hallowed_circle`) | cleric | holy | 4 | 1 | projectile (rune) | faith_sanctum | A great circle of light around you for five seconds: it burns every enemy in it and heals you and every ally inside, every second. |
| Hammer of Dawn (`hammer_of_dawn`) | cleric | holy | 4 | 1 | projectile (meteor) | faith_descend | A giant hammer of light falls on the nearest enemy and roots everything in the crater. |
| Heaven's Gate (`heavens_gate`) | cleric | holy | 4 | 1 | projectile (rune) | faith_heavens | Opens a gate of light on the nearest enemy: it drags them in, burns them for four seconds and heals you. |
| Heaven's Thunder (`heavens_thunder`) | cleric | lightning | 4 | 1 | projectile (lightning) | faith_heavens | Opens heaven's gate over the nearest enemy: lightning rains on the area for three seconds. |
| Hymn of Dawn (`hymn_of_dawn`) | cleric | holy | 4 | 1 | area (nova) | faith_nova | Sings the dawn hymn: a burst of morning light around you that burns foes and mends you greatly. |
| Hymn of the Faithful (`hymn_of_the_faithful`) | cleric | holy | 4 | 1 | cast only | faith_blessing | Sings a hymn that refills your Stamina and, for several seconds, grants extra poise and cheaper Skills. |
| Judgment Day (`judgment_day`) | cleric | holy | 4 | 1 | projectile (pillar) | faith_pillar | Three great pillars of light hammer the nearest enemy one after another, the last throwing them off the screen. |
| &nbsp;&nbsp;then Judgment Day Second (`judgment_day_second`) |  | holy | 4 |  | projectile (pillar) | faith_pillar | Calls a strike down in front of you. |
| &nbsp;&nbsp;then Judgment Day Last (`judgment_day_second_last`) |  | holy | 4 |  | projectile (pillar) | faith_pillar | Calls a strike down in front of you. |
| Last Rites (`last_rites`) | cleric | holy | 4 | 1 | projectile (pillar) | faith_pillar | Reads the last rites over the nearest enemy: a column of light falls on them, burning long, and mends you and every ally near. |
| Nirvana Wheel (`nirvana_wheel`) | cleric | fire | 4 | 1 | area (nova) | faith_wheel | The wheel of rebirth turns: a ring of holy fire throws every enemy back, Burning, and mends you and every ally inside. |
| Rain of Light (`rain_of_light`) | cleric | holy | 4 | 1 | projectile (arrow_rain) | faith_heavens | Spears of light rain on the nearest enemy for four seconds, rooting everyone under them. |
| Rapture (`rapture`) | cleric | holy | 4 | 1 | projectile (rune) | faith_sanctum | Lifts every enemy around you on chains of light (Rooted), heals you and burns them for three seconds. |
| Ray of Absolution (`ray_of_absolution`) | cleric | holy | 4 | 1 | projectile (beam) | faith_ray | Projects a holy beam that hits several times and binds the target in place; landing it grants Aegis of Faith, extra poise for several seconds. |
| Sacred Flames (`sacred_flames`) | cleric | fire | 4 | 1 | projectile (flames) | faith_blaze | A wide circle of sacred fire around you for five seconds that heals you and burns every enemy in it. |
| Sanctuary (`sanctuary_of_light`) | cleric | holy | 4 | 1 | area (holy_light) | faith_nova | Releases a burst of holy light around you that heals you, pushes enemies back and roots them in place. |
| Sanctum Circle (`sanctum_circle`) | cleric | sacred | 4 | 1 | projectile (rune) | faith_sanctum | Draws a circle of holy script around you for five seconds: foes inside burn and are Slowed, and every hit mends you. |
| Second Life (`second_life`) | cleric | holy | 4 | 1 | cast only | faith_blessing | Heals you deeply and blesses you: harder hits, steady footing and full Mana for a while. |
| Seraph's Descent (`seraphs_descent`) | cleric | holy | 4 | 1 | area (holy_light) | faith_wings | Leaps forward through enemies and crashes down in a fiery holy burst that damages the area around you and sets foes burning. |
| Seraph's Wrath (`seraphs_wrath`) | cleric | holy | 4 | 1 | projectile (pillar) | faith_pillar | Calls six pillars of holy fire around the nearest enemy, one after another. |
| Temple of Dawn (`temple_of_dawn`) | cleric | holy | 4 | 1 | projectile (rune) | faith_sanctum | Raises a temple of light around you for five seconds: foes inside burn, and you are mended greatly. |
| Triune Pillars (`triune_pillars`) | cleric | holy | 4 | 1 | projectile (pillar) | faith_pillar | Calls down three pillars of light, each one farther ahead than the last; the third knocks back and sets the target burning. |
| &nbsp;&nbsp;then Second Pillar (`triune_pillars_second`) |  | holy | 4 |  | projectile (pillar) | faith_pillar | Calls a strike down in front of you. |
| &nbsp;&nbsp;then Third Pillar (`triune_pillars_third`) |  | holy | 4 |  | projectile (pillar) | faith_pillar | Calls a strike down in front of you and leaves the target Burning. |
| Crusade (`crusade`) | crusader | fire | 5 | 2 | strike shape (rush) | faith_strike | Charges far forward and smites the first enemy hit, setting them burning, then grants Crusade: refilled Stamina, extra poise, cheaper costs and bonus hit damage. |
| Pyre (`pyre`) | crusader | fire | 5 | 2 | area (flames) | faith_blaze | Engulfs the area around you in a lasting holy blaze that burns foes repeatedly and heals you a lot. Invulnerable throughout. |
| Sun Champion (`sun_champion`) | crusader | blunt | 5 | 3 | area (shockwave) | faith_ascension | The sun crowns you: your Combo swings a censer flail's chain and your Unique brings down the Hammer of Faith, for Stamina. |
| Sunfall (`sunfall`) | crusader | holy | 5 | 2 | projectile (meteor) | faith_pillar | Drops a column of sunfire at range that hits several times and sets the target burning. |
| The Last Crusade (`last_crusade`) | crusader | fire | 5 | 2 | area (quake) | faith_nova | Heaven and steel: healed, you smash the earth in a cross of holy fire that erases everything around. |
| Aegis of Flame (`aegis_of_flame`) | crusader | fire | 4 | 1 | area (flames) | faith_blessing | Bursts into flames around you, hitting and burning nearby enemies, then keeps a fiery aura that adds poise and bonus damage for about 16 seconds. |
| Cleansing Fire (`cleansing_fire`) | crusader | fire | 4 | 1 | projectile (beam) | faith_ray | Sends a wave of holy fire forward that hits several times and sets the target burning. Invulnerable at the start. |
| Dawn of the Crusade (`dawn_of_the_crusade`) | crusader | fire | 4 | 1 | projectile (fireball) | faith_ray | A sun rises behind you: holy fire floods the arena ahead and you are healed as it burns. |
| Divine Verdict (`divine_verdict`) | crusader | holy | 4 | 1 | strike shape (arc) | faith_strike | A lunging strike that pulls the target in, followed by a large holy burst that knocks enemies away and sets them burning. |
| &nbsp;&nbsp;then Divine Verdict Burst (`divine_verdict_burst`) |  | holy | 4 |  | area (nova) | faith_strike | Hits everything around you and leaves the target Burning. |
| Super Fireball (`super_fireball`) | crusader | fire | 4 | 1 | projectile (fireball) | faith_ray | Unleashes a huge, fast fireball beam that hits several times. Invulnerable at the start. |
| Unbroken Vow (`unbroken_vow`) | crusader | holy | 4 | 1 | cast only | faith_blessing | Swears an unbreakable vow before the party: a deep heal for you and every ally near, and harder hits for a while. |
| Zealot's Fury (`zealots_fury`) | crusader | fire | 4 | 1 | strike shape (arc) | faith_strike | A rapid flurry of blows ending in a fiery finisher that knocks the target far back and sets them burning. |
| &nbsp;&nbsp;then Zealot's Fury Finisher (`zealots_fury_finisher`) |  | fire | 4 |  | strike shape (arc) | faith_strike | Strikes whatever is close in front of you and leaves the target Burning. |

### Specials

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Aegis of Faith (`aegis_of_faith`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | Wraps you in a protective aura for about 16 seconds, giving extra poise so hits are less likely to stagger you. |
| Bell of Judgment (`bell_of_judgment`) | cleric | holy | 3 |  | projectile (clap) | faith_sp_pillar | A great bronze bell of light drops on the nearest enemy and rings, Staggering everyone near. |
| Benediction (`benediction`) | cleric | sacred | 3 |  | cast only | faith_sp_emblem | A long blessing read aloud: it mends you and every ally near, then lets you move faster for a while. |
| Benediction (`mending_benediction`) | cleric | holy | 3 |  | area (holy_light) | faith_sp_burst | A blessing that heals you and blasts enemies close around you, pushing them back. |
| Blessed Armor (`blessed_armor`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | Your armor glows: a heal, then steadier footing and cheaper costs for a while. |
| Burning Ground (`burning_ground`) | cleric | fire | 3 |  | projectile (flames) | faith_sp_zone | Sets the ground around you alight for four seconds: it burns every enemy who stands on it. |
| Cathedral Beam (`cathedral_beam`) | cleric | holy | 3 |  | projectile (beam) | faith_sp_bolt | Holds the book high: a beam of cathedral light pierces everything in a line, and its glow mends you. |
| Chains of Light (`chains_of_light`) | cleric | holy | 3 |  | area (vortex) | faith_sp_burst | Chains of light shoot from the ground around you and drag every enemy near into your reach (Rooted). |
| Chains of Penance (`chains_of_penance`) | cleric | holy | 3 |  | projectile (chain) | faith_sp_bolt | Flings a quick holy chain that yanks the target toward you and roots them briefly. |
| Column of Judgment (`column_of_judgment`) | cleric | holy | 3 |  | projectile (pillar) | faith_sp_pillar | A column of light falls on the nearest enemy and keeps burning there for three seconds. |
| Consecrate (`consecrate`) | cleric | holy | 3 |  | projectile (rune) | faith_sp_zone | Blesses the ground around you for four seconds: it burns every enemy that stands on it. |
| Consecrated Ground (`consecrated_ground`) | cleric | holy | 3 |  | projectile (rune) | faith_sp_zone | Blesses a patch of ground in front of you that hits enemies standing in it several times and roots them. |
| Ember Censer (`ember_censer`) | cleric | fire | 3 |  | projectile (fireball) | faith_sp_bolt | Swings the censer and flings burning embers that set the enemy alight. |
| Flame Halo (`flame_halo`) | cleric | fire | 3 |  | projectile (fireball) | faith_sp_orbit | A halo of four flames circles you for five seconds, burning whoever comes close. |
| Halo of Light (`halo_of_light`) | cleric | holy | 3 |  | projectile (orb) | faith_sp_orbit | Three motes of light circle you for five seconds, burning whoever comes close. |
| Heal (`heal`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | Restores some of your Health and grants extra poise for several seconds so attacks don't make you flinch. |
| Heaven's Tether (`heavens_tether`) | cleric | holy | 3 |  | projectile (spear) | faith_sp_bolt | Throws a lance of light far ahead; it binds the target and drags them back toward you, mending you as it lands. |
| Holy Pillar (`holy_pillar`) | cleric | holy | 3 |  | projectile (pillar) | faith_sp_pillar | Calls down a pillar of holy light a short distance ahead that binds the target in place for a while. |
| Holy Spark (`holy_spark`) | cleric | holy | 3 |  | projectile (spark) | faith_sp_bolt | Flicks a spark of light that bursts on the enemy and sets them Burning. |
| Incense Trail (`incense_trail`) | cleric | fire | 3 |  | strike shape (rush) | faith_sp_rush | Walks a quick circle of prayer: burning incense stays on the floor behind you, and your steps mend you. |
| Judgment Bell (`judgment_bell`) | cleric | holy | 3 |  | area (shockwave) | faith_sp_bell3d | Rings a great bell of light: a wide shockwave that pushes everyone off and roots them. |
| Judgment Smite (`judgment_smite`) | cleric | holy | 3 |  | projectile (pillar) | faith_sp_pillar | A pillar of holy fire on the nearest enemy that pins them (Rooted). |
| Lantern Verse (`lantern_verse`) | cleric | holy | 3 |  | projectile (glyph) | faith_sp_orbit | A verse of light circles you for five seconds, burning foes that come close; each line also mends you. |
| Lightwing Dash (`lightwing_dash`) | cleric | holy | 3 |  | strike shape (rush) | faith_sp_rush | Glides forward on wings of light, untouchable for a moment, leaving a trail of holy fire. |
| Lumen Shard (`lumen_shard`) | cleric | holy | 3 |  | projectile (shard) | faith_sp_bolt | Fires a fast shard of light that knocks the target back slightly and binds them in place for a moment. |
| Martyr's Stand (`martyrs_stand`) | cleric | sacred | 3 |  | cast only | faith_sp_emblem | Plants your sceptre and kneels: a wave of light heals you and every ally near you, slow to cast. |
| Mending Light (`mending_light`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | A warm light washes over you and closes your wounds. |
| Miracle (`miracle`) | cleric | holy | 3 |  | area (holy_light) | faith_sp_burst | Calls a miracle down: a huge heal for you and every ally near, a moment untouchable, and a wave of light that throws every enemy back. |
| Miracle of Mending (`miracle_of_mending`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | A prayer that heals you for a large amount of Health. Deals no damage. |
| Penitent Prayer (`penitent_prayer`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | A short prayer between blows that heals you. |
| Pillar of Dawn (`pillar_of_dawn`) | cleric | holy | 3 |  | projectile (pillar) | faith_sp_pillar | A pillar of light falls on the nearest enemy and pins them there (Rooted). |
| Pillar of Judgment (`pillar_of_judgment`) | cleric | holy | 3 |  | projectile (pillar) | faith_sp_pillar | Calls down a pillar of light at a distance in front of you, striking hard wherever it lands. |
| Psalm of Mending (`psalm_of_mending`) | cleric | sacred | 3 |  | cast only | faith_sp_emblem | Reads a psalm aloud and light pours over you, mending your wounds. |
| Pyre of Faith (`pyre_of_faith`) | cleric | fire | 3 |  | projectile (flames) | faith_sp_zone | A pyre on the nearest enemy that burns five seconds; standing near it heals you as it lights. |
| Radiant Lance (`radiant_lance`) | cleric | holy | 3 |  | projectile (spear) | faith_sp_bolt | Hurls a lance of light that pierces every enemy in a line and sets them Burning. |
| Renewing Aura (`renewing_aura`) | cleric | holy | 3 |  | cast only | faith_sp_emblem | Heals you and wraps you in a calm aura that refills your Stamina and steadies you. |
| Sacred Brand (`sacred_brand`) | cleric | holy | 3 |  | projectile (rune) | faith_sp_zone | Brands a burning cross on the nearest enemy that keeps burning for three seconds. |
| Sacred Heart (`sacred_heart`) | cleric | holy | 3 |  | area (holy_light) | faith_sp_burst | A heart of light flares in your chest: a deep heal, and a burst that burns everything near. |
| Sacred Rebuke (`sacred_rebuke`) | cleric | holy | 3 |  | area (nova) | faith_sp_burst | An invulnerable holy burst around you that shoves enemies away; landing it grants a few seconds of extra poise. |
| Sacred Seal (`sacred_seal`) | cleric | sacred | 3 |  | projectile (rune) | faith_sp_zone | Stamps a seal of light under the nearest enemy that bursts and holds them fast (Rooted). |
| Saffron Ember (`saffron_ember`) | cleric | fire | 3 |  | projectile (fireball) | faith_sp_bolt | Flicks a burning prayer flame across the floor that sets the target Burning. |
| Sanctified Ground (`sanctified_ground`) | cleric | holy | 3 |  | projectile (rune) | faith_sp_zone | Draws a holy circle on the nearest enemy that stays five seconds, burning and rooting all inside. |
| Seraph Guard (`seraph_guard`) | cleric | holy | 3 |  | projectile (spark) | faith_sp_orbit | Six feathers of light circle you in a wide ring for six seconds, rooting whatever comes too close. |
| Shove of Faith (`shove_of_faith`) | cleric | holy | 3 |  | melee shape (palm) | faith_sp_strike | An open-palmed shove that throws the enemy back, Staggered, and heals you a little. |
| Storm Lotus (`storm_lotus`) | cleric | lightning | 3 |  | projectile (lightning) | faith_sp_pillar | Calls a bolt of heaven's lightning down on the nearest enemy, Staggering whoever stands there. |
| Sunlit Page (`sunlit_page`) | cleric | holy | 3 |  | projectile (pillar) | faith_sp_pillar | A page of the holy book unfolds into a pillar of sunlight on the nearest enemy that stays three seconds. |
| Sunrise Wheel (`sunrise_wheel`) | cleric | fire | 3 |  | projectile (fireball) | faith_sp_orbit | A wheel of holy fire spins around you for four seconds, burning everything that comes near. |
| Temple Bell (`temple_bell`) | cleric | holy | 3 |  | area (shockwave) | faith_sp_burst | Strikes the air like a temple bell, untouchable as it rings: a ring of light knocks close foes away and mends you. |
| Thousand Prayers (`thousand_prayers`) | cleric | holy | 3 |  | projectile (clap) | faith_sp_pillar | A thousand hands of light strike the area ahead, Staggering everyone in it, and the prayer mends you. |
| Vigil Flame (`vigil_flame`) | cleric | fire | 3 |  | cast only | faith_sp_emblem | Lights a sacred flame inside you: heals, then for a while your hits add holy fire. |
| Vow of Silence (`vow_of_silence`) | cleric | sacred | 3 |  | area (holy_light) | faith_sp_burst | A hush of holy light around you: untouchable as it starts, it Slows everyone near and mends you. |
| Warding Word (`warding_word`) | cleric | sacred | 3 |  | area (nova) | faith_sp_burst | Speaks a word of warding: untouchable as it starts, it shoves close foes away and mends you a little. |
| Wings of Mercy (`wings_of_mercy`) | cleric | holy | 3 |  | area (nova) | faith_sp_burst | Great wings open behind you: a burst of light that pushes foes away and heals you. |
| Avatar of Dawn (`avatar_of_dawn`) | crusader | fire | 3 |  | area (holy_light) | faith_sp_burst | Wings of fire open: you are healed, Hyperarmored, and a burst of holy flame throws every enemy back. |
| Burning Charge (`burning_charge`) | crusader | fire | 3 |  | strike shape (rush) | faith_sp_rush | Charges forward wreathed in flame, stopping on contact and setting the target burning. |
| Censer Storm (`censer_storm`) | crusader | fire | 3 |  | area (spin) | faith_sp_strike | Swings a censer all around you in a flurry of hits that sets nearby foes burning. |
| Falling Star (`falling_star`) | crusader | holy | 3 |  | area (nova) | faith_sp_burst | Leaps forward and crashes down like a falling star, hitting an area around the landing spot and setting foes burning. |
| Fireball (`fireball`) | crusader | fire | 3 |  | projectile (fireball) | faith_sp_bolt | Hurls a fireball that travels across the screen to hit foes at range. |
| Hallowed Embers (`hallowed_embers`) | crusader | fire | 3 |  | projectile (flames) | faith_sp_zone | Drops a patch of holy embers ahead that lingers, hitting up to three times and setting foes burning. |
| Holy Flail Spin (`holy_flail_spin`) | crusader | fire | 3 |  | area (spin) | faith_sp_strike | Whirls the flail around you, Hyperarmored, a ring of holy fire that burns everyone near. |
| Iron Saint (`iron_saint`) | crusader | holy | 3 |  | cast only | faith_sp_emblem | Becomes an iron saint: Hyperarmored for a moment, healed, then harder hits and big poise for a while. |
| Vow of the Martyr (`vow_of_the_martyr`) | crusader | holy | 3 |  | area (holy_light) | faith_sp_burst | Takes the blow and answers it: a Hyperarmored stance that heals you and ends in a crushing swing. |
| &nbsp;&nbsp;then Vow of the Martyr Answer (`vow_of_the_martyr_answer`) |  | holy | 1 |  | melee shape (crash) | faith_sp_burst | Strikes whatever is close in front of you and leaves the target Burning. |

## Wild: Druid, Monk, Neutral body Skills and trophies (`stages/group_wild.gd`)

### Supers

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Primal Ascension (`primal_ascension`) | druid | nature | 5 | 3 | area (shockwave) | wild_beast | The wild wakes in you: your Combo is a cudgel's chain and your Unique is Heartwood Slam, for Stamina. |
| Primal Hunt (`primal_hunt`) | druid | slash | 5 | 2 | strike shape (rush) | wild_beast | Pounces a long way forward onto the first enemy, dragging them close and poisoning them; landing it grants Alpha's Fury, faster movement and attacks plus bonus hit damage. |
| Rebirth of the Grove (`rebirth_of_the_grove`) | druid | nature | 5 | 2 | area (bloom) | wild_grove | Blooms the grove around you, blasting foes away and rooting them; landing it grants Barkskin, extra poise at a slight speed cost for a long while. |
| The World Tree (`world_tree`) | druid | nature | 5 | 2 | area (quake) | wild_grove | A colossal tree bursts up around you: you smash the earth, its roots crush and hold everything for six seconds. |
| &nbsp;&nbsp;then The World Tree Roots (`world_tree_roots`) |  | nature | 5 |  | projectile (thorns) | wild_grove | Calls a strike down in front of you and leaves the target Rooted. |
| Wrath of the Wild (`wrath_of_the_wild`) | druid | nature | 5 | 2 | area (thorns) | wild_grove | Unleashes nature's wrath over a very wide area for a long time, pulling foes in and poisoning them; landing it grants Wild Heart: refilled resources, poise and cheaper costs. |
| Bear Form (`bear_form`) | druid | slash | 4 | 1 | area (shockwave) | wild_beast | Transforms into a bear with a roar that hits and roots nearby foes; for a long while you gain poise and bonus hit damage but move a little slower. |
| Gaia's Wrath (`gaias_wrath`) | druid | nature | 4 | 1 | area (quake) | wild_grove | The earth answers: a slam that raises a forest of spikes, then roots everything around. |
| &nbsp;&nbsp;then Gaia's Wrath Roots (`gaias_wrath_roots`) |  | nature | 4 |  | projectile (thorns) | wild_grove | Calls a strike down in front of you and leaves the target Rooted. |
| Grizzly Rampage (`grizzly_rampage`) | druid | nature | 4 | 1 | strike shape (arc) | wild_beast | Calls the spirit bear to your side and mauls alongside it: a flurry, then a crushing blow. |
| &nbsp;&nbsp;then Grizzly Rampage Maul (`grizzly_rampage_maul`) |  | nature | 4 |  | projectile (orb) | wild_beast | Sends out a familiar that fights on its own and leaves the target Staggered. |
| Heartwood Impaler (`heartwood_impaler`) | druid | pierce | 4 | 1 | strike shape (lance) | wild_thorn | Lunges forward with a spear thrust that stops on contact, then bursts thorns along its length to root the target; landing it grants Barkskin, extra poise at a slight speed cost. |
| &nbsp;&nbsp;then Thornburst (`heartwood_impaler_thornburst`) |  | nature | 4 |  | strike shape (arc) | wild_thorn | Strikes whatever is close in front of you and leaves the target Rooted. |
| Spirit Stampede (`spirit_stampede`) | druid | nature | 4 | 1 | projectile (stampede) | wild_beast | Sends a herd of spirit beasts charging forward that tramples the target several times and roots them. |
| Strangling Briars (`strangling_briars`) | druid | nature | 4 | 1 | projectile (thorns) | wild_thorn | Grows a thicket of briars at range that lashes repeatedly, pulls the target in and roots them. |
| Eye of the Storm (`eye_of_the_storm`) | monk | lightning | 5 | 2 | area (vortex) | tempest | Spins a whirlwind around you that pulls enemies in and cuts them repeatedly, then reaps them in a blast that knocks them away and staggers them. Invulnerable throughout. |
| &nbsp;&nbsp;then Harvest of Heaven (`eye_of_the_storm_reap`) |  | holy | 5 |  | area (spin) | tempest | Hits everything around you and leaves the target Staggered. |
| Nirvana Rush (`nirvana_rush`) | monk | lightning | 5 | 2 | strike shape (rush) | wild_rush | Dashes far forward into a rapid flurry of blows that sets the target burning; landing it grants Nirvana, extra poise and cheaper costs for a few seconds. |
| Samsara (`samsara`) | monk | ki | 5 | 2 | projectile (crescent) | wild_aura | The wheel of life and death: holy flames and crescents of ki circle you for eight seconds, Marking and burning, mending you as they cut. |
| Thousand Palms (`thousand_palms`) | monk | fire | 5 | 3 | area (shockwave) | wild_aura | Your body becomes the prayer: your Combo is a flurry of fists and your Unique turns the Sunrise Wheel, for Stamina. |
| Thunder God (`thunder_god`) | monk | lightning | 5 | 2 | area (sky_lightning) | wild_thunder | Calls down a thunderous blast around you that sends foes flying and burns them, then becomes the Thunder God: faster movement and attacks plus bonus hit damage for a long while. |
| Barrage (`barrage`) | monk | lightning | 4 | 1 | strike shape (arc) | wild_flurry | A rapid flurry of punches that hits many times, ending in a heavy finishing blow that sends the target flying. Invulnerable at the start. |
| &nbsp;&nbsp;then Barrage Finisher (`barrage_finisher`) |  | lightning | 4 |  | strike shape (arc) | wild_flurry | Strikes whatever is close in front of you. |
| Gale of the Ninth Heaven (`ninth_heaven_gale`) | monk | slash | 4 | 1 | projectile (tornado) | wild_beam | Sends a slow tornado forward that hits many times and roots the target; landing it briefly adds poise and makes Skills cheaper. |
| Harvest of Souls (`harvest_of_souls`) | monk | arcane | 4 | 1 | strike shape (rush) | wild_rush | Vaults across the arena reaping everyone in reach, Marking them, and each soul taken mends you. |
| Hundred Hand Prayer (`hundred_hand_prayer`) | monk | holy | 4 | 1 | melee shape (palm) | wild_flurry | A hundred hands of light pummel the enemy ahead, then the last one Marks them while the prayer mends you. |
| &nbsp;&nbsp;then Hundred Hand Seal (`hundred_hand_prayer_seal`) |  | holy | 4 |  | melee shape (palm) | wild_flurry | Heals you. |
| Hundred Hands of Heaven (`hundred_hands`) | monk | lightning | 4 | 1 | strike shape (arc) | wild_flurry | A blur of palm strikes that hits many times, ending in a burning finishing palm that knocks the target far back. |
| &nbsp;&nbsp;then Heaven's Palm (`hundred_hands_finisher`) |  | holy | 4 |  | strike shape (arc) | wild_flurry | Strikes whatever is close in front of you and leaves the target Burning. |
| Mantra of the Thunder King (`thunder_mantra`) | monk | lightning | 4 | 1 | projectile (lightning) | wild_thunder | Calls a thunderbolt down at a distance that hits hard and staggers the target, slowing them; landing it briefly adds poise and cheaper Skills. |
| Reaper's Tempest (`reapers_tempest`) | monk | slash | 4 | 1 | strike shape (rush) | wild_rush | Spins forward through enemies with the scythe, hitting many times and setting them burning. Invulnerable at the start. |
| Skyward Dragon (`skyward_dragon`) | monk | lightning | 4 | 1 | strike shape (arc) | wild_ascent | A rising dragon uppercut that hits several times and sets the target burning. Invulnerable at the start. |
| Sunfall Palm (`sunfall_palm`) | monk | holy | 4 | 1 | projectile (beam) | wild_beam | Fires a beam of sunlight from your palm that hits several times and roots the target; landing it adds poise and cheaper Skills for a while. |
| Cyclone Ascension (`cyclone_ascension`) | neutral | blunt | 5 | 2 | area (gale) | wild_ascent | Rises in a whirlwind of spinning kicks that hits everything around you six times, ending in a kick that sends the target flying. |
| &nbsp;&nbsp;then Cyclone Ascension Finisher (`cyclone_ascension_finisher`) |  | blunt | 5 |  | melee shape (kick) | wild_ascent | Strikes whatever is close in front of you and leaves the target Staggered. |
| Heaven-Splitting Roar (`heaven_splitting_roar`) | neutral | blunt | 5 | 2 | area (roar) | wild_roar | A roar that shakes the whole arena, blasting away and staggering every enemy in a huge area around you. |
| Inner Awakening (`inner_awakening`) | neutral | ki | 5 | 2 | area (chi) | wild_aura | Releases your inner energy in a burst that blasts enemies around you away, staggered; if it touches one, you awaken: refilled Stamina and Mana, faster attacks and movement, more poise and cheaper costs for a long while. |
| One-Inch Finale (`one_inch_finale`) | neutral | ki | 5 | 2 | melee shape (fist) | wild_grab | A point-blank punch with the whole body behind it, launching the target across the arena, staggered, with a huge hitstun. |
| Phoenix Dive (`phoenix_dive`) | neutral | ki | 5 | 2 | melee shape (kick) | wild_ascent | Leaps high and far, crashing down in a burst of ki that hits everything around the landing and binds enemies in place. |
| &nbsp;&nbsp;then Phoenix Dive Crash (`phoenix_dive_crash`) |  | ki | 5 |  | area (quake) | wild_ascent | Hits everything around you and leaves the target Rooted. |
| Raging Demon (`raging_demon`) | neutral | ki | 5 | 2 | melee shape (crash) | wild_grab | Glides forward and seizes the first enemy it reaches, unleashing a storm of blows that ends in a staggering final strike. |
| &nbsp;&nbsp;then Raging Demon Flurry (`raging_demon_flurry`) |  | ki | 5 |  | area (chi) | wild_grab | Hits everything around you. |
| &nbsp;&nbsp;then Raging Demon Finisher (`raging_demon_finisher`) |  | ki | 5 |  | melee shape (fist) | wild_grab | Strikes whatever is close in front of you and leaves the target Staggered. |
| Giant Swing (`giant_swing`) | neutral | blunt | 4 | 1 | melee shape (crash) | wild_grab | Rushes in and grabs the first enemy it reaches, then swings them around, hitting everyone close and hurling them away staggered. Invulnerable at the start. |
| &nbsp;&nbsp;then Giant Swing Spin (`giant_swing_spin`) |  | blunt | 4 |  | area (gale) | wild_grab | Hits everything around you and leaves the target Staggered. |
| Hundred Hand Slap (`hundred_hand_slap`) | neutral | blunt | 4 | 1 | melee shape (palm) | wild_flurry | A blur of open-hand slaps that hits many times, ending in a palm strike that sends the target flying and staggered. Invulnerable at the start. |
| &nbsp;&nbsp;then Hundred Hand Slap Finisher (`hundred_hand_slap_finisher`) |  | ki | 4 |  | melee shape (palm) | wild_flurry | Strikes whatever is close in front of you and leaves the target Staggered. |
| Iron Body (`iron_body`) | neutral | ki | 4 | 1 | area (chi) | wild_aura | Tenses every muscle with a shout that blasts enemies around you back, then fights on with much more poise and faster attacks for a while. Invulnerable at the start. |
| Lightning Legs (`lightning_legs`) | neutral | lightning | 4 | 1 | melee shape (kick) | wild_flurry | Kicks so fast the legs blur, hitting everything in front of you ten times, then a last kick knocks the target away, staggered. Invulnerable at the start. |
| &nbsp;&nbsp;then Lightning Legs Finisher (`lightning_legs_finisher`) |  | lightning | 4 |  | melee shape (kick) | wild_flurry | Strikes whatever is close in front of you and leaves the target Staggered. |
| Lion's Roar (`lions_roar`) | neutral | blunt | 4 | 1 | projectile (roar) | wild_roar | Roars a huge wave of sound that rolls forward, hitting three times, pushing enemies back and staggering them. Invulnerable at the start. |
| Meteor Drop Kick (`meteor_drop_kick`) | neutral | blunt | 4 | 1 | melee shape (kick) | wild_rush | Leaps a long way feet first and crashes into the first enemy it reaches, sending them flying and staggered. Invulnerable at the start. |
| Pressure Points (`pressure_points`) | neutral | blunt | 4 | 1 | melee shape (fist) | wild_flurry | Steps in with quick jabs to the target's pressure points, ending in a strike that binds them in place. Invulnerable at the start. |
| &nbsp;&nbsp;then Pressure Points Finisher (`pressure_points_finisher`) |  | ki | 4 |  | melee shape (palm) | wild_flurry | Strikes whatever is close in front of you and leaves the target Rooted. |
| Spinning Bird Kick (`spinning_bird_kick`) | neutral | blunt | 4 | 1 | area (gale) | wild_ascent | Flips upside down and spins forward through enemies with whirling kicks, hitting everyone around you five times. Invulnerable at the start. |
| Spirit Cannon (`spirit_cannon`) | neutral | ki | 4 | 1 | projectile (beam) | wild_beam | Pours your ki into a huge beam that blasts far ahead, hitting five times and carrying the target with it, staggered. Invulnerable at the start. |
| Banshee Wail (`ghost_wail_skill`) | trophy | arcane | 5 | 3 | area (nova) | wild_roar | You shriek with the dead in your throat: a ring around you that staggers whoever it hits. |
| Bog Quake (`mire_pound_skill`) | trophy | nature | 5 | 3 | area (quake) | wild_slam | You slam both fists into the muck: a wide ring of poisonous mud. |
| Dread Lance (`dread_rend_skill`) | trophy | slash | 5 | 3 | strike shape (arc) | wild_lane | With both hands on the blade, a long thrust that tears through everything in front of you. |
| Fuse Line (`bomb_line_skill`) | trophy | fire | 5 | 3 | projectile (flames) | wild_lane | You plant three bombs in a row in front of you, and they go off one after another. |
| Pit Fire (`hellfire_slam_skill`) | trophy | fire | 5 | 3 | area (quake) | wild_slam | You drive the axe into the floor: a ring of hellfire around you that burns everything it touches. |
| Winter's Breath (`frost_breath_skill`) | trophy | ice | 5 | 3 | strike shape (lance) | wild_breath | You draw a deep breath, then freeze a long cone in front of you: it chills. |
| Ashen Whirl (`cinder_ring_skill`) | trophy | fire | 4 | 1 | area (flames) | wild_ring | You spin the scythe: a ring of cinders around you, and whoever it touches burns. |
| Axe Storm (`whirling_axes_skill`) | trophy | slash | 4 | 1 | area (spin) | wild_ring | You spin with the greataxe held out: a ring around you, and you stagger whoever it hits. |
| Dragon's Breath (`fire_breath_skill`) | trophy | fire | 4 | 1 | strike shape (lance) | wild_breath | You draw a deep breath, then burn a long cone in front of you: whoever it hits burns. |
| Gate Crusher (`breaching_slam_skill`) | trophy | blunt | 4 | 1 | area (quake) | wild_slam | You bring the hammer down like a battering ram: the floor cracks in a wide ring. |
| Glacier Slam (`frost_pound_skill`) | trophy | ice | 4 | 1 | area (quake) | wild_slam | You pound the floor: frost races out in a wide ring and chills everything in it. |
| Grasping Dead (`grave_circle_skill`) | trophy | arcane | 4 | 1 | projectile (thorns) | wild_ring | Bony hands claw out of the floor in a ring around you and hold whoever stands in it. |
| Hexing Ring (`curse_circle_skill`) | trophy | arcane | 4 | 1 | area (rune_ring) | wild_ring | A ring of curse bursts around you, shoving everyone back and slowing them. |
| Knight's Run (`grave_charge_skill`) | trophy | blunt | 4 | 1 | strike shape (rush) | wild_rush | You lower the sword and charge in a straight line: whatever stands in the lane is run over. |
| Magma Crash (`molten_slam_skill`) | trophy | fire | 4 | 1 | area (flames) | wild_slam | You drive the hammer into the floor: a ring of fire around you, and whoever it touches burns. |
| Mountain Quake (`ground_pound_skill`) | trophy | blunt | 4 | 1 | area (quake) | wild_slam | You bring both fists down: the floor heaves in a wide ring and staggers everything in it. |
| Powder Keg (`chain_blast_skill`) | trophy | fire | 4 | 1 | area (nova) | wild_slam | You set off the keg on your back: a huge burning ring around you. |
| Tomb Crash (`grave_slam_skill`) | trophy | blunt | 4 | 1 | area (quake) | wild_slam | You drive a halberd of bone into the ground: a ring of bone bursts around you. |
| Wyrm's Sweep (`tail_sweep_skill`) | trophy | slash | 4 | 1 | area (sweep) | wild_ring | You spin and sweep your tail round in a wide ring: jump back or be knocked flat. |

### Specials

| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |
|---|---|---|---|---|---|---|---|
| Barkskin (`barkskin`) | druid | nature | 3 |  | cast only | wild_sp_buff | Hardens your skin like bark for about 14 seconds, giving extra poise at the cost of slightly slower movement. |
| Blightspore (`blightspore`) | druid | nature | 3 |  | projectile (cloud) | wild_sp_glob | Releases a slow-drifting cloud of spores that hits repeatedly and poisons whoever it touches. |
| Briar Ward (`briar_ward`) | druid | nature | 3 |  | area (thorns) | wild_sp_orbit | Steps forward inside a ring of thorns that hits everyone around you many times in quick succession. |
| Earth Spike (`earth_spike`) | druid | nature | 3 |  | projectile (thorns) | wild_sp_grow | Stamps the ground and a spike of stone shoots up under the nearest enemy, launching them. |
| Entangling Roots (`entangling_roots`) | druid | nature | 3 |  | projectile (roots) | wild_sp_grow | Sends roots crawling forward that root the target in place; hitting grants a short burst of extra poise. |
| Feral Pounce (`feral_pounce`) | druid | slash | 3 |  | strike shape (rush) | wild_sp_rush | Leaps forward like a beast, stopping on contact; landing it gives you extra poise for about 14 seconds. |
| Pack Leader (`pack_leader`) | druid | nature | 3 |  | projectile (orb) | wild_sp_bolt | Howls for the pack: two spirit wolves hunt at your side, and you fight on Hyperarmored for a moment. |
| Primal Avatar (`primal_avatar`) | druid | nature | 3 |  | cast only | wild_sp_buff | Takes the shape of the great beast: long Hyperarmor, harder hits and faster steps for a while. |
| Thorn Lash (`thorn_lash`) | druid | nature | 3 |  | projectile (vine) | wild_sp_grow | Lashes out with a fast, short-range thorny vine that pulls the target toward you. |
| Ascending Dragon (`ascending_dragon`) | monk | lightning | 3 |  | strike shape (arc) | wild_sp_strike | A devastating rising uppercut, briefly invulnerable at the start, that punishes and reverses pressure. |
| Dragon Punch (`dragon_punch`) | monk | lightning | 3 |  | strike shape (arc) | wild_sp_strike | A rising uppercut that is briefly invulnerable at the start, ideal for reversing pressure; knocks the target back hard. |
| Enlightenment (`enlightenment`) | monk | ki | 3 |  | cast only | wild_sp_buff | Opens the third eye: faster moves and steps, and a little more damage on every hit for a while. |
| Harvest Moon (`harvest_moon`) | monk | slash | 3 |  | area (sweep) | wild_sp_orbit | A full circle of the scythe along the floor that drags foes in, Staggers and Marks them, and mends you. |
| Lightning Dash (`lightning_dash`) | monk | lightning | 3 |  | strike shape (rush) | wild_sp_rush | Dashes forward in a burst of lightning, passing through the enemy; making contact grants a few seconds of extra poise and cheaper Skill costs. |
| Lotus Breath (`lotus_breath`) | monk | ki | 3 |  | cast only | wild_sp_buff | A calm breath that refills your Stamina and lightens your step for a few seconds. |
| Reaping Gale (`reaping_gale`) | monk | slash | 3 |  | projectile (crescent) | wild_sp_wave | Swings the scythe to send a hard-hitting blade of wind flying forward. |
| Soul Lantern (`soul_lantern`) | monk | ki | 3 |  | projectile (orb) | wild_sp_bolt | Hangs a soul lantern on the scythe: three spirit flames orbit you, Marking and burning foes, mending you. |
| Thunderclap Palm (`thunderclap_palm`) | monk | lightning | 3 |  | area (nova) | wild_sp_burst | A palm strike that bursts with lightning all around you, pushing foes away and rooting them. |
| Whirling Reap (`whirling_reap`) | monk | slash | 3 |  | area (spin) | wild_sp_orbit | Spins the scythe around you, hitting nearby foes repeatedly and staggering them; contact grants brief extra poise and cheaper Skills. |
| Zephyr Step (`zephyr_step`) | monk | slash | 3 |  | strike shape (rush) | wild_sp_rush | An invulnerable backstep on the wind, followed by several seconds of extra poise and cheaper Skills. |
| Axe Kick (`axe_kick`) | neutral | blunt | 3 |  | melee shape (kick) | wild_sp_strike | Raises a leg high and brings the heel crashing down, a slow, heavy kick that staggers whoever it hits. |
| Battle Cry (`battle_cry`) | neutral | blunt | 3 |  | area (roar) | wild_sp_burst | Lets out a mighty shout that blasts nearby enemies back and dazes them, and steels you with extra poise for a few seconds. |
| Flying Knee (`flying_knee`) | neutral | blunt | 3 |  | melee shape (knee) | wild_sp_strike | Leaps forward knee first, stopping on the first enemy it meets with a crushing, heavy blow that leaves them staggered. |
| Force Palm (`force_palm`) | neutral | ki | 3 |  | projectile (palm) | wild_sp_wave | Thrusts an open palm that sends a short wave of force, shoving the target far back and dazing them. |
| Headbutt (`headbutt`) | neutral | blunt | 3 |  | melee shape (crash) | wild_sp_strike | Slams your forehead into an enemy right in front of you: a heavy blow that leaves them reeling. |
| Hurricane Kick (`hurricane_kick`) | neutral | blunt | 3 |  | area (gale) | wild_sp_orbit | Spins forward through enemies with whirling kicks, hitting everyone close around you three times. |
| Ki Wave (`ki_wave`) | neutral | ki | 3 |  | projectile (ki) | wild_sp_bolt | Gathers your inner energy in both hands and pushes it out as a slow ball of ki that flies a long way and leaves whoever it hits staggered. |
| Leg Sweep (`leg_sweep`) | neutral | blunt | 3 |  | area (sweep) | wild_sp_burst | Slides in low and sweeps a leg all around you, tripping everyone it hits so they can't walk for a moment. |
| Second Wind (`second_wind`) | neutral | ki | 3 |  | area (chi) | wild_sp_burst | Takes a deep breath that refills your Stamina, letting out a burst of ki that pushes close enemies away. |
| Somersault Kick (`somersault_kick`) | neutral | blunt | 3 |  | melee shape (kick) | wild_sp_strike | Flips backward with a rising kick, untouchable as it starts: a reversal that knocks attackers away, staggered. |
| Thunder Clap (`thunder_clap`) | neutral | lightning | 3 |  | projectile (clap) | wild_sp_wave | Claps your hands with a boom that bursts a step ahead of you, dazing and pushing back everyone caught in it. |
| Tiger Knuckle (`tiger_knuckle`) | neutral | blunt | 3 |  | melee shape (fist) | wild_sp_strike | Steps in with a straight punch that knocks the target back and leaves them staggered. |
| Axe Toss (`axe_toss_skill`) | trophy | slash | 3 |  | projectile (axe) | wild_sp_hurl | Hurls an axe down the line. |
| Battering Ram (`ram_charge_skill`) | trophy | blunt | 3 |  | strike shape (rush) | wild_sp_rush | You lower your shoulder and charge the length of the room, knocking down whatever is in the way. |
| Bladestorm (`bladestorm_skill`) | trophy | slash | 3 |  | area (spin) | wild_sp_orbit | Spins both cleavers: a ring of steel. |
| Bloodfire (`bloodfire_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_bolt | Spits a gout of burning blood down the line. |
| Brand (`brand_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_bolt | Throws a burning brand down the line: whoever it hits burns. |
| Bulwark Bash (`shield_bash_skill`) | trophy | blunt | 3 |  | strike shape (slam) | wild_sp_strike | You slam your shield into whoever is in front of you: it staggers. |
| Bulwark March (`shield_wall_skill`) | trophy | blunt | 3 |  | strike shape (rush) | wild_sp_rush | You raise a tower shield and walk forward: hits from the front bounce off. |
| Cinder Spit (`ember_spit_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_bolt | You spit a slow bolt of embers down the line: it burns whoever it hits. |
| Cold Gust (`wing_gust_skill`) | trophy | nature | 3 |  | projectile (tornado) | wild_sp_wave | You beat your wings: a cold gust rolls down the line and slows whoever it hits. |
| Conqueror's Charge (`warlords_charge_skill`) | trophy | blunt | 3 |  | strike shape (rush) | wild_sp_rush | You lower a shoulder and run a long lane through whatever is in the way, then stand staggered. |
| Crown Breaker (`skull_crusher_skill`) | trophy | blunt | 3 |  | area (quake) | wild_sp_slam | You raise your blade and slam it into the floor: a ring bursts around you. A heavy hit with a short wind-up. |
| Crown Fire (`crown_fire_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_bolt | Hurls fire from his crown: it bursts. |
| Dawn Breath (`dawn_breath_skill`) | trophy | holy | 3 |  | projectile (fireball) | wild_sp_bolt | You loose a bolt of golden fire down the line: it burns whoever it hits. |
| Drifting Soul (`soul_orb_skill`) | trophy | arcane | 3 |  | projectile (orb) | wild_sp_bolt | You let a pale orb drift forward: it bursts when its time is up. |
| Duellist's Lunge (`marrow_lunge_skill`) | trophy | pierce | 3 |  | strike shape (rush) | wild_sp_rush | A long lunge across the floor. |
| Ember Breath (`ember_breath_skill`) | trophy | fire | 3 |  | strike shape (lance) | wild_sp_strike | You draw a deep breath, then burn a long cone in front of you: it burns. |
| Femur Throw (`bone_toss_skill`) | trophy | blunt | 3 |  | projectile (boulder) | wild_sp_hurl | You hurl a spinning thigh bone down the line: heavy to catch. |
| Forge Wave (`fire_wave_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_wave | You sweep the hammer along the floor: a wall of fire runs down the line. |
| Fuse Toss (`bomb_lob_skill`) | trophy | fire | 3 |  | projectile (orb) | wild_sp_bolt | You lob a lit bomb a short way: it bursts after its fuse. |
| Gale Cry (`gale_cry_skill`) | trophy | nature | 3 |  | area (gale) | wild_sp_burst | You shriek: a ring of wind bursts round you. |
| Glacier Chunk (`ice_boulder_skill`) | trophy | ice | 3 |  | projectile (boulder) | wild_sp_hurl | You heave a block of ice: it shatters, and whoever it touches is slowed. |
| Grave Wail (`grave_wail_skill`) | trophy | arcane | 3 |  | projectile (roar) | wild_sp_wave | A wail of the dead down the line: it slows. |
| Grease Slop (`grease_slop_skill`) | trophy | nature | 3 |  | projectile (boulder) | wild_sp_glob | You fling a ladle of rancid grease: it bursts where it lands and slows whoever it touches. |
| Hex Bolt (`hex_bolt_skill`) | trophy | arcane | 3 |  | projectile (orb) | wild_sp_bolt | You gather a heavy bolt of curse and send it down the line; it poisons. |
| High Note (`high_note_skill`) | trophy | arcane | 3 |  | projectile (roar) | wild_sp_wave | A shrill note down the line: it slows. |
| Hoard Glob (`mud_glob_skill`) | trophy | nature | 3 |  | projectile (boulder) | wild_sp_glob | You spit a glob of midden: it bursts where it lands, and whoever it touches is slowed. |
| Ink Blot (`ink_blot_skill`) | trophy | arcane | 3 |  | projectile (orb) | wild_sp_bolt | A blot of black ink down the line: it slows. |
| Magma Lob (`magma_lob_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_glob | Lobs a blob of magma: it bursts. |
| Mire Spit (`bog_spit_skill`) | trophy | nature | 3 |  | projectile (boulder) | wild_sp_glob | You spit a ball of bog muck: it bursts, and whoever it touches is poisoned. |
| Mountain Slam (`mountain_slam_skill`) | trophy | blunt | 3 |  | area (quake) | wild_sp_slam | You bring both fists down: the floor heaves in a wide ring. |
| Mountain Toss (`boulder_throw_skill`) | trophy | blunt | 3 |  | projectile (boulder) | wild_sp_hurl | You heave a boulder: it rolls to a stop, and bursts into stone. |
| Pit Spit (`mud_spit_skill`) | trophy | nature | 3 |  | projectile (boulder) | wild_sp_glob | You spit a glob of mud down the line: it slows whoever it hits. |
| Rime Shard (`rime_shard_skill`) | trophy | ice | 3 |  | projectile (shard) | wild_sp_hurl | You throw a shard of ice down the line: it slows whoever it hits. |
| Ritual Ring (`flame_ring_skill`) | trophy | fire | 3 |  | area (flames) | wild_sp_orbit | You call a ring of ritual flame around you: it burns whoever it touches. |
| Rock Hurl (`rock_hurl_skill`) | trophy | blunt | 3 |  | projectile (boulder) | wild_sp_hurl | You sling a rock down the line: heavy to catch. |
| Rubble Spit (`rubble_spit_skill`) | trophy | blunt | 3 |  | projectile (boulder) | wild_sp_hurl | You spit a mouthful of cave rubble down the line: heavy to catch. |
| Scalding Gravy (`gravy_splash_skill`) | trophy | fire | 3 |  | area (nova) | wild_sp_burst | You upend a tureen: a ring of scalding gravy bursts around you. |
| Scale Hex (`scale_hex_skill`) | trophy | nature | 3 |  | projectile (orb) | wild_sp_bolt | You send a green hex down the line: it slows whoever it strikes. |
| Sentence (`sentence_skill`) | trophy | fire | 3 |  | projectile (orb) | wild_sp_bolt | A bolt of ash down the line: it burns. |
| Shard Spray (`ice_shards_skill`) | trophy | ice | 3 |  | projectile (shard) | wild_sp_hurl | You beat your wings and throw a spray of ice down the line: it chills whoever it hits. |
| Skull Bolt (`skull_bolt_skill`) | trophy | fire | 3 |  | projectile (orb) | wild_sp_bolt | A howling skull down the line: it burns. |
| Slag Lob (`slag_lob_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_glob | Flings a gob of slag: it bursts. |
| Spear of Bone (`bone_volley_skill`) | trophy | pierce | 3 |  | projectile (spear) | wild_sp_hurl | You hurl a bone spear down the line: heavy to catch. |
| Spore Cloud (`spore_puff_skill`) | trophy | nature | 3 |  | projectile (boulder) | wild_sp_glob | You breathe out a cloud of moss spores: it bursts a short way ahead and chokes whoever it touches. |
| Standard Stomp (`standard_stomp_skill`) | trophy | blunt | 3 |  | area (shockwave) | wild_sp_slam | Drives the pole into the ground: a ring of force. |
| Tinker's Net (`net_shot_skill`) | trophy | nature | 3 |  | projectile (vine) | wild_sp_grow | You fire a weighted net down the line: it roots whoever it hits. |
| Toll (`toll_skill`) | trophy | blunt | 3 |  | area (shockwave) | wild_sp_slam | Strikes the spade on the ground: a ring of shock round him. |
| Twin Chop (`gorrek_heavy_skill`) | trophy | slash | 3 |  | strike shape (lance) | wild_sp_strike | You bring both blades down in two heavy chops, one after the other, shoving whoever they hit. |
| Violet Ember (`ash_bolt_skill`) | trophy | fire | 3 |  | projectile (fireball) | wild_sp_bolt | You flick a bolt of violet fire down the line: whoever it hits burns. |
| Warchief's Leap (`savage_leap_skill`) | trophy | slash | 3 |  | strike shape (rush) | wild_sp_rush | You crouch, then leap a long way at whoever stands far from you and land with the axe. |
| Warden's Chain (`chain_lash_skill`) | trophy | fire | 3 |  | strike shape (lance) | wild_sp_strike | You crack a burning chain down a long line: heavy to catch. |
| Wing Buffet (`wing_buffet_skill`) | trophy | nature | 3 |  | area (nova) | wild_sp_burst | You spread your wings and beat them down: a wide ring knocks everyone back. |
