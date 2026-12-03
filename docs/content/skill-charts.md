# Skill Charts

Every Skill's **star chart** values (see the [Skill design guide](../design/skill-design-guide.md)), so the next Skill can be compared with what each archetype already has. The `create-skill` Claude skill uses it to compare every new Skill.

Axes: **Dmg** Damage, **Cast** Cast time, **Rng** Range, **Area**, **Hit** Hitstun, **Dur** Duration, **Disp** Displacement, **Util** Utility, **Poise** (Specials only). **Budget** is the sum.

Scale: each axis is 0 to 10 (the user, 2026-10-16); Poise is light 0, medium 3, heavy 6 (the user).

Each Skill's primary **purpose** (combo starter, reversal, ...) is in [skill-purposes.md](skill-purposes.md); see the [design](../design/skill-purposes.md).

**Generated**: `python3 tools/skill_chart.py` scores every Skill a preset learns or the Training Room offers from its data and rewrites the tables below, plus `data/skill_charts.json`, the scores the Characters screen draws as each Skill's star chart. Run it after adding or changing a Skill. The breakpoints that turn the numbers into scores are at the top of the script (**Proposed**, set so the built Skills spread over the scale); an attack Skill is scored against a reference weapon with 15 base damage. Archetypes lists the presets that learn the Skill; "prototype" Skills are only in the Training Room's Character tab.

