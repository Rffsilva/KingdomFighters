# Skill Charts

Every Skill's **star chart** values (see the [Skill design guide](../design/skill-design-guide.md)), so the next Skill can be compared with what each archetype already has. The `create-skill` Claude skill uses it to compare every new Skill.

Axes: **Dmg** Damage, **Cast** Cast time, **Rng** Range, **Area**, **Hit** Hitstun, **Dur** Duration, **Disp** Displacement, **Util** Utility, **Poise** (Specials only). **Budget** is the sum.

Scale: each axis is 0 to 10 (the user, 2026-10-16); Poise is light 0, medium 3, heavy 6 (the user).

Each Skill's primary **purpose** (combo starter, reversal, ...) is in [skill-purposes.md](skill-purposes.md); see the [design](../design/skill-purposes.md).

**Generated**: `python3 tools/skill_chart.py` scores every Skill a preset learns or the Training Room offers from its data and rewrites the tables below, plus `data/skill_charts.json`, the scores the Characters screen draws as each Skill's star chart. Run it after adding or changing a Skill. The breakpoints that turn the numbers into scores are at the top of the script (**Proposed**, set so the built Skills spread over the scale); an attack Skill is scored against a reference weapon with 15 base damage. Archetypes lists the presets that learn the Skill; "prototype" Skills are only in the Training Room's Character tab.

