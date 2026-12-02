# Skill Charts

Every Skill's **star chart** values (see the [Skill design guide](../design/skill-design-guide.md)), so the next Skill can be compared with what each archetype already has. The `create-skill` Claude skill uses it to compare every new Skill.

Axes: **Dmg** Damage, **Cast** Cast time, **Rng** Range, **Area**, **Hit** Hitstun, **Dur** Duration, **Disp** Displacement, **Util** Utility, **Poise** (Specials only). **Budget** is the sum.

Scale: each axis is 0 to 10 (the user, 2026-10-16); Poise is light 0, medium 3, heavy 6 (the user).

Each Skill's primary **purpose** (combo starter, reversal, ...) is in [skill-purposes.md](skill-purposes.md); see the [design](../design/skill-purposes.md).

**Generated**: `python3 tools/skill_chart.py` scores every Skill a preset learns or the Training Room offers from its data and rewrites the tables below, plus `data/skill_charts.json`, the scores the Characters screen draws as each Skill's star chart. Run it after adding or changing a Skill. The breakpoints that turn the numbers into scores are at the top of the script (**Proposed**, set so the built Skills spread over the scale); an attack Skill is scored against a reference weapon with 15 base damage. Archetypes lists the presets that learn the Skill; "prototype" Skills are only in the Training Room's Character tab.