## Specials

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Afterimage Strike | Ranger Bow, Ranger | Ranged | 6 | 8 | 6 | 5 | 0 | 0 | 2 | 5 | 0 | **32** |
| Arcane Bolt | Wizard | Magic | 3 | 1 | 9 | 2 | 0 | 0 | 3 | 0 | 0 | **18** |
| Arcane Nova | Wizard Staff, Wizard Wand | Magic | 8 | 2 | 0 | 7 | 0 | 0 | 7 | 4 | 3 | **31** |
| Arena Rush | Gladiator Axe, Gladiator | Melee | 3 | 5 | 4 | 5 | 0 | 0 | 6 | 8 | 3 | **34** |
| Arrow Rain | Ranger Knives | Ranged | 1 | 1 | 3 | 5 | 0 | 0 | 1 | 0 | 3 | **14** |
| Assassinate | Assassin Kris, Assassin | Ranged | 8 | 5 | 5 | 4 | 0 | 0 | 5 | 8 | 3 | **38** |
| Avalanche Charge | Barbarian Maul, Barbarian | Melee | 7 | 4 | 7 | 5 | 0 | 1 | 6 | 8 | 6 | **44** |
| Avatar of Dawn | Crusader Flail, Crusader | Holy | 7 | 0 | 0 | 10 | 0 | 0 | 9 | 8 | 6 | **40** |
| Axe Kick | prototype | Neutral | 5 | 5 | 1 | 3 | 0 | 0 | 1 | 6 | 6 | **27** |
| Axe Toss | prototype | Neutral | 2 | 5 | 8 | 3 | 0 | 0 | 0 | 0 | 6 | **24** |
| Backflip Shot | Ranger Bow, Ranger | Ranged | 1 | 8 | 7 | 1 | 0 | 0 | 3 | 1 | 0 | **21** |
| Battering Ram | prototype | Neutral | 4 | 3 | 8 | 6 | 0 | 0 | 8 | 0 | 6 | **35** |
| Battle Cry | prototype | Neutral | 1 | 6 | 0 | 7 | 0 | 0 | 6 | 6 | 0 | **26** |
| Bear Charge | Druid | Melee | 3 | 5 | 5 | 5 | 0 | 0 | 7 | 8 | 3 | **36** |
| Bear Shape | Druid | Neutral | 3 | 8 | 0 | 8 | 0 | 0 | 4 | 7 | 3 | **33** |
| Beast Lunge | Druid Cudgel, Druid | Melee | 3 | 6 | 4 | 3 | 0 | 0 | 6 | 0 | 0 | **22** |
| Benediction | Scholar | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **10** |
| Black Frost | Assassin Kris, Assassin | Magic | 2 | 7 | 0 | 7 | 0 | 0 | 5 | 7 | 0 | **28** |
| Black Hole | Wizard Staff, Wizard | Magic | 10 | 0 | 6 | 8 | 0 | 5 | 6 | 4 | 6 | **45** |
| Bladestorm | prototype | Neutral | 2 | 5 | 0 | 8 | 0 | 0 | 7 | 0 | 6 | **28** |
| Blessed Armor | Crusader | Holy | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **7** |
| Blink | Assassin Spellblade, Assassin Kris, Wizard Wand | Magic | 0 | 7 | 4 | 0 | 0 | 0 | 0 | 2 | 0 | **13** |
| Blink Nova | Wizard | Magic | 6 | 5 | 4 | 7 | 0 | 0 | 7 | 3 | 0 | **32** |
| Bloodfire | prototype | Neutral | 5 | 4 | 9 | 4 | 0 | 0 | 0 | 3 | 6 | **31** |
| Boulder Toss | Barbarian Hammer, Druid Spear, Druid Cudgel | Neutral | 7 | 1 | 6 | 2 | 0 | 0 | 4 | 4 | 6 | **30** |
| Bramble Snare | Druid | Magic | 2 | 5 | 5 | 5 | 0 | 0 | 0 | 4 | 0 | **21** |
| Brand | prototype | Neutral | 5 | 5 | 8 | 3 | 0 | 0 | 0 | 3 | 6 | **30** |
| Bull Rush | Barbarian | Melee | 3 | 4 | 5 | 5 | 0 | 0 | 7 | 5 | 3 | **32** |
| Bulwark Bash | prototype | Neutral | 4 | 5 | 1 | 6 | 0 | 0 | 7 | 6 | 6 | **35** |
| Bulwark March | prototype | Neutral | 1 | 7 | 5 | 6 | 0 | 0 | 5 | 0 | 0 | **24** |
| Burning Familiar | Scholar | Magic | 10 | 0 | 10 | 3 | 0 | 8 | 3 | 3 | 3 | **40** |
| Caltrop Ring | Gladiator Axe, Gladiator | Ranged | 2 | 0 | 0 | 8 | 0 | 6 | 0 | 7 | 0 | **23** |
| Cathedral Beam | Scholar Scroll, Scholar | Holy | 10 | 0 | 7 | 4 | 0 | 0 | 6 | 5 | 3 | **35** |
| Chain Lightning | Wizard Staff, Wizard | Magic | 8 | 0 | 8 | 2 | 0 | 0 | 2 | 4 | 0 | **24** |
| Chain Sash Lash | Monk | Ranged | 1 | 7 | 4 | 1 | 0 | 0 | 2 | 5 | 0 | **20** |
| Chain Snap | Crusader | Melee | 2 | 6 | 2 | 3 | 0 | 0 | 6 | 0 | 0 | **19** |
| Chains of Penance | Cleric Sceptre, Cleric Lash | Holy | 5 | 0 | 7 | 2 | 0 | 0 | 7 | 4 | 3 | **28** |
| Champion's Gambit | Gladiator Axe, Gladiator | Melee | 7 | 5 | 4 | 7 | 0 | 0 | 5 | 7 | 3 | **38** |
| Cinder Spit | prototype | Neutral | 5 | 5 | 8 | 3 | 0 | 0 | 0 | 3 | 6 | **30** |
| Circle of Warding | Scholar Codex | Holy | 10 | 1 | 0 | 6 | 0 | 2 | 1 | 2 | 3 | **25** |
| Cold Gust | prototype | Neutral | 2 | 5 | 8 | 5 | 0 | 0 | 0 | 6 | 3 | **29** |
| Colossus Fist | Barbarian | Melee | 9 | 0 | 1 | 6 | 0 | 0 | 10 | 7 | 6 | **39** |
| Colossus Overhead | Gladiator | Melee | 7 | 1 | 1 | 5 | 0 | 0 | 6 | 8 | 6 | **34** |
| Conqueror's Charge | prototype | Neutral | 3 | 3 | 7 | 6 | 0 | 0 | 7 | 0 | 6 | **32** |
| Consecrate | Cleric Sceptre, Cleric | Holy | 8 | 0 | 0 | 7 | 0 | 5 | 2 | 3 | 0 | **25** |
| Consecration | Crusader Flail, Crusader | Holy | 8 | 0 | 0 | 7 | 0 | 5 | 2 | 3 | 0 | **25** |
| Crane's Hook | Monk Wraps, Monk | Ranged | 3 | 6 | 2 | 3 | 0 | 0 | 6 | 3 | 3 | **26** |
| Creeping Sigil | Scholar Codex | Magic | 8 | 1 | 7 | 3 | 0 | 0 | 2 | 0 | 3 | **24** |
| Crescent Moon Flash | Monk Wraps, Monk | Ranged | 2 | 5 | 4 | 8 | 0 | 0 | 5 | 5 | 3 | **32** |
| Crimson Gash | Gladiator Axe, Gladiator Halberd | Melee | 6 | 6 | 1 | 4 | 0 | 0 | 1 | 4 | 3 | **25** |
| Crown Breaker | prototype | Neutral | 4 | 4 | 0 | 8 | 0 | 0 | 7 | 6 | 6 | **35** |
| Crown Fire | prototype | Neutral | 5 | 4 | 4 | 4 | 0 | 0 | 0 | 3 | 6 | **26** |
| Crusader's Charge | Crusader | Melee | 10 | 4 | 6 | 5 | 0 | 4 | 5 | 7 | 3 | **44** |
| Dawn Breath | prototype | Neutral | 5 | 4 | 9 | 4 | 0 | 0 | 0 | 3 | 6 | **31** |
| Dead Aim | Ranger Bow, Ranger | Ranged | 10 | 0 | 10 | 2 | 0 | 0 | 5 | 5 | 3 | **35** |
| Death Lotus | Assassin | Ranged | 3 | 0 | 0 | 8 | 0 | 0 | 5 | 3 | 3 | **22** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 0 | 0 | 8 | 0 | 6 | **28** |
| Drifting Soul | prototype | Neutral | 3 | 5 | 4 | 3 | 0 | 0 | 0 | 6 | 6 | **27** |
| Duellist's Lunge | prototype | Neutral | 2 | 5 | 6 | 5 | 0 | 0 | 6 | 0 | 6 | **30** |
| Earthquake | Barbarian Maul, Barbarian Hammer, Druid Spear, Druid Cudgel | Melee | 5 | 2 | 0 | 8 | 0 | 0 | 4 | 4 | 3 | **26** |
| Earthrender | Barbarian | Melee | 4 | 3 | 6 | 3 | 0 | 0 | 5 | 6 | 3 | **30** |
| Ember Breath | prototype | Neutral | 6 | 3 | 5 | 7 | 0 | 0 | 5 | 3 | 6 | **35** |
| Ember Censer | Crusader Flail, Crusader | Holy | 7 | 0 | 6 | 3 | 0 | 0 | 3 | 3 | 0 | **22** |
| Ember Motes | Wizard Staff, Wizard | Magic | 7 | 0 | 10 | 2 | 0 | 5 | 3 | 3 | 0 | **30** |
| Emperor's Decree | Gladiator Axe, Gladiator | Melee | 7 | 5 | 6 | 6 | 0 | 0 | 5 | 9 | 6 | **44** |
| Entangling Roots | Druid Spear, Druid Cudgel | Magic | 1 | 0 | 5 | 3 | 0 | 0 | 1 | 5 | 3 | **18** |
| Falling Star | Crusader Flail, Crusader Morning Star | Melee | 6 | 1 | 3 | 7 | 0 | 0 | 4 | 3 | 6 | **30** |
| Familiar Tome | Scholar | Magic | 10 | 0 | 10 | 3 | 0 | 7 | 4 | 0 | 3 | **37** |
| Fan of Blades | Ranger Bow, Ranger | Ranged | 5 | 0 | 6 | 6 | 0 | 0 | 2 | 4 | 0 | **23** |
| Femur Throw | prototype | Neutral | 6 | 5 | 7 | 4 | 0 | 0 | 0 | 4 | 6 | **32** |
| Feral Pounce | Druid Spear | Melee | 1 | 7 | 3 | 4 | 0 | 0 | 2 | 5 | 3 | **25** |
| Fireball | prototype | Magic | 2 | 5 | 9 | 1 | 0 | 0 | 2 | 0 | 0 | **19** |
| Flame Stride | Wizard | Magic | 10 | 6 | 4 | 4 | 0 | 4 | 0 | 3 | 0 | **31** |
| Flying Knee | prototype | Neutral | 3 | 6 | 2 | 2 | 0 | 0 | 3 | 6 | 6 | **28** |
| Force Palm | prototype | Neutral | 3 | 6 | 3 | 3 | 0 | 0 | 7 | 6 | 3 | **31** |
| Force Push | Wizard | Magic | 3 | 0 | 5 | 5 | 0 | 0 | 10 | 0 | 0 | **23** |
| Forge Wave | prototype | Neutral | 6 | 5 | 8 | 5 | 0 | 0 | 0 | 3 | 6 | **33** |
| Frost Circle | Wizard Staff, Wizard | Magic | 6 | 4 | 5 | 6 | 0 | 4 | 0 | 6 | 0 | **31** |
| Frost Crescent | Assassin Spellblade | Magic | 5 | 0 | 7 | 3 | 0 | 0 | 1 | 6 | 3 | **25** |
| Fuse Toss | prototype | Neutral | 6 | 5 | 4 | 2 | 0 | 0 | 0 | 3 | 6 | **26** |
| Gale Cry | prototype | Neutral | 2 | 5 | 0 | 10 | 0 | 0 | 9 | 0 | 6 | **32** |
| Ghost Kunai | Assassin | Ranged | 2 | 1 | 7 | 2 | 0 | 0 | 3 | 3 | 0 | **18** |
| Glacier Chunk | prototype | Neutral | 3 | 4 | 4 | 5 | 0 | 0 | 0 | 6 | 6 | **28** |
| Glacier Spikes | Wizard Staff, Wizard | Magic | 8 | 0 | 7 | 4 | 0 | 0 | 3 | 4 | 3 | **29** |
| Glyph Bolt | Scholar Codex, Scholar Scroll | Magic | 8 | 1 | 8 | 1 | 0 | 0 | 1 | 3 | 0 | **22** |
| Grave Wail | prototype | Neutral | 2 | 4 | 9 | 4 | 0 | 0 | 0 | 6 | 6 | **31** |
| Gravity Well | Wizard | Magic | 6 | 0 | 5 | 7 | 0 | 3 | 5 | 0 | 0 | **26** |
| Grease Slop | prototype | Neutral | 2 | 4 | 4 | 5 | 0 | 0 | 0 | 6 | 6 | **27** |
| Ground Slam | Barbarian Hammer, Crusader Morning Star, Druid Spear | Melee | 7 | 3 | 2 | 5 | 0 | 0 | 7 | 0 | 6 | **30** |
| Gut Cleave | Gladiator Axe, Gladiator | Melee | 6 | 5 | 1 | 4 | 0 | 0 | 5 | 4 | 0 | **25** |
| Gut Hook | Barbarian Maul, Barbarian | Melee | 5 | 6 | 1 | 3 | 0 | 0 | 6 | 4 | 0 | **25** |
| Hallowed Embers | Crusader Flail, Crusader Morning Star | Holy | 6 | 1 | 2 | 5 | 0 | 2 | 0 | 3 | 0 | **19** |
| Hammer of Faith | Crusader Flail, Crusader | Melee | 7 | 1 | 5 | 8 | 0 | 0 | 6 | 8 | 6 | **41** |
| Hamstring Bolt | Ranger Bow, Ranger | Ranged | 1 | 7 | 8 | 1 | 0 | 0 | 2 | 7 | 0 | **26** |
| Harvest Moon | Monk | Ranged | 3 | 4 | 0 | 7 | 0 | 0 | 4 | 7 | 3 | **28** |
| Hatchet Toss | Gladiator | Ranged | 2 | 1 | 7 | 2 | 0 | 0 | 3 | 3 | 0 | **18** |
| Headbutt | prototype | Neutral | 4 | 6 | 1 | 2 | 0 | 0 | 3 | 6 | 6 | **28** |
| Heal | Cleric Lash, Crusader Morning Star, Monk Scythe, Scholar Codex | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **6** |
| Heaven's Tether | Monk Wraps, Monk | Holy | 6 | 0 | 8 | 2 | 0 | 0 | 8 | 5 | 3 | **32** |
| Hex Bolt | prototype | Neutral | 6 | 5 | 8 | 3 | 0 | 0 | 0 | 5 | 6 | **33** |
| High Note | prototype | Neutral | 2 | 5 | 8 | 3 | 0 | 0 | 0 | 6 | 6 | **30** |
| Hoard Glob | prototype | Neutral | 2 | 4 | 9 | 4 | 0 | 0 | 0 | 6 | 6 | **31** |
| Holy Pillar | Cleric Sceptre, Cleric Lash, Crusader Morning Star, Monk Wraps, Monk Scythe, Scholar Codex, Scholar Scroll | Holy | 3 | 1 | 2 | 4 | 0 | 0 | 1 | 4 | 3 | **18** |
| Holy Spark | Cleric Sceptre, Cleric | Holy | 5 | 1 | 7 | 2 | 0 | 0 | 3 | 3 | 0 | **21** |
| Hunter's Mark | Ranger | Ranged | 1 | 1 | 8 | 1 | 0 | 0 | 2 | 4 | 0 | **17** |
| Hunting Owl | Scholar | Magic | 9 | 0 | 10 | 2 | 0 | 8 | 3 | 0 | 0 | **32** |
| Hurricane Kick | prototype | Neutral | 4 | 7 | 2 | 5 | 0 | 0 | 2 | 6 | 3 | **29** |
| Incense Trail | Monk | Holy | 9 | 8 | 3 | 4 | 0 | 6 | 0 | 4 | 0 | **34** |
| Ink Blot | prototype | Neutral | 2 | 5 | 8 | 3 | 0 | 0 | 0 | 6 | 6 | **30** |
| Ink Bolt | Scholar Scroll, Scholar | Magic | 5 | 7 | 6 | 2 | 0 | 0 | 3 | 6 | 0 | **29** |
| Iron March | Crusader | Melee | 3 | 5 | 4 | 5 | 0 | 0 | 5 | 5 | 3 | **30** |
| Javelin Pin | Gladiator Axe, Gladiator | Ranged | 4 | 1 | 8 | 2 | 0 | 0 | 2 | 6 | 0 | **23** |
| Judgment Smite | Crusader | Holy | 6 | 3 | 5 | 5 | 0 | 0 | 0 | 4 | 3 | **26** |
| Juggernaut | Barbarian | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **15** |
| Ki Wave | prototype | Neutral | 2 | 6 | 6 | 2 | 0 | 0 | 3 | 6 | 0 | **25** |
| Knifepoint Rush | Assassin | Ranged | 5 | 8 | 4 | 3 | 0 | 0 | 4 | 2 | 0 | **26** |
| Leap Slam | Barbarian Maul, Barbarian Hammer | Melee | 6 | 3 | 3 | 6 | 0 | 0 | 4 | 6 | 6 | **34** |
| Leg Sweep | prototype | Neutral | 2 | 6 | 1 | 6 | 0 | 0 | 2 | 4 | 3 | **24** |
| Lexicon Storm | Scholar | Magic | 9 | 0 | 10 | 2 | 0 | 6 | 5 | 0 | 3 | **35** |
| Lightning Dash | Monk Scythe | Neutral | 4 | 9 | 3 | 4 | 0 | 0 | 1 | 4 | 3 | **28** |
| Lightwing Dash | Cleric | Holy | 9 | 7 | 4 | 4 | 0 | 5 | 0 | 4 | 0 | **33** |
| Lumen Shard | Cleric Sceptre, Cleric Lash | Holy | 3 | 0 | 8 | 1 | 0 | 0 | 4 | 4 | 0 | **20** |
| Lunge | Gladiator Axe, Gladiator Halberd | Melee | 5 | 7 | 3 | 2 | 0 | 0 | 1 | 6 | 3 | **27** |
| Magic Missile | Assassin Spellblade, Assassin Kris, Scholar Codex, Wizard Staff, Wizard Wand | Magic | 2 | 0 | 9 | 0 | 0 | 0 | 1 | 4 | 0 | **16** |
| Magma Lob | prototype | Neutral | 5 | 5 | 4 | 3 | 0 | 0 | 0 | 3 | 6 | **26** |
| Margin Notes | Scholar | Magic | 9 | 8 | 3 | 4 | 0 | 6 | 0 | 3 | 0 | **33** |
| Mark for Death | Ranger Bow, Ranger | Ranged | 2 | 1 | 8 | 1 | 0 | 0 | 2 | 6 | 0 | **20** |
| Martyr's Stand | Cleric | Holy | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **6** |
| Mauling Frenzy | Druid Cudgel, Druid | Melee | 7 | 5 | 1 | 5 | 0 | 0 | 8 | 3 | 3 | **32** |
| Mending Light | Cleric | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **9** |
| Miracle | Cleric | Holy | 5 | 1 | 0 | 10 | 0 | 0 | 9 | 7 | 6 | **38** |
| Mire Spit | prototype | Neutral | 7 | 5 | 4 | 5 | 0 | 0 | 0 | 5 | 6 | **32** |
| Moment of the Hunt | Ranger | Ranged | 4 | 9 | 5 | 5 | 0 | 0 | 2 | 9 | 0 | **34** |
| Moon Fang | Monk | Ranged | 3 | 1 | 6 | 4 | 0 | 0 | 4 | 3 | 0 | **21** |
| Morning Star Crush | Crusader Flail, Crusader | Melee | 8 | 3 | 1 | 7 | 0 | 0 | 5 | 8 | 3 | **35** |
| Mountain Shove | Barbarian | Melee | 2 | 5 | 1 | 5 | 0 | 0 | 10 | 0 | 3 | **26** |
| Mountain Slam | prototype | Neutral | 4 | 3 | 0 | 10 | 0 | 0 | 6 | 6 | 6 | **35** |
| Mountain Toss | prototype | Neutral | 4 | 4 | 4 | 5 | 0 | 0 | 0 | 0 | 6 | **23** |
| Nightmare Cat | Assassin | Magic | 10 | 0 | 10 | 3 | 0 | 8 | 3 | 5 | 3 | **42** |
| Oak Bash | Druid | Melee | 6 | 5 | 1 | 5 | 0 | 0 | 5 | 7 | 3 | **32** |
| Page Wisp | Scholar Scroll, Scholar | Magic | 7 | 0 | 10 | 2 | 0 | 5 | 3 | 3 | 0 | **30** |
| Penitent Prayer | Crusader | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **9** |
| Pillar of Dawn | Cleric Sceptre, Cleric | Holy | 5 | 3 | 5 | 5 | 0 | 0 | 0 | 4 | 3 | **25** |
| Pit Spit | prototype | Neutral | 2 | 5 | 8 | 3 | 0 | 0 | 0 | 6 | 6 | **30** |
| Primal Roar | Druid | Neutral | 4 | 5 | 0 | 8 | 0 | 0 | 8 | 8 | 6 | **39** |
| Prism Lance | Wizard | Magic | 10 | 0 | 9 | 6 | 0 | 0 | 8 | 0 | 6 | **39** |
| Psalm of Mending | Scholar | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **9** |
| Radiant Lance | Cleric Sceptre, Cleric | Holy | 10 | 0 | 8 | 2 | 0 | 0 | 4 | 3 | 3 | **30** |
| Reaping Gale | Monk Scythe | Ranged | 5 | 1 | 8 | 2 | 0 | 0 | 4 | 0 | 3 | **23** |
| Reaping Hook | Gladiator Axe, Gladiator Halberd | Melee | 5 | 4 | 2 | 2 | 0 | 0 | 4 | 4 | 3 | **24** |
| Reaver Spin | Barbarian Maul, Barbarian | Melee | 6 | 4 | 0 | 7 | 0 | 0 | 3 | 7 | 3 | **30** |
| Renewing Aura | Cleric | Holy | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **6** |
| Retiarius Net | Gladiator | Ranged | 1 | 1 | 6 | 4 | 0 | 0 | 0 | 4 | 0 | **16** |
| Rime Knife | Assassin Spellblade, Assassin Kris | Ranged | 1 | 0 | 7 | 1 | 0 | 0 | 1 | 6 | 0 | **16** |
| Rime Shard | prototype | Neutral | 2 | 5 | 8 | 3 | 0 | 0 | 0 | 6 | 6 | **30** |
| Ritual Ring | prototype | Neutral | 5 | 4 | 0 | 9 | 0 | 0 | 8 | 3 | 6 | **35** |
| Rock Hurl | prototype | Neutral | 3 | 4 | 4 | 5 | 0 | 0 | 0 | 0 | 6 | **22** |
| Rolling Volley | Ranger | Ranged | 3 | 8 | 7 | 1 | 0 | 0 | 2 | 2 | 0 | **23** |
| Rubble Spit | prototype | Neutral | 2 | 5 | 4 | 4 | 0 | 0 | 0 | 0 | 6 | **21** |
| Sacred Heart | Cleric Sceptre, Cleric | Holy | 6 | 0 | 0 | 8 | 0 | 0 | 5 | 6 | 3 | **28** |
| Sacred Seal | Scholar Scroll, Scholar | Holy | 5 | 1 | 5 | 6 | 0 | 0 | 0 | 4 | 0 | **21** |
| Saffron Ember | Monk Wraps, Monk | Holy | 6 | 1 | 6 | 2 | 0 | 0 | 3 | 3 | 0 | **21** |
| Sand Kick | Gladiator | Neutral | 2 | 7 | 0 | 6 | 0 | 0 | 3 | 7 | 0 | **25** |
| Scalding Gravy | prototype | Neutral | 5 | 4 | 0 | 9 | 0 | 0 | 7 | 3 | 6 | **34** |
| Scale Hex | prototype | Neutral | 1 | 5 | 8 | 3 | 0 | 0 | 0 | 6 | 6 | **29** |
| Scythe Vault | Monk | Ranged | 4 | 6 | 5 | 5 | 0 | 0 | 5 | 2 | 3 | **30** |
| Second Wind | prototype | Neutral | 1 | 6 | 0 | 6 | 0 | 0 | 4 | 7 | 0 | **24** |
| Sentence | prototype | Neutral | 5 | 5 | 7 | 3 | 0 | 0 | 0 | 3 | 6 | **29** |
| Serpent Coil | Assassin Kris, Assassin | Magic | 6 | 0 | 10 | 2 | 0 | 7 | 0 | 4 | 0 | **29** |
| Shades | Assassin | Magic | 10 | 6 | 10 | 3 | 0 | 6 | 4 | 4 | 3 | **46** |
| Shadow Cat | Assassin Kris, Assassin | Magic | 9 | 0 | 10 | 2 | 0 | 7 | 1 | 4 | 0 | **33** |
| Shadow Step | Ranger | Neutral | 0 | 10 | 4 | 0 | 0 | 0 | 0 | 3 | 0 | **17** |
| Shard Spray | prototype | Neutral | 2 | 5 | 8 | 5 | 0 | 0 | 0 | 6 | 3 | **29** |
| Shatter | Assassin Spellblade, Assassin Kris | Magic | 5 | 0 | 0 | 7 | 0 | 0 | 7 | 4 | 6 | **29** |
| Shoulder Charge | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 3 | 6 | 3 | 4 | 0 | 0 | 7 | 2 | 3 | **28** |
| Shove of Faith | Cleric Sceptre, Cleric | Neutral | 2 | 6 | 0 | 4 | 0 | 0 | 8 | 6 | 0 | **26** |
| Skirmish Throw | Ranger Bow, Ranger Knives | Ranged | 2 | 7 | 4 | 2 | 0 | 0 | 4 | 6 | 3 | **28** |
| Skull Bolt | prototype | Neutral | 5 | 5 | 8 | 3 | 0 | 0 | 0 | 3 | 6 | **30** |
| Skull Cracker | Barbarian Maul, Barbarian | Melee | 4 | 6 | 0 | 4 | 0 | 0 | 3 | 6 | 0 | **23** |
| Skull Splitter | Barbarian Maul, Barbarian Hammer | Melee | 9 | 2 | 4 | 3 | 0 | 0 | 3 | 4 | 6 | **31** |
| Slag Lob | prototype | Neutral | 2 | 5 | 4 | 3 | 0 | 0 | 0 | 0 | 6 | **20** |
| Snap Shot | Ranger Bow, Ranger Knives | Ranged | 5 | 8 | 8 | 0 | 0 | 0 | 1 | 5 | 0 | **27** |
| Snare Wire | Ranger | Ranged | 1 | 1 | 7 | 2 | 0 | 0 | 0 | 4 | 0 | **15** |
| Somersault Kick | prototype | Neutral | 3 | 5 | 0 | 3 | 0 | 0 | 5 | 6 | 3 | **25** |
| Spark | Assassin Spellblade, Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 2 | 1 | 7 | 0 | 0 | 0 | 1 | 6 | 0 | **17** |
| Spear of Bone | prototype | Neutral | 3 | 5 | 8 | 5 | 0 | 0 | 0 | 0 | 6 | **27** |
| Spirit Grizzly | Druid Cudgel, Druid | Magic | 10 | 0 | 10 | 4 | 0 | 8 | 5 | 6 | 3 | **46** |
| Spirit Owl | Wizard | Magic | 7 | 0 | 10 | 2 | 0 | 8 | 2 | 0 | 0 | **29** |
| Spore Cloud | prototype | Neutral | 6 | 5 | 4 | 4 | 0 | 0 | 0 | 5 | 6 | **30** |
| Standard Stomp | prototype | Neutral | 2 | 4 | 0 | 10 | 0 | 0 | 8 | 0 | 6 | **30** |
| Stone Fling | Barbarian | Neutral | 3 | 5 | 6 | 2 | 0 | 0 | 5 | 0 | 0 | **21** |
| Storm Lotus | Monk Wraps, Monk | Holy | 7 | 0 | 5 | 5 | 0 | 0 | 3 | 6 | 3 | **29** |
| Swarm of Wasps | Druid Cudgel, Druid | Magic | 7 | 0 | 10 | 1 | 0 | 5 | 2 | 5 | 0 | **30** |
| Temple Bell | Monk | Holy | 4 | 5 | 0 | 6 | 0 | 0 | 6 | 3 | 0 | **24** |
| Thorn Carpet | Druid | Magic | 9 | 7 | 4 | 4 | 0 | 6 | 0 | 5 | 0 | **35** |
| Thousand Needles | Ranger | Ranged | 5 | 1 | 7 | 2 | 0 | 0 | 2 | 4 | 0 | **21** |
| Thousand Prayers | Monk Wraps, Monk | Holy | 10 | 0 | 4 | 8 | 0 | 1 | 4 | 7 | 6 | **40** |
| Thunder Clap | prototype | Neutral | 2 | 6 | 1 | 6 | 0 | 0 | 5 | 6 | 3 | **29** |
| Thunderclap Palm | Monk Wraps, Monk Scythe | Holy | 8 | 0 | 0 | 6 | 0 | 0 | 7 | 4 | 3 | **28** |
| Tiger Knuckle | prototype | Neutral | 3 | 7 | 1 | 2 | 0 | 0 | 5 | 6 | 3 | **27** |
| Tinker's Net | prototype | Neutral | 1 | 4 | 8 | 3 | 0 | 0 | 0 | 4 | 6 | **26** |
| Titan Drop | Barbarian Maul, Barbarian | Melee | 7 | 1 | 5 | 8 | 0 | 0 | 6 | 8 | 6 | **41** |
| Toll | prototype | Neutral | 2 | 4 | 0 | 9 | 0 | 0 | 7 | 0 | 6 | **28** |
| Twin Chop | prototype | Neutral | 1 | 6 | 4 | 6 | 0 | 0 | 5 | 0 | 6 | **28** |
| Umbral Step | Assassin Kris, Assassin | Magic | 5 | 9 | 5 | 4 | 0 | 5 | 0 | 7 | 0 | **35** |
| Unyielding | Gladiator | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **17** |
| Violet Ember | prototype | Neutral | 5 | 5 | 8 | 5 | 0 | 0 | 0 | 3 | 6 | **32** |
| Viper Knife | Assassin | Ranged | 6 | 8 | 6 | 1 | 0 | 0 | 1 | 6 | 0 | **28** |
| Viper Nest | Assassin Kris, Assassin | Magic | 10 | 0 | 10 | 2 | 0 | 7 | 2 | 5 | 0 | **36** |
| Vow of the Martyr | Crusader Flail, Crusader | Melee | 8 | 7 | 1 | 6 | 0 | 0 | 7 | 7 | 0 | **36** |
| War Cry | Barbarian Maul, Barbarian Hammer, Crusader Morning Star | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **9** |
| War Stomp | Barbarian Maul, Barbarian | Neutral | 3 | 4 | 0 | 8 | 0 | 0 | 5 | 6 | 3 | **29** |
| Warchief's Leap | prototype | Neutral | 3 | 3 | 8 | 6 | 0 | 0 | 7 | 0 | 6 | **33** |
| Warden's Chain | prototype | Neutral | 6 | 4 | 5 | 6 | 0 | 0 | 10 | 3 | 6 | **40** |
| Warding Word | Scholar | Holy | 1 | 6 | 0 | 6 | 0 | 0 | 6 | 3 | 0 | **22** |
| Whirling Halberd | Gladiator | Melee | 6 | 4 | 0 | 8 | 0 | 0 | 4 | 7 | 3 | **32** |
| Whirling Reap | Monk Wraps, Monk Scythe | Ranged | 5 | 0 | 0 | 7 | 0 | 0 | 1 | 6 | 6 | **25** |
| Wing Buffet | prototype | Neutral | 3 | 4 | 0 | 9 | 0 | 0 | 8 | 6 | 6 | **36** |
| Wings of Mercy | Cleric | Holy | 3 | 4 | 0 | 8 | 0 | 0 | 7 | 4 | 3 | **29** |
| Wolf Companion | Druid Cudgel, Druid | Magic | 8 | 0 | 10 | 2 | 0 | 8 | 2 | 4 | 0 | **34** |
| Wolf Form | Druid | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Wraith Thrust | Assassin Spellblade | Ranged | 8 | 4 | 4 | 3 | 0 | 0 | 7 | 1 | 3 | **30** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Angelic Descent | Cleric | Holy | 9 | 3 | 6 | 8 | 0 | 0 | 8 | 5 | **39** |
| Apocalypse Dragon | Wizard Staff, Wizard | Magic | 10 | 2 | 10 | 5 | 0 | 10 | 6 | 4 | **47** |
| Apocrypha | Scholar Scroll, Scholar | Holy | 10 | 3 | 4 | 10 | 0 | 5 | 4 | 4 | **40** |
| Archon | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Arena Quake | Gladiator Axe, Gladiator | Melee | 6 | 3 | 0 | 10 | 0 | 0 | 9 | 6 | **34** |
| Arrow Eclipse | Ranger Bow, Ranger Knives | Ranged | 8 | 3 | 4 | 8 | 0 | 0 | 1 | 6 | **30** |
| Arrow Storm | Ranger Bow, Ranger | Ranged | 7 | 5 | 6 | 7 | 0 | 4 | 2 | 7 | **38** |
| Ashen Whirl | prototype | Neutral | 6 | 4 | 0 | 9 | 0 | 0 | 6 | 4 | **29** |
| Avalanche | Barbarian Maul, Barbarian Hammer, Druid Spear | Melee | 8 | 3 | 6 | 4 | 0 | 0 | 3 | 4 | **28** |
| Avatar of Light | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Ave Imperator | Gladiator | Melee | 10 | 5 | 6 | 7 | 0 | 0 | 10 | 9 | **47** |
| Axe Storm | prototype | Neutral | 5 | 4 | 0 | 8 | 0 | 0 | 7 | 6 | **30** |
| Banshee Wail | prototype | Neutral | 7 | 4 | 0 | 9 | 0 | 0 | 6 | 7 | **33** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 0 | 0 | 9 | 1 | **28** |
| Black Moon | Monk | Ranged | 9 | 4 | 0 | 10 | 0 | 6 | 8 | 9 | **46** |
| Blizzard | Wizard Staff, Wizard | Magic | 10 | 2 | 6 | 9 | 0 | 6 | 2 | 7 | **42** |
| Bog Quake | prototype | Neutral | 9 | 4 | 0 | 9 | 0 | 0 | 6 | 6 | **34** |
| Bone Crusher | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 6 | 3 | 1 | 5 | 0 | 0 | 8 | 4 | **27** |
| Bullet Hell | Scholar | Magic | 10 | 4 | 4 | 9 | 0 | 4 | 3 | 1 | **35** |
| Call of the Pack | Druid Cudgel, Druid | Magic | 10 | 4 | 10 | 2 | 0 | 9 | 2 | 4 | **41** |
| Cataclysm | Barbarian Maul, Barbarian Hammer | Melee | 8 | 3 | 0 | 10 | 0 | 0 | 2 | 7 | **30** |
| Champion of the Sands | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Court of Owls | Scholar Scroll, Scholar | Magic | 10 | 4 | 10 | 3 | 0 | 9 | 3 | 7 | **46** |
| Cyclone Ascension | prototype | Neutral | 8 | 6 | 1 | 6 | 0 | 0 | 10 | 7 | **38** |
| Divine Resurrection | Cleric Sceptre, Cleric | Holy | 10 | 2 | 0 | 10 | 0 | 0 | 10 | 10 | **42** |
| Dragon's Breath | prototype | Neutral | 7 | 3 | 5 | 7 | 0 | 0 | 5 | 4 | **31** |
| Dread Lance | prototype | Neutral | 8 | 4 | 3 | 6 | 0 | 0 | 7 | 3 | **31** |
| Earthsplitter | Barbarian Maul, Barbarian Hammer, Crusader Morning Star, Druid Spear, Gladiator Halberd | Melee | 8 | 2 | 7 | 4 | 0 | 0 | 2 | 5 | **28** |
| Eclipse | Assassin Kris, Assassin | Magic | 10 | 4 | 5 | 10 | 0 | 7 | 4 | 8 | **48** |
| Eye of the Storm | Monk Wraps, Monk Scythe | Holy | 8 | 3 | 0 | 10 | 0 | 0 | 9 | 7 | **37** |
| Feral Rampage | Druid Cudgel, Druid | Melee | 10 | 5 | 6 | 10 | 0 | 0 | 10 | 7 | **48** |
| Final Contract | Assassin Kris, Assassin | Ranged | 9 | 4 | 5 | 4 | 0 | 0 | 6 | 9 | **37** |
| Fire Carpet | Wizard Staff, Wizard | Magic | 10 | 6 | 7 | 6 | 0 | 6 | 4 | 4 | **43** |
| Fuse Line | prototype | Neutral | 7 | 6 | 2 | 2 | 0 | 1 | 0 | 4 | **22** |
| Gate Crusher | prototype | Neutral | 5 | 3 | 0 | 9 | 0 | 0 | 7 | 6 | **30** |
| Glacier Slam | prototype | Neutral | 5 | 4 | 0 | 9 | 0 | 0 | 6 | 7 | **31** |
| Grasping Dead | prototype | Neutral | 8 | 4 | 0 | 9 | 0 | 7 | 0 | 5 | **33** |
| Hammer of Dawn | Cleric Sceptre, Cleric | Holy | 10 | 3 | 6 | 8 | 0 | 0 | 7 | 5 | **39** |
| Headsman | Barbarian Maul, Barbarian | Melee | 10 | 1 | 1 | 5 | 0 | 0 | 7 | 5 | **29** |
| Heaven's Thunder | Monk Wraps, Monk | Holy | 10 | 3 | 5 | 9 | 0 | 4 | 3 | 6 | **40** |
| Heaven's Verdict | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 3 | 7 | 0 | 0 | 1 | 6 | **32** |
| Heaven-Splitting Roar | prototype | Neutral | 4 | 1 | 0 | 10 | 0 | 0 | 10 | 7 | **32** |
| Hexing Ring | prototype | Neutral | 3 | 4 | 0 | 9 | 0 | 0 | 8 | 7 | **31** |
| Holy Crusade | Crusader Flail, Crusader | Melee | 7 | 5 | 6 | 6 | 0 | 0 | 5 | 6 | **35** |
| Hunt's End | Ranger Bow, Ranger Knives | Ranged | 9 | 6 | 5 | 4 | 0 | 0 | 9 | 5 | **38** |
| Hunter's Verdict | Ranger | Ranged | 6 | 7 | 7 | 4 | 0 | 0 | 9 | 6 | **39** |
| Hurricane | Druid Cudgel, Druid | Magic | 10 | 3 | 6 | 9 | 0 | 5 | 6 | 7 | **46** |
| Hymn of Dawn | Scholar | Holy | 7 | 4 | 0 | 9 | 0 | 0 | 8 | 6 | **34** |
| Hyper Beam | Wizard | Magic | 10 | 1 | 10 | 7 | 0 | 0 | 9 | 2 | **39** |
| Inner Awakening | prototype | Neutral | 3 | 6 | 0 | 8 | 0 | 0 | 8 | 10 | **35** |
| Jotun Wrath | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Judgment Day | Cleric Sceptre, Cleric | Holy | 10 | 2 | 6 | 8 | 0 | 0 | 10 | 5 | **41** |
| Knight's Run | prototype | Neutral | 5 | 3 | 8 | 6 | 0 | 0 | 7 | 2 | **31** |
| Last Rites | Scholar Scroll, Scholar | Holy | 10 | 2 | 5 | 7 | 0 | 3 | 3 | 6 | **36** |
| Living Grimoire | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Magma Crash | prototype | Neutral | 6 | 4 | 0 | 9 | 0 | 0 | 7 | 4 | **30** |
| Meteor | Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 6 | 2 | 4 | 6 | 0 | 0 | 5 | 4 | **27** |
| Moon Reaver | Monk | Ranged | 10 | 4 | 7 | 6 | 0 | 0 | 6 | 5 | **38** |
| Mountain Breaker | Barbarian Maul, Barbarian Hammer | Melee | 7 | 1 | 3 | 7 | 0 | 0 | 5 | 8 | **31** |
| Mountain Quake | prototype | Neutral | 5 | 4 | 0 | 9 | 0 | 0 | 7 | 6 | **31** |
| Nightfall Execution | Assassin Spellblade | Ranged | 7 | 9 | 6 | 4 | 0 | 0 | 3 | 8 | **37** |
| One-Inch Finale | prototype | Neutral | 7 | 5 | 0 | 3 | 0 | 0 | 10 | 6 | **31** |
| Parliament of Owls | Wizard Staff, Wizard | Magic | 10 | 3 | 10 | 2 | 0 | 9 | 2 | 2 | **38** |
| Perfect Kill | Ranger Bow, Ranger | Ranged | 10 | 4 | 10 | 3 | 0 | 0 | 6 | 9 | **42** |
| Phoenix Dive | prototype | Neutral | 7 | 5 | 6 | 8 | 0 | 0 | 7 | 6 | **39** |
| Pit Fire | prototype | Neutral | 8 | 4 | 0 | 9 | 0 | 0 | 7 | 4 | **32** |
| Pollice Verso | Gladiator Axe, Gladiator Halberd | Ranged | 4 | 3 | 8 | 4 | 0 | 0 | 5 | 8 | **32** |
| Powder Keg | prototype | Neutral | 7 | 3 | 0 | 10 | 0 | 0 | 7 | 4 | **31** |
| Primal Ascension | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Primal Hunt | Druid Spear | Melee | 6 | 9 | 5 | 4 | 0 | 0 | 5 | 8 | **37** |
| Pyre | Crusader Flail, Crusader Morning Star | Holy | 9 | 6 | 0 | 9 | 0 | 0 | 1 | 7 | **32** |
| Rage Grab | Barbarian Maul, Barbarian Hammer | Neutral | 5 | 9 | 5 | 4 | 0 | 0 | 3 | 7 | **33** |
| Raging Bull | Barbarian | Melee | 6 | 5 | 7 | 6 | 0 | 0 | 6 | 2 | **32** |
| Raging Demon | prototype | Neutral | 8 | 7 | 5 | 6 | 0 | 0 | 6 | 7 | **39** |
| Ragnarok Cleave | Barbarian Maul, Barbarian | Melee | 10 | 2 | 8 | 7 | 0 | 0 | 9 | 6 | **42** |
| Rain of Spears | Gladiator Axe, Gladiator | Ranged | 8 | 4 | 6 | 8 | 0 | 4 | 2 | 6 | **38** |
| Raven Storm | Assassin Kris, Assassin | Magic | 10 | 4 | 10 | 2 | 0 | 8 | 2 | 4 | **40** |
| Sacred Flames | Crusader Flail, Crusader | Holy | 10 | 4 | 0 | 9 | 0 | 6 | 2 | 6 | **37** |
| Samsara | Monk | Holy | 10 | 4 | 10 | 3 | 0 | 8 | 5 | 7 | **47** |
| Sanctuary | Cleric Sceptre, Cleric | Holy | 10 | 5 | 0 | 10 | 0 | 8 | 3 | 6 | **42** |
| Seraph's Wrath | Crusader | Holy | 10 | 3 | 6 | 8 | 0 | 3 | 3 | 4 | **37** |
| Shadow Dance | Assassin | Ranged | 9 | 6 | 7 | 6 | 0 | 5 | 3 | 8 | **44** |
| Singularity | Assassin Spellblade, Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 7 | 3 | 0 | 10 | 0 | 0 | 9 | 6 | **35** |
| Spinning Titan | Gladiator Axe, Gladiator | Melee | 8 | 5 | 5 | 8 | 0 | 0 | 4 | 4 | **34** |
| Stampede | Druid Cudgel, Druid | Melee | 6 | 5 | 7 | 6 | 0 | 0 | 6 | 6 | **36** |
| Starfall | Wizard Staff, Wizard Wand | Magic | 10 | 3 | 0 | 10 | 0 | 0 | 1 | 5 | **29** |
| Sun Champion | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 0 | 0 | 5 | 2 | **28** |
| Tectonic Slam | Barbarian Maul, Barbarian | Melee | 8 | 2 | 7 | 6 | 0 | 0 | 5 | 6 | **34** |
| Templar Storm | Crusader Flail, Crusader | Melee | 10 | 5 | 1 | 6 | 0 | 0 | 10 | 6 | **38** |
| Temple of Dawn | Monk Wraps, Monk | Holy | 10 | 4 | 0 | 9 | 0 | 6 | 5 | 6 | **40** |
| The Last Crusade | Crusader Flail, Crusader | Melee | 10 | 4 | 0 | 10 | 0 | 0 | 10 | 9 | **43** |
| The World Tree | Druid Cudgel, Druid | Melee | 10 | 4 | 0 | 10 | 0 | 7 | 10 | 6 | **47** |
| Thousand Palms | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Thousand Shadows | Assassin Kris, Assassin | Ranged | 10 | 5 | 0 | 10 | 0 | 0 | 10 | 9 | **44** |
| Time Warp | Scholar Codex, Scholar Scroll | Magic | 10 | 5 | 0 | 8 | 0 | 0 | 8 | 9 | **40** |
| Titan of the Arena | Gladiator Axe, Gladiator | Melee | 10 | 5 | 6 | 10 | 0 | 0 | 10 | 7 | **48** |
| Titan's Wrath | Barbarian Maul, Barbarian Hammer, Gladiator Halberd | Melee | 5 | 4 | 0 | 9 | 0 | 0 | 3 | 8 | **29** |
| Tomb Crash | prototype | Neutral | 5 | 4 | 0 | 9 | 0 | 0 | 7 | 6 | **31** |
| Umbral Ascension | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Unbreakable | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Vanishing Assault | Ranger | Ranged | 7 | 7 | 5 | 5 | 0 | 0 | 6 | 7 | **37** |
| Wild Hunt | prototype | Neutral | 3 | 5 | 0 | 9 | 0 | 0 | 4 | 5 | **26** |
| Winter's Breath | prototype | Neutral | 7 | 3 | 5 | 7 | 0 | 0 | 5 | 7 | **34** |
| Wolf Pack Volley | Ranger | Ranged | 2 | 5 | 10 | 1 | 0 | 3 | 2 | 5 | **28** |
| Wyrm's Sweep | prototype | Neutral | 5 | 5 | 0 | 10 | 0 | 0 | 7 | 6 | **33** |