## Specials

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Faith | Cleric Lash | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Afterimage Strike | Ranger Bow, Ranger | Ranged | 6 | 8 | 6 | 5 | 3 | 0 | 2 | 5 | 0 | **35** |
| Arcane Beam | Wizard Staff, Wizard Wand | Magic | 5 | 4 | 6 | 2 | 5 | 0 | 1 | 4 | 3 | **30** |
| Arcane Bolt | Wizard | Magic | 3 | 6 | 9 | 2 | 3 | 0 | 3 | 0 | 0 | **26** |
| Arcane Funnels | Wizard | Magic | 7 | 3 | 10 | 1 | 2 | 5 | 2 | 0 | 3 | **33** |
| Arcane Lance | Wizard Wand | Magic | 10 | 1 | 8 | 1 | 6 | 0 | 4 | 0 | 6 | **36** |
| Arcane Nova | Wizard Staff, Wizard Wand | Magic | 8 | 2 | 0 | 7 | 4 | 0 | 7 | 4 | 3 | **35** |
| Arcane Orb | Wizard Wand | Magic | 10 | 2 | 7 | 2 | 4 | 0 | 1 | 2 | 0 | **28** |
| Arcane Rune | Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 3 | 3 | 3 | 3 | 7 | 3 | 4 | 4 | 3 | **33** |
| Arena Rush | Gladiator | Melee | 3 | 5 | 4 | 5 | 4 | 0 | 6 | 8 | 3 | **38** |
| Arrow Rain | Ranger Knives | Ranged | 1 | 4 | 3 | 5 | 6 | 0 | 1 | 0 | 3 | **23** |
| Ascending Dragon | Monk Scythe | Ranged | 9 | 4 | 1 | 4 | 4 | 0 | 7 | 0 | 6 | **35** |
| Assassinate | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 8 | 5 | 5 | 4 | 7 | 0 | 5 | 8 | 3 | **45** |
| Avalanche Charge | Barbarian | Melee | 7 | 4 | 7 | 5 | 5 | 1 | 6 | 8 | 6 | **49** |
| Avatar of Dawn | Crusader | Holy | 7 | 3 | 0 | 10 | 6 | 0 | 9 | 8 | 6 | **49** |
| Axe Kick | prototype | Neutral | 5 | 5 | 1 | 3 | 6 | 0 | 1 | 6 | 6 | **33** |
| Axe Toss | prototype | Neutral | 2 | 5 | 8 | 3 | 5 | 0 | 0 | 0 | 6 | **29** |
| Backflip Shot | Ranger | Ranged | 1 | 8 | 7 | 1 | 3 | 0 | 3 | 1 | 0 | **24** |
| Barkskin | Druid Spear | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Battering Ram | prototype | Neutral | 4 | 3 | 8 | 6 | 8 | 0 | 8 | 0 | 6 | **43** |
| Battle Cry | prototype | Neutral | 1 | 6 | 0 | 7 | 2 | 0 | 6 | 6 | 0 | **28** |
| Bear Charge | Druid | Melee | 3 | 5 | 5 | 5 | 5 | 0 | 7 | 8 | 3 | **41** |
| Beast Lunge | Druid | Melee | 3 | 6 | 4 | 3 | 4 | 0 | 6 | 0 | 0 | **26** |
| Bell of Judgment | Monk | Holy | 6 | 4 | 5 | 7 | 5 | 0 | 6 | 6 | 3 | **42** |
| Benediction | Cleric Lash | Holy | 5 | 2 | 0 | 7 | 6 | 0 | 4 | 3 | 3 | **30** |
| Benediction | Scholar | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **10** |
| Black Frost | Assassin | Magic | 2 | 7 | 0 | 7 | 3 | 0 | 5 | 7 | 0 | **31** |
| Black Hole | Wizard Staff, Wizard | Magic | 10 | 0 | 6 | 8 | 6 | 5 | 6 | 4 | 6 | **51** |
| Bladestorm | prototype | Neutral | 2 | 5 | 0 | 8 | 5 | 0 | 7 | 0 | 6 | **33** |
| Blessed Armor | Crusader | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **15** |
| Blightspore | Druid Spear, Druid Cudgel | Magic | 6 | 5 | 6 | 3 | 2 | 0 | 1 | 5 | 0 | **28** |
| Blink | Assassin Spellblade, Wizard Wand | Magic | 0 | 7 | 4 | 0 | 0 | 0 | 0 | 5 | 0 | **16** |
| Blink Nova | Wizard | Magic | 6 | 5 | 4 | 7 | 5 | 0 | 7 | 3 | 0 | **37** |
| Bloodfang Rend | Barbarian | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 5 | 4 | 3 | **36** |
| Bloodfire | prototype | Neutral | 5 | 4 | 9 | 4 | 4 | 0 | 0 | 3 | 6 | **35** |
| Bloodsand Maelstrom | Gladiator Axe, Gladiator | Melee | 6 | 4 | 2 | 8 | 4 | 0 | 4 | 7 | 6 | **41** |
| Boulder Hurl | Barbarian | Neutral | 7 | 1 | 6 | 5 | 6 | 0 | 6 | 6 | 6 | **43** |
| Boulder Toss | Barbarian Hammer, Druid Spear, Druid Cudgel | Neutral | 7 | 1 | 6 | 2 | 6 | 0 | 4 | 4 | 6 | **36** |
| Bramble Snare | Druid | Magic | 2 | 5 | 5 | 5 | 4 | 0 | 0 | 4 | 0 | **25** |
| Brand | prototype | Neutral | 5 | 5 | 8 | 3 | 4 | 0 | 0 | 3 | 6 | **34** |
| Briar Ward | Druid Spear | Magic | 1 | 4 | 1 | 7 | 5 | 0 | 2 | 0 | 3 | **23** |
| Bull Rush | Barbarian | Melee | 3 | 4 | 5 | 5 | 4 | 0 | 7 | 5 | 3 | **36** |
| Bulwark Bash | prototype | Neutral | 4 | 5 | 1 | 6 | 8 | 0 | 7 | 6 | 6 | **43** |
| Bulwark March | prototype | Neutral | 1 | 7 | 5 | 6 | 1 | 0 | 5 | 0 | 0 | **25** |
| Burning Charge | Crusader Morning Star | Melee | 7 | 4 | 3 | 4 | 6 | 0 | 7 | 3 | 3 | **37** |
| Burning Ground | Crusader | Holy | 8 | 5 | 0 | 7 | 2 | 5 | 2 | 3 | 0 | **32** |
| Caltrop Ring | Gladiator Axe, Gladiator | Ranged | 2 | 6 | 0 | 8 | 2 | 6 | 0 | 7 | 0 | **31** |
| Cathedral Beam | Scholar | Holy | 10 | 3 | 7 | 4 | 5 | 0 | 6 | 5 | 3 | **43** |
| Censer Storm | Crusader Morning Star | Melee | 7 | 3 | 0 | 7 | 4 | 0 | 1 | 3 | 3 | **28** |
| Chain Lightning | Wizard Staff, Wizard | Magic | 8 | 4 | 8 | 2 | 4 | 0 | 2 | 4 | 0 | **32** |
| Chain Sash Lash | Monk | Ranged | 1 | 7 | 4 | 1 | 2 | 0 | 2 | 5 | 0 | **22** |
| Chain Snap | Crusader | Melee | 2 | 6 | 2 | 3 | 5 | 0 | 6 | 0 | 0 | **24** |
| Chains of Light | Cleric | Holy | 2 | 4 | 0 | 9 | 5 | 0 | 7 | 4 | 3 | **34** |
| Chains of Penance | Cleric Sceptre, Cleric Lash | Holy | 5 | 3 | 7 | 2 | 7 | 0 | 7 | 4 | 3 | **38** |
| Chakram Storm | Ranger Bow, Ranger | Ranged | 7 | 6 | 10 | 2 | 2 | 5 | 3 | 4 | 0 | **39** |
| Champion's Gambit | Gladiator Axe, Gladiator | Melee | 7 | 5 | 4 | 7 | 5 | 0 | 5 | 7 | 3 | **43** |
| Chapter and Verse | Scholar | Holy | 8 | 8 | 10 | 7 | 4 | 6 | 7 | 4 | 3 | **57** |
| Cinder Spit | prototype | Neutral | 5 | 5 | 8 | 3 | 4 | 0 | 0 | 3 | 6 | **34** |
| Circle of Warding | Scholar Codex | Holy | 10 | 4 | 0 | 6 | 5 | 2 | 1 | 2 | 3 | **33** |
| Cold Gust | prototype | Neutral | 2 | 5 | 8 | 5 | 5 | 0 | 0 | 6 | 3 | **34** |
| Colossus Fist | Barbarian | Melee | 9 | 0 | 1 | 6 | 8 | 0 | 10 | 7 | 6 | **47** |
| Colossus Overhead | Gladiator | Melee | 7 | 1 | 1 | 5 | 7 | 0 | 6 | 8 | 6 | **41** |
| Column of Judgment | Cleric | Holy | 10 | 2 | 5 | 6 | 5 | 4 | 2 | 3 | 6 | **43** |
| Conqueror's Charge | prototype | Neutral | 3 | 3 | 7 | 6 | 7 | 0 | 7 | 0 | 6 | **39** |
| Consecrate | Cleric | Holy | 8 | 5 | 0 | 7 | 2 | 5 | 2 | 3 | 0 | **32** |
| Consecrated Ground | Cleric Lash | Holy | 5 | 4 | 1 | 6 | 3 | 3 | 0 | 4 | 0 | **26** |
| Counter Shot | Ranger Knives | Ranged | 6 | 4 | 2 | 2 | 6 | 0 | 7 | 1 | 6 | **34** |
| Crane's Hook | Monk | Ranged | 3 | 6 | 2 | 3 | 4 | 0 | 6 | 3 | 3 | **30** |
| Creeping Sigil | Scholar Codex | Magic | 8 | 5 | 7 | 3 | 4 | 0 | 2 | 0 | 3 | **32** |
| Crescent Moon Flash | Monk | Ranged | 2 | 5 | 4 | 8 | 5 | 0 | 5 | 5 | 3 | **37** |
| Crimson Gash | Gladiator Axe, Gladiator Halberd | Melee | 6 | 6 | 1 | 4 | 3 | 0 | 1 | 4 | 3 | **28** |
| Crowd Pleaser | Gladiator | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Crowd's Roar | Gladiator Halberd | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **9** |
| Crown Breaker | prototype | Neutral | 4 | 4 | 0 | 8 | 7 | 0 | 7 | 6 | 6 | **42** |
| Crown Fire | prototype | Neutral | 5 | 4 | 4 | 4 | 5 | 0 | 0 | 3 | 6 | **31** |
| Crusader's Charge | Crusader | Melee | 10 | 4 | 6 | 5 | 4 | 4 | 5 | 7 | 3 | **48** |
| Cyclone Slash | Barbarian Hammer, Gladiator Halberd | Melee | 3 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 6 | **32** |
| Dawn Breath | prototype | Neutral | 5 | 4 | 9 | 4 | 5 | 0 | 0 | 3 | 6 | **36** |
| Dead Aim | Ranger Bow, Ranger | Ranged | 10 | 3 | 10 | 2 | 5 | 0 | 5 | 5 | 3 | **43** |
| Death Lotus | Assassin | Ranged | 3 | 6 | 0 | 8 | 3 | 0 | 5 | 3 | 3 | **31** |
| Death Sentence | Monk Wraps, Monk | Ranged | 5 | 4 | 5 | 6 | 5 | 0 | 4 | 6 | 3 | **38** |
| Disengage | Ranger Knives | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **33** |
| Drifting Soul | prototype | Neutral | 3 | 5 | 4 | 3 | 6 | 0 | 0 | 6 | 6 | **33** |
| Duellist's Lunge | prototype | Neutral | 2 | 5 | 6 | 5 | 6 | 0 | 6 | 0 | 6 | **36** |
| Eagle Eye | Ranger Knives | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Earth Spike | Druid | Magic | 5 | 5 | 5 | 5 | 5 | 0 | 5 | 6 | 3 | **39** |
| Earthquake | Barbarian Maul, Barbarian Hammer, Druid Spear | Melee | 5 | 2 | 0 | 8 | 7 | 0 | 4 | 4 | 3 | **33** |
| Earthrender | Barbarian | Melee | 4 | 3 | 6 | 3 | 6 | 0 | 5 | 6 | 3 | **36** |
| Ember Breath | prototype | Neutral | 6 | 3 | 5 | 7 | 7 | 0 | 5 | 3 | 6 | **42** |
| Ember Censer | Crusader Flail, Crusader | Holy | 7 | 6 | 6 | 3 | 3 | 0 | 3 | 3 | 0 | **31** |
| Ember Motes | Wizard Staff, Wizard | Magic | 7 | 5 | 10 | 2 | 2 | 5 | 3 | 3 | 0 | **37** |
| Emperor's Decree | Gladiator | Melee | 7 | 5 | 6 | 6 | 6 | 0 | 5 | 9 | 6 | **50** |
| Enlightenment | Monk | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Entangling Roots | Druid Spear | Magic | 1 | 5 | 5 | 3 | 7 | 0 | 1 | 5 | 3 | **30** |
| Erratum | Scholar Scroll, Scholar | Magic | 10 | 4 | 5 | 8 | 3 | 5 | 4 | 6 | 0 | **45** |
| Executioner Drop | Gladiator | Melee | 6 | 3 | 4 | 5 | 6 | 0 | 5 | 5 | 3 | **37** |
| Falcon Dive | Ranger | Ranged | 3 | 8 | 5 | 5 | 3 | 0 | 3 | 2 | 0 | **29** |
| Falling Star | Crusader Flail, Crusader Morning Star | Melee | 6 | 1 | 3 | 7 | 7 | 0 | 4 | 3 | 6 | **37** |
| Familiar Tome | Scholar | Magic | 10 | 5 | 10 | 3 | 3 | 7 | 4 | 3 | 3 | **48** |
| Fan of Blades | Ranger Bow, Ranger | Ranged | 5 | 7 | 6 | 6 | 2 | 0 | 2 | 4 | 0 | **32** |
| Femur Throw | prototype | Neutral | 6 | 5 | 7 | 4 | 6 | 0 | 0 | 4 | 6 | **38** |
| Feral Pounce | Druid Spear | Melee | 1 | 7 | 3 | 4 | 5 | 0 | 2 | 5 | 3 | **30** |
| Fireball | prototype | Magic | 2 | 6 | 9 | 1 | 2 | 0 | 2 | 0 | 0 | **22** |
| Flame Halo | Crusader Flail, Crusader | Holy | 8 | 5 | 10 | 2 | 2 | 6 | 3 | 3 | 0 | **39** |
| Flame Stride | Wizard | Magic | 10 | 6 | 4 | 4 | 0 | 4 | 0 | 3 | 0 | **31** |
| Flying Knee | prototype | Neutral | 3 | 6 | 2 | 2 | 6 | 0 | 3 | 6 | 6 | **34** |
| Force Palm | prototype | Neutral | 3 | 6 | 3 | 3 | 4 | 0 | 7 | 6 | 3 | **35** |
| Force Push | Wizard | Magic | 3 | 4 | 5 | 5 | 4 | 0 | 10 | 0 | 0 | **31** |
| Forge Wave | prototype | Neutral | 6 | 5 | 8 | 5 | 6 | 0 | 0 | 3 | 6 | **39** |
| Frost Circle | Wizard Staff, Wizard | Magic | 6 | 4 | 5 | 6 | 2 | 4 | 0 | 6 | 0 | **33** |
| Frost Crescent | Assassin Spellblade | Magic | 5 | 4 | 7 | 3 | 6 | 0 | 1 | 6 | 3 | **35** |
| Fuse Toss | prototype | Neutral | 6 | 5 | 4 | 2 | 6 | 0 | 0 | 3 | 6 | **32** |
| Gale Cry | prototype | Neutral | 2 | 5 | 0 | 10 | 5 | 0 | 9 | 0 | 6 | **37** |
| Ghost Feint | Ranger | Neutral | 0 | 10 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **14** |
| Ghost Kunai | Assassin | Ranged | 2 | 7 | 7 | 2 | 3 | 0 | 3 | 3 | 0 | **27** |
| Glacier Chunk | prototype | Neutral | 3 | 4 | 4 | 5 | 7 | 0 | 0 | 6 | 6 | **35** |
| Glacier Spikes | Wizard Staff, Wizard | Magic | 8 | 3 | 7 | 4 | 5 | 0 | 3 | 4 | 3 | **37** |
| Glyph Bolt | Scholar Codex, Scholar Scroll | Magic | 8 | 6 | 8 | 1 | 4 | 0 | 1 | 3 | 0 | **31** |
| Grand Grimoire | Scholar | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **14** |
| Grave Wail | prototype | Neutral | 2 | 4 | 9 | 4 | 4 | 0 | 0 | 6 | 6 | **35** |
| Gravity Well | Wizard | Magic | 6 | 3 | 5 | 7 | 4 | 3 | 5 | 0 | 0 | **33** |
| Grease Slop | prototype | Neutral | 2 | 4 | 4 | 5 | 5 | 0 | 0 | 6 | 6 | **32** |
| Ground Slam | Barbarian Hammer, Crusader Morning Star, Druid Spear | Melee | 7 | 3 | 2 | 5 | 5 | 0 | 7 | 0 | 6 | **35** |
| Gut Cleave | Gladiator Axe, Gladiator | Melee | 6 | 5 | 1 | 4 | 5 | 0 | 5 | 4 | 0 | **30** |
| Gut Hook | Barbarian Maul, Barbarian | Melee | 5 | 6 | 1 | 3 | 5 | 0 | 6 | 4 | 0 | **30** |
| Hallowed Embers | Crusader Flail, Crusader Morning Star | Holy | 6 | 5 | 2 | 5 | 3 | 2 | 0 | 3 | 0 | **26** |
| Halo of Light | Cleric Sceptre, Cleric | Holy | 7 | 5 | 10 | 2 | 2 | 6 | 3 | 3 | 0 | **38** |
| Hammer of Faith | Crusader Flail, Crusader | Melee | 7 | 1 | 5 | 8 | 7 | 0 | 6 | 8 | 6 | **48** |
| Hamstring Bolt | Ranger Bow, Ranger | Ranged | 1 | 7 | 8 | 1 | 3 | 0 | 2 | 7 | 0 | **29** |
| Harvest Moon | Monk | Ranged | 3 | 4 | 0 | 7 | 4 | 0 | 4 | 7 | 3 | **32** |
| Hatchet Toss | Gladiator | Ranged | 2 | 7 | 7 | 2 | 3 | 0 | 3 | 3 | 0 | **27** |
| Headbutt | prototype | Neutral | 4 | 6 | 1 | 2 | 7 | 0 | 3 | 6 | 6 | **35** |
| Headsman's Cleave | Gladiator Halberd | Melee | 2 | 1 | 3 | 4 | 7 | 0 | 7 | 0 | 6 | **30** |
| Heal | Cleric Lash, Crusader Morning Star, Monk Scythe, Scholar Codex | Holy | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **10** |
| Heartseeker | Ranger Knives | Ranged | 2 | 1 | 10 | 1 | 7 | 0 | 4 | 0 | 6 | **31** |
| Heartwood Slam | Druid Cudgel, Druid | Melee | 7 | 1 | 5 | 8 | 7 | 0 | 4 | 7 | 6 | **45** |
| Heaven's Tether | Monk Wraps, Monk | Holy | 6 | 4 | 8 | 2 | 5 | 0 | 8 | 5 | 3 | **41** |
| Hex Bolt | prototype | Neutral | 6 | 5 | 8 | 3 | 5 | 0 | 0 | 5 | 6 | **38** |
| High Note | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Hoard Glob | prototype | Neutral | 2 | 4 | 9 | 4 | 4 | 0 | 0 | 6 | 6 | **35** |
| Hoarfrost Sigil | Assassin Spellblade | Magic | 1 | 3 | 2 | 3 | 7 | 2 | 1 | 7 | 3 | **29** |
| Holy Flail Spin | Crusader Flail, Crusader | Melee | 6 | 4 | 0 | 8 | 4 | 0 | 4 | 6 | 3 | **35** |
| Holy Pillar | Cleric Sceptre, Cleric Lash, Crusader Morning Star, Monk Wraps, Monk Scythe, Scholar Codex | Holy | 3 | 3 | 2 | 4 | 7 | 0 | 1 | 4 | 3 | **27** |
| Holy Spark | Cleric | Holy | 5 | 5 | 7 | 2 | 3 | 0 | 3 | 3 | 0 | **28** |
| Hunter's Mark | Ranger | Ranged | 1 | 8 | 8 | 1 | 2 | 0 | 2 | 4 | 0 | **26** |
| Hunting Ground | Ranger Bow, Ranger | Ranged | 6 | 8 | 5 | 3 | 0 | 7 | 0 | 7 | 0 | **36** |
| Hunting Owl | Scholar | Magic | 9 | 5 | 10 | 2 | 3 | 8 | 3 | 0 | 0 | **40** |
| Hurled Hatchet | Gladiator Halberd | Ranged | 6 | 7 | 8 | 1 | 4 | 0 | 4 | 0 | 3 | **33** |
| Hurricane Kick | prototype | Neutral | 4 | 7 | 2 | 5 | 2 | 0 | 2 | 6 | 3 | **31** |
| Hurricane Throw | Gladiator | Ranged | 8 | 6 | 10 | 3 | 3 | 5 | 3 | 3 | 3 | **44** |
| Incense Trail | Monk | Holy | 9 | 8 | 3 | 4 | 0 | 6 | 0 | 4 | 0 | **34** |
| Ink Blot | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Ink Bolt | Scholar Scroll, Scholar | Magic | 5 | 7 | 6 | 2 | 3 | 0 | 3 | 6 | 0 | **32** |
| Inscribed Ward | Scholar Codex | Holy | 4 | 3 | 0 | 6 | 5 | 0 | 7 | 6 | 3 | **34** |
| Iron Gut | Barbarian | Neutral | 3 | 8 | 0 | 7 | 4 | 0 | 7 | 6 | 6 | **41** |
| Iron March | Crusader | Melee | 3 | 5 | 4 | 5 | 4 | 0 | 5 | 5 | 3 | **34** |
| Iron Saint | Crusader | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **17** |
| Iron Skin | Barbarian Hammer | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Izuna Drop | Assassin | Ranged | 7 | 5 | 3 | 7 | 7 | 0 | 6 | 6 | 0 | **41** |
| Javelin Pin | Gladiator Axe, Gladiator | Ranged | 4 | 4 | 8 | 2 | 4 | 0 | 2 | 6 | 0 | **30** |
| Judgment Bell | Cleric Sceptre, Cleric | Holy | 3 | 3 | 0 | 8 | 4 | 0 | 6 | 4 | 3 | **31** |
| Judgment Smite | Crusader Flail, Crusader | Holy | 6 | 3 | 5 | 5 | 5 | 0 | 0 | 4 | 3 | **31** |
| Juggernaut | Barbarian | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **15** |
| Ki Wave | prototype | Neutral | 2 | 6 | 6 | 2 | 3 | 0 | 3 | 6 | 0 | **28** |
| Knifepoint Rush | Assassin | Ranged | 3 | 8 | 4 | 3 | 4 | 0 | 4 | 2 | 0 | **28** |
| Kunai Rain | Assassin | Ranged | 3 | 6 | 5 | 7 | 3 | 2 | 2 | 3 | 0 | **31** |
| Lantern Verse | Scholar Scroll, Scholar | Holy | 7 | 6 | 10 | 2 | 2 | 6 | 4 | 4 | 0 | **41** |
| Leap Slam | Barbarian Maul, Barbarian Hammer | Melee | 6 | 3 | 3 | 6 | 6 | 0 | 4 | 6 | 6 | **40** |
| Leg Sweep | prototype | Neutral | 2 | 6 | 1 | 6 | 5 | 0 | 2 | 4 | 3 | **29** |
| Lexicon Storm | Scholar | Magic | 9 | 4 | 10 | 2 | 3 | 6 | 5 | 0 | 3 | **42** |
| Lightning Dash | Monk Scythe | Neutral | 4 | 9 | 3 | 4 | 6 | 0 | 1 | 5 | 3 | **35** |
| Lightwing Dash | Cleric | Holy | 9 | 7 | 4 | 4 | 0 | 5 | 0 | 4 | 0 | **33** |
| Lotus Breath | Monk | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |
| Lumen Shard | Cleric Sceptre, Cleric Lash | Holy | 3 | 6 | 8 | 1 | 3 | 0 | 4 | 4 | 0 | **29** |
| Lunge | Gladiator Axe, Gladiator Halberd | Melee | 5 | 7 | 3 | 2 | 4 | 0 | 1 | 6 | 3 | **31** |
| Magic Missile | Assassin Spellblade, Assassin Kris, Assassin Twin Kris, Scholar Codex, Wizard Staff, Wizard Wand | Magic | 3 | 7 | 9 | 0 | 3 | 0 | 1 | 5 | 0 | **28** |
| Magma Lob | prototype | Neutral | 5 | 5 | 4 | 3 | 5 | 0 | 0 | 3 | 6 | **31** |
| Mana Surge | Wizard Wand | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Margin Notes | Scholar | Magic | 9 | 8 | 3 | 4 | 0 | 6 | 0 | 3 | 0 | **33** |
| Mark for Death | Ranger | Ranged | 2 | 4 | 8 | 1 | 4 | 0 | 2 | 6 | 0 | **27** |
| Martyr's Stand | Cleric | Holy | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **7** |
| Mauling Frenzy | Druid | Melee | 7 | 5 | 1 | 5 | 6 | 0 | 8 | 3 | 3 | **38** |
| Mending Light | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |
| Meteor Shower | Wizard | Magic | 9 | 2 | 6 | 7 | 4 | 4 | 3 | 3 | 3 | **41** |
| Miracle | Cleric | Holy | 5 | 1 | 0 | 10 | 6 | 0 | 9 | 7 | 6 | **44** |
| Miracle of Mending | Cleric Lash | Holy | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **8** |
| Mire Spit | prototype | Neutral | 7 | 5 | 4 | 5 | 6 | 0 | 0 | 5 | 6 | **38** |
| Mist Veil | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 8 | 5 | 5 | 8 | 2 | 5 | 2 | 6 | 0 | **41** |
| Moment of the Hunt | Ranger | Ranged | 4 | 9 | 5 | 5 | 4 | 0 | 2 | 9 | 0 | **38** |
| Moon Fang | Monk | Ranged | 3 | 6 | 6 | 4 | 4 | 0 | 4 | 3 | 0 | **30** |
| Morning Star Crush | Crusader Flail, Crusader | Melee | 6 | 2 | 0 | 7 | 6 | 0 | 5 | 8 | 3 | **37** |
| Mountain Shove | Barbarian | Melee | 2 | 5 | 1 | 5 | 4 | 0 | 10 | 0 | 3 | **30** |
| Mountain Slam | prototype | Neutral | 4 | 3 | 0 | 10 | 8 | 0 | 6 | 6 | 6 | **43** |
| Mountain Toss | prototype | Neutral | 4 | 4 | 4 | 5 | 7 | 0 | 0 | 0 | 6 | **30** |
| Night Incarnate | Assassin | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **16** |
| Nightmare Cat | Assassin | Magic | 10 | 5 | 10 | 3 | 3 | 8 | 3 | 5 | 3 | **50** |
| Oak Bash | Druid | Melee | 4 | 5 | 1 | 5 | 5 | 0 | 5 | 7 | 3 | **35** |
| Orbital Shards | Wizard Staff, Wizard | Magic | 6 | 4 | 10 | 2 | 2 | 6 | 3 | 6 | 0 | **39** |
| Overgrowth | Druid Cudgel, Druid | Magic | 10 | 3 | 5 | 8 | 4 | 6 | 2 | 4 | 3 | **45** |
| Owl Flight | Scholar | Magic | 10 | 4 | 10 | 2 | 3 | 7 | 3 | 6 | 3 | **48** |
| Pack Leader | Druid Cudgel, Druid | Magic | 10 | 5 | 10 | 2 | 2 | 8 | 2 | 6 | 3 | **48** |
| Page Wisp | Scholar Scroll, Scholar | Magic | 7 | 7 | 10 | 2 | 2 | 5 | 3 | 3 | 0 | **39** |
| Penitent Prayer | Crusader | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |
| Phoenix | Wizard | Magic | 10 | 3 | 10 | 3 | 3 | 9 | 4 | 3 | 3 | **48** |
| Piledriver | Barbarian Maul, Barbarian | Neutral | 7 | 5 | 0 | 7 | 7 | 0 | 8 | 6 | 3 | **43** |
| Pillar of Dawn | Cleric Sceptre, Cleric | Holy | 5 | 3 | 5 | 5 | 5 | 0 | 0 | 4 | 3 | **30** |
| Pillar of Judgment | Cleric Lash | Holy | 4 | 1 | 3 | 5 | 7 | 0 | 2 | 0 | 6 | **28** |
| Pinning Shot | Gladiator Axe, Gladiator Halberd, Monk Wraps, Monk Scythe, Ranger Bow, Ranger Knives | Ranged | 3 | 2 | 10 | 1 | 8 | 0 | 1 | 5 | 6 | **36** |
| Pit Spit | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Poison Cloud | Ranger Bow, Ranger | Ranged | 6 | 5 | 5 | 7 | 2 | 5 | 0 | 6 | 0 | **36** |
| Primal Avatar | Druid | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 9 | 0 | **17** |
| Primal Roar | Druid | Neutral | 4 | 5 | 0 | 8 | 5 | 0 | 8 | 8 | 6 | **44** |
| Prism Lance | Wizard | Magic | 10 | 1 | 9 | 6 | 6 | 0 | 8 | 0 | 6 | **46** |
| Psalm of Mending | Scholar | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **10** |
| Pyre of Faith | Crusader | Holy | 10 | 2 | 5 | 7 | 4 | 6 | 2 | 5 | 3 | **44** |
| Radiant Lance | Cleric Sceptre, Cleric | Holy | 10 | 4 | 8 | 2 | 4 | 0 | 4 | 3 | 3 | **38** |
| Raven Scout | Assassin | Magic | 6 | 6 | 10 | 2 | 2 | 6 | 2 | 2 | 0 | **36** |
| Reaper's Waltz | Monk Wraps, Monk | Ranged | 7 | 6 | 4 | 7 | 5 | 0 | 7 | 7 | 6 | **49** |
| Reaping Gale | Monk Scythe | Ranged | 5 | 4 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **30** |
| Reaping Hook | Gladiator Axe, Gladiator Halberd | Melee | 6 | 4 | 2 | 2 | 7 | 0 | 4 | 4 | 3 | **32** |
| Reaver Spin | Barbarian Maul, Barbarian | Melee | 6 | 4 | 0 | 7 | 4 | 0 | 3 | 7 | 3 | **34** |
| Renewing Aura | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Repulse | Wizard Wand | Magic | 4 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 3 | **30** |
| Retiarius Net | Gladiator | Ranged | 1 | 6 | 6 | 4 | 3 | 0 | 0 | 4 | 0 | **24** |
| Retreating Shot | Assassin Spellblade, Monk Scythe, Ranger Knives | Ranged | 3 | 7 | 9 | 0 | 4 | 0 | 3 | 0 | 0 | **26** |
| Rime Knife | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Ranged | 1 | 8 | 7 | 1 | 2 | 0 | 1 | 6 | 0 | **26** |
| Rime Shard | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Ritual Ring | prototype | Neutral | 5 | 4 | 0 | 9 | 5 | 0 | 8 | 3 | 6 | **40** |
| Rock Hurl | prototype | Neutral | 3 | 4 | 4 | 5 | 6 | 0 | 0 | 0 | 6 | **28** |
| Rolling Volley | Ranger | Ranged | 3 | 8 | 7 | 1 | 2 | 0 | 2 | 2 | 0 | **25** |
| Rubble Spit | prototype | Neutral | 2 | 5 | 4 | 4 | 6 | 0 | 0 | 0 | 6 | **27** |
| Sacred Brand | Crusader | Holy | 10 | 4 | 5 | 6 | 4 | 4 | 2 | 3 | 3 | **41** |
| Sacred Heart | Cleric Sceptre, Cleric | Holy | 6 | 3 | 0 | 8 | 4 | 0 | 5 | 6 | 3 | **35** |
| Sacred Rebuke | Cleric Lash | Holy | 3 | 1 | 0 | 7 | 7 | 0 | 7 | 3 | 3 | **31** |
| Sacred Rune | Scholar Codex, Scholar Scroll | Holy | 4 | 4 | 2 | 4 | 7 | 4 | 5 | 4 | 3 | **37** |
| Sacred Seal | Scholar Scroll, Scholar | Holy | 5 | 5 | 5 | 6 | 5 | 0 | 0 | 4 | 0 | **30** |
| Saffron Ember | Monk Wraps, Monk | Holy | 6 | 6 | 6 | 2 | 3 | 0 | 3 | 3 | 0 | **29** |
| Salamander | Wizard | Magic | 9 | 4 | 10 | 2 | 2 | 8 | 2 | 3 | 0 | **40** |
| Sanctified Ground | Cleric Sceptre, Cleric | Holy | 9 | 3 | 5 | 8 | 3 | 6 | 2 | 4 | 3 | **43** |
| Sand Kick | Gladiator | Neutral | 2 | 7 | 0 | 6 | 3 | 0 | 3 | 7 | 0 | **28** |
| Scalding Gravy | prototype | Neutral | 5 | 4 | 0 | 9 | 6 | 0 | 7 | 3 | 6 | **40** |
| Scale Hex | prototype | Neutral | 1 | 5 | 8 | 3 | 3 | 0 | 0 | 6 | 6 | **32** |
| Scythe Vault | Monk | Ranged | 4 | 6 | 5 | 5 | 5 | 0 | 5 | 2 | 3 | **35** |
| Second Wind | prototype | Neutral | 1 | 6 | 0 | 6 | 2 | 0 | 4 | 7 | 0 | **26** |
| Sentence | prototype | Neutral | 5 | 5 | 7 | 3 | 5 | 0 | 0 | 3 | 6 | **34** |
| Seraph Guard | Cleric Sceptre, Cleric | Holy | 7 | 3 | 10 | 2 | 3 | 7 | 5 | 4 | 3 | **44** |
| Serpent Coil | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 6 | 5 | 10 | 2 | 3 | 7 | 0 | 4 | 0 | **37** |
| Shadow Cat | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 9 | 6 | 10 | 2 | 2 | 7 | 1 | 4 | 0 | **41** |
| Shadow Clones | Assassin | Magic | 10 | 6 | 10 | 3 | 3 | 6 | 4 | 4 | 3 | **49** |
| Shadow Step | Assassin Spellblade | Magic | 1 | 7 | 4 | 4 | 4 | 0 | 2 | 5 | 3 | **30** |
| Shadow Step | Ranger | Neutral | 0 | 10 | 4 | 0 | 0 | 0 | 0 | 3 | 0 | **17** |
| Shard Spray | prototype | Neutral | 2 | 5 | 8 | 5 | 5 | 0 | 0 | 6 | 3 | **34** |
| Shatter | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Magic | 5 | 3 | 0 | 7 | 6 | 0 | 7 | 4 | 6 | **38** |
| Shatter the Wicked | Crusader Flail, Crusader | Melee | 8 | 4 | 1 | 5 | 7 | 0 | 10 | 8 | 3 | **46** |
| Shoulder Charge | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 3 | 6 | 3 | 4 | 5 | 0 | 7 | 2 | 3 | **33** |
| Shove of Faith | Cleric | Neutral | 2 | 6 | 0 | 4 | 3 | 0 | 8 | 6 | 0 | **29** |
| Skirmish Throw | Ranger Bow, Ranger Knives | Ranged | 3 | 7 | 4 | 2 | 5 | 0 | 4 | 6 | 3 | **34** |
| Skull Bolt | prototype | Neutral | 5 | 5 | 8 | 3 | 5 | 0 | 0 | 3 | 6 | **35** |
| Skull Cracker | Barbarian Maul, Barbarian | Melee | 4 | 6 | 0 | 4 | 5 | 0 | 3 | 6 | 0 | **28** |
| Skull Splitter | Barbarian Maul, Barbarian Hammer | Melee | 9 | 2 | 4 | 3 | 6 | 0 | 3 | 4 | 6 | **37** |
| Slag Lob | prototype | Neutral | 2 | 5 | 4 | 3 | 5 | 0 | 0 | 0 | 6 | **25** |
| Snap Shot | Ranger Bow, Ranger Knives | Ranged | 5 | 9 | 8 | 0 | 2 | 0 | 1 | 5 | 0 | **30** |
| Snare Wire | Ranger | Ranged | 1 | 7 | 7 | 2 | 3 | 0 | 0 | 4 | 0 | **24** |
| Somersault Kick | prototype | Neutral | 3 | 5 | 0 | 3 | 5 | 0 | 5 | 6 | 3 | **30** |
| Soul Lantern | Monk | Holy | 8 | 5 | 10 | 2 | 3 | 6 | 4 | 5 | 3 | **46** |
| Spark | Assassin Spellblade, Scholar Codex, Wizard Wand | Magic | 2 | 7 | 7 | 0 | 2 | 0 | 1 | 6 | 0 | **25** |
| Spear of Bone | prototype | Neutral | 3 | 5 | 8 | 5 | 6 | 0 | 0 | 0 | 6 | **33** |
| Spell Card | Scholar | Magic | 10 | 6 | 6 | 6 | 2 | 0 | 3 | 0 | 0 | **33** |
| Spirit Grizzly | Druid Cudgel, Druid | Magic | 10 | 3 | 10 | 4 | 5 | 8 | 5 | 6 | 3 | **54** |
| Spirit Owl | Wizard | Magic | 7 | 4 | 10 | 2 | 2 | 8 | 2 | 0 | 0 | **35** |
| Spore Cloud | prototype | Neutral | 6 | 5 | 4 | 4 | 5 | 0 | 0 | 5 | 6 | **35** |
| Standard Stomp | prototype | Neutral | 2 | 4 | 0 | 10 | 5 | 0 | 8 | 0 | 6 | **35** |
| Stomp | Barbarian Hammer, Crusader Morning Star, Druid Spear, Gladiator Halberd | Neutral | 3 | 6 | 0 | 6 | 5 | 0 | 2 | 2 | 3 | **27** |
| Stone Fling | Barbarian | Neutral | 3 | 5 | 6 | 2 | 4 | 0 | 5 | 0 | 0 | **25** |
| Storm Crow | Wizard | Magic | 9 | 4 | 10 | 2 | 3 | 8 | 2 | 4 | 0 | **42** |
| Storm Lotus | Monk Wraps, Monk | Holy | 7 | 4 | 5 | 5 | 4 | 0 | 3 | 6 | 3 | **37** |
| Storm of Leaves | Druid Cudgel, Druid | Magic | 10 | 4 | 5 | 7 | 3 | 4 | 2 | 4 | 3 | **42** |
| Sunlit Page | Scholar Scroll, Scholar | Holy | 10 | 4 | 5 | 7 | 4 | 4 | 2 | 3 | 3 | **42** |
| Sunrise Wheel | Monk | Holy | 9 | 4 | 10 | 3 | 3 | 5 | 5 | 3 | 3 | **45** |
| Suplex Quake | Barbarian Maul, Barbarian | Neutral | 7 | 5 | 0 | 7 | 8 | 0 | 9 | 6 | 3 | **45** |
| Swarm of Wasps | Druid Cudgel, Druid | Magic | 7 | 5 | 10 | 1 | 2 | 5 | 2 | 5 | 0 | **37** |
| Tempest Step | Ranger | Ranged | 7 | 8 | 5 | 5 | 5 | 0 | 5 | 6 | 0 | **41** |
| Temple Bell | Monk | Holy | 4 | 5 | 0 | 6 | 3 | 0 | 6 | 3 | 0 | **27** |
| Thorn Carpet | Druid | Magic | 9 | 7 | 4 | 4 | 0 | 6 | 0 | 5 | 0 | **35** |
| Thorn Lash | Druid Spear | Magic | 1 | 7 | 4 | 2 | 4 | 0 | 4 | 0 | 0 | **22** |
| Thousand Cuts | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 7 | 7 | 3 | 5 | 4 | 0 | 5 | 6 | 0 | **37** |
| Thousand Needles | Ranger | Ranged | 5 | 6 | 7 | 2 | 3 | 0 | 2 | 4 | 0 | **29** |
| Thousand Prayers | Monk Wraps, Monk | Holy | 10 | 3 | 4 | 8 | 5 | 1 | 4 | 7 | 6 | **48** |
| Throat Crusher | Barbarian | Neutral | 10 | 4 | 0 | 6 | 7 | 0 | 0 | 6 | 6 | **39** |
| Thumbs Down | Gladiator Axe, Gladiator | Melee | 9 | 4 | 1 | 5 | 7 | 0 | 7 | 6 | 6 | **45** |
| Thunder Clap | prototype | Neutral | 2 | 6 | 1 | 6 | 4 | 0 | 5 | 6 | 3 | **33** |
| Thunder Dome | Wizard | Magic | 8 | 2 | 5 | 7 | 4 | 4 | 3 | 4 | 3 | **40** |
| Thunderclap Palm | Monk Wraps, Monk Scythe | Holy | 8 | 4 | 0 | 6 | 6 | 0 | 7 | 4 | 3 | **38** |
| Tiger Knuckle | prototype | Neutral | 3 | 7 | 1 | 2 | 4 | 0 | 5 | 6 | 3 | **31** |
| Tinker's Net | prototype | Neutral | 1 | 4 | 8 | 3 | 3 | 0 | 0 | 4 | 6 | **29** |
| Titan Drop | Barbarian Maul, Barbarian | Melee | 7 | 1 | 5 | 8 | 7 | 0 | 6 | 8 | 6 | **48** |
| Toll | prototype | Neutral | 2 | 4 | 0 | 9 | 5 | 0 | 7 | 0 | 6 | **33** |
| Trident Hook | Gladiator | Ranged | 1 | 6 | 6 | 2 | 5 | 0 | 8 | 0 | 0 | **28** |
| Twin Chop | prototype | Neutral | 1 | 6 | 4 | 6 | 7 | 0 | 5 | 0 | 6 | **35** |
| Umbral Step | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 5 | 9 | 5 | 4 | 0 | 5 | 0 | 7 | 0 | **35** |
| Unyielding | Gladiator | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **17** |
| Vaulting Shot | Ranger Knives | Ranged | 3 | 7 | 3 | 4 | 6 | 0 | 1 | 2 | 3 | **29** |
| Venom Trap | Ranger | Ranged | 7 | 6 | 5 | 5 | 2 | 6 | 0 | 5 | 0 | **36** |
| Vigil Flame | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **13** |
| Vine Whip | Druid Cudgel, Druid | Magic | 5 | 5 | 6 | 2 | 5 | 0 | 8 | 4 | 0 | **35** |
| Violet Ember | prototype | Neutral | 5 | 5 | 8 | 5 | 6 | 0 | 0 | 3 | 6 | **38** |
| Viper Knife | Assassin | Ranged | 6 | 8 | 6 | 1 | 2 | 0 | 1 | 6 | 0 | **30** |
| Viper Nest | Assassin | Magic | 10 | 4 | 10 | 2 | 2 | 7 | 2 | 5 | 0 | **42** |
| Volley of Axes | Gladiator | Ranged | 7 | 5 | 7 | 5 | 3 | 0 | 3 | 4 | 3 | **37** |
| Vow of Silence | Scholar Scroll, Scholar | Holy | 2 | 6 | 0 | 8 | 3 | 0 | 4 | 7 | 0 | **30** |
| Vow of the Martyr | Crusader Flail, Crusader | Melee | 8 | 7 | 1 | 6 | 7 | 0 | 7 | 7 | 0 | **43** |
| War Cry | Barbarian Hammer, Crusader Morning Star | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **9** |
| War Stomp | Barbarian Maul, Barbarian | Neutral | 3 | 4 | 0 | 8 | 5 | 0 | 5 | 6 | 3 | **34** |
| Warchief's Leap | prototype | Neutral | 3 | 3 | 8 | 6 | 7 | 0 | 7 | 0 | 6 | **40** |
| Warden's Chain | prototype | Neutral | 6 | 4 | 5 | 6 | 7 | 0 | 10 | 3 | 6 | **47** |
| Warding Word | Scholar | Holy | 1 | 6 | 0 | 6 | 3 | 0 | 6 | 3 | 0 | **25** |
| Whirling Halberd | Gladiator | Melee | 6 | 4 | 0 | 8 | 4 | 0 | 4 | 7 | 3 | **36** |
| Whirling Reap | Monk Wraps, Monk Scythe | Ranged | 5 | 3 | 0 | 7 | 6 | 0 | 1 | 7 | 6 | **35** |
| Wildcat | Druid | Magic | 10 | 5 | 10 | 2 | 2 | 7 | 2 | 4 | 0 | **42** |
| Wing Buffet | prototype | Neutral | 3 | 4 | 0 | 9 | 7 | 0 | 8 | 6 | 6 | **43** |
| Wings of Mercy | Cleric | Holy | 3 | 4 | 0 | 8 | 4 | 0 | 7 | 4 | 3 | **33** |
| Wire Trap | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 4 | 6 | 4 | 6 | 2 | 5 | 0 | 5 | 0 | **32** |
| Wolf Companion | Druid Cudgel, Druid | Magic | 8 | 5 | 10 | 2 | 2 | 8 | 2 | 4 | 0 | **41** |
| Worldbreaker Swing | Barbarian | Melee | 7 | 1 | 0 | 8 | 7 | 0 | 10 | 6 | 6 | **45** |
| Worldsplitter Flail | Crusader | Melee | 7 | 1 | 0 | 9 | 7 | 0 | 10 | 6 | 6 | **46** |
| Worldtree Spear | Druid | Melee | 10 | 3 | 7 | 4 | 6 | 0 | 7 | 0 | 6 | **43** |
| Wraith Thrust | Assassin Spellblade | Ranged | 8 | 4 | 4 | 3 | 6 | 0 | 7 | 1 | 3 | **36** |
| Zephyr Step | Monk Scythe | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Absolute Zero | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Magic | 2 | 6 | 0 | 9 | 10 | 0 | 2 | 7 | **36** |
| Aegis of Flame | Crusader Flail, Crusader Morning Star | Holy | 5 | 5 | 0 | 7 | 4 | 0 | 1 | 7 | **29** |
| Angelic Descent | Cleric | Holy | 9 | 3 | 6 | 8 | 7 | 0 | 8 | 5 | **46** |
| Apocalypse Dragon | Wizard Staff, Wizard | Magic | 10 | 2 | 10 | 5 | 6 | 10 | 6 | 4 | **53** |
| Apocrypha | Scholar | Holy | 10 | 3 | 4 | 10 | 5 | 5 | 4 | 4 | **45** |
| Arcane Barrage | Scholar Codex, Wizard Wand | Magic | 6 | 5 | 8 | 1 | 4 | 0 | 5 | 5 | **34** |
| Arcane Storm | Wizard Staff, Wizard Wand | Magic | 9 | 5 | 0 | 8 | 4 | 0 | 1 | 7 | **34** |
| Arcane Tempest | Wizard | Magic | 8 | 3 | 0 | 10 | 4 | 1 | 5 | 1 | **32** |
| Archmage | Wizard Wand | Magic | 9 | 6 | 0 | 8 | 7 | 0 | 9 | 9 | **48** |
| Archon | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Arena Quake | Gladiator Axe, Gladiator | Melee | 6 | 3 | 0 | 10 | 7 | 0 | 9 | 6 | **41** |
| Arrow Eclipse | Ranger Bow, Ranger Knives | Ranged | 9 | 3 | 4 | 8 | 4 | 0 | 1 | 6 | **35** |
| Arrow Storm | Ranger Knives | Ranged | 5 | 5 | 4 | 6 | 3 | 0 | 1 | 7 | **31** |
| Arrow Storm | Ranger | Ranged | 7 | 5 | 6 | 7 | 3 | 4 | 2 | 7 | **41** |
| Ashen Whirl | prototype | Neutral | 6 | 4 | 0 | 9 | 7 | 0 | 6 | 4 | **36** |
| Avalanche | Barbarian Maul, Barbarian Hammer, Druid Spear | Melee | 8 | 3 | 6 | 4 | 5 | 0 | 3 | 4 | **33** |
| Avalanche Spear | Druid Cudgel, Druid | Melee | 9 | 5 | 7 | 9 | 8 | 0 | 9 | 6 | **53** |
| Avatar of Light | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Ave Imperator | Gladiator | Melee | 10 | 5 | 6 | 7 | 10 | 0 | 10 | 9 | **57** |
| Axe Storm | Gladiator Halberd | Ranged | 10 | 5 | 7 | 3 | 3 | 0 | 4 | 7 | **39** |
| Axe Storm | prototype | Neutral | 5 | 4 | 0 | 8 | 7 | 0 | 7 | 6 | **37** |
| Ballista Shot | Ranger Bow, Ranger | Ranged | 10 | 3 | 10 | 4 | 7 | 0 | 7 | 5 | **46** |
| Banshee Wail | prototype | Neutral | 7 | 4 | 0 | 9 | 7 | 0 | 6 | 7 | **40** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **34** |
| Bear Form | Druid Spear, Druid Cudgel | Magic | 2 | 5 | 0 | 7 | 5 | 0 | 3 | 8 | **30** |
| Berserker Rush | Barbarian Hammer, Gladiator Halberd | Melee | 7 | 8 | 5 | 4 | 3 | 0 | 2 | 5 | **34** |
| Binding Litany | Scholar Codex | Holy | 7 | 7 | 1 | 5 | 5 | 0 | 8 | 4 | **37** |
| Black Moon | Monk | Ranged | 9 | 4 | 0 | 10 | 9 | 6 | 8 | 9 | **55** |
| Blade Dancer | Ranger | Ranged | 7 | 7 | 6 | 7 | 4 | 0 | 2 | 4 | **37** |
| Blade Tornado | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 8 | 5 | 10 | 2 | 3 | 6 | 4 | 6 | **44** |
| Blizzard | Wizard | Magic | 10 | 2 | 6 | 9 | 4 | 6 | 2 | 7 | **46** |
| Bloodstorm | Barbarian Maul, Barbarian | Melee | 8 | 5 | 0 | 8 | 4 | 0 | 5 | 4 | **34** |
| Bog Quake | prototype | Neutral | 9 | 4 | 0 | 9 | 7 | 0 | 6 | 6 | **41** |
| Bolt Storm | Ranger Bow, Ranger Knives | Ranged | 8 | 5 | 9 | 2 | 2 | 0 | 5 | 4 | **35** |
| Bone Crusher | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 6 | 3 | 1 | 5 | 8 | 0 | 8 | 4 | **35** |
| Bullet Hell | Scholar | Magic | 10 | 4 | 4 | 9 | 3 | 4 | 3 | 1 | **38** |
| Call of the Pack | Druid | Magic | 10 | 4 | 10 | 2 | 3 | 9 | 2 | 4 | **44** |
| Cataclysm | Barbarian Maul, Barbarian Hammer | Melee | 9 | 3 | 0 | 10 | 4 | 0 | 2 | 7 | **35** |
| Chain of Heaven | Monk Wraps, Monk | Ranged | 2 | 5 | 8 | 3 | 6 | 0 | 8 | 7 | **39** |
| Champion of the Sands | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Choir of Halos | Cleric | Holy | 9 | 4 | 10 | 2 | 3 | 7 | 5 | 4 | **44** |
| Cleansing Fire | Crusader Flail, Crusader Morning Star | Holy | 8 | 4 | 8 | 5 | 2 | 0 | 4 | 4 | **35** |
| Colosseum Finale | Gladiator | Melee | 10 | 5 | 2 | 8 | 8 | 0 | 10 | 8 | **51** |
| Court of Owls | Scholar Scroll, Scholar | Magic | 10 | 4 | 10 | 3 | 3 | 9 | 3 | 7 | **49** |
| Crusade | Crusader Morning Star | Melee | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 9 | **44** |
| Cyclone Ascension | prototype | Neutral | 8 | 6 | 1 | 6 | 7 | 0 | 10 | 7 | **45** |
| Dawn of the Crusade | Crusader | Holy | 10 | 3 | 9 | 7 | 6 | 0 | 6 | 6 | **47** |
| Deadeye | Ranger Bow, Ranger Knives | Ranged | 4 | 3 | 10 | 2 | 9 | 0 | 9 | 9 | **46** |
| Death From Above | Gladiator | Ranged | 7 | 5 | 0 | 9 | 5 | 0 | 4 | 5 | **35** |
| Divine Intervention | Cleric Lash | Holy | 5 | 3 | 0 | 9 | 8 | 0 | 9 | 10 | **44** |
| Divine Resurrection | Cleric Sceptre, Cleric | Holy | 10 | 2 | 0 | 10 | 10 | 0 | 10 | 10 | **52** |
| Divine Verdict | Crusader Flail, Crusader Morning Star | Melee | 6 | 5 | 2 | 8 | 6 | 0 | 8 | 4 | **39** |
| Dragon's Breath | prototype | Neutral | 7 | 3 | 5 | 7 | 7 | 0 | 5 | 4 | **38** |
| Dread Lance | prototype | Neutral | 8 | 4 | 3 | 6 | 8 | 0 | 7 | 3 | **39** |
| Earthquake Rampage | Barbarian | Melee | 7 | 4 | 3 | 8 | 5 | 0 | 5 | 6 | **38** |
| Earthshaper | Druid | Melee | 8 | 3 | 6 | 6 | 7 | 0 | 6 | 6 | **42** |
| Earthsplitter | Barbarian Maul, Barbarian Hammer, Crusader Morning Star, Druid Spear, Gladiator Halberd | Melee | 8 | 2 | 7 | 4 | 5 | 0 | 2 | 5 | **33** |
| Eclipse | Assassin | Magic | 10 | 4 | 5 | 10 | 6 | 7 | 4 | 8 | **54** |
| Execution | Gladiator Axe, Gladiator Halberd | Melee | 10 | 3 | 4 | 5 | 10 | 0 | 7 | 9 | **48** |
| Exorcism | Cleric | Holy | 8 | 4 | 0 | 10 | 5 | 0 | 8 | 4 | **39** |
| Eye of the Storm | Monk Wraps, Monk Scythe | Holy | 8 | 3 | 0 | 10 | 7 | 0 | 9 | 7 | **44** |
| Feral Rampage | Druid Cudgel, Druid | Melee | 10 | 5 | 6 | 10 | 9 | 0 | 10 | 7 | **57** |
| Final Atomic Drop | Barbarian | Neutral | 10 | 4 | 0 | 9 | 8 | 0 | 8 | 6 | **45** |
| Final Contract | Assassin | Ranged | 9 | 4 | 5 | 4 | 8 | 0 | 6 | 9 | **45** |
| Final Judgment | Monk | Ranged | 8 | 4 | 2 | 4 | 8 | 0 | 7 | 8 | **41** |
| Fire Carpet | Wizard Staff, Wizard | Magic | 10 | 6 | 7 | 6 | 4 | 6 | 4 | 4 | **47** |
| Flagellant's Fury | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 2 | 4 | 6 | 0 | 8 | 3 | **38** |
| Frost Flurry | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Ranged | 7 | 5 | 1 | 4 | 5 | 0 | 8 | 4 | **34** |
| Frost Wyrm | Wizard Staff, Wizard | Magic | 10 | 3 | 10 | 3 | 4 | 9 | 3 | 5 | **47** |
| Frozen Hour | Assassin | Magic | 10 | 4 | 0 | 10 | 5 | 5 | 3 | 4 | **41** |
| Frozen Waltz | Assassin Spellblade | Ranged | 7 | 5 | 2 | 5 | 4 | 0 | 8 | 4 | **35** |
| Fuse Line | prototype | Neutral | 7 | 6 | 2 | 2 | 6 | 1 | 0 | 4 | **28** |
| Gaia's Wrath | Druid Cudgel, Druid | Melee | 7 | 3 | 0 | 10 | 7 | 4 | 4 | 5 | **40** |
| Gale Arrow | Ranger Knives | Ranged | 5 | 2 | 9 | 3 | 7 | 0 | 4 | 5 | **35** |
| Gale of the Ninth Heaven | Monk Scythe | Holy | 7 | 2 | 7 | 5 | 4 | 0 | 2 | 5 | **32** |
| Gate Crusher | prototype | Neutral | 5 | 3 | 0 | 9 | 8 | 0 | 7 | 6 | **38** |
| Giant Swing | prototype | Neutral | 6 | 6 | 3 | 6 | 9 | 0 | 9 | 6 | **45** |
| Giant Swing | Barbarian | Neutral | 8 | 5 | 0 | 8 | 7 | 0 | 10 | 1 | **39** |
| Glacier Slam | prototype | Neutral | 5 | 4 | 0 | 9 | 7 | 0 | 6 | 7 | **38** |
| Glory Charge | Gladiator | Melee | 6 | 5 | 8 | 6 | 7 | 0 | 3 | 1 | **36** |
| Godhand Strike | Barbarian Maul, Barbarian | Melee | 10 | 3 | 2 | 10 | 10 | 0 | 10 | 6 | **51** |
| Grand Meteor | Wizard Staff, Wizard | Magic | 10 | 0 | 6 | 8 | 8 | 3 | 9 | 4 | **48** |
| Grasping Dead | prototype | Neutral | 8 | 4 | 0 | 9 | 5 | 7 | 0 | 5 | **38** |
| Grizzly Rampage | Druid Cudgel, Druid | Melee | 8 | 6 | 10 | 5 | 5 | 8 | 5 | 6 | **53** |
| Hail of Knives | Assassin Spellblade, Assassin Kris | Magic | 5 | 2 | 8 | 3 | 3 | 0 | 4 | 5 | **30** |
| Hallowed Circle | Cleric Sceptre, Cleric | Holy | 10 | 4 | 0 | 9 | 3 | 6 | 2 | 4 | **38** |
| Hammer of Dawn | Cleric Sceptre, Cleric | Holy | 10 | 3 | 6 | 8 | 7 | 0 | 7 | 5 | **46** |
| Harvest of Souls | Monk | Ranged | 5 | 6 | 7 | 6 | 5 | 0 | 3 | 5 | **37** |
| Headsman | Barbarian | Melee | 10 | 1 | 1 | 5 | 8 | 0 | 7 | 5 | **37** |
| Heartwood Impaler | Druid Spear | Melee | 3 | 6 | 3 | 3 | 8 | 0 | 2 | 5 | **30** |
| Heaven's Gate | Cleric Sceptre, Cleric | Holy | 10 | 2 | 6 | 8 | 5 | 5 | 6 | 6 | **48** |
| Heaven's Thunder | Monk Wraps, Monk | Holy | 10 | 3 | 5 | 9 | 5 | 4 | 3 | 6 | **45** |
| Heaven's Verdict | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 3 | 7 | 4 | 0 | 1 | 6 | **36** |
| Heaven-Splitting Roar | prototype | Neutral | 4 | 1 | 0 | 10 | 7 | 0 | 10 | 7 | **39** |
| Hellfire Slam | Crusader | Melee | 10 | 3 | 7 | 8 | 7 | 0 | 7 | 4 | **46** |
| Hexing Ring | prototype | Neutral | 3 | 4 | 0 | 9 | 6 | 0 | 8 | 7 | **37** |
| Hidden Blade Barrage | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 10 | 6 | 4 | 5 | 7 | 0 | 9 | 8 | **49** |
| Holy Crusade | Crusader Flail, Crusader | Melee | 7 | 5 | 6 | 6 | 5 | 0 | 5 | 6 | **40** |
| Holy Inferno | Crusader | Holy | 10 | 4 | 0 | 10 | 5 | 8 | 4 | 8 | **49** |
| Host of Angels | Cleric | Holy | 10 | 5 | 10 | 3 | 4 | 8 | 5 | 4 | **49** |
| Hundred Cuts | Gladiator Axe, Gladiator | Melee | 10 | 6 | 6 | 5 | 7 | 0 | 9 | 7 | **50** |
| Hundred Hand Prayer | Monk | Holy | 10 | 6 | 1 | 6 | 7 | 0 | 10 | 6 | **46** |
| Hundred Hand Slap | prototype | Neutral | 7 | 5 | 1 | 4 | 6 | 0 | 8 | 6 | **37** |
| Hundred Hands of Heaven | Monk Scythe | Ranged | 10 | 5 | 1 | 4 | 6 | 0 | 8 | 3 | **37** |
| Hundred-Ton Hold | Barbarian | Neutral | 10 | 6 | 0 | 8 | 9 | 0 | 10 | 6 | **49** |
| Hunt of the Beasts | Gladiator | Ranged | 8 | 6 | 0 | 10 | 7 | 3 | 3 | 8 | **45** |
| Hunt's End | Ranger Knives | Ranged | 9 | 6 | 5 | 4 | 10 | 0 | 9 | 5 | **48** |
| Hunter's Moon | Ranger | Ranged | 6 | 6 | 0 | 10 | 5 | 0 | 2 | 7 | **36** |
| Hunter's Verdict | Ranger | Ranged | 6 | 7 | 7 | 4 | 7 | 0 | 9 | 6 | **46** |
| Hunting Wires | Assassin Twin Kris, Assassin | Ranged | 2 | 5 | 8 | 3 | 6 | 0 | 7 | 8 | **39** |
| Hurricane | Druid | Magic | 10 | 3 | 6 | 9 | 4 | 5 | 6 | 7 | **50** |
| Hydra Venom | Assassin | Magic | 10 | 4 | 10 | 3 | 3 | 8 | 2 | 6 | **46** |
| Hymn of Dawn | Scholar | Holy | 7 | 4 | 0 | 9 | 5 | 0 | 8 | 6 | **39** |
| Hymn of the Faithful | Cleric Lash | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | **14** |
| Hyper Beam | Wizard | Magic | 10 | 1 | 10 | 7 | 7 | 0 | 9 | 2 | **46** |
| Impaler | Gladiator Halberd | Melee | 5 | 5 | 2 | 4 | 5 | 0 | 8 | 4 | **33** |
| Infinite Blades | Ranger Bow, Ranger | Ranged | 9 | 6 | 10 | 2 | 3 | 7 | 3 | 4 | **44** |
| Infinite Library | Scholar Scroll, Scholar | Magic | 10 | 5 | 10 | 3 | 4 | 10 | 3 | 7 | **52** |
| Inner Awakening | prototype | Neutral | 3 | 6 | 0 | 8 | 7 | 0 | 8 | 10 | **42** |
| Iron Body | prototype | Neutral | 3 | 6 | 0 | 7 | 5 | 0 | 7 | 8 | **36** |
| Jotun Wrath | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Judgment Day | Cleric | Holy | 10 | 2 | 6 | 8 | 9 | 0 | 10 | 5 | **50** |
| Knight's Run | prototype | Neutral | 5 | 3 | 8 | 6 | 7 | 0 | 7 | 2 | **38** |
| Last Rites | Scholar | Holy | 10 | 2 | 5 | 7 | 7 | 3 | 3 | 6 | **43** |
| Lightning Legs | prototype | Neutral | 7 | 5 | 1 | 5 | 5 | 0 | 8 | 6 | **37** |
| Lion Tamer | Gladiator | Ranged | 7 | 5 | 6 | 5 | 7 | 0 | 10 | 8 | **48** |
| Lion's Roar | prototype | Neutral | 6 | 3 | 6 | 6 | 4 | 0 | 4 | 6 | **35** |
| Living Grimoire | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Living Library | Scholar | Magic | 10 | 5 | 10 | 2 | 3 | 10 | 3 | 2 | **45** |
| Magma Crash | prototype | Neutral | 6 | 4 | 0 | 9 | 7 | 0 | 7 | 4 | **37** |
| Mantra of the Thunder King | Monk Scythe | Holy | 4 | 2 | 3 | 6 | 8 | 0 | 3 | 7 | **33** |
| March of the Righteous | Crusader Flail, Crusader | Melee | 10 | 5 | 7 | 10 | 9 | 6 | 10 | 7 | **64** |
| Meteor | Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 6 | 2 | 4 | 6 | 8 | 0 | 5 | 7 | **38** |
| Meteor Drop Kick | prototype | Neutral | 7 | 4 | 6 | 3 | 6 | 0 | 9 | 6 | **41** |
| Meteor Flail | Crusader | Melee | 9 | 5 | 3 | 8 | 8 | 0 | 9 | 3 | **45** |
| Mirror Step | Assassin Spellblade, Wizard Wand | Magic | 5 | 3 | 4 | 7 | 8 | 0 | 3 | 4 | **34** |
| Moon Reaver | Monk | Ranged | 10 | 4 | 7 | 6 | 6 | 0 | 6 | 5 | **44** |
| Moon and Claw | Druid Cudgel, Druid | Magic | 10 | 4 | 10 | 2 | 3 | 9 | 2 | 4 | **44** |
| Moonless Night | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 10 | 4 | 5 | 9 | 3 | 6 | 4 | 7 | **48** |
| Mountain Breaker | Barbarian Hammer | Melee | 7 | 1 | 3 | 7 | 7 | 0 | 5 | 8 | **38** |
| Mountain Breaker | Barbarian | Melee | 8 | 3 | 6 | 9 | 7 | 0 | 10 | 6 | **49** |
| Mountain Quake | prototype | Neutral | 5 | 4 | 0 | 9 | 8 | 0 | 7 | 6 | **39** |
| Needle Rain | Ranger Bow, Ranger | Ranged | 7 | 6 | 0 | 8 | 3 | 0 | 2 | 5 | **31** |
| Net and Trident | Gladiator Axe, Gladiator | Ranged | 10 | 5 | 8 | 7 | 7 | 0 | 6 | 6 | **49** |
| Night Parade | Assassin | Magic | 10 | 5 | 10 | 4 | 4 | 10 | 3 | 6 | **52** |
| Nightfall Execution | Assassin Spellblade, Assassin Twin Kris | Ranged | 7 | 9 | 6 | 4 | 9 | 0 | 3 | 9 | **47** |
| Nine Tails | Assassin | Magic | 10 | 4 | 10 | 4 | 4 | 7 | 5 | 5 | **49** |
| Nirvana Rush | Monk Scythe | Ranged | 7 | 7 | 5 | 4 | 4 | 0 | 1 | 6 | **34** |
| Nirvana Wheel | Monk Wraps, Monk | Holy | 10 | 4 | 0 | 10 | 6 | 0 | 9 | 6 | **45** |
| Omniscience | Scholar | Magic | 10 | 4 | 10 | 10 | 6 | 10 | 4 | 5 | **59** |
| One-Inch Finale | prototype | Neutral | 7 | 5 | 0 | 3 | 10 | 0 | 10 | 6 | **41** |
| Palm of Heaven | Monk Wraps, Monk | Holy | 10 | 2 | 5 | 10 | 9 | 0 | 7 | 9 | **52** |
| Parliament of Owls | Wizard | Magic | 10 | 3 | 10 | 2 | 3 | 9 | 2 | 2 | **41** |
| Perfect Kill | Ranger | Ranged | 10 | 4 | 10 | 3 | 7 | 0 | 6 | 9 | **49** |
| Phoenix Dive | prototype | Neutral | 7 | 5 | 6 | 8 | 8 | 0 | 7 | 6 | **47** |
| Pit Fire | prototype | Neutral | 8 | 4 | 0 | 9 | 7 | 0 | 7 | 4 | **39** |
| Pollice Verso | Gladiator Axe, Gladiator Halberd | Ranged | 4 | 3 | 8 | 4 | 4 | 0 | 5 | 10 | **38** |
| Powder Keg | prototype | Neutral | 7 | 3 | 0 | 10 | 8 | 0 | 7 | 4 | **39** |
| Pressure Points | prototype | Neutral | 7 | 5 | 1 | 3 | 7 | 0 | 2 | 4 | **29** |
| Primal Ascension | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Primal Hunt | Druid Spear | Melee | 6 | 9 | 5 | 4 | 9 | 0 | 5 | 8 | **46** |
| Prismatic Ray | Wizard Wand | Magic | 10 | 2 | 9 | 3 | 5 | 0 | 1 | 4 | **34** |
| Pyre | Crusader Flail, Crusader Morning Star | Holy | 9 | 6 | 0 | 9 | 4 | 0 | 1 | 7 | **36** |
| Rage Grab | Barbarian Maul, Barbarian Hammer | Neutral | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 9 | **44** |
| Raging Bull | Barbarian Maul, Barbarian | Melee | 6 | 5 | 7 | 6 | 5 | 0 | 6 | 2 | **37** |
| Raging Demon | prototype | Neutral | 8 | 7 | 5 | 6 | 10 | 0 | 6 | 7 | **49** |
| Ragnarok Cleave | Barbarian Maul, Barbarian | Melee | 10 | 2 | 8 | 7 | 7 | 0 | 9 | 6 | **49** |
| Rain of Hooks | Ranger Bow, Ranger | Ranged | 2 | 6 | 0 | 9 | 6 | 0 | 7 | 7 | **37** |
| Rain of Light | Cleric Sceptre, Cleric | Holy | 10 | 3 | 6 | 8 | 4 | 5 | 2 | 5 | **43** |
| Rain of Spears | Gladiator Axe, Gladiator | Ranged | 8 | 4 | 6 | 8 | 4 | 4 | 2 | 6 | **42** |
| Rapture | Crusader Flail, Crusader | Holy | 10 | 4 | 0 | 10 | 6 | 4 | 5 | 6 | **45** |
| Raven Storm | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 10 | 4 | 10 | 2 | 3 | 8 | 2 | 4 | **43** |
| Ray of Absolution | Cleric Lash | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 5 | **35** |
| Reaper's Tempest | Monk Wraps, Monk Scythe | Ranged | 9 | 8 | 3 | 5 | 7 | 0 | 1 | 4 | **37** |
| Reaping Season | Monk | Ranged | 6 | 5 | 10 | 3 | 3 | 7 | 4 | 4 | **42** |
| Rebirth of the Grove | Druid Spear, Druid Cudgel | Magic | 5 | 6 | 0 | 8 | 6 | 0 | 9 | 7 | **41** |
| Requiem of Light | Cleric Lash | Holy | 9 | 3 | 0 | 9 | 4 | 0 | 1 | 5 | **31** |
| Revelation | Scholar | Holy | 10 | 3 | 0 | 10 | 6 | 7 | 3 | 5 | **44** |
| Sacred Flames | Crusader | Holy | 10 | 4 | 0 | 9 | 3 | 6 | 2 | 6 | **40** |
| Samsara | Monk | Holy | 10 | 4 | 10 | 3 | 5 | 8 | 5 | 7 | **52** |
| Sanctuary | Cleric Sceptre, Cleric | Holy | 10 | 5 | 0 | 10 | 4 | 8 | 3 | 6 | **46** |
| Sanctuary | Cleric Lash | Holy | 2 | 3 | 0 | 8 | 8 | 0 | 5 | 5 | **31** |
| Sanctum Circle | Scholar Scroll, Scholar | Holy | 10 | 4 | 0 | 9 | 3 | 6 | 5 | 7 | **44** |
| Scripture | Scholar Codex | Holy | 9 | 3 | 0 | 7 | 5 | 0 | 1 | 8 | **33** |
| Sea of Flames | Wizard Staff, Wizard | Magic | 10 | 3 | 0 | 10 | 4 | 7 | 3 | 4 | **41** |
| Second Life | Cleric | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 9 | **17** |
| Seraph's Descent | Cleric Sceptre, Cleric Lash | Holy | 6 | 2 | 3 | 7 | 8 | 0 | 4 | 4 | **34** |
| Seraph's Wrath | Crusader | Holy | 10 | 3 | 6 | 8 | 5 | 3 | 3 | 4 | **42** |
| Seven Stars | Wizard | Magic | 10 | 4 | 10 | 3 | 4 | 8 | 4 | 1 | **44** |
| Shadow Dance | Assassin | Ranged | 9 | 6 | 7 | 6 | 4 | 5 | 3 | 8 | **48** |
| Sigil of Judgment | Scholar Codex, Scholar Scroll | Holy | 10 | 2 | 4 | 6 | 5 | 0 | 0 | 5 | **32** |
| Singularity | Assassin Spellblade, Assassin Kris, Scholar Codex, Wizard Wand | Magic | 7 | 3 | 0 | 10 | 7 | 0 | 9 | 6 | **42** |
| Skyward Dragon | Monk Scythe | Ranged | 8 | 5 | 1 | 4 | 8 | 0 | 3 | 3 | **32** |
| Spinning Bird Kick | prototype | Neutral | 6 | 5 | 5 | 5 | 3 | 0 | 2 | 6 | **32** |
| Spinning Titan | Gladiator Axe, Gladiator | Melee | 8 | 5 | 5 | 8 | 4 | 0 | 4 | 4 | **38** |
| Spirit Cannon | prototype | Neutral | 7 | 3 | 8 | 4 | 3 | 0 | 1 | 6 | **32** |
| Spirit Menagerie | Druid | Magic | 10 | 5 | 10 | 4 | 5 | 10 | 4 | 6 | **54** |
| Spirit Stampede | Druid Spear | Magic | 3 | 2 | 7 | 4 | 4 | 0 | 4 | 5 | **29** |
| Stampede | Druid | Melee | 6 | 5 | 7 | 6 | 5 | 0 | 6 | 6 | **41** |
| Starfall | Wizard Staff, Wizard Wand | Magic | 10 | 3 | 0 | 10 | 4 | 0 | 1 | 5 | **33** |
| Stop the Clock | Scholar Scroll, Scholar | Magic | 9 | 4 | 0 | 10 | 5 | 4 | 3 | 4 | **39** |
| Storm Halo | Wizard Staff, Wizard | Magic | 8 | 4 | 10 | 2 | 3 | 6 | 3 | 5 | **41** |
| Strafing Run | Ranger Bow, Ranger Knives | Ranged | 6 | 8 | 4 | 5 | 4 | 0 | 1 | 5 | **33** |
| Strangling Briars | Druid Spear | Magic | 5 | 5 | 3 | 6 | 3 | 0 | 1 | 4 | **27** |
| Summoning Circle | Wizard | Magic | 10 | 1 | 10 | 3 | 4 | 9 | 4 | 4 | **45** |
| Sun Champion | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Sunfall | Crusader Flail, Crusader Morning Star | Holy | 8 | 3 | 3 | 6 | 7 | 0 | 1 | 4 | **32** |
| Sunfall Palm | Monk Wraps, Monk Scythe | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 7 | **37** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 3 | 0 | 5 | 2 | **31** |
| Tectonic Slam | Barbarian Maul, Barbarian | Melee | 8 | 2 | 7 | 6 | 7 | 0 | 5 | 6 | **41** |
| Tempest of Thorns | Druid Cudgel, Druid | Magic | 9 | 4 | 10 | 2 | 3 | 6 | 4 | 6 | **44** |
| Templar Storm | Crusader Flail, Crusader | Melee | 10 | 5 | 1 | 6 | 9 | 0 | 10 | 6 | **47** |
| Temple of Dawn | Monk Wraps, Monk | Holy | 10 | 4 | 0 | 9 | 3 | 6 | 5 | 6 | **43** |
| The Final Hunt | Ranger | Ranged | 10 | 7 | 8 | 6 | 9 | 0 | 9 | 10 | **59** |
| The Forbidden Chapter | Scholar Codex, Scholar Scroll | Holy | 10 | 3 | 3 | 7 | 7 | 1 | 0 | 9 | **40** |
| The Last Crusade | Crusader | Melee | 10 | 4 | 0 | 10 | 10 | 0 | 10 | 9 | **53** |
| The World Tree | Druid | Melee | 10 | 4 | 0 | 10 | 9 | 7 | 10 | 6 | **56** |
| Thousand Knives | Ranger Knives | Ranged | 7 | 2 | 1 | 4 | 7 | 0 | 8 | 6 | **35** |
| Thousand Palms | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Thousand Shadows | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 10 | 5 | 0 | 10 | 8 | 0 | 10 | 9 | **52** |
| Thousand Verses | Scholar Codex | Magic | 8 | 2 | 9 | 3 | 3 | 0 | 4 | 5 | **34** |
| Thunder God | Monk Wraps, Monk Scythe | Holy | 7 | 6 | 0 | 8 | 6 | 0 | 8 | 8 | **43** |
| Time Slip | Assassin Spellblade, Wizard Wand | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | **14** |
| Time Warp | Scholar Codex, Scholar Scroll | Magic | 10 | 5 | 0 | 8 | 6 | 0 | 8 | 9 | **46** |
| Titan of the Arena | Gladiator Axe, Gladiator | Melee | 10 | 5 | 6 | 10 | 9 | 0 | 10 | 7 | **57** |
| Titan's Wrath | Barbarian Hammer, Gladiator Halberd | Melee | 5 | 4 | 0 | 9 | 9 | 0 | 3 | 9 | **39** |
| Tomb Crash | prototype | Neutral | 5 | 4 | 0 | 9 | 7 | 0 | 7 | 6 | **38** |
| Triune Pillars | Cleric Lash | Holy | 6 | 2 | 4 | 5 | 8 | 0 | 5 | 4 | **34** |
| Twin Fangs | Ranger Bow, Ranger Knives | Ranged | 6 | 7 | 9 | 0 | 5 | 0 | 5 | 4 | **36** |
| Umbral Ascension | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Unbreakable | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Unbroken Vow | Crusader | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 9 | **17** |
| Vanishing Assault | Ranger | Ranged | 7 | 7 | 5 | 5 | 6 | 0 | 6 | 7 | **43** |
| Whirlwind | Barbarian Hammer, Gladiator Axe, Gladiator Halberd | Melee | 6 | 8 | 3 | 5 | 5 | 0 | 1 | 6 | **34** |
| Wild Hunt | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Winter Moon | Assassin Spellblade | Magic | 5 | 2 | 8 | 5 | 5 | 0 | 2 | 7 | **34** |
| Winter's Breath | prototype | Neutral | 7 | 3 | 5 | 7 | 7 | 0 | 5 | 7 | **41** |
| Wisp Choir | Scholar Scroll, Scholar | Magic | 10 | 4 | 10 | 2 | 3 | 7 | 4 | 4 | **44** |
| Wolf Pack Volley | Ranger | Ranged | 2 | 5 | 10 | 1 | 3 | 3 | 2 | 5 | **31** |
| Wrath of the Mountain | Barbarian | Melee | 10 | 5 | 8 | 10 | 9 | 3 | 10 | 7 | **62** |
| Wrath of the Wild | Druid Spear, Druid Cudgel | Magic | 8 | 3 | 0 | 10 | 6 | 0 | 1 | 10 | **38** |
| Wyrm's Sweep | prototype | Neutral | 5 | 5 | 0 | 10 | 7 | 0 | 7 | 6 | **40** |
| Zealot's Fury | Crusader Morning Star | Melee | 8 | 7 | 1 | 4 | 5 | 0 | 8 | 3 | **36** |