## Specials

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Faith | Cleric Lash | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **5** |
| Afterimage Strike | Ranger Bow, Ranger | Ranged | 6 | 8 | 6 | 5 | 3 | 0 | 2 | 5 | 0 | **35** |
| Arcane Beam | Wizard Staff, Wizard Wand | Magic | 5 | 0 | 6 | 2 | 5 | 0 | 1 | 4 | 3 | **26** |
| Arcane Bolt | Wizard | Magic | 3 | 0 | 9 | 2 | 3 | 0 | 3 | 0 | 0 | **20** |
| Arcane Lance | Wizard Wand | Magic | 10 | 0 | 8 | 1 | 6 | 0 | 4 | 0 | 6 | **35** |
| Arcane Nova | Wizard Staff, Wizard Wand | Magic | 8 | 2 | 0 | 7 | 4 | 0 | 7 | 4 | 3 | **35** |
| Arcane Orb | Wizard Wand | Magic | 10 | 0 | 7 | 2 | 4 | 0 | 1 | 0 | 0 | **24** |
| Arcane Rune | Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 3 | 0 | 3 | 3 | 7 | 3 | 4 | 4 | 3 | **30** |
| Arena Rush | Gladiator Axe, Gladiator | Melee | 3 | 5 | 4 | 5 | 4 | 0 | 6 | 8 | 3 | **38** |
| Arrow Rain | Ranger Knives | Ranged | 1 | 0 | 3 | 5 | 6 | 0 | 1 | 0 | 3 | **19** |
| Ascending Dragon | Monk Scythe | Ranged | 9 | 4 | 1 | 4 | 4 | 0 | 7 | 0 | 6 | **35** |
| Assassinate | Assassin Kris, Assassin | Ranged | 8 | 5 | 5 | 4 | 7 | 0 | 5 | 8 | 3 | **45** |
| Avalanche Charge | Barbarian Maul, Barbarian | Melee | 7 | 4 | 7 | 5 | 5 | 1 | 6 | 8 | 6 | **49** |
| Avatar of Dawn | Crusader Flail, Crusader | Holy | 7 | 0 | 0 | 10 | 6 | 0 | 9 | 8 | 6 | **46** |
| Axe Kick | prototype | Neutral | 5 | 5 | 1 | 3 | 6 | 0 | 1 | 6 | 6 | **33** |
| Axe Toss | prototype | Neutral | 2 | 5 | 8 | 3 | 5 | 0 | 0 | 0 | 6 | **29** |
| Backflip Shot | Ranger Bow, Ranger | Ranged | 1 | 8 | 7 | 1 | 3 | 0 | 3 | 1 | 0 | **24** |
| Barkskin | Druid Spear | Magic | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **5** |
| Battering Ram | prototype | Neutral | 4 | 3 | 8 | 6 | 8 | 0 | 8 | 0 | 6 | **43** |
| Battle Cry | prototype | Neutral | 1 | 6 | 0 | 7 | 2 | 0 | 6 | 6 | 0 | **28** |
| Bear Charge | Druid | Melee | 3 | 5 | 5 | 5 | 5 | 0 | 7 | 8 | 3 | **41** |
| Bear Shape | Druid | Neutral | 3 | 8 | 0 | 8 | 3 | 0 | 4 | 7 | 3 | **36** |
| Beast Lunge | Druid Cudgel, Druid | Melee | 3 | 6 | 4 | 3 | 4 | 0 | 6 | 0 | 0 | **26** |
| Benediction | Cleric Lash | Holy | 5 | 0 | 0 | 7 | 6 | 0 | 4 | 3 | 3 | **28** |
| Benediction | Scholar | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **5** |
| Black Frost | Assassin Kris, Assassin | Magic | 2 | 7 | 0 | 7 | 3 | 0 | 5 | 7 | 0 | **31** |
| Black Hole | Wizard Staff, Wizard | Magic | 10 | 0 | 6 | 8 | 6 | 5 | 6 | 4 | 6 | **51** |
| Bladestorm | prototype | Neutral | 2 | 5 | 0 | 8 | 5 | 0 | 7 | 0 | 6 | **33** |
| Blessed Armor | Crusader | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **6** |
| Blightspore | Druid Spear, Druid Cudgel | Magic | 6 | 0 | 6 | 3 | 2 | 0 | 1 | 5 | 0 | **23** |
| Blink | Assassin Spellblade, Assassin Kris, Wizard Wand | Magic | 0 | 7 | 4 | 0 | 0 | 0 | 0 | 2 | 0 | **13** |
| Blink Nova | Wizard | Magic | 6 | 5 | 4 | 7 | 5 | 0 | 7 | 3 | 0 | **37** |
| Bloodfire | prototype | Neutral | 5 | 4 | 9 | 4 | 4 | 0 | 0 | 3 | 6 | **35** |
| Boulder Toss | Barbarian Hammer, Druid Spear, Druid Cudgel | Neutral | 7 | 1 | 6 | 2 | 6 | 0 | 4 | 4 | 6 | **36** |
| Bramble Snare | Druid | Magic | 2 | 5 | 5 | 5 | 4 | 0 | 0 | 4 | 0 | **25** |
| Brand | prototype | Neutral | 5 | 5 | 8 | 3 | 4 | 0 | 0 | 3 | 6 | **34** |
| Briar Ward | Druid Spear | Magic | 1 | 4 | 1 | 7 | 5 | 0 | 2 | 0 | 3 | **23** |
| Bull Rush | Barbarian | Melee | 3 | 4 | 5 | 5 | 4 | 0 | 7 | 5 | 3 | **36** |
| Bulwark Bash | prototype | Neutral | 4 | 5 | 1 | 6 | 8 | 0 | 7 | 6 | 6 | **43** |
| Bulwark March | prototype | Neutral | 1 | 7 | 5 | 6 | 1 | 0 | 5 | 0 | 0 | **25** |
| Burning Charge | Crusader Flail, Crusader Morning Star | Melee | 7 | 4 | 3 | 4 | 6 | 0 | 7 | 3 | 3 | **37** |
| Burning Familiar | Scholar | Magic | 10 | 0 | 10 | 3 | 2 | 8 | 3 | 3 | 3 | **42** |
| Caltrop Ring | Gladiator Axe, Gladiator | Ranged | 2 | 0 | 0 | 8 | 2 | 6 | 0 | 7 | 0 | **25** |
| Cathedral Beam | Scholar Scroll, Scholar | Holy | 10 | 0 | 7 | 4 | 5 | 0 | 6 | 5 | 3 | **40** |
| Censer Storm | Crusader Flail, Crusader Morning Star | Melee | 7 | 3 | 0 | 7 | 4 | 0 | 1 | 3 | 3 | **28** |
| Chain Lightning | Wizard Staff, Wizard | Magic | 8 | 0 | 8 | 2 | 4 | 0 | 2 | 4 | 0 | **28** |
| Chain Sash Lash | Monk | Ranged | 1 | 7 | 4 | 1 | 2 | 0 | 2 | 5 | 0 | **22** |
| Chain Snap | Crusader | Melee | 2 | 6 | 2 | 3 | 5 | 0 | 6 | 0 | 0 | **24** |
| Chains of Penance | Cleric Sceptre, Cleric Lash | Holy | 5 | 0 | 7 | 2 | 7 | 0 | 7 | 4 | 3 | **35** |
| Champion's Gambit | Gladiator Axe, Gladiator | Melee | 7 | 5 | 4 | 7 | 5 | 0 | 5 | 7 | 3 | **43** |
| Cinder Spit | prototype | Neutral | 5 | 5 | 8 | 3 | 4 | 0 | 0 | 3 | 6 | **34** |
| Circle of Warding | Scholar Codex | Holy | 10 | 0 | 0 | 6 | 5 | 2 | 1 | 2 | 3 | **29** |
| Cold Gust | prototype | Neutral | 2 | 5 | 8 | 5 | 5 | 0 | 0 | 6 | 3 | **34** |
| Colossus Fist | Barbarian | Melee | 9 | 0 | 1 | 6 | 8 | 0 | 10 | 7 | 6 | **47** |
| Colossus Overhead | Gladiator | Melee | 7 | 1 | 1 | 5 | 7 | 0 | 6 | 8 | 6 | **41** |
| Conqueror's Charge | prototype | Neutral | 3 | 3 | 7 | 6 | 7 | 0 | 7 | 0 | 6 | **39** |
| Consecrate | Cleric Sceptre, Cleric | Holy | 8 | 0 | 0 | 7 | 2 | 5 | 2 | 3 | 0 | **27** |
| Consecrated Ground | Cleric Sceptre, Cleric Lash | Holy | 5 | 0 | 1 | 6 | 3 | 3 | 0 | 4 | 0 | **22** |
| Consecration | Crusader Flail, Crusader | Holy | 8 | 0 | 0 | 7 | 2 | 5 | 2 | 3 | 0 | **27** |
| Counter Shot | Ranger Bow, Ranger Knives | Ranged | 6 | 4 | 2 | 2 | 6 | 0 | 7 | 1 | 6 | **34** |
| Crane's Hook | Monk Wraps, Monk | Ranged | 3 | 6 | 2 | 3 | 4 | 0 | 6 | 3 | 3 | **30** |
| Creeping Sigil | Scholar Codex | Magic | 8 | 0 | 7 | 3 | 4 | 0 | 2 | 0 | 3 | **27** |
| Crescent Moon Flash | Monk Wraps, Monk | Ranged | 2 | 5 | 4 | 8 | 5 | 0 | 5 | 5 | 3 | **37** |
| Crimson Gash | Gladiator Axe, Gladiator Halberd | Melee | 6 | 6 | 1 | 4 | 3 | 0 | 1 | 4 | 3 | **28** |
| Crowd's Roar | Gladiator Halberd | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **9** |
| Crown Breaker | prototype | Neutral | 4 | 4 | 0 | 8 | 7 | 0 | 7 | 6 | 6 | **42** |
| Crown Fire | prototype | Neutral | 5 | 4 | 4 | 4 | 5 | 0 | 0 | 3 | 6 | **31** |
| Crusader's Charge | Crusader | Melee | 10 | 4 | 6 | 5 | 4 | 4 | 5 | 7 | 3 | **48** |
| Cyclone Slash | Barbarian Hammer, Gladiator Halberd | Melee | 3 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 6 | **32** |
| Dawn Breath | prototype | Neutral | 5 | 4 | 9 | 4 | 5 | 0 | 0 | 3 | 6 | **36** |
| Dead Aim | Ranger Bow, Ranger | Ranged | 10 | 0 | 10 | 2 | 5 | 0 | 5 | 5 | 3 | **40** |
| Death Lotus | Assassin | Ranged | 3 | 0 | 0 | 8 | 3 | 0 | 5 | 3 | 3 | **25** |
| Disengage | Ranger Knives | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **33** |
| Drifting Soul | prototype | Neutral | 3 | 5 | 4 | 3 | 6 | 0 | 0 | 6 | 6 | **33** |
| Duellist's Lunge | prototype | Neutral | 2 | 5 | 6 | 5 | 6 | 0 | 6 | 0 | 6 | **36** |
| Eagle Eye | Ranger Knives | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Earthquake | Barbarian Maul, Barbarian Hammer, Druid Spear, Druid Cudgel | Melee | 5 | 2 | 0 | 8 | 7 | 0 | 4 | 4 | 3 | **33** |
| Earthrender | Barbarian | Melee | 4 | 3 | 6 | 3 | 6 | 0 | 5 | 6 | 3 | **36** |
| Ember Breath | prototype | Neutral | 6 | 3 | 5 | 7 | 7 | 0 | 5 | 3 | 6 | **42** |
| Ember Censer | Crusader Flail, Crusader | Holy | 7 | 0 | 6 | 3 | 3 | 0 | 3 | 3 | 0 | **25** |
| Ember Motes | Wizard Staff, Wizard | Magic | 7 | 0 | 10 | 2 | 2 | 5 | 3 | 3 | 0 | **32** |
| Emperor's Decree | Gladiator Axe, Gladiator | Melee | 7 | 5 | 6 | 6 | 6 | 0 | 5 | 9 | 6 | **50** |
| Entangling Roots | Druid Spear, Druid Cudgel | Magic | 1 | 0 | 5 | 3 | 7 | 0 | 1 | 5 | 3 | **25** |
| Falling Star | Crusader Flail, Crusader Morning Star | Melee | 6 | 1 | 3 | 7 | 7 | 0 | 4 | 3 | 6 | **37** |
| Familiar Tome | Scholar | Magic | 10 | 0 | 10 | 3 | 3 | 7 | 4 | 0 | 3 | **40** |
| Fan of Blades | Ranger Bow, Ranger | Ranged | 5 | 0 | 6 | 6 | 2 | 0 | 2 | 4 | 0 | **25** |
| Femur Throw | prototype | Neutral | 6 | 5 | 7 | 4 | 6 | 0 | 0 | 4 | 6 | **38** |
| Feral Pounce | Druid Spear | Melee | 1 | 7 | 3 | 4 | 5 | 0 | 2 | 5 | 3 | **30** |
| Fireball | prototype | Magic | 2 | 0 | 9 | 1 | 2 | 0 | 2 | 0 | 0 | **16** |
| Flame Stride | Wizard | Magic | 10 | 6 | 4 | 4 | 0 | 4 | 0 | 3 | 0 | **31** |
| Flying Knee | prototype | Neutral | 3 | 6 | 2 | 2 | 6 | 0 | 3 | 6 | 6 | **34** |
| Force Palm | prototype | Neutral | 3 | 6 | 3 | 3 | 4 | 0 | 7 | 6 | 3 | **35** |
| Force Push | Wizard | Magic | 3 | 0 | 5 | 5 | 4 | 0 | 10 | 0 | 0 | **27** |
| Forge Wave | prototype | Neutral | 6 | 5 | 8 | 5 | 6 | 0 | 0 | 3 | 6 | **39** |
| Frost Circle | Wizard Staff, Wizard | Magic | 6 | 4 | 5 | 6 | 2 | 4 | 0 | 6 | 0 | **33** |
| Frost Crescent | Assassin Spellblade | Magic | 5 | 0 | 7 | 3 | 6 | 0 | 1 | 6 | 3 | **31** |
| Fuse Toss | prototype | Neutral | 6 | 5 | 4 | 2 | 6 | 0 | 0 | 3 | 6 | **32** |
| Gale Cry | prototype | Neutral | 2 | 5 | 0 | 10 | 5 | 0 | 9 | 0 | 6 | **37** |
| Ghost Kunai | Assassin | Ranged | 2 | 0 | 7 | 2 | 3 | 0 | 3 | 3 | 0 | **20** |
| Glacier Chunk | prototype | Neutral | 3 | 4 | 4 | 5 | 7 | 0 | 0 | 6 | 6 | **35** |
| Glacier Spikes | Wizard Staff, Wizard | Magic | 8 | 0 | 7 | 4 | 5 | 0 | 3 | 4 | 3 | **34** |
| Glyph Bolt | Scholar Codex, Scholar Scroll | Magic | 8 | 0 | 8 | 1 | 4 | 0 | 1 | 3 | 0 | **25** |
| Grave Wail | prototype | Neutral | 2 | 4 | 9 | 4 | 4 | 0 | 0 | 6 | 6 | **35** |
| Gravity Well | Wizard | Magic | 6 | 0 | 5 | 7 | 4 | 3 | 5 | 0 | 0 | **30** |
| Grease Slop | prototype | Neutral | 2 | 4 | 4 | 5 | 5 | 0 | 0 | 6 | 6 | **32** |
| Ground Slam | Barbarian Hammer, Crusader Morning Star, Druid Spear | Melee | 7 | 3 | 2 | 5 | 5 | 0 | 7 | 0 | 6 | **35** |
| Gut Cleave | Gladiator Axe, Gladiator | Melee | 6 | 5 | 1 | 4 | 5 | 0 | 5 | 4 | 0 | **30** |
| Gut Hook | Barbarian Maul, Barbarian | Melee | 5 | 6 | 1 | 3 | 5 | 0 | 6 | 4 | 0 | **30** |
| Hallowed Embers | Crusader Flail, Crusader Morning Star | Holy | 6 | 0 | 2 | 5 | 3 | 2 | 0 | 3 | 0 | **21** |
| Hammer of Faith | Crusader Flail, Crusader | Melee | 7 | 1 | 5 | 8 | 7 | 0 | 6 | 8 | 6 | **48** |
| Hamstring Bolt | Ranger Bow, Ranger | Ranged | 1 | 7 | 8 | 1 | 3 | 0 | 2 | 7 | 0 | **29** |
| Harvest Moon | Monk | Ranged | 3 | 4 | 0 | 7 | 4 | 0 | 4 | 7 | 3 | **32** |
| Hatchet Toss | Gladiator | Ranged | 2 | 0 | 7 | 2 | 3 | 0 | 3 | 3 | 0 | **20** |
| Headbutt | prototype | Neutral | 4 | 6 | 1 | 2 | 7 | 0 | 3 | 6 | 6 | **35** |
| Headsman's Cleave | Gladiator Halberd | Melee | 2 | 1 | 3 | 4 | 7 | 0 | 7 | 0 | 6 | **30** |
| Heal | Cleric Lash, Crusader Morning Star, Monk Scythe, Scholar Codex | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **6** |
| Heartseeker | Ranger Knives | Ranged | 2 | 0 | 10 | 1 | 7 | 0 | 4 | 0 | 6 | **30** |
| Heaven's Tether | Monk Wraps, Monk | Holy | 6 | 0 | 8 | 2 | 5 | 0 | 8 | 5 | 3 | **37** |
| Hex Bolt | prototype | Neutral | 6 | 5 | 8 | 3 | 5 | 0 | 0 | 5 | 6 | **38** |
| High Note | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Hoard Glob | prototype | Neutral | 2 | 4 | 9 | 4 | 4 | 0 | 0 | 6 | 6 | **35** |
| Hoarfrost Sigil | Assassin Spellblade | Magic | 1 | 0 | 2 | 3 | 7 | 2 | 1 | 7 | 3 | **26** |
| Holy Pillar | Cleric Sceptre, Cleric Lash, Crusader Morning Star, Monk Wraps, Monk Scythe, Scholar Codex, Scholar Scroll | Holy | 3 | 0 | 2 | 4 | 7 | 0 | 1 | 4 | 3 | **24** |
| Holy Spark | Cleric Sceptre, Cleric | Holy | 5 | 0 | 7 | 2 | 3 | 0 | 3 | 3 | 0 | **23** |
| Hunter's Mark | Ranger | Ranged | 1 | 0 | 8 | 1 | 2 | 0 | 2 | 4 | 0 | **18** |
| Hunting Owl | Scholar | Magic | 9 | 0 | 10 | 2 | 3 | 8 | 3 | 0 | 0 | **35** |
| Hurled Hatchet | Gladiator Halberd | Ranged | 6 | 0 | 8 | 1 | 4 | 0 | 4 | 0 | 3 | **26** |
| Hurricane Kick | prototype | Neutral | 4 | 7 | 2 | 5 | 2 | 0 | 2 | 6 | 3 | **31** |
| Incense Trail | Monk | Holy | 9 | 8 | 3 | 4 | 0 | 6 | 0 | 4 | 0 | **34** |
| Ink Blot | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Ink Bolt | Scholar Scroll, Scholar | Magic | 5 | 7 | 6 | 2 | 3 | 0 | 3 | 6 | 0 | **32** |
| Inscribed Ward | Scholar Codex, Scholar Scroll | Holy | 4 | 0 | 0 | 6 | 5 | 0 | 7 | 6 | 3 | **31** |
| Iron March | Crusader | Melee | 3 | 5 | 4 | 5 | 4 | 0 | 5 | 5 | 3 | **34** |
| Iron Skin | Barbarian Hammer | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Javelin Pin | Gladiator Axe, Gladiator | Ranged | 4 | 0 | 8 | 2 | 4 | 0 | 2 | 6 | 0 | **26** |
| Judgment Smite | Crusader | Holy | 6 | 3 | 5 | 5 | 5 | 0 | 0 | 4 | 3 | **31** |
| Juggernaut | Barbarian | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **15** |
| Ki Wave | prototype | Neutral | 2 | 6 | 6 | 2 | 3 | 0 | 3 | 6 | 0 | **28** |
| Knifepoint Rush | Assassin | Ranged | 5 | 8 | 4 | 3 | 4 | 0 | 4 | 2 | 0 | **30** |
| Leap Slam | Barbarian Maul, Barbarian Hammer | Melee | 6 | 3 | 3 | 6 | 6 | 0 | 4 | 6 | 6 | **40** |
| Leg Sweep | prototype | Neutral | 2 | 6 | 1 | 6 | 5 | 0 | 2 | 4 | 3 | **29** |
| Lexicon Storm | Scholar | Magic | 9 | 0 | 10 | 2 | 3 | 6 | 5 | 0 | 3 | **38** |
| Lightning Dash | Monk Scythe | Neutral | 4 | 9 | 3 | 4 | 6 | 0 | 1 | 4 | 3 | **34** |
| Lightwing Dash | Cleric | Holy | 9 | 7 | 4 | 4 | 0 | 5 | 0 | 4 | 0 | **33** |
| Lumen Shard | Cleric Sceptre, Cleric Lash | Holy | 3 | 0 | 8 | 1 | 3 | 0 | 4 | 4 | 0 | **23** |
| Lunge | Gladiator Axe, Gladiator Halberd | Melee | 5 | 7 | 3 | 2 | 4 | 0 | 1 | 6 | 3 | **31** |
| Magic Missile | Assassin Spellblade, Assassin Kris, Scholar Codex, Wizard Staff, Wizard Wand | Magic | 2 | 0 | 9 | 0 | 3 | 0 | 1 | 4 | 0 | **19** |
| Magma Lob | prototype | Neutral | 5 | 5 | 4 | 3 | 5 | 0 | 0 | 3 | 6 | **31** |
| Mana Surge | Wizard Wand | Magic | 0 | 3 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **3** |
| Margin Notes | Scholar | Magic | 9 | 8 | 3 | 4 | 0 | 6 | 0 | 3 | 0 | **33** |
| Mark for Death | Ranger Bow, Ranger | Ranged | 2 | 0 | 8 | 1 | 4 | 0 | 2 | 6 | 0 | **23** |
| Martyr's Stand | Cleric | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **5** |
| Mauling Frenzy | Druid Cudgel, Druid | Melee | 7 | 5 | 1 | 5 | 6 | 0 | 8 | 3 | 3 | **38** |
| Mending Light | Cleric | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **4** |
| Miracle | Cleric | Holy | 5 | 1 | 0 | 10 | 6 | 0 | 9 | 7 | 6 | **44** |
| Miracle of Mending | Cleric Lash | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **6** |
| Mire Spit | prototype | Neutral | 7 | 5 | 4 | 5 | 6 | 0 | 0 | 5 | 6 | **38** |
| Moment of the Hunt | Ranger | Ranged | 4 | 9 | 5 | 5 | 4 | 0 | 2 | 9 | 0 | **38** |
| Moon Fang | Monk | Ranged | 3 | 0 | 6 | 4 | 4 | 0 | 4 | 3 | 0 | **24** |
| Morning Star Crush | Crusader Flail, Crusader | Melee | 8 | 3 | 1 | 7 | 6 | 0 | 5 | 8 | 3 | **41** |
| Mountain Shove | Barbarian | Melee | 2 | 5 | 1 | 5 | 4 | 0 | 10 | 0 | 3 | **30** |
| Mountain Slam | prototype | Neutral | 4 | 3 | 0 | 10 | 8 | 0 | 6 | 6 | 6 | **43** |
| Mountain Toss | prototype | Neutral | 4 | 4 | 4 | 5 | 7 | 0 | 0 | 0 | 6 | **30** |
| Nightmare Cat | Assassin | Magic | 10 | 0 | 10 | 3 | 3 | 8 | 3 | 5 | 3 | **45** |
| Oak Bash | Druid | Melee | 6 | 5 | 1 | 5 | 5 | 0 | 5 | 7 | 3 | **37** |
| Page Wisp | Scholar Scroll, Scholar | Magic | 7 | 0 | 10 | 2 | 2 | 5 | 3 | 3 | 0 | **32** |
| Penitent Prayer | Crusader | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **4** |
| Pillar of Dawn | Cleric Sceptre, Cleric | Holy | 5 | 3 | 5 | 5 | 5 | 0 | 0 | 4 | 3 | **30** |
| Pillar of Judgment | Cleric Lash | Holy | 4 | 0 | 3 | 5 | 7 | 0 | 2 | 0 | 6 | **27** |
| Pinning Shot | Gladiator Axe, Gladiator Halberd, Monk Wraps, Monk Scythe, Ranger Bow, Ranger Knives | Ranged | 3 | 0 | 10 | 1 | 8 | 0 | 1 | 5 | 6 | **34** |
| Pit Spit | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Primal Roar | Druid | Neutral | 4 | 5 | 0 | 8 | 5 | 0 | 8 | 8 | 6 | **44** |
| Prism Lance | Wizard | Magic | 10 | 0 | 9 | 6 | 6 | 0 | 8 | 0 | 6 | **45** |
| Psalm of Mending | Scholar | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **4** |
| Radiant Lance | Cleric Sceptre, Cleric | Holy | 10 | 0 | 8 | 2 | 4 | 0 | 4 | 3 | 3 | **34** |
| Reaping Gale | Monk Scythe | Ranged | 5 | 0 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **26** |
| Reaping Hook | Gladiator Axe, Gladiator Halberd | Melee | 5 | 4 | 2 | 2 | 7 | 0 | 4 | 4 | 3 | **31** |
| Reaver Spin | Barbarian Maul, Barbarian | Melee | 6 | 4 | 0 | 7 | 4 | 0 | 3 | 7 | 3 | **34** |
| Renewing Aura | Cleric | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **5** |
| Repulse | Wizard Wand | Magic | 4 | 0 | 0 | 7 | 5 | 0 | 7 | 0 | 3 | **26** |
| Retiarius Net | Gladiator | Ranged | 1 | 0 | 6 | 4 | 3 | 0 | 0 | 4 | 0 | **18** |
| Retreating Shot | Assassin Spellblade, Monk Scythe, Ranger Knives | Ranged | 3 | 7 | 9 | 0 | 4 | 0 | 3 | 0 | 0 | **26** |
| Rime Knife | Assassin Spellblade, Assassin Kris | Ranged | 1 | 0 | 7 | 1 | 2 | 0 | 1 | 6 | 0 | **18** |
| Rime Shard | prototype | Neutral | 2 | 5 | 8 | 3 | 4 | 0 | 0 | 6 | 6 | **34** |
| Ritual Ring | prototype | Neutral | 5 | 4 | 0 | 9 | 5 | 0 | 8 | 3 | 6 | **40** |
| Rock Hurl | prototype | Neutral | 3 | 4 | 4 | 5 | 6 | 0 | 0 | 0 | 6 | **28** |
| Rolling Volley | Ranger | Ranged | 3 | 8 | 7 | 1 | 2 | 0 | 2 | 2 | 0 | **25** |
| Rubble Spit | prototype | Neutral | 2 | 5 | 4 | 4 | 6 | 0 | 0 | 0 | 6 | **27** |
| Sacred Heart | Cleric Sceptre, Cleric | Holy | 6 | 0 | 0 | 8 | 4 | 0 | 5 | 6 | 3 | **32** |
| Sacred Rebuke | Cleric Lash | Holy | 3 | 1 | 0 | 7 | 7 | 0 | 7 | 3 | 3 | **31** |
| Sacred Rune | Scholar Codex, Scholar Scroll | Holy | 4 | 0 | 2 | 4 | 7 | 4 | 5 | 4 | 3 | **33** |
| Sacred Seal | Scholar Scroll, Scholar | Holy | 5 | 0 | 5 | 6 | 5 | 0 | 0 | 4 | 0 | **25** |
| Saffron Ember | Monk Wraps, Monk | Holy | 6 | 0 | 6 | 2 | 3 | 0 | 3 | 3 | 0 | **23** |
| Sand Kick | Gladiator | Neutral | 2 | 7 | 0 | 6 | 3 | 0 | 3 | 7 | 0 | **28** |
| Scalding Gravy | prototype | Neutral | 5 | 4 | 0 | 9 | 6 | 0 | 7 | 3 | 6 | **40** |
| Scale Hex | prototype | Neutral | 1 | 5 | 8 | 3 | 3 | 0 | 0 | 6 | 6 | **32** |
| Scythe Vault | Monk | Ranged | 4 | 6 | 5 | 5 | 5 | 0 | 5 | 2 | 3 | **35** |
| Second Wind | prototype | Neutral | 1 | 6 | 0 | 6 | 2 | 0 | 4 | 7 | 0 | **26** |
| Sentence | prototype | Neutral | 5 | 5 | 7 | 3 | 5 | 0 | 0 | 3 | 6 | **34** |
| Serpent Coil | Assassin Kris, Assassin | Magic | 6 | 0 | 10 | 2 | 3 | 7 | 0 | 4 | 0 | **32** |
| Shades | Assassin | Magic | 10 | 6 | 10 | 3 | 3 | 6 | 4 | 4 | 3 | **49** |
| Shadow Cat | Assassin Kris, Assassin | Magic | 9 | 0 | 10 | 2 | 2 | 7 | 1 | 4 | 0 | **35** |
| Shadow Step | Assassin Spellblade | Magic | 1 | 7 | 4 | 4 | 4 | 0 | 2 | 5 | 3 | **30** |
| Shadow Step | Ranger | Neutral | 0 | 10 | 4 | 0 | 0 | 0 | 0 | 3 | 0 | **17** |
| Shard Spray | prototype | Neutral | 2 | 5 | 8 | 5 | 5 | 0 | 0 | 6 | 3 | **34** |
| Shatter | Assassin Spellblade, Assassin Kris | Magic | 5 | 0 | 0 | 7 | 6 | 0 | 7 | 4 | 6 | **35** |
| Shoulder Charge | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 3 | 6 | 3 | 4 | 5 | 0 | 7 | 2 | 3 | **33** |
| Shove of Faith | Cleric Sceptre, Cleric | Neutral | 2 | 6 | 0 | 4 | 3 | 0 | 8 | 6 | 0 | **29** |
| Skirmish Throw | Ranger Bow, Ranger Knives | Ranged | 2 | 7 | 4 | 2 | 5 | 0 | 4 | 6 | 3 | **33** |
| Skull Bolt | prototype | Neutral | 5 | 5 | 8 | 3 | 5 | 0 | 0 | 3 | 6 | **35** |
| Skull Cracker | Barbarian Maul, Barbarian | Melee | 4 | 6 | 0 | 4 | 5 | 0 | 3 | 6 | 0 | **28** |
| Skull Splitter | Barbarian Maul, Barbarian Hammer | Melee | 9 | 2 | 4 | 3 | 6 | 0 | 3 | 4 | 6 | **37** |
| Slag Lob | prototype | Neutral | 2 | 5 | 4 | 3 | 5 | 0 | 0 | 0 | 6 | **25** |
| Snap Shot | Ranger Bow, Ranger Knives | Ranged | 5 | 3 | 8 | 0 | 2 | 0 | 1 | 5 | 0 | **24** |
| Snare Wire | Ranger | Ranged | 1 | 0 | 7 | 2 | 3 | 0 | 0 | 4 | 0 | **17** |
| Somersault Kick | prototype | Neutral | 3 | 5 | 0 | 3 | 5 | 0 | 5 | 6 | 3 | **30** |
| Spark | Assassin Spellblade, Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 2 | 0 | 7 | 0 | 2 | 0 | 1 | 6 | 0 | **18** |
| Spear of Bone | prototype | Neutral | 3 | 5 | 8 | 5 | 6 | 0 | 0 | 0 | 6 | **33** |
| Spirit Grizzly | Druid Cudgel, Druid | Magic | 10 | 0 | 10 | 4 | 5 | 8 | 5 | 6 | 3 | **51** |
| Spirit Owl | Wizard | Magic | 7 | 0 | 10 | 2 | 2 | 8 | 2 | 0 | 0 | **31** |
| Spore Cloud | prototype | Neutral | 6 | 5 | 4 | 4 | 5 | 0 | 0 | 5 | 6 | **35** |
| Standard Stomp | prototype | Neutral | 2 | 4 | 0 | 10 | 5 | 0 | 8 | 0 | 6 | **35** |
| Stomp | Barbarian Hammer, Crusader Morning Star, Druid Spear, Druid Cudgel, Gladiator Halberd | Neutral | 3 | 6 | 0 | 6 | 5 | 0 | 2 | 2 | 3 | **27** |
| Stone Fling | Barbarian | Neutral | 3 | 5 | 6 | 2 | 4 | 0 | 5 | 0 | 0 | **25** |
| Storm Lotus | Monk Wraps, Monk | Holy | 7 | 0 | 5 | 5 | 4 | 0 | 3 | 6 | 3 | **33** |
| Swarm of Wasps | Druid Cudgel, Druid | Magic | 7 | 0 | 10 | 1 | 2 | 5 | 2 | 5 | 0 | **32** |
| Temple Bell | Monk | Holy | 4 | 5 | 0 | 6 | 3 | 0 | 6 | 3 | 0 | **27** |
| Thorn Carpet | Druid | Magic | 9 | 7 | 4 | 4 | 0 | 6 | 0 | 5 | 0 | **35** |
| Thorn Lash | Druid Spear | Magic | 1 | 0 | 4 | 2 | 4 | 0 | 4 | 0 | 0 | **15** |
| Thousand Needles | Ranger | Ranged | 5 | 0 | 7 | 2 | 3 | 0 | 2 | 4 | 0 | **23** |
| Thousand Prayers | Monk Wraps, Monk | Holy | 10 | 0 | 4 | 8 | 5 | 1 | 4 | 7 | 6 | **45** |
| Thunder Clap | prototype | Neutral | 2 | 6 | 1 | 6 | 4 | 0 | 5 | 6 | 3 | **33** |
| Thunderclap Palm | Monk Wraps, Monk Scythe | Holy | 8 | 0 | 0 | 6 | 6 | 0 | 7 | 4 | 3 | **34** |
| Tiger Knuckle | prototype | Neutral | 3 | 7 | 1 | 2 | 4 | 0 | 5 | 6 | 3 | **31** |
| Tinker's Net | prototype | Neutral | 1 | 4 | 8 | 3 | 3 | 0 | 0 | 4 | 6 | **29** |
| Titan Drop | Barbarian Maul, Barbarian | Melee | 7 | 1 | 5 | 8 | 7 | 0 | 6 | 8 | 6 | **48** |
| Toll | prototype | Neutral | 2 | 4 | 0 | 9 | 5 | 0 | 7 | 0 | 6 | **33** |
| Twin Chop | prototype | Neutral | 1 | 6 | 4 | 6 | 7 | 0 | 5 | 0 | 6 | **35** |
| Umbral Step | Assassin Kris, Assassin | Magic | 5 | 9 | 5 | 4 | 0 | 5 | 0 | 7 | 0 | **35** |
| Unyielding | Gladiator | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **17** |
| Vaulting Shot | Ranger Knives | Ranged | 3 | 7 | 3 | 4 | 6 | 0 | 1 | 2 | 3 | **29** |
| Violet Ember | prototype | Neutral | 5 | 5 | 8 | 5 | 6 | 0 | 0 | 3 | 6 | **38** |
| Viper Knife | Assassin | Ranged | 6 | 8 | 6 | 1 | 2 | 0 | 1 | 6 | 0 | **30** |
| Viper Nest | Assassin Kris, Assassin | Magic | 10 | 0 | 10 | 2 | 2 | 7 | 2 | 5 | 0 | **38** |
| Vow of the Martyr | Crusader Flail, Crusader | Melee | 8 | 7 | 1 | 6 | 7 | 0 | 7 | 7 | 0 | **43** |
| War Cry | Barbarian Maul, Barbarian Hammer, Crusader Morning Star | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **9** |
| War Stomp | Barbarian Maul, Barbarian | Neutral | 3 | 4 | 0 | 8 | 5 | 0 | 5 | 6 | 3 | **34** |
| Warchief's Leap | prototype | Neutral | 3 | 3 | 8 | 6 | 7 | 0 | 7 | 0 | 6 | **40** |
| Warden's Chain | prototype | Neutral | 6 | 4 | 5 | 6 | 7 | 0 | 10 | 3 | 6 | **47** |
| Warding Word | Scholar | Holy | 1 | 6 | 0 | 6 | 3 | 0 | 6 | 3 | 0 | **25** |
| Whirling Halberd | Gladiator | Melee | 6 | 4 | 0 | 8 | 4 | 0 | 4 | 7 | 3 | **36** |
| Whirling Reap | Monk Wraps, Monk Scythe | Ranged | 5 | 0 | 0 | 7 | 6 | 0 | 1 | 6 | 6 | **31** |
| Wing Buffet | prototype | Neutral | 3 | 4 | 0 | 9 | 7 | 0 | 8 | 6 | 6 | **43** |
| Wings of Mercy | Cleric | Holy | 3 | 4 | 0 | 8 | 4 | 0 | 7 | 4 | 3 | **33** |
| Wolf Companion | Druid Cudgel, Druid | Magic | 8 | 0 | 10 | 2 | 2 | 8 | 2 | 4 | 0 | **36** |
| Wolf Form | Druid | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Wraith Thrust | Assassin Spellblade | Ranged | 8 | 4 | 4 | 3 | 6 | 0 | 7 | 1 | 3 | **36** |
| Zephyr Step | Monk Scythe | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Absolute Zero | Assassin Spellblade, Assassin Kris | Magic | 2 | 6 | 0 | 9 | 10 | 0 | 2 | 7 | **36** |
| Aegis of Flame | Crusader Flail, Crusader Morning Star | Holy | 5 | 5 | 0 | 7 | 4 | 0 | 1 | 7 | **29** |
| Angelic Descent | Cleric | Holy | 9 | 3 | 6 | 8 | 7 | 0 | 8 | 5 | **46** |
| Apocalypse Dragon | Wizard Staff, Wizard | Magic | 10 | 2 | 10 | 5 | 6 | 10 | 6 | 4 | **53** |
| Apocrypha | Scholar Scroll, Scholar | Holy | 10 | 3 | 4 | 10 | 5 | 5 | 4 | 4 | **45** |
| Arcane Barrage | Scholar Codex, Wizard Wand | Magic | 6 | 5 | 8 | 1 | 4 | 0 | 5 | 4 | **33** |
| Arcane Storm | Wizard Staff, Wizard Wand | Magic | 9 | 5 | 0 | 8 | 4 | 0 | 1 | 7 | **34** |
| Archmage | Wizard Wand | Magic | 9 | 6 | 0 | 8 | 7 | 0 | 9 | 6 | **45** |
| Archon | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Arena Quake | Gladiator Axe, Gladiator | Melee | 6 | 3 | 0 | 10 | 7 | 0 | 9 | 6 | **41** |
| Arrow Eclipse | Ranger Bow, Ranger Knives | Ranged | 8 | 3 | 4 | 8 | 4 | 0 | 1 | 6 | **34** |
| Arrow Storm | Ranger Bow, Ranger Knives | Ranged | 5 | 5 | 4 | 6 | 3 | 0 | 1 | 7 | **31** |
| Arrow Storm | Ranger Bow, Ranger | Ranged | 7 | 5 | 6 | 7 | 3 | 4 | 2 | 7 | **41** |
| Ashen Whirl | prototype | Neutral | 6 | 4 | 0 | 9 | 7 | 0 | 6 | 4 | **36** |
| Avalanche | Barbarian Maul, Barbarian Hammer, Druid Spear | Melee | 8 | 3 | 6 | 4 | 5 | 0 | 3 | 4 | **33** |
| Avatar of Light | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Ave Imperator | Gladiator | Melee | 10 | 5 | 6 | 7 | 10 | 0 | 10 | 9 | **57** |
| Axe Storm | Gladiator Axe, Gladiator Halberd | Ranged | 10 | 5 | 7 | 3 | 3 | 0 | 4 | 7 | **39** |
| Axe Storm | prototype | Neutral | 5 | 4 | 0 | 8 | 7 | 0 | 7 | 6 | **37** |
| Banshee Wail | prototype | Neutral | 7 | 4 | 0 | 9 | 7 | 0 | 6 | 7 | **40** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **34** |
| Bear Form | Druid Spear, Druid Cudgel | Magic | 2 | 5 | 0 | 7 | 5 | 0 | 3 | 8 | **30** |
| Berserker Rush | Barbarian Hammer, Gladiator Axe, Gladiator Halberd | Melee | 7 | 8 | 5 | 4 | 3 | 0 | 2 | 5 | **34** |
| Binding Litany | Scholar Codex, Scholar Scroll | Holy | 7 | 7 | 1 | 5 | 5 | 0 | 8 | 4 | **37** |
| Black Moon | Monk | Ranged | 9 | 4 | 0 | 10 | 9 | 6 | 8 | 9 | **55** |
| Blizzard | Wizard Staff, Wizard | Magic | 10 | 2 | 6 | 9 | 4 | 6 | 2 | 7 | **46** |
| Bog Quake | prototype | Neutral | 9 | 4 | 0 | 9 | 7 | 0 | 6 | 6 | **41** |
| Bolt Storm | Ranger Bow, Ranger Knives | Ranged | 8 | 5 | 9 | 2 | 2 | 0 | 5 | 4 | **35** |
| Bone Crusher | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 6 | 3 | 1 | 5 | 8 | 0 | 8 | 4 | **35** |
| Bullet Hell | Scholar | Magic | 10 | 4 | 4 | 9 | 3 | 4 | 3 | 1 | **38** |
| Call of the Pack | Druid Cudgel, Druid | Magic | 10 | 4 | 10 | 2 | 3 | 9 | 2 | 4 | **44** |
| Cataclysm | Barbarian Maul, Barbarian Hammer | Melee | 8 | 3 | 0 | 10 | 4 | 0 | 2 | 7 | **34** |
| Champion of the Sands | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Cleansing Fire | Crusader Flail, Crusader Morning Star | Holy | 8 | 4 | 8 | 5 | 2 | 0 | 4 | 4 | **35** |
| Court of Owls | Scholar Scroll, Scholar | Magic | 10 | 4 | 10 | 3 | 3 | 9 | 3 | 7 | **49** |
| Crusade | Crusader Morning Star | Melee | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 7 | **42** |
| Cyclone Ascension | prototype | Neutral | 8 | 6 | 1 | 6 | 7 | 0 | 10 | 7 | **45** |
| Deadeye | Ranger Bow, Ranger Knives | Ranged | 4 | 3 | 10 | 2 | 9 | 0 | 9 | 7 | **44** |
| Divine Intervention | Cleric Lash | Holy | 5 | 3 | 0 | 9 | 8 | 0 | 9 | 8 | **42** |
| Divine Resurrection | Cleric Sceptre, Cleric | Holy | 10 | 2 | 0 | 10 | 10 | 0 | 10 | 10 | **52** |
| Divine Verdict | Crusader Flail, Crusader Morning Star | Melee | 6 | 5 | 2 | 8 | 6 | 0 | 8 | 4 | **39** |
| Dragon's Breath | prototype | Neutral | 7 | 3 | 5 | 7 | 7 | 0 | 5 | 4 | **38** |
| Dread Lance | prototype | Neutral | 8 | 4 | 3 | 6 | 8 | 0 | 7 | 3 | **39** |
| Earthsplitter | Barbarian Maul, Barbarian Hammer, Crusader Morning Star, Druid Spear, Gladiator Halberd | Melee | 8 | 2 | 7 | 4 | 5 | 0 | 2 | 5 | **33** |
| Eclipse | Assassin Kris, Assassin | Magic | 10 | 4 | 5 | 10 | 6 | 7 | 4 | 8 | **54** |
| Execution | Gladiator Axe, Gladiator Halberd | Melee | 10 | 3 | 4 | 5 | 10 | 0 | 7 | 7 | **46** |
| Eye of the Storm | Monk Wraps, Monk Scythe | Holy | 8 | 3 | 0 | 10 | 7 | 0 | 9 | 7 | **44** |
| Feral Rampage | Druid Cudgel, Druid | Melee | 10 | 5 | 6 | 10 | 9 | 0 | 10 | 7 | **57** |
| Final Contract | Assassin Kris, Assassin | Ranged | 9 | 4 | 5 | 4 | 8 | 0 | 6 | 9 | **45** |
| Fire Carpet | Wizard Staff, Wizard | Magic | 10 | 6 | 7 | 6 | 4 | 6 | 4 | 4 | **47** |
| Flagellant's Fury | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 2 | 4 | 6 | 0 | 8 | 3 | **38** |
| Frost Flurry | Assassin Spellblade, Assassin Kris | Ranged | 7 | 5 | 1 | 4 | 5 | 0 | 8 | 4 | **34** |
| Frozen Waltz | Assassin Spellblade | Ranged | 7 | 5 | 2 | 5 | 4 | 0 | 8 | 4 | **35** |
| Fuse Line | prototype | Neutral | 7 | 6 | 2 | 2 | 6 | 1 | 0 | 4 | **28** |
| Gale Arrow | Ranger Knives | Ranged | 5 | 2 | 9 | 3 | 7 | 0 | 4 | 5 | **35** |
| Gale of the Ninth Heaven | Monk Wraps, Monk Scythe | Holy | 7 | 2 | 7 | 5 | 4 | 0 | 2 | 5 | **32** |
| Gate Crusher | prototype | Neutral | 5 | 3 | 0 | 9 | 8 | 0 | 7 | 6 | **38** |
| Glacier Slam | prototype | Neutral | 5 | 4 | 0 | 9 | 7 | 0 | 6 | 7 | **38** |
| Grasping Dead | prototype | Neutral | 8 | 4 | 0 | 9 | 5 | 7 | 0 | 5 | **38** |
| Hail of Knives | Assassin Spellblade, Assassin Kris | Magic | 5 | 2 | 8 | 3 | 3 | 0 | 4 | 5 | **30** |
| Hammer of Dawn | Cleric Sceptre, Cleric | Holy | 10 | 3 | 6 | 8 | 7 | 0 | 7 | 5 | **46** |
| Headsman | Barbarian Maul, Barbarian | Melee | 10 | 1 | 1 | 5 | 8 | 0 | 7 | 5 | **37** |
| Heartwood Impaler | Druid Spear, Druid Cudgel | Melee | 3 | 6 | 3 | 3 | 8 | 0 | 2 | 5 | **30** |
| Heaven's Thunder | Monk Wraps, Monk | Holy | 10 | 3 | 5 | 9 | 5 | 4 | 3 | 6 | **45** |
| Heaven's Verdict | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 3 | 7 | 4 | 0 | 1 | 6 | **36** |
| Heaven-Splitting Roar | prototype | Neutral | 4 | 1 | 0 | 10 | 7 | 0 | 10 | 7 | **39** |
| Hexing Ring | prototype | Neutral | 3 | 4 | 0 | 9 | 6 | 0 | 8 | 7 | **37** |
| Holy Crusade | Crusader Flail, Crusader | Melee | 7 | 5 | 6 | 6 | 5 | 0 | 5 | 6 | **40** |
| Hundred Hands of Heaven | Monk Scythe | Ranged | 10 | 5 | 1 | 4 | 6 | 0 | 8 | 3 | **37** |
| Hunt's End | Ranger Bow, Ranger Knives | Ranged | 9 | 6 | 5 | 4 | 10 | 0 | 9 | 5 | **48** |
| Hunter's Verdict | Ranger | Ranged | 6 | 7 | 7 | 4 | 7 | 0 | 9 | 6 | **46** |
| Hurricane | Druid Cudgel, Druid | Magic | 10 | 3 | 6 | 9 | 4 | 5 | 6 | 7 | **50** |
| Hymn of Dawn | Scholar | Holy | 7 | 4 | 0 | 9 | 5 | 0 | 8 | 6 | **39** |
| Hymn of the Faithful | Cleric Lash | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | **13** |
| Hyper Beam | Wizard | Magic | 10 | 1 | 10 | 7 | 7 | 0 | 9 | 2 | **46** |
| Impaler | Gladiator Halberd | Melee | 5 | 5 | 2 | 4 | 5 | 0 | 8 | 4 | **33** |
| Inner Awakening | prototype | Neutral | 3 | 6 | 0 | 8 | 7 | 0 | 8 | 10 | **42** |
| Jotun Wrath | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Judgment Day | Cleric Sceptre, Cleric | Holy | 10 | 2 | 6 | 8 | 9 | 0 | 10 | 5 | **50** |
| Knight's Run | prototype | Neutral | 5 | 3 | 8 | 6 | 7 | 0 | 7 | 2 | **38** |
| Last Rites | Scholar Scroll, Scholar | Holy | 10 | 2 | 5 | 7 | 7 | 3 | 3 | 6 | **43** |
| Living Grimoire | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Magma Crash | prototype | Neutral | 6 | 4 | 0 | 9 | 7 | 0 | 7 | 4 | **37** |
| Mantra of the Thunder King | Monk Scythe | Holy | 4 | 2 | 3 | 6 | 8 | 0 | 3 | 7 | **33** |
| Meteor | Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 6 | 2 | 4 | 6 | 8 | 0 | 5 | 4 | **35** |
| Mirror Step | Assassin Spellblade, Assassin Kris, Wizard Wand | Magic | 5 | 3 | 4 | 7 | 8 | 0 | 3 | 4 | **34** |
| Moon Reaver | Monk | Ranged | 10 | 4 | 7 | 6 | 6 | 0 | 6 | 5 | **44** |
| Mountain Breaker | Barbarian Maul, Barbarian Hammer | Melee | 7 | 1 | 3 | 7 | 7 | 0 | 5 | 8 | **38** |
| Mountain Quake | prototype | Neutral | 5 | 4 | 0 | 9 | 8 | 0 | 7 | 6 | **39** |
| Nightfall Execution | Assassin Spellblade | Ranged | 7 | 9 | 6 | 4 | 9 | 0 | 3 | 8 | **46** |
| Nirvana Rush | Monk Wraps, Monk Scythe | Ranged | 7 | 7 | 5 | 4 | 4 | 0 | 1 | 5 | **33** |
| One-Inch Finale | prototype | Neutral | 7 | 5 | 0 | 3 | 10 | 0 | 10 | 6 | **41** |
| Parliament of Owls | Wizard Staff, Wizard | Magic | 10 | 3 | 10 | 2 | 3 | 9 | 2 | 2 | **41** |
| Perfect Kill | Ranger Bow, Ranger | Ranged | 10 | 4 | 10 | 3 | 7 | 0 | 6 | 9 | **49** |
| Phoenix Dive | prototype | Neutral | 7 | 5 | 6 | 8 | 8 | 0 | 7 | 6 | **47** |
| Pit Fire | prototype | Neutral | 8 | 4 | 0 | 9 | 7 | 0 | 7 | 4 | **39** |
| Pollice Verso | Gladiator Axe, Gladiator Halberd | Ranged | 4 | 3 | 8 | 4 | 4 | 0 | 5 | 8 | **36** |
| Powder Keg | prototype | Neutral | 7 | 3 | 0 | 10 | 8 | 0 | 7 | 4 | **39** |
| Primal Ascension | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Primal Hunt | Druid Spear | Melee | 6 | 9 | 5 | 4 | 9 | 0 | 5 | 8 | **46** |
| Prismatic Ray | Wizard Staff, Wizard Wand | Magic | 10 | 2 | 9 | 3 | 5 | 0 | 1 | 4 | **34** |
| Pyre | Crusader Flail, Crusader Morning Star | Holy | 9 | 6 | 0 | 9 | 4 | 0 | 1 | 7 | **36** |
| Rage Grab | Barbarian Maul, Barbarian Hammer | Neutral | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 7 | **42** |
| Raging Bull | Barbarian | Melee | 6 | 5 | 7 | 6 | 5 | 0 | 6 | 2 | **37** |
| Raging Demon | prototype | Neutral | 8 | 7 | 5 | 6 | 10 | 0 | 6 | 7 | **49** |
| Ragnarok Cleave | Barbarian Maul, Barbarian | Melee | 10 | 2 | 8 | 7 | 7 | 0 | 9 | 6 | **49** |
| Rain of Spears | Gladiator Axe, Gladiator | Ranged | 8 | 4 | 6 | 8 | 4 | 4 | 2 | 6 | **42** |
| Raven Storm | Assassin Kris, Assassin | Magic | 10 | 4 | 10 | 2 | 3 | 8 | 2 | 4 | **43** |
| Ray of Absolution | Cleric Sceptre, Cleric Lash | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 5 | **35** |
| Reaper's Tempest | Monk Wraps, Monk Scythe | Ranged | 9 | 8 | 3 | 5 | 7 | 0 | 1 | 4 | **37** |
| Rebirth of the Grove | Druid Spear, Druid Cudgel | Magic | 5 | 6 | 0 | 8 | 6 | 0 | 9 | 7 | **41** |
| Requiem of Light | Cleric Lash | Holy | 9 | 3 | 0 | 9 | 4 | 0 | 1 | 5 | **31** |
| Sacred Flames | Crusader Flail, Crusader | Holy | 10 | 4 | 0 | 9 | 3 | 6 | 2 | 6 | **40** |
| Samsara | Monk | Holy | 10 | 4 | 10 | 3 | 5 | 8 | 5 | 7 | **52** |
| Sanctuary | Cleric Sceptre, Cleric Lash | Holy | 2 | 3 | 0 | 8 | 8 | 0 | 5 | 5 | **31** |
| Sanctuary | Cleric Sceptre, Cleric | Holy | 10 | 5 | 0 | 10 | 4 | 8 | 3 | 6 | **46** |
| Scripture | Scholar Codex | Holy | 9 | 3 | 0 | 7 | 5 | 0 | 1 | 5 | **30** |
| Seraph's Descent | Cleric Sceptre, Cleric Lash | Holy | 6 | 2 | 3 | 7 | 8 | 0 | 4 | 4 | **34** |
| Seraph's Wrath | Crusader | Holy | 10 | 3 | 6 | 8 | 5 | 3 | 3 | 4 | **42** |
| Shadow Dance | Assassin | Ranged | 9 | 6 | 7 | 6 | 4 | 5 | 3 | 8 | **48** |
| Sigil of Judgment | Scholar Codex, Scholar Scroll | Holy | 10 | 2 | 4 | 6 | 5 | 0 | 0 | 5 | **32** |
| Singularity | Assassin Spellblade, Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 7 | 3 | 0 | 10 | 7 | 0 | 9 | 6 | **42** |
| Skyward Dragon | Monk Wraps, Monk Scythe | Ranged | 8 | 5 | 1 | 4 | 8 | 0 | 3 | 3 | **32** |
| Spinning Titan | Gladiator Axe, Gladiator | Melee | 8 | 5 | 5 | 8 | 4 | 0 | 4 | 4 | **38** |
| Spirit Stampede | Druid Spear | Magic | 3 | 2 | 7 | 4 | 4 | 0 | 4 | 5 | **29** |
| Stampede | Druid Cudgel, Druid | Melee | 6 | 5 | 7 | 6 | 5 | 0 | 6 | 6 | **41** |
| Starfall | Wizard Staff, Wizard Wand | Magic | 10 | 3 | 0 | 10 | 4 | 0 | 1 | 5 | **33** |
| Strafing Run | Ranger Bow, Ranger Knives | Ranged | 6 | 8 | 4 | 5 | 4 | 0 | 1 | 5 | **33** |
| Strangling Briars | Druid Spear, Druid Cudgel | Magic | 5 | 5 | 3 | 6 | 3 | 0 | 1 | 4 | **27** |
| Sun Champion | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Sunfall | Crusader Flail, Crusader Morning Star | Holy | 8 | 3 | 3 | 6 | 7 | 0 | 1 | 4 | **32** |
| Sunfall Palm | Monk Wraps, Monk Scythe | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 6 | **36** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 3 | 0 | 5 | 2 | **31** |
| Tectonic Slam | Barbarian Maul, Barbarian | Melee | 8 | 2 | 7 | 6 | 7 | 0 | 5 | 6 | **41** |
| Templar Storm | Crusader Flail, Crusader | Melee | 10 | 5 | 1 | 6 | 9 | 0 | 10 | 6 | **47** |
| Temple of Dawn | Monk Wraps, Monk | Holy | 10 | 4 | 0 | 9 | 3 | 6 | 5 | 6 | **43** |
| The Forbidden Chapter | Scholar Codex, Scholar Scroll | Holy | 10 | 3 | 3 | 7 | 7 | 1 | 0 | 6 | **37** |
| The Last Crusade | Crusader Flail, Crusader | Melee | 10 | 4 | 0 | 10 | 10 | 0 | 10 | 9 | **53** |
| The World Tree | Druid Cudgel, Druid | Melee | 10 | 4 | 0 | 10 | 9 | 7 | 10 | 6 | **56** |
| Thousand Knives | Ranger Knives | Ranged | 7 | 2 | 1 | 4 | 7 | 0 | 8 | 6 | **35** |
| Thousand Palms | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Thousand Shadows | Assassin Kris, Assassin | Ranged | 10 | 5 | 0 | 10 | 8 | 0 | 10 | 9 | **52** |
| Thousand Verses | Scholar Codex | Magic | 8 | 2 | 9 | 3 | 3 | 0 | 4 | 5 | **34** |
| Thunder God | Monk Wraps, Monk Scythe | Holy | 7 | 6 | 0 | 8 | 6 | 0 | 8 | 8 | **43** |
| Time Slip | Assassin Spellblade, Wizard Wand | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | **14** |
| Time Warp | Scholar Codex, Scholar Scroll | Magic | 10 | 5 | 0 | 8 | 6 | 0 | 8 | 9 | **46** |
| Titan of the Arena | Gladiator Axe, Gladiator | Melee | 10 | 5 | 6 | 10 | 9 | 0 | 10 | 7 | **57** |
| Titan's Wrath | Barbarian Maul, Barbarian Hammer, Gladiator Halberd | Melee | 5 | 4 | 0 | 9 | 9 | 0 | 3 | 8 | **38** |
| Tomb Crash | prototype | Neutral | 5 | 4 | 0 | 9 | 7 | 0 | 7 | 6 | **38** |
| Triune Pillars | Cleric Lash | Holy | 6 | 2 | 4 | 5 | 8 | 0 | 5 | 4 | **34** |
| Twin Fangs | Ranger Bow, Ranger Knives | Ranged | 6 | 7 | 9 | 0 | 5 | 0 | 5 | 4 | **36** |
| Umbral Ascension | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Unbreakable | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Vanishing Assault | Ranger | Ranged | 7 | 7 | 5 | 5 | 6 | 0 | 6 | 7 | **43** |
| Whirlwind | Barbarian Hammer, Gladiator Axe, Gladiator Halberd | Melee | 6 | 8 | 3 | 5 | 5 | 0 | 1 | 6 | **34** |
| Wild Hunt | prototype | Neutral | 3 | 5 | 0 | 9 | 7 | 0 | 4 | 5 | **33** |
| Winter Moon | Assassin Spellblade, Assassin Kris | Magic | 5 | 2 | 8 | 5 | 5 | 0 | 2 | 7 | **34** |
| Winter's Breath | prototype | Neutral | 7 | 3 | 5 | 7 | 7 | 0 | 5 | 7 | **41** |
| Wolf Pack Volley | Ranger | Ranged | 2 | 5 | 10 | 1 | 3 | 3 | 2 | 5 | **31** |
| Wrath of the Wild | Druid Spear | Magic | 8 | 3 | 0 | 10 | 6 | 0 | 1 | 8 | **36** |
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
| Assassin Spellblade | 2.8 | 2.5 | 5.3 | 2.1 | 4.0 | 0.2 | 2.4 | 4.1 |
| Scholar Codex | 4.4 | 0.0 | 3.8 | 2.7 | 4.4 | 0.9 | 2.3 | 3.9 |
| Scholar Scroll | 5.1 | 0.7 | 5.0 | 3.2 | 4.7 | 1.2 | 3.1 | 4.5 |
| Wizard Staff | 5.9 | 0.6 | 6.1 | 3.4 | 4.0 | 1.7 | 2.8 | 4.3 |
| Wizard Wand | 4.4 | 1.2 | 4.4 | 2.2 | 3.6 | 0.3 | 2.6 | 2.4 |
| Assassin Kris | 4.8 | 2.8 | 6.0 | 2.9 | 2.8 | 2.6 | 2.2 | 5.1 |
| Monk Scythe | 4.0 | 2.7 | 3.3 | 2.8 | 4.5 | 0.0 | 2.5 | 3.3 |
| Ranger Knives | 2.5 | 4.3 | 4.9 | 1.5 | 4.4 | 0.0 | 2.2 | 2.9 |
| Assassin | 6.3 | 3.6 | 6.4 | 3.4 | 2.9 | 3.3 | 2.8 | 4.8 |
| Barbarian Maul | 5.2 | 3.6 | 2.0 | 5.2 | 5.0 | 0.1 | 4.0 | 5.8 |
| Barbarian | 4.4 | 4.1 | 2.7 | 4.7 | 4.8 | 0.1 | 5.5 | 5.4 |
| Barbarian Hammer | 4.3 | 3.8 | 1.8 | 4.1 | 4.5 | 0.0 | 3.8 | 3.2 |
| Druid Spear | 3.2 | 2.3 | 2.7 | 4.0 | 4.6 | 0.0 | 2.7 | 3.0 |
| Druid Cudgel | 5.7 | 2.0 | 5.2 | 3.7 | 4.6 | 2.1 | 3.5 | 3.8 |
| Crusader Morning Star | 4.2 | 2.7 | 1.5 | 4.2 | 4.2 | 0.2 | 2.9 | 3.1 |
| Gladiator Halberd | 3.6 | 3.9 | 3.0 | 3.1 | 4.8 | 0.0 | 3.4 | 2.7 |
| Gladiator Axe | 4.8 | 3.7 | 3.9 | 4.1 | 4.8 | 0.6 | 3.0 | 6.0 |
| Cleric Sceptre | 5.2 | 0.9 | 3.8 | 4.1 | 4.1 | 0.8 | 3.4 | 4.1 |
| Cleric Lash | 2.8 | 0.1 | 2.1 | 3.2 | 4.0 | 0.3 | 2.5 | 3.9 |
| Cleric | 4.4 | 1.8 | 2.0 | 4.2 | 2.6 | 0.8 | 3.2 | 4.5 |
| Monk Wraps | 5.3 | 1.1 | 4.1 | 4.6 | 5.3 | 0.1 | 3.9 | 4.8 |
| Crusader Flail | 7.1 | 1.9 | 2.1 | 6.4 | 5.1 | 0.7 | 4.4 | 4.9 |
| Crusader | 5.5 | 2.4 | 2.5 | 4.9 | 4.1 | 0.8 | 4.0 | 5.2 |
| Druid | 5.2 | 4.4 | 4.2 | 4.2 | 3.4 | 2.2 | 3.9 | 5.3 |
| Ranger Bow | 4.1 | 3.7 | 6.9 | 2.1 | 4.1 | 0.0 | 2.9 | 4.5 |
| Gladiator | 3.9 | 3.4 | 3.1 | 4.8 | 3.8 | 0.5 | 3.2 | 6.5 |
| Monk | 4.8 | 3.4 | 3.9 | 4.6 | 3.7 | 0.6 | 4.2 | 4.4 |
| Ranger | 3.2 | 4.2 | 6.9 | 2.2 | 2.8 | 0.0 | 2.0 | 4.5 |
| Scholar | 6.2 | 1.8 | 5.9 | 2.8 | 2.4 | 3.3 | 2.8 | 3.0 |
| Wizard | 7.0 | 1.2 | 6.8 | 4.6 | 3.6 | 2.4 | 4.1 | 2.2 |