## Ultimates

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|

## Archetype averages

Each archetype's average score on each axis, per category: the shape of its star. A balanced archetype has no axis near 0 and none far above the rest.

**Specials**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 3.3 | 1.7 | 5.4 | 2.0 | 0.0 | 0.0 | 2.6 | 4.1 |
| Scholar Codex | 4.7 | 0.7 | 4.7 | 2.0 | 0.0 | 0.3 | 1.0 | 3.6 |
| Scholar Scroll | 5.7 | 1.6 | 6.4 | 2.7 | 0.0 | 0.7 | 2.1 | 4.4 |
| Wizard Staff | 6.4 | 0.9 | 6.5 | 3.6 | 0.0 | 1.8 | 2.9 | 4.4 |
| Wizard Wand | 3.0 | 2.5 | 5.0 | 1.8 | 0.0 | 0.0 | 2.2 | 4.0 |
| Assassin Kris | 4.8 | 2.8 | 6.0 | 2.9 | 0.0 | 2.6 | 2.2 | 5.1 |
| Assassin | 6.3 | 3.7 | 6.4 | 3.4 | 0.0 | 3.3 | 2.8 | 4.8 |
| Barbarian Maul | 5.2 | 3.6 | 2.0 | 5.2 | 0.0 | 0.1 | 4.0 | 5.8 |
| Barbarian | 4.4 | 4.1 | 2.7 | 4.7 | 0.0 | 0.1 | 5.5 | 5.4 |
| Barbarian Hammer | 5.3 | 3.0 | 2.6 | 4.0 | 0.0 | 0.0 | 4.1 | 3.6 |
| Druid Spear | 4.2 | 2.6 | 3.2 | 4.4 | 0.0 | 0.0 | 3.6 | 3.6 |
| Druid Cudgel | 6.0 | 1.8 | 5.8 | 3.5 | 0.0 | 2.6 | 4.0 | 3.9 |
| Crusader Morning Star | 3.6 | 2.3 | 1.7 | 3.6 | 0.0 | 0.3 | 2.7 | 3.3 |
| Gladiator Halberd | 4.8 | 5.8 | 2.2 | 3.0 | 0.0 | 0.0 | 3.2 | 4.0 |
| Cleric Sceptre | 5.2 | 1.2 | 4.1 | 3.9 | 0.0 | 0.6 | 3.8 | 4.1 |
| Cleric Lash | 2.8 | 0.2 | 4.2 | 1.8 | 0.0 | 0.0 | 3.0 | 4.5 |
| Cleric | 4.4 | 2.4 | 2.0 | 4.2 | 0.0 | 0.8 | 3.2 | 4.5 |
| Monk Wraps | 5.6 | 1.4 | 3.4 | 5.0 | 0.0 | 0.1 | 4.2 | 4.8 |
| Monk Scythe | 4.2 | 1.8 | 2.2 | 3.8 | 0.0 | 0.0 | 2.3 | 4.0 |
| Crusader Flail | 7.1 | 1.6 | 2.2 | 6.6 | 0.0 | 0.9 | 4.5 | 5.4 |
| Crusader | 5.5 | 2.9 | 2.5 | 4.9 | 0.0 | 0.8 | 4.0 | 5.2 |
| Druid | 5.2 | 4.4 | 4.2 | 4.2 | 0.0 | 2.2 | 3.9 | 5.3 |
| Gladiator Axe | 5.0 | 4.2 | 3.2 | 4.4 | 0.0 | 0.7 | 3.2 | 6.1 |
| Gladiator | 3.9 | 3.7 | 3.1 | 4.8 | 0.0 | 0.5 | 3.2 | 6.5 |
| Monk | 4.8 | 3.6 | 3.9 | 4.6 | 0.0 | 0.6 | 4.2 | 4.4 |
| Ranger Bow | 4.0 | 4.9 | 7.1 | 2.2 | 0.0 | 0.0 | 2.6 | 4.9 |
| Ranger Knives | 2.7 | 5.3 | 5.0 | 2.3 | 0.0 | 0.0 | 2.0 | 3.7 |
| Ranger | 3.2 | 4.5 | 6.9 | 2.2 | 0.0 | 0.0 | 2.0 | 4.5 |
| Scholar | 6.2 | 2.7 | 5.9 | 2.8 | 0.0 | 3.3 | 2.8 | 3.0 |
| Wizard | 7.0 | 1.3 | 6.8 | 4.6 | 0.0 | 2.4 | 4.1 | 2.2 |