## Ultimates

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|

## Archetype averages

Each archetype's average score on each axis, per category: the shape of its star. A balanced archetype has no axis near 0 and none far above the rest.

**Specials**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 2.9 | 5.7 | 5.3 | 2.1 | 4.0 | 0.2 | 2.4 | 4.5 |
| Scholar Codex | 4.5 | 4.6 | 3.8 | 2.7 | 4.4 | 0.9 | 2.3 | 4.0 |
| Wizard Wand | 4.5 | 4.4 | 4.4 | 2.2 | 3.6 | 0.3 | 2.6 | 3.5 |
| Assassin Kris | 5.6 | 6.1 | 5.8 | 3.9 | 3.1 | 2.9 | 2.2 | 5.5 |
| Assassin Twin Kris | 5.6 | 6.1 | 5.8 | 3.9 | 3.1 | 2.9 | 2.2 | 5.5 |
| Wizard Staff | 6.4 | 3.6 | 6.4 | 3.6 | 4.0 | 2.3 | 3.0 | 4.4 |
| Monk Scythe | 4.0 | 4.7 | 3.3 | 2.8 | 4.5 | 0.0 | 2.5 | 3.6 |
| Ranger Knives | 2.6 | 5.6 | 4.9 | 1.5 | 4.4 | 0.0 | 2.2 | 2.9 |
| Assassin | 5.7 | 6.3 | 5.6 | 4.0 | 2.9 | 3.1 | 2.6 | 4.9 |
| Barbarian Maul | 5.9 | 3.8 | 1.3 | 6.1 | 6.0 | 0.0 | 5.1 | 5.7 |
| Barbarian | 5.4 | 4.1 | 2.1 | 5.3 | 5.4 | 0.1 | 5.8 | 5.5 |
| Barbarian Hammer | 4.3 | 3.8 | 1.8 | 4.1 | 4.5 | 0.0 | 3.8 | 3.2 |
| Druid Spear | 3.2 | 4.7 | 2.7 | 4.0 | 4.6 | 0.0 | 2.7 | 3.0 |
| Crusader Morning Star | 4.2 | 3.9 | 1.5 | 4.2 | 4.2 | 0.2 | 2.9 | 3.1 |
| Gladiator Halberd | 3.7 | 4.8 | 3.0 | 3.1 | 4.8 | 0.0 | 3.4 | 2.7 |
| Druid Cudgel | 8.0 | 3.7 | 7.3 | 3.9 | 3.8 | 3.9 | 3.2 | 4.9 |
| Gladiator Axe | 5.4 | 4.7 | 3.2 | 4.3 | 4.9 | 0.6 | 3.0 | 5.6 |
| Cleric Sceptre | 5.8 | 3.6 | 5.5 | 4.2 | 4.2 | 1.9 | 3.7 | 4.0 |
| Cleric | 4.8 | 4.3 | 2.8 | 4.5 | 2.8 | 1.7 | 3.3 | 4.3 |
| Cleric Lash | 2.8 | 3.3 | 2.1 | 3.2 | 4.0 | 0.3 | 2.5 | 3.9 |
| Monk Wraps | 6.0 | 3.9 | 4.4 | 4.8 | 5.4 | 0.1 | 3.9 | 5.4 |
| Crusader Flail | 6.8 | 3.8 | 3.3 | 5.6 | 5.1 | 0.8 | 4.2 | 5.3 |
| Crusader | 5.9 | 4.5 | 2.6 | 5.1 | 4.1 | 1.3 | 4.2 | 5.4 |
| Druid | 6.5 | 4.7 | 5.4 | 4.2 | 3.8 | 2.7 | 3.9 | 4.9 |
| Gladiator | 4.4 | 5.3 | 3.5 | 4.5 | 3.9 | 0.6 | 3.6 | 5.7 |
| Ranger Bow | 5.2 | 6.2 | 7.2 | 2.9 | 3.2 | 1.7 | 2.0 | 5.4 |
| Monk | 4.9 | 5.4 | 4.3 | 4.2 | 3.4 | 0.9 | 4.0 | 4.7 |
| Ranger | 3.9 | 7.2 | 6.2 | 2.8 | 2.5 | 1.2 | 1.8 | 4.6 |
| Scholar Scroll | 6.1 | 5.2 | 5.4 | 4.3 | 4.0 | 2.7 | 3.0 | 4.4 |
| Scholar | 6.4 | 5.6 | 5.6 | 3.7 | 2.5 | 3.2 | 3.0 | 3.8 |
| Wizard | 7.5 | 3.5 | 7.5 | 4.2 | 3.3 | 3.8 | 3.6 | 2.6 |