**Supers**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 5.0 | 4.8 | 3.2 | 5.2 | 5.7 | 0.0 | 4.3 | 5.7 |
| Scholar Codex | 8.1 | 3.6 | 3.2 | 5.9 | 5.6 | 0.1 | 4.4 | 5.3 |
| Scholar Scroll | 8.9 | 3.4 | 3.4 | 6.9 | 5.9 | 2.0 | 4.4 | 5.7 |
| Wizard Staff | 9.1 | 3.1 | 5.1 | 6.6 | 5.0 | 3.4 | 3.4 | 4.8 |
| Wizard Wand | 6.9 | 4.1 | 2.8 | 5.9 | 5.2 | 0.0 | 3.8 | 5.1 |
| Assassin Kris | 7.0 | 3.9 | 4.6 | 6.0 | 6.2 | 1.7 | 4.6 | 6.3 |
| Monk Scythe | 7.6 | 4.4 | 3.1 | 5.6 | 5.9 | 0.0 | 4.4 | 5.3 |
| Ranger Knives | 6.4 | 4.6 | 6.1 | 3.8 | 5.7 | 0.0 | 4.8 | 5.4 |
| Assassin | 9.6 | 4.6 | 5.4 | 6.4 | 5.8 | 4.0 | 5.0 | 7.6 |
| Barbarian Maul | 7.7 | 3.0 | 4.1 | 6.2 | 6.8 | 0.0 | 4.3 | 6.2 |
| Barbarian | 6.8 | 3.6 | 4.6 | 4.8 | 5.4 | 0.0 | 5.4 | 5.4 |
| Barbarian Hammer | 6.7 | 4.6 | 3.3 | 5.8 | 6.1 | 0.0 | 3.2 | 6.0 |
| Druid Spear | 5.3 | 4.6 | 3.4 | 5.6 | 5.7 | 0.0 | 3.3 | 6.0 |
| Druid Cudgel | 6.8 | 4.8 | 3.9 | 6.8 | 5.8 | 2.3 | 5.4 | 6.0 |
| Crusader Morning Star | 7.0 | 4.9 | 3.0 | 5.8 | 5.6 | 0.0 | 4.0 | 5.0 |
| Gladiator Halberd | 6.8 | 4.6 | 4.1 | 4.8 | 5.8 | 0.0 | 4.4 | 6.0 |
| Gladiator Axe | 7.7 | 4.9 | 4.9 | 6.3 | 5.4 | 0.4 | 4.9 | 6.2 |
| Cleric Sceptre | 8.4 | 3.2 | 3.1 | 7.3 | 6.6 | 0.9 | 5.9 | 5.4 |
| Cleric Lash | 6.2 | 3.7 | 2.2 | 5.9 | 5.4 | 0.0 | 4.2 | 5.0 |
| Cleric | 9.8 | 3.0 | 3.6 | 8.8 | 7.4 | 1.6 | 7.6 | 6.2 |
| Monk Wraps | 8.2 | 4.4 | 3.2 | 6.4 | 5.2 | 1.1 | 4.1 | 5.6 |
| Crusader Flail | 8.1 | 4.6 | 2.2 | 7.3 | 5.6 | 0.7 | 4.7 | 5.9 |
| Crusader | 9.4 | 4.2 | 2.6 | 7.8 | 6.4 | 1.8 | 6.0 | 6.2 |
| Druid | 9.2 | 4.2 | 5.8 | 7.4 | 6.0 | 4.2 | 6.8 | 6.0 |
| Ranger Bow | 7.0 | 5.1 | 6.8 | 4.1 | 5.2 | 0.4 | 4.3 | 6.0 |
| Gladiator | 8.4 | 4.4 | 4.6 | 8.6 | 6.8 | 0.8 | 7.0 | 6.4 |
| Monk | 9.8 | 3.8 | 4.4 | 7.4 | 5.6 | 4.8 | 5.4 | 6.6 |
| Ranger | 6.4 | 5.6 | 7.6 | 4.0 | 5.2 | 1.4 | 5.0 | 6.8 |
| Scholar | 9.4 | 3.4 | 4.6 | 7.6 | 4.6 | 4.2 | 4.2 | 4.8 |
| Wizard | 10.0 | 2.8 | 8.6 | 5.8 | 4.8 | 6.2 | 4.6 | 3.8 |

**Ultimates**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