**Supers**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 7.0 | 6.0 | 3.0 | 7.0 | 0.0 | 0.0 | 6.0 | 7.0 |
| Scholar Codex | 7.7 | 3.3 | 1.3 | 8.0 | 0.0 | 0.0 | 7.3 | 6.3 |
| Scholar Scroll | 8.8 | 3.2 | 3.8 | 7.3 | 0.0 | 2.8 | 5.3 | 6.0 |
| Wizard Staff | 9.0 | 3.0 | 5.3 | 6.9 | 0.0 | 4.4 | 4.1 | 4.6 |
| Wizard Wand | 7.7 | 2.7 | 1.3 | 8.7 | 0.0 | 0.0 | 5.0 | 5.0 |
| Assassin Kris | 9.8 | 4.2 | 5.0 | 6.5 | 0.0 | 3.8 | 5.5 | 7.5 |
| Assassin | 9.6 | 4.6 | 5.4 | 6.4 | 0.0 | 4.0 | 5.0 | 7.6 |
| Barbarian Maul | 7.7 | 3.0 | 4.1 | 6.2 | 0.0 | 0.0 | 4.3 | 6.2 |
| Barbarian | 6.8 | 3.6 | 4.6 | 4.8 | 0.0 | 0.0 | 5.4 | 5.4 |
| Barbarian Hammer | 6.7 | 3.6 | 3.1 | 6.1 | 0.0 | 0.0 | 3.7 | 6.1 |
| Druid Spear | 7.3 | 4.7 | 6.0 | 4.0 | 0.0 | 0.0 | 3.3 | 5.7 |
| Druid Cudgel | 9.2 | 4.2 | 5.8 | 7.4 | 0.0 | 4.2 | 6.8 | 6.0 |
| Crusader Morning Star | 7.7 | 3.7 | 2.7 | 6.0 | 0.0 | 0.0 | 3.7 | 5.3 |
| Gladiator Halberd | 5.8 | 3.0 | 4.0 | 5.5 | 0.0 | 0.0 | 4.5 | 6.2 |
| Cleric Sceptre | 10.0 | 3.4 | 3.0 | 8.6 | 0.0 | 1.6 | 6.2 | 6.4 |
| Cleric Lash | 10.0 | 5.0 | 3.0 | 7.0 | 0.0 | 0.0 | 1.0 | 6.0 |
| Cleric | 9.8 | 3.0 | 3.6 | 8.8 | 0.0 | 1.6 | 7.6 | 6.2 |
| Monk Wraps | 9.3 | 3.3 | 1.7 | 9.3 | 0.0 | 3.3 | 5.7 | 6.3 |
| Monk Scythe | 8.0 | 3.0 | 0.0 | 10.0 | 0.0 | 0.0 | 9.0 | 7.0 |
| Crusader Flail | 9.2 | 4.8 | 1.4 | 8.0 | 0.0 | 1.2 | 5.6 | 6.8 |
| Crusader | 9.4 | 4.2 | 2.6 | 7.8 | 0.0 | 1.8 | 6.0 | 6.2 |
| Druid | 9.2 | 4.2 | 5.8 | 7.4 | 0.0 | 4.2 | 6.8 | 6.0 |
| Gladiator Axe | 7.2 | 4.0 | 5.0 | 8.0 | 0.0 | 0.8 | 6.0 | 6.2 |
| Gladiator | 8.4 | 4.4 | 4.6 | 8.6 | 0.0 | 0.8 | 7.0 | 6.4 |
| Monk | 9.8 | 3.8 | 4.4 | 7.4 | 0.0 | 4.8 | 5.4 | 6.6 |
| Ranger Bow | 8.5 | 4.5 | 6.2 | 5.5 | 0.0 | 1.0 | 4.5 | 6.8 |
| Ranger Knives | 8.5 | 4.5 | 4.5 | 6.0 | 0.0 | 0.0 | 5.0 | 5.5 |
| Ranger | 6.4 | 5.6 | 7.6 | 4.0 | 0.0 | 1.4 | 5.0 | 6.8 |
| Scholar | 9.4 | 3.4 | 4.6 | 7.6 | 0.0 | 4.2 | 4.2 | 4.8 |
| Wizard | 10.0 | 2.8 | 8.6 | 5.8 | 0.0 | 6.2 | 4.6 | 3.8 |