**Supers**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 5.0 | 4.8 | 3.2 | 5.2 | 5.7 | 0.0 | 4.3 | 5.8 |
| Scholar Codex | 8.1 | 3.6 | 3.2 | 5.9 | 5.6 | 0.1 | 4.4 | 6.4 |
| Wizard Wand | 6.9 | 4.1 | 2.8 | 5.9 | 5.2 | 0.0 | 3.8 | 5.9 |
| Assassin Kris | 7.7 | 4.4 | 4.2 | 6.0 | 5.4 | 2.2 | 5.8 | 6.2 |
| Assassin Twin Kris | 7.3 | 5.4 | 4.9 | 5.3 | 6.0 | 2.2 | 5.4 | 6.9 |
| Wizard Staff | 9.2 | 3.1 | 5.2 | 6.4 | 5.0 | 4.6 | 3.9 | 5.0 |
| Monk Scythe | 7.6 | 4.4 | 3.1 | 5.6 | 5.9 | 0.0 | 4.4 | 5.6 |
| Ranger Knives | 6.6 | 4.6 | 6.1 | 3.8 | 5.7 | 0.0 | 4.8 | 5.7 |
| Assassin | 9.1 | 4.6 | 6.5 | 5.5 | 4.9 | 4.8 | 4.8 | 6.8 |
| Barbarian Maul | 8.0 | 3.8 | 4.7 | 6.6 | 6.2 | 0.0 | 5.0 | 5.4 |
| Barbarian | 8.1 | 4.1 | 3.2 | 7.2 | 6.6 | 0.2 | 7.3 | 5.3 |
| Barbarian Hammer | 6.8 | 4.6 | 3.3 | 5.8 | 6.1 | 0.0 | 3.2 | 6.3 |
| Druid Spear | 5.3 | 4.6 | 3.4 | 5.6 | 5.7 | 0.0 | 3.3 | 6.2 |
| Crusader Morning Star | 7.0 | 4.9 | 3.0 | 5.8 | 5.6 | 0.0 | 4.0 | 5.2 |
| Gladiator Halberd | 6.8 | 4.6 | 4.1 | 4.8 | 5.8 | 0.0 | 4.4 | 6.6 |
| Druid Cudgel | 7.6 | 4.6 | 4.8 | 7.0 | 5.8 | 3.0 | 5.2 | 6.6 |
| Gladiator Axe | 8.0 | 4.7 | 5.1 | 6.9 | 6.3 | 0.4 | 5.9 | 6.8 |
| Cleric Sceptre | 9.6 | 3.4 | 2.9 | 7.9 | 5.7 | 2.7 | 4.8 | 5.4 |
| Cleric | 8.8 | 3.8 | 4.2 | 7.0 | 5.1 | 3.2 | 5.5 | 5.6 |
| Cleric Lash | 6.2 | 3.7 | 2.2 | 5.9 | 5.4 | 0.0 | 4.2 | 5.3 |
| Monk Wraps | 8.2 | 4.1 | 3.2 | 7.6 | 5.8 | 1.1 | 6.1 | 6.7 |
| Crusader Flail | 8.1 | 4.7 | 3.0 | 7.4 | 5.8 | 1.1 | 5.0 | 5.7 |
| Crusader | 8.8 | 4.4 | 3.2 | 7.7 | 6.1 | 2.2 | 5.9 | 6.2 |
| Druid | 8.9 | 4.2 | 6.8 | 6.2 | 5.7 | 4.8 | 5.7 | 5.8 |
| Gladiator | 8.3 | 4.9 | 4.4 | 7.8 | 6.8 | 0.6 | 6.7 | 6.2 |
| Ranger Bow | 6.8 | 5.2 | 6.2 | 4.4 | 4.8 | 0.8 | 4.4 | 5.4 |
| Monk | 8.3 | 4.2 | 4.6 | 6.6 | 6.0 | 2.6 | 6.2 | 6.5 |
| Ranger | 6.9 | 5.8 | 6.0 | 5.5 | 5.2 | 1.2 | 4.8 | 6.3 |
| Scholar Scroll | 9.4 | 3.7 | 4.6 | 6.0 | 4.9 | 4.1 | 3.4 | 6.6 |
| Scholar | 9.7 | 3.8 | 5.2 | 7.0 | 4.4 | 6.2 | 3.8 | 4.8 |
| Wizard | 9.7 | 2.7 | 7.4 | 5.7 | 4.6 | 6.2 | 4.5 | 3.6 |

**Ultimates**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