**Ultimates**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|

## Cast nodes

The two Skill tree nodes of every CAST Special (Patient cast: the bar +50%; Snap cast: no bar, SF + RF) and what they do to the Cast time score (raw frames, then the score). Written by `tools/skill_chart.py`.

| Skill | Cast bar | Score | Patient cast | Score | Snap cast | Score |
|---|---|---|---|---|---|---|
| Arcane Bolt | 54 | 1 | 81 | 0 | 30 | 6 |
| Avatar of Dawn | 90 | 0 | 135 | 0 | 38 | 4 |
| Benediction | 36 | 5 | 54 | 1 | 28 | 7 |
| Black Hole | 90 | 0 | 135 | 0 | 40 | 4 |
| Blessed Armor | 54 | 1 | 81 | 0 | 24 | 8 |
| Burning Familiar | 90 | 0 | 135 | 0 | 32 | 6 |
| Caltrop Ring | 72 | 0 | 108 | 0 | 30 | 6 |
| Cathedral Beam | 90 | 0 | 135 | 0 | 36 | 5 |
| Chain Lightning | 72 | 0 | 108 | 0 | 34 | 5 |
| Consecrate | 72 | 0 | 108 | 0 | 32 | 6 |
| Consecration | 72 | 0 | 108 | 0 | 32 | 6 |
| Dead Aim | 90 | 0 | 135 | 0 | 32 | 6 |
| Death Lotus | 72 | 0 | 108 | 0 | 32 | 6 |
| Ember Censer | 72 | 0 | 108 | 0 | 30 | 6 |
| Ember Motes | 90 | 0 | 135 | 0 | 32 | 6 |
| Familiar Tome | 90 | 0 | 135 | 0 | 32 | 6 |
| Fan of Blades | 72 | 0 | 108 | 0 | 28 | 7 |
| Force Push | 72 | 0 | 108 | 0 | 34 | 5 |
| Ghost Kunai | 54 | 1 | 81 | 0 | 28 | 7 |
| Glacier Spikes | 90 | 0 | 135 | 0 | 34 | 5 |
| Gravity Well | 72 | 0 | 108 | 0 | 34 | 5 |
| Hatchet Toss | 54 | 1 | 81 | 0 | 28 | 7 |
| Heaven's Tether | 90 | 0 | 135 | 0 | 34 | 5 |
| Holy Spark | 54 | 1 | 81 | 0 | 30 | 6 |
| Hunter's Mark | 54 | 1 | 81 | 0 | 26 | 7 |
| Hunting Owl | 90 | 0 | 135 | 0 | 32 | 6 |
| Javelin Pin | 54 | 1 | 81 | 0 | 32 | 6 |
| Lexicon Storm | 90 | 0 | 135 | 0 | 34 | 5 |
| Mark for Death | 54 | 1 | 81 | 0 | 32 | 6 |
| Martyr's Stand | 54 | 1 | 81 | 0 | 34 | 5 |
| Mending Light | 36 | 5 | 54 | 1 | 26 | 7 |
| Moon Fang | 54 | 1 | 81 | 0 | 30 | 6 |
| Nightmare Cat | 90 | 0 | 135 | 0 | 32 | 6 |
| Page Wisp | 90 | 0 | 135 | 0 | 28 | 7 |
| Penitent Prayer | 36 | 5 | 54 | 1 | 24 | 8 |
| Prism Lance | 90 | 0 | 135 | 0 | 40 | 4 |
| Psalm of Mending | 36 | 5 | 54 | 1 | 26 | 7 |
| Radiant Lance | 90 | 0 | 135 | 0 | 34 | 5 |
| Renewing Aura | 54 | 1 | 81 | 0 | 24 | 8 |
| Retiarius Net | 54 | 1 | 81 | 0 | 30 | 6 |
| Sacred Heart | 90 | 0 | 135 | 0 | 36 | 5 |
| Sacred Seal | 54 | 1 | 81 | 0 | 32 | 6 |
| Saffron Ember | 54 | 1 | 81 | 0 | 28 | 7 |
| Serpent Coil | 90 | 0 | 135 | 0 | 32 | 6 |
| Shadow Cat | 90 | 0 | 135 | 0 | 30 | 6 |
| Snare Wire | 54 | 1 | 81 | 0 | 28 | 7 |
| Spirit Grizzly | 90 | 0 | 135 | 0 | 34 | 5 |
| Spirit Owl | 72 | 0 | 108 | 0 | 32 | 6 |
| Storm Lotus | 90 | 0 | 135 | 0 | 32 | 6 |
| Swarm of Wasps | 90 | 0 | 135 | 0 | 32 | 6 |
| Thousand Needles | 54 | 1 | 81 | 0 | 30 | 6 |
| Thousand Prayers | 90 | 0 | 135 | 0 | 36 | 5 |
| Viper Nest | 90 | 0 | 135 | 0 | 34 | 5 |
| Wolf Companion | 90 | 0 | 135 | 0 | 32 | 6 |
