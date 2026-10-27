# Skill Charts

Every Skill's **star chart** values (see the [Skill design guide](../design/skill-design-guide.md)), so the next Skill can be compared with what each archetype already has. The `create-skill` Claude skill uses it to compare every new Skill.

Axes: **Dmg** Damage, **Cast** Cast time, **Rng** Range, **Area**, **Hit** Hitstun, **CC**, **Disp** Displacement, **Util** Utility, **Poise** (Specials only). **Budget** is the sum.

Scale: each axis is 0 to 10 (the user, 2026-10-16); Poise is light 0, medium 3, heavy 6 (the user).

Each Skill's primary **purpose** (combo starter, reversal, ...) is in [skill-purposes.md](skill-purposes.md); see the [design](../design/skill-purposes.md).

**Generated**: `python3 tools/skill_chart.py` scores every Skill a preset learns or the Training Room offers from its data and rewrites the tables below, plus `data/skill_charts.json`, the scores the Characters screen draws as each Skill's star chart. Run it after adding or changing a Skill. The breakpoints that turn the numbers into scores are at the top of the script (**Proposed**, set so the built Skills spread over the scale); an attack Skill is scored against a reference weapon with 15 base damage. Archetypes lists the presets that learn the Skill; "prototype" Skills are only in the Training Room's Character tab.

## Specials

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Faith | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **13** |
| Ankle Hook | Gladiator | Melee | 3 | 5 | 2 | 3 | 5 | 4 | 5 | 2 | 3 | **32** |
| Arc Step | Wizard | Magic | 5 | 6 | 5 | 4 | 4 | 0 | 3 | 5 | 0 | **32** |
| Arcane Beam | Wizard | Magic | 5 | 4 | 6 | 2 | 5 | 4 | 1 | 0 | 3 | **30** |
| Arcane Lance | Wizard | Magic | 10 | 1 | 8 | 1 | 6 | 0 | 4 | 0 | 6 | **36** |
| Arcane Nova | Wizard | Magic | 8 | 2 | 0 | 7 | 4 | 4 | 7 | 1 | 3 | **36** |
| Arcane Orb | Wizard | Magic | 10 | 2 | 7 | 2 | 4 | 0 | 1 | 4 | 0 | **30** |
| Arcane Rune | Scholar, Wizard | Magic | 3 | 3 | 3 | 3 | 7 | 4 | 4 | 0 | 3 | **30** |
| Arcane Tether | Wizard | Magic | 6 | 5 | 5 | 2 | 6 | 4 | 7 | 5 | 3 | **43** |
| Arena Kick | Gladiator | Neutral | 2 | 6 | 1 | 4 | 4 | 2 | 7 | 0 | 3 | **29** |
| Arrow Rain | Ranger | Ranged | 1 | 4 | 3 | 5 | 6 | 0 | 1 | 0 | 3 | **23** |
| Ascending Dragon | Monk | Ranged | 9 | 4 | 1 | 4 | 4 | 0 | 7 | 0 | 6 | **35** |
| Ashen Retreat | Crusader | Holy | 6 | 7 | 0 | 7 | 5 | 2 | 7 | 4 | 3 | **41** |
| Axe Kick | prototype | Neutral | 5 | 5 | 1 | 3 | 6 | 7 | 1 | 0 | 6 | **34** |
| Barbed Quarrel | Ranger | Ranged | 5 | 6 | 6 | 2 | 3 | 4 | 2 | 0 | 0 | **28** |
| Barkskin | Druid | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Battering Shove | Barbarian | Melee | 2 | 6 | 1 | 5 | 3 | 0 | 9 | 0 | 3 | **29** |
| Battle Cry | prototype | Neutral | 1 | 6 | 0 | 7 | 2 | 4 | 6 | 3 | 0 | **29** |
| Beckoning Sigil | Scholar | Magic | 3 | 4 | 4 | 5 | 5 | 0 | 7 | 0 | 3 | **31** |
| Benediction | Cleric | Holy | 5 | 2 | 0 | 7 | 6 | 0 | 4 | 5 | 3 | **32** |
| Binding Chain | Crusader | Holy | 3 | 5 | 6 | 1 | 4 | 7 | 4 | 0 | 3 | **33** |
| Black Ice Glide | Assassin | Magic | 3 | 6 | 5 | 4 | 4 | 8 | 3 | 3 | 0 | **36** |
| Blessed Javelin | Crusader | Holy | 6 | 5 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **32** |
| Blightspore | Druid | Magic | 6 | 5 | 6 | 3 | 2 | 6 | 1 | 0 | 0 | **29** |
| Blink | Assassin, Wizard | Magic | 0 | 7 | 4 | 0 | 0 | 0 | 0 | 7 | 0 | **18** |
| Blood Frenzy | Barbarian | Neutral | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **11** |
| Blood and Sand | Gladiator | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **16** |
| Bloodletter | Barbarian | Melee | 7 | 5 | 1 | 4 | 5 | 4 | 5 | 0 | 3 | **34** |
| Boar Rush | Druid | Melee | 5 | 5 | 4 | 4 | 5 | 0 | 8 | 3 | 6 | **40** |
| Boulder Toss | Barbarian, Druid | Neutral | 7 | 1 | 6 | 2 | 6 | 4 | 4 | 0 | 6 | **36** |
| Boulder Volley | Barbarian | Neutral | 7 | 1 | 7 | 4 | 5 | 7 | 5 | 0 | 3 | **39** |
| Bramble Burst | Druid | Magic | 6 | 4 | 0 | 8 | 6 | 4 | 5 | 2 | 6 | **41** |
| Brand of Heaven | Crusader | Holy | 6 | 3 | 5 | 6 | 5 | 7 | 3 | 0 | 3 | **38** |
| Briar Ward | Druid | Magic | 1 | 4 | 1 | 7 | 5 | 0 | 2 | 0 | 3 | **23** |
| Burning Charge | Crusader | Melee | 7 | 4 | 3 | 4 | 6 | 2 | 7 | 0 | 3 | **36** |
| Burning Lattice | Scholar | Holy | 8 | 5 | 0 | 7 | 4 | 2 | 4 | 0 | 6 | **36** |
| Butcher's Dance | Gladiator | Melee | 7 | 5 | 4 | 5 | 3 | 4 | 3 | 2 | 3 | **36** |
| Caltrop Scatter | Ranger | Ranged | 2 | 7 | 0 | 6 | 3 | 0 | 4 | 1 | 0 | **23** |
| Celestial Judgment | Cleric | Holy | 8 | 1 | 5 | 8 | 8 | 7 | 5 | 0 | 6 | **48** |
| Censer Comet | Crusader | Melee | 7 | 3 | 6 | 4 | 5 | 2 | 4 | 0 | 6 | **37** |
| Censer Storm | Crusader | Melee | 7 | 3 | 0 | 7 | 4 | 2 | 1 | 0 | 3 | **27** |
| Chain Sash Lash | Monk | Ranged | 2 | 7 | 4 | 1 | 2 | 4 | 2 | 0 | 0 | **22** |
| Chains of Penance | Cleric | Holy | 5 | 3 | 7 | 2 | 7 | 4 | 7 | 0 | 3 | **38** |
| Chakram Ring | Ranger | Ranged | 7 | 6 | 0 | 7 | 6 | 4 | 5 | 3 | 3 | **41** |
| Champion's Gambit | Gladiator | Melee | 6 | 5 | 5 | 6 | 7 | 0 | 6 | 4 | 3 | **42** |
| Chastise | Crusader | Melee | 7 | 5 | 2 | 4 | 5 | 4 | 6 | 0 | 3 | **36** |
| Chilling Footnote | Scholar | Magic | 2 | 5 | 5 | 2 | 3 | 8 | 2 | 0 | 0 | **27** |
| Circle of Warding | Scholar | Holy | 10 | 4 | 0 | 6 | 5 | 0 | 1 | 4 | 3 | **33** |
| Clothesline | Barbarian | Melee | 4 | 5 | 2 | 5 | 5 | 4 | 5 | 0 | 0 | **30** |
| Comet | Wizard | Magic | 10 | 1 | 7 | 5 | 6 | 2 | 6 | 0 | 6 | **43** |
| Consecrated Ground | Cleric | Holy | 5 | 4 | 1 | 6 | 3 | 4 | 0 | 0 | 0 | **23** |
| Counter Shot | Ranger | Ranged | 6 | 4 | 2 | 2 | 6 | 0 | 7 | 1 | 6 | **34** |
| Crane's Hook | Monk | Ranged | 3 | 6 | 2 | 3 | 4 | 0 | 6 | 0 | 3 | **27** |
| Crawling Script | Scholar | Holy | 2 | 5 | 5 | 2 | 4 | 4 | 2 | 0 | 0 | **24** |
| Creeping Sigil | Scholar | Magic | 8 | 5 | 7 | 3 | 4 | 0 | 2 | 0 | 3 | **32** |
| Crimson Gash | Gladiator | Melee | 6 | 6 | 1 | 4 | 3 | 4 | 1 | 0 | 3 | **28** |
| Crimson Kris | Assassin | Ranged | 8 | 6 | 1 | 3 | 5 | 4 | 5 | 0 | 0 | **32** |
| Crippling Quarrel | Ranger | Ranged | 3 | 5 | 7 | 2 | 4 | 7 | 2 | 0 | 3 | **33** |
| Crowd's Roar | Gladiator | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **11** |
| Crucible Smash | Crusader | Melee | 7 | 2 | 0 | 8 | 7 | 7 | 3 | 0 | 6 | **40** |
| Cyclone Slash | Barbarian, Gladiator | Melee | 3 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 6 | **32** |
| Dawn Vigil | Cleric | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **14** |
| Dawnbreaker Beam | Cleric | Holy | 6 | 2 | 8 | 4 | 4 | 4 | 5 | 0 | 3 | **36** |
| Death Spiral | Gladiator | Melee | 5 | 4 | 3 | 7 | 4 | 7 | 3 | 4 | 3 | **40** |
| Decapitator | Gladiator | Melee | 8 | 1 | 3 | 6 | 7 | 4 | 7 | 0 | 6 | **42** |
| Delayed Verdict | Scholar | Holy | 8 | 1 | 3 | 6 | 7 | 2 | 6 | 0 | 3 | **36** |
| Disengage | Ranger | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **15** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **33** |
| Dust Devil | Gladiator | Neutral | 3 | 6 | 1 | 7 | 3 | 4 | 4 | 2 | 3 | **33** |
| Eagle Eye | Ranger | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Earthquake | Barbarian, Druid | Melee | 5 | 2 | 0 | 8 | 7 | 4 | 4 | 0 | 3 | **33** |
| Eclipse Step | Assassin | Magic | 5 | 5 | 6 | 5 | 7 | 0 | 8 | 5 | 3 | **44** |
| Ember Toss | Crusader | Holy | 5 | 6 | 6 | 2 | 3 | 2 | 2 | 0 | 0 | **26** |
| Entangling Roots | Druid | Magic | 1 | 5 | 5 | 3 | 7 | 4 | 1 | 4 | 3 | **33** |
| Falling Star | Crusader | Melee | 6 | 1 | 3 | 7 | 7 | 2 | 4 | 0 | 6 | **36** |
| Fault Line | Barbarian | Melee | 4 | 3 | 6 | 3 | 5 | 7 | 4 | 0 | 3 | **35** |
| Felled Oak | Druid | Melee | 9 | 1 | 3 | 5 | 7 | 4 | 7 | 0 | 6 | **42** |
| Feral Pounce | Druid | Melee | 1 | 7 | 3 | 4 | 5 | 0 | 2 | 7 | 3 | **32** |
| Fetters of Heaven | Cleric | Holy | 5 | 3 | 8 | 2 | 5 | 7 | 7 | 0 | 3 | **40** |
| Final Rites | Cleric | Holy | 8 | 1 | 1 | 5 | 8 | 0 | 7 | 4 | 6 | **40** |
| Fireball | prototype | Magic | 2 | 6 | 9 | 1 | 2 | 0 | 2 | 0 | 0 | **22** |
| Flail Snap | Crusader | Melee | 5 | 6 | 3 | 2 | 4 | 4 | 3 | 0 | 0 | **27** |
| Flying Knee | prototype | Neutral | 3 | 6 | 2 | 2 | 6 | 2 | 3 | 0 | 6 | **30** |
| Force Palm | prototype | Neutral | 3 | 6 | 3 | 3 | 4 | 4 | 7 | 0 | 3 | **33** |
| Force Wave | Wizard | Magic | 2 | 5 | 6 | 2 | 4 | 0 | 7 | 2 | 0 | **28** |
| Frost Crescent | Assassin | Magic | 5 | 4 | 7 | 3 | 6 | 8 | 1 | 0 | 3 | **37** |
| Frost Nova | Wizard | Magic | 3 | 4 | 0 | 7 | 4 | 8 | 3 | 2 | 3 | **34** |
| Frost Ray | Wizard | Magic | 7 | 2 | 8 | 3 | 5 | 8 | 3 | 0 | 6 | **42** |
| Frost Snare | Wizard | Magic | 2 | 4 | 5 | 5 | 4 | 4 | 0 | 0 | 0 | **24** |
| Frostbite Fan | Assassin | Ranged | 6 | 6 | 5 | 4 | 3 | 4 | 4 | 0 | 0 | **32** |
| Frostbitten Page | Scholar | Magic | 5 | 4 | 6 | 3 | 4 | 8 | 3 | 2 | 3 | **38** |
| Gale of Pages | Scholar | Magic | 5 | 3 | 6 | 4 | 6 | 0 | 8 | 0 | 3 | **35** |
| Giant's Hurl | Barbarian | Melee | 7 | 2 | 9 | 3 | 6 | 4 | 4 | 0 | 6 | **41** |
| Glacial Assassination | Assassin | Magic | 7 | 4 | 5 | 8 | 6 | 4 | 7 | 4 | 3 | **48** |
| Glacial Gust | Assassin | Magic | 3 | 6 | 1 | 5 | 3 | 0 | 9 | 0 | 0 | **27** |
| Glyph Bolt | Scholar | Magic | 8 | 6 | 8 | 1 | 4 | 2 | 1 | 0 | 0 | **30** |
| Godfall | Barbarian | Melee | 9 | 2 | 6 | 10 | 8 | 0 | 9 | 0 | 6 | **50** |
| Grand Treatise | Scholar | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **12** |
| Grapple Toss | Barbarian | Neutral | 5 | 5 | 1 | 4 | 7 | 0 | 8 | 0 | 3 | **33** |
| Grasping Vine | Druid | Magic | 2 | 5 | 6 | 2 | 6 | 4 | 7 | 0 | 3 | **35** |
| Gravity Orb | Wizard | Magic | 6 | 4 | 6 | 5 | 5 | 4 | 4 | 0 | 0 | **34** |
| Great Monastery Bell | Monk | Holy | 8 | 1 | 0 | 9 | 6 | 7 | 5 | 0 | 6 | **42** |
| Ground Slam | Barbarian, Crusader, Druid | Melee | 7 | 3 | 2 | 5 | 5 | 0 | 7 | 0 | 6 | **35** |
| Hailstorm | Wizard | Magic | 6 | 2 | 6 | 7 | 3 | 8 | 2 | 0 | 3 | **37** |
| Hallowed Embers | Crusader | Holy | 6 | 5 | 2 | 5 | 3 | 2 | 0 | 0 | 0 | **23** |
| Hallowed Inferno | Crusader | Holy | 9 | 1 | 4 | 8 | 7 | 2 | 6 | 4 | 6 | **47** |
| Halo Chakram | Monk | Holy | 8 | 4 | 7 | 3 | 4 | 7 | 4 | 0 | 3 | **40** |
| Halo Toss | Cleric | Holy | 3 | 5 | 6 | 2 | 3 | 4 | 4 | 0 | 0 | **27** |
| Hamstring Cut | Gladiator | Melee | 2 | 7 | 1 | 3 | 4 | 7 | 2 | 2 | 0 | **28** |
| Hamstring Shot | Ranger | Ranged | 3 | 6 | 5 | 2 | 3 | 4 | 2 | 1 | 0 | **26** |
| Harvest Moon | Monk | Ranged | 4 | 4 | 0 | 7 | 4 | 7 | 4 | 2 | 3 | **35** |
| Hatchet Fan | Gladiator | Ranged | 5 | 4 | 6 | 5 | 4 | 7 | 3 | 1 | 3 | **38** |
| Headbutt | prototype | Neutral | 4 | 6 | 1 | 2 | 7 | 4 | 3 | 0 | 6 | **33** |
| Headsman's Cleave | Gladiator | Melee | 2 | 1 | 3 | 4 | 7 | 0 | 7 | 0 | 6 | **30** |
| Heal | Cleric, Crusader, Monk, Scholar | Holy | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **11** |
| Heart of the Wild | Druid | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Heartseeker | Ranger | Ranged | 2 | 1 | 10 | 1 | 7 | 0 | 4 | 0 | 6 | **31** |
| Heaven's Tether | Monk | Holy | 5 | 3 | 8 | 2 | 5 | 7 | 8 | 0 | 3 | **41** |
| Heavenfall | Cleric | Holy | 6 | 0 | 5 | 6 | 7 | 7 | 3 | 0 | 6 | **40** |
| Heavenspear | Crusader | Holy | 8 | 2 | 9 | 3 | 6 | 2 | 5 | 0 | 6 | **41** |
| Hoarfrost Sigil | Assassin | Magic | 1 | 3 | 2 | 3 | 7 | 8 | 1 | 4 | 3 | **32** |
| Hoarfrost Spire | Assassin | Magic | 6 | 4 | 6 | 7 | 7 | 4 | 3 | 0 | 3 | **40** |
| Holy Pillar | Cleric, Crusader, Monk, Scholar | Holy | 3 | 3 | 2 | 4 | 7 | 7 | 1 | 0 | 3 | **30** |
| Hook and Haul | Barbarian | Melee | 5 | 5 | 3 | 3 | 7 | 4 | 7 | 0 | 3 | **37** |
| Hunter's Focus | Ranger | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **14** |
| Hunter's Reprisal | Ranger | Ranged | 8 | 5 | 1 | 3 | 7 | 4 | 9 | 3 | 3 | **43** |
| Hurled Hatchet | Gladiator | Ranged | 6 | 7 | 8 | 1 | 4 | 0 | 4 | 0 | 3 | **33** |
| Hurricane Kick | prototype | Neutral | 4 | 7 | 2 | 5 | 2 | 2 | 2 | 2 | 3 | **29** |
| Impaling Shot | Ranger | Ranged | 6 | 3 | 9 | 4 | 6 | 7 | 2 | 0 | 6 | **43** |
| Inferno | Wizard | Magic | 8 | 3 | 0 | 8 | 5 | 2 | 4 | 2 | 6 | **38** |
| Inkblot Retreat | Scholar | Neutral | 2 | 7 | 0 | 4 | 4 | 4 | 5 | 4 | 0 | **30** |
| Inner Sun | Monk | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **12** |
| Inscribed Ward | Scholar | Holy | 4 | 3 | 0 | 6 | 5 | 4 | 7 | 6 | 3 | **38** |
| Iron Skin | Barbarian | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Ki Wave | prototype | Neutral | 2 | 6 | 6 | 2 | 3 | 2 | 3 | 0 | 0 | **24** |
| Killshot | Ranger | Ranged | 8 | 6 | 7 | 2 | 9 | 0 | 9 | 2 | 3 | **46** |
| Kindle the Blade | Crusader | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Knife Ring | Ranger | Ranged | 7 | 6 | 0 | 7 | 5 | 4 | 3 | 2 | 6 | **40** |
| Knifepoint Rush | Assassin | Ranged | 4 | 7 | 3 | 3 | 4 | 0 | 4 | 4 | 0 | **29** |
| Lance of Dawn | Cleric | Holy | 3 | 5 | 8 | 1 | 4 | 4 | 2 | 0 | 0 | **27** |
| Lance of Scripture | Scholar | Holy | 8 | 2 | 8 | 4 | 6 | 2 | 5 | 0 | 6 | **41** |
| Leafstorm | Druid | Magic | 4 | 5 | 6 | 5 | 5 | 0 | 7 | 2 | 3 | **37** |
| Leap Slam | Barbarian | Melee | 6 | 3 | 3 | 6 | 6 | 7 | 4 | 0 | 6 | **41** |
| Leaping Kunai | Ranger | Ranged | 4 | 6 | 6 | 2 | 5 | 0 | 8 | 2 | 3 | **36** |
| Leg Sweep | prototype | Neutral | 2 | 6 | 1 | 6 | 5 | 4 | 2 | 0 | 3 | **29** |
| Lightning Dash | Monk | Neutral | 4 | 9 | 3 | 4 | 6 | 0 | 1 | 7 | 3 | **37** |
| Lotus Breath | Monk | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Lotus Reaping | Monk | Ranged | 6 | 5 | 3 | 5 | 3 | 7 | 1 | 2 | 6 | **38** |
| Low Sweep | Barbarian | Melee | 3 | 4 | 0 | 7 | 4 | 7 | 4 | 0 | 3 | **32** |
| Lumen Shard | Cleric | Holy | 3 | 6 | 8 | 1 | 3 | 7 | 4 | 0 | 0 | **32** |
| Lunge | Gladiator | Melee | 5 | 7 | 3 | 2 | 4 | 4 | 1 | 6 | 3 | **35** |
| Magic Missile | Assassin, Scholar, Wizard | Magic | 3 | 7 | 9 | 0 | 3 | 4 | 1 | 4 | 0 | **31** |
| Magnum Opus | Scholar | Magic | 9 | 1 | 5 | 8 | 7 | 7 | 7 | 0 | 3 | **47** |
| Mana Surge | Wizard | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Mana Ward | Wizard | Magic | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **15** |
| Martyr's Resolve | Crusader | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **13** |
| Martyr's Vow | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Meteor Hammer | Barbarian | Melee | 7 | 1 | 5 | 7 | 6 | 7 | 5 | 0 | 3 | **41** |
| Miracle of Mending | Cleric | Holy | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **10** |
| Nightblade Dance | Assassin | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Nightfrost Burst | Assassin | Magic | 2 | 7 | 0 | 6 | 3 | 0 | 5 | 2 | 0 | **25** |
| Oaken Swat | Druid | Melee | 4 | 7 | 1 | 5 | 4 | 0 | 7 | 3 | 0 | **31** |
| Oblivion Ray | Wizard | Magic | 10 | 0 | 9 | 6 | 7 | 4 | 7 | 0 | 6 | **49** |
| Palimpsest | Scholar | Holy | 4 | 4 | 0 | 7 | 5 | 0 | 5 | 7 | 3 | **35** |
| Penance Hook | Crusader | Melee | 5 | 4 | 6 | 2 | 6 | 4 | 9 | 0 | 3 | **39** |
| Phantom Backstab | Assassin | Ranged | 8 | 7 | 5 | 3 | 6 | 0 | 6 | 3 | 0 | **38** |
| Pilgrim's Rush | Cleric | Holy | 4 | 6 | 5 | 5 | 5 | 4 | 6 | 0 | 0 | **35** |
| Pillar of Judgment | Cleric | Holy | 4 | 1 | 3 | 5 | 7 | 0 | 2 | 0 | 6 | **28** |
| Pinning Shot | Gladiator, Monk, Ranger | Ranged | 3 | 2 | 10 | 1 | 8 | 4 | 1 | 4 | 6 | **39** |
| Pinning Volley | Ranger | Ranged | 5 | 4 | 5 | 7 | 5 | 4 | 1 | 4 | 6 | **41** |
| Pit Javelin | Gladiator | Ranged | 6 | 5 | 8 | 2 | 4 | 4 | 3 | 0 | 3 | **35** |
| Point-Blank Shot | Ranger | Ranged | 6 | 5 | 1 | 2 | 6 | 7 | 6 | 3 | 3 | **39** |
| Primeval Thicket | Druid | Magic | 8 | 4 | 0 | 9 | 6 | 4 | 5 | 6 | 6 | **48** |
| Purging Rush | Crusader | Melee | 7 | 5 | 5 | 5 | 4 | 2 | 2 | 2 | 3 | **35** |
| Quickcast | Wizard | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **14** |
| Quickdraw | Ranger | Ranged | 3 | 9 | 3 | 1 | 2 | 0 | 3 | 4 | 3 | **28** |
| Radiant Crown | Cleric | Holy | 6 | 4 | 0 | 8 | 7 | 4 | 5 | 2 | 3 | **39** |
| Radiant Volley | Cleric | Holy | 6 | 4 | 7 | 2 | 3 | 2 | 4 | 0 | 3 | **31** |
| Rampage | Barbarian | Melee | 6 | 5 | 3 | 5 | 3 | 7 | 1 | 0 | 6 | **36** |
| Reaping Gale | Monk | Ranged | 5 | 4 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **30** |
| Reaping Hook | Gladiator | Melee | 6 | 4 | 2 | 2 | 7 | 4 | 4 | 0 | 3 | **32** |
| Rebuking Palm | Cleric | Neutral | 2 | 6 | 0 | 4 | 3 | 4 | 8 | 0 | 0 | **27** |
| Relic Hurl | Cleric | Neutral | 6 | 3 | 7 | 3 | 6 | 4 | 6 | 0 | 3 | **38** |
| Rending Crescent | Gladiator | Ranged | 7 | 4 | 7 | 6 | 5 | 4 | 4 | 0 | 6 | **43** |
| Repulse | Wizard | Magic | 4 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 3 | **30** |
| Repulsor Pulse | Wizard | Magic | 3 | 5 | 1 | 5 | 3 | 0 | 9 | 0 | 0 | **26** |
| Retiarius Net | Gladiator | Ranged | 1 | 6 | 6 | 5 | 6 | 4 | 5 | 1 | 3 | **37** |
| Retreating Shot | Assassin, Monk, Ranger | Ranged | 3 | 7 | 9 | 0 | 4 | 0 | 3 | 0 | 0 | **26** |
| Rime Knife | Assassin | Ranged | 1 | 8 | 7 | 1 | 2 | 8 | 1 | 0 | 0 | **28** |
| Rime Shard | Wizard | Magic | 7 | 5 | 7 | 3 | 5 | 4 | 2 | 0 | 3 | **36** |
| Rimeblade Flurry | Assassin | Ranged | 8 | 6 | 3 | 5 | 5 | 4 | 1 | 4 | 6 | **42** |
| Rimeshard Storm | Assassin | Magic | 8 | 3 | 6 | 4 | 4 | 4 | 3 | 0 | 3 | **35** |
| Rock Throw | Barbarian | Neutral | 3 | 6 | 6 | 1 | 3 | 0 | 3 | 0 | 0 | **22** |
| Sacred Rebuke | Cleric | Holy | 3 | 1 | 0 | 7 | 7 | 0 | 7 | 4 | 3 | **32** |
| Sacred Rune | Scholar | Holy | 4 | 4 | 2 | 4 | 7 | 4 | 5 | 0 | 3 | **33** |
| Saffron Ember | Monk | Holy | 6 | 6 | 6 | 2 | 3 | 2 | 3 | 0 | 0 | **28** |
| Sand Toss | Gladiator | Neutral | 1 | 8 | 2 | 3 | 3 | 4 | 2 | 2 | 0 | **25** |
| Sap Mend | Druid | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **13** |
| Scourging Lash | Cleric | Holy | 5 | 7 | 2 | 3 | 3 | 2 | 3 | 0 | 0 | **25** |
| Scythe Vault | Monk | Ranged | 4 | 5 | 5 | 5 | 5 | 0 | 5 | 4 | 3 | **36** |
| Sealing Word | Scholar | Holy | 3 | 5 | 1 | 4 | 5 | 7 | 3 | 0 | 3 | **31** |
| Searing Brand | Crusader | Holy | 6 | 8 | 1 | 4 | 3 | 2 | 2 | 0 | 0 | **26** |
| Searing Psalter | Scholar | Holy | 6 | 4 | 5 | 2 | 5 | 2 | 3 | 3 | 3 | **33** |
| Second Wind | prototype | Neutral | 1 | 6 | 0 | 6 | 2 | 2 | 4 | 6 | 0 | **27** |
| Severing Moon | Monk | Ranged | 8 | 2 | 9 | 6 | 6 | 7 | 6 | 0 | 6 | **50** |
| Shadewalk | Assassin | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **14** |
| Shadow Hook | Assassin | Magic | 2 | 5 | 4 | 3 | 6 | 4 | 7 | 0 | 3 | **34** |
| Shadow Step | Assassin | Magic | 1 | 7 | 4 | 4 | 4 | 0 | 2 | 7 | 3 | **32** |
| Shatter | Assassin | Magic | 5 | 3 | 0 | 7 | 6 | 4 | 7 | 0 | 6 | **38** |
| Shatterpoint | Assassin | Magic | 4 | 3 | 0 | 8 | 5 | 8 | 6 | 2 | 3 | **39** |
| Shoulder Charge | Barbarian, Crusader, Gladiator | Melee | 3 | 6 | 3 | 4 | 5 | 0 | 7 | 4 | 3 | **35** |
| Showboat | Gladiator | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **13** |
| Sidestep Slash | Gladiator | Melee | 2 | 8 | 3 | 3 | 3 | 0 | 2 | 4 | 0 | **25** |
| Skirmish Throw | Ranger | Ranged | 3 | 7 | 4 | 2 | 5 | 7 | 4 | 0 | 3 | **35** |
| Skull Splitter | Barbarian | Melee | 9 | 2 | 4 | 3 | 6 | 4 | 3 | 0 | 6 | **37** |
| Skyreaver Leap | Monk | Ranged | 6 | 1 | 5 | 7 | 6 | 7 | 7 | 0 | 3 | **42** |
| Smiting Shove | Crusader | Melee | 2 | 6 | 1 | 5 | 3 | 0 | 9 | 0 | 3 | **29** |
| Snap Shot | Ranger | Ranged | 5 | 9 | 8 | 0 | 2 | 4 | 1 | 4 | 0 | **33** |
| Snare Line | Ranger | Ranged | 7 | 7 | 3 | 2 | 5 | 4 | 5 | 1 | 0 | **34** |
| Snaring Tendril | Druid | Magic | 1 | 5 | 5 | 2 | 3 | 4 | 1 | 1 | 0 | **22** |
| Somersault Kick | prototype | Neutral | 3 | 5 | 0 | 3 | 5 | 2 | 5 | 1 | 3 | **27** |
| Spark | Assassin, Scholar, Wizard | Magic | 2 | 7 | 7 | 0 | 2 | 8 | 1 | 0 | 0 | **27** |
| Spectacle of Blades | Gladiator | Melee | 9 | 4 | 3 | 7 | 7 | 4 | 7 | 3 | 6 | **50** |
| Spinning Hurl | Barbarian | Melee | 6 | 4 | 7 | 3 | 4 | 4 | 3 | 0 | 3 | **34** |
| Stag Charge | Druid | Melee | 4 | 5 | 5 | 5 | 3 | 4 | 4 | 2 | 3 | **35** |
| Static Shock | Wizard | Magic | 4 | 6 | 5 | 3 | 5 | 4 | 2 | 0 | 0 | **29** |
| Stillness Rune | Scholar | Holy | 6 | 3 | 0 | 8 | 6 | 7 | 4 | 4 | 3 | **41** |
| Stomp | Barbarian, Crusader, Druid, Gladiator | Neutral | 3 | 6 | 0 | 6 | 5 | 0 | 2 | 4 | 3 | **29** |
| Storm Lotus | Monk | Holy | 7 | 4 | 3 | 5 | 4 | 7 | 3 | 0 | 3 | **36** |
| Storm of Knives | Ranger | Ranged | 6 | 5 | 0 | 8 | 5 | 7 | 4 | 2 | 6 | **43** |
| Studied Focus | Scholar | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **13** |
| Sunrise Wheel | Monk | Holy | 8 | 2 | 0 | 8 | 5 | 2 | 7 | 0 | 3 | **35** |
| Temple Bell | Monk | Holy | 5 | 5 | 0 | 6 | 3 | 0 | 6 | 2 | 0 | **27** |
| Tether Bolt | Ranger | Ranged | 3 | 4 | 7 | 3 | 7 | 4 | 9 | 0 | 3 | **40** |
| Thick Hide | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **14** |
| Thorn Lash | Druid | Magic | 1 | 7 | 4 | 2 | 4 | 0 | 4 | 0 | 0 | **22** |
| Thornshot | Druid | Magic | 4 | 7 | 7 | 1 | 3 | 4 | 3 | 0 | 0 | **29** |
| Thornspire | Druid | Magic | 5 | 4 | 5 | 6 | 5 | 4 | 4 | 0 | 3 | **36** |
| Thunder Clap | prototype | Neutral | 2 | 6 | 1 | 6 | 4 | 4 | 5 | 0 | 3 | **31** |
| Thunderbolt | Wizard | Magic | 8 | 1 | 6 | 4 | 6 | 4 | 4 | 0 | 3 | **36** |
| Thunderclap Palm | Monk | Holy | 8 | 4 | 0 | 6 | 6 | 4 | 7 | 0 | 3 | **38** |
| Thunderstorm | Wizard | Magic | 9 | 2 | 0 | 8 | 5 | 4 | 3 | 3 | 6 | **40** |
| Tiger Knuckle | prototype | Neutral | 3 | 7 | 1 | 2 | 4 | 2 | 5 | 0 | 3 | **27** |
| Tolling Bell | Crusader | Holy | 6 | 4 | 0 | 8 | 6 | 2 | 7 | 0 | 3 | **36** |
| Trample | Barbarian | Melee | 2 | 5 | 4 | 5 | 4 | 2 | 4 | 2 | 3 | **31** |
| Tumbling Throw | Ranger | Ranged | 6 | 6 | 5 | 4 | 5 | 4 | 2 | 4 | 0 | **36** |
| Twin Moon Reap | Monk | Ranged | 6 | 5 | 7 | 3 | 5 | 4 | 5 | 0 | 3 | **38** |
| Typhoon Reaper | Monk | Ranged | 7 | 4 | 8 | 6 | 4 | 4 | 2 | 2 | 6 | **43** |
| Unbreakable | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **14** |
| Unbroken Vow | Crusader | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 9 | 0 | **15** |
| Ursine Maul | Druid | Melee | 7 | 6 | 1 | 5 | 6 | 4 | 5 | 4 | 3 | **41** |
| Vaulting Shot | Ranger | Ranged | 3 | 7 | 3 | 4 | 6 | 0 | 1 | 3 | 3 | **30** |
| Venom Barb | Druid | Melee | 6 | 6 | 1 | 2 | 3 | 6 | 2 | 0 | 0 | **26** |
| Verdant Bloom | Druid | Magic | 2 | 4 | 0 | 7 | 5 | 4 | 4 | 6 | 3 | **35** |
| Viper Knife | Assassin | Ranged | 6 | 7 | 5 | 1 | 2 | 6 | 1 | 0 | 0 | **28** |
| Votive Flames | Cleric | Holy | 6 | 4 | 2 | 5 | 5 | 2 | 3 | 0 | 3 | **30** |
| Wall of Fire | Wizard | Magic | 7 | 4 | 5 | 6 | 3 | 2 | 3 | 0 | 3 | **33** |
| War Cry | Barbarian, Crusader | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **11** |
| Warding Word | Scholar | Holy | 1 | 6 | 0 | 6 | 3 | 0 | 6 | 2 | 0 | **24** |
| Wasp Swarm | Druid | Magic | 6 | 5 | 5 | 3 | 3 | 6 | 1 | 0 | 3 | **32** |
| Whirling Glaive | Gladiator | Ranged | 7 | 2 | 9 | 4 | 5 | 4 | 3 | 4 | 6 | **44** |
| Whirling Reap | Monk | Ranged | 5 | 3 | 0 | 7 | 6 | 7 | 1 | 4 | 6 | **39** |
| Wings of Wrath | Cleric | Holy | 7 | 5 | 6 | 6 | 5 | 2 | 5 | 4 | 3 | **43** |
| Winter's Edge | Assassin | Magic | 5 | 2 | 7 | 5 | 5 | 8 | 5 | 0 | 3 | **40** |
| Wintry Margin | Scholar | Magic | 5 | 4 | 0 | 8 | 5 | 8 | 7 | 0 | 3 | **40** |
| Witchfire Knife | Assassin | Magic | 8 | 6 | 6 | 2 | 4 | 2 | 4 | 0 | 3 | **35** |
| Worldbreaker | Barbarian | Melee | 8 | 0 | 0 | 8 | 7 | 7 | 8 | 0 | 6 | **44** |
| Worldroot Eruption | Druid | Magic | 7 | 2 | 7 | 5 | 7 | 4 | 2 | 4 | 6 | **44** |
| Wraith Thrust | Assassin | Ranged | 8 | 4 | 4 | 3 | 6 | 0 | 7 | 2 | 3 | **37** |
| Wrathful Sun | Cleric | Holy | 6 | 1 | 0 | 8 | 5 | 2 | 7 | 0 | 6 | **35** |
| Zephyr Step | Monk | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Flame | Crusader | Holy | 5 | 5 | 0 | 7 | 4 | 2 | 1 | 8 | **32** |
| Ambush | Ranger | Ranged | 9 | 2 | 3 | 3 | 8 | 4 | 8 | 4 | **41** |
| Arcane Barrage | Scholar, Wizard | Magic | 6 | 5 | 8 | 1 | 4 | 2 | 5 | 5 | **36** |
| Arcane Storm | Wizard | Magic | 9 | 5 | 0 | 8 | 4 | 8 | 1 | 2 | **37** |
| Arrow Storm | Ranger | Ranged | 5 | 5 | 4 | 6 | 3 | 4 | 1 | 8 | **36** |
| Avalanche | Barbarian, Druid | Melee | 8 | 3 | 6 | 4 | 5 | 4 | 3 | 2 | **35** |
| Axe Storm | Gladiator | Ranged | 10 | 5 | 7 | 3 | 3 | 4 | 4 | 7 | **43** |
| Ballista Bolt | Ranger | Ranged | 6 | 3 | 9 | 4 | 6 | 4 | 2 | 2 | **36** |
| Barbed Downpour | Ranger | Ranged | 7 | 3 | 5 | 7 | 5 | 4 | 1 | 3 | **35** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **34** |
| Bear Form | Druid | Magic | 2 | 5 | 0 | 7 | 5 | 4 | 3 | 8 | **34** |
| Bell of Judgment | Cleric | Holy | 4 | 7 | 0 | 8 | 5 | 7 | 5 | 1 | **37** |
| Berserker Rush | Barbarian, Gladiator | Melee | 7 | 8 | 5 | 4 | 3 | 4 | 2 | 5 | **38** |
| Binding Litany | Scholar | Holy | 7 | 7 | 1 | 5 | 5 | 4 | 8 | 1 | **38** |
| Blazing Pyre | Wizard | Magic | 8 | 2 | 5 | 6 | 5 | 2 | 4 | 3 | **35** |
| Bloodbath | Gladiator | Melee | 7 | 6 | 4 | 6 | 5 | 4 | 3 | 4 | **39** |
| Bolt Storm | Ranger | Ranged | 8 | 5 | 9 | 2 | 2 | 4 | 5 | 2 | **37** |
| Bone Crusher | Barbarian, Crusader, Gladiator | Melee | 6 | 3 | 1 | 5 | 8 | 4 | 8 | 2 | **37** |
| Boulder Rain | Barbarian | Neutral | 7 | 2 | 5 | 7 | 6 | 7 | 3 | 3 | **40** |
| Bramble Maelstrom | Druid | Magic | 6 | 7 | 0 | 7 | 6 | 4 | 4 | 1 | **35** |
| Chain of Heaven | Monk | Holy | 6 | 3 | 8 | 3 | 4 | 7 | 8 | 3 | **42** |
| Chained Codex | Scholar | Holy | 5 | 4 | 6 | 3 | 5 | 7 | 8 | 2 | **40** |
| Chains of Heaven | Crusader | Holy | 6 | 3 | 8 | 2 | 7 | 7 | 6 | 2 | **41** |
| Chakram Throw | Ranger | Ranged | 5 | 5 | 6 | 6 | 5 | 7 | 3 | 2 | **39** |
| Champion's Charge | Gladiator | Melee | 7 | 5 | 6 | 5 | 8 | 0 | 7 | 1 | **39** |
| Charging Shot | Ranger | Ranged | 7 | 5 | 7 | 3 | 7 | 0 | 10 | 2 | **41** |
| Cleansing Fire | Crusader | Holy | 8 | 4 | 8 | 5 | 2 | 2 | 4 | 2 | **35** |
| Colossus Swing | Barbarian | Melee | 7 | 3 | 0 | 9 | 7 | 0 | 9 | 2 | **37** |
| Concussion | Wizard | Magic | 5 | 4 | 0 | 8 | 7 | 0 | 9 | 2 | **35** |
| Consuming Halo | Crusader | Holy | 8 | 4 | 0 | 8 | 6 | 2 | 5 | 2 | **35** |
| Crescent Moon Execution | Monk | Ranged | 7 | 3 | 5 | 7 | 6 | 7 | 5 | 2 | **42** |
| Crescent Storm | Gladiator | Ranged | 7 | 3 | 9 | 5 | 4 | 4 | 3 | 2 | **37** |
| Crimson Triad | Gladiator | Melee | 8 | 6 | 1 | 4 | 7 | 4 | 7 | 1 | **38** |
| Crushing Grip | Barbarian | Neutral | 7 | 5 | 1 | 5 | 7 | 7 | 8 | 1 | **41** |
| Death Lotus | Assassin | Ranged | 7 | 6 | 2 | 7 | 4 | 4 | 4 | 1 | **35** |
| Deathfrost Requiem | Assassin | Magic | 5 | 3 | 0 | 8 | 6 | 8 | 5 | 5 | **40** |
| Descent of Dawn | Crusader | Melee | 6 | 4 | 6 | 8 | 6 | 7 | 3 | 2 | **42** |
| Divine Shackles | Cleric | Holy | 5 | 4 | 8 | 3 | 5 | 7 | 8 | 2 | **42** |
| Divine Verdict | Crusader | Melee | 6 | 5 | 2 | 8 | 6 | 2 | 8 | 2 | **39** |
| Doomsday Clause | Scholar | Magic | 7 | 1 | 4 | 7 | 6 | 7 | 5 | 4 | **41** |
| Dragon's Breath | Wizard | Magic | 9 | 4 | 2 | 7 | 7 | 2 | 8 | 2 | **41** |
| Earth Shaker | Barbarian | Melee | 6 | 4 | 5 | 9 | 8 | 0 | 5 | 2 | **39** |
| Earthsplitter | Barbarian, Crusader, Druid, Gladiator | Melee | 8 | 2 | 7 | 4 | 5 | 4 | 2 | 5 | **37** |
| Elder Treant's Grasp | Druid | Magic | 9 | 4 | 5 | 7 | 7 | 6 | 8 | 2 | **48** |
| Ember Rain | Crusader | Holy | 8 | 2 | 5 | 7 | 6 | 2 | 2 | 3 | **35** |
| Event Horizon | Wizard | Magic | 8 | 1 | 6 | 7 | 6 | 4 | 5 | 4 | **41** |
| Expulsion Clause | Scholar | Holy | 8 | 5 | 4 | 6 | 7 | 0 | 10 | 2 | **42** |
| Falling Heavens | Wizard | Magic | 10 | 2 | 6 | 8 | 7 | 2 | 7 | 3 | **45** |
| Fan of Knives | Ranger | Ranged | 8 | 5 | 3 | 7 | 7 | 4 | 7 | 1 | **42** |
| Flagellant's Fury | Cleric | Holy | 10 | 5 | 2 | 4 | 6 | 2 | 8 | 1 | **38** |
| Flash Annotation | Scholar | Magic | 6 | 8 | 0 | 7 | 5 | 4 | 6 | 4 | **40** |
| Frost Flurry | Assassin | Ranged | 7 | 5 | 1 | 4 | 5 | 4 | 8 | 1 | **35** |
| Frozen Coffin | Assassin | Magic | 5 | 3 | 5 | 6 | 7 | 4 | 2 | 3 | **35** |
| Frozen Waltz | Assassin | Ranged | 7 | 5 | 2 | 5 | 4 | 4 | 8 | 1 | **36** |
| Gale Arrow | Ranger | Ranged | 5 | 2 | 9 | 3 | 7 | 4 | 4 | 5 | **39** |
| Gale of the Ninth Heaven | Monk | Holy | 7 | 2 | 7 | 5 | 4 | 4 | 2 | 5 | **36** |
| Gates of Dawn | Cleric | Holy | 8 | 3 | 9 | 6 | 7 | 7 | 5 | 2 | **47** |
| Ghost of the Woods | Ranger | Ranged | 7 | 6 | 6 | 4 | 4 | 4 | 2 | 3 | **36** |
| Giant Swing | prototype | Neutral | 6 | 6 | 3 | 6 | 9 | 4 | 9 | 1 | **44** |
| Gilded Manuscript | Scholar | Holy | 8 | 5 | 0 | 8 | 5 | 2 | 3 | 6 | **37** |
| Glacial Wave | Wizard | Magic | 6 | 3 | 7 | 5 | 4 | 8 | 4 | 2 | **39** |
| Gladiator's Triumph | Gladiator | Melee | 8 | 4 | 4 | 5 | 8 | 0 | 9 | 2 | **40** |
| Hail of Knives | Assassin | Magic | 5 | 2 | 8 | 3 | 3 | 4 | 4 | 3 | **32** |
| Halberd Maelstrom | Gladiator | Melee | 5 | 5 | 1 | 8 | 4 | 7 | 4 | 2 | **36** |
| Hatchet Hail | Gladiator | Ranged | 5 | 3 | 6 | 7 | 5 | 7 | 2 | 3 | **38** |
| Heartwood Impaler | Druid | Melee | 3 | 6 | 3 | 3 | 8 | 4 | 2 | 5 | **34** |
| Heartwood Javelin | Druid | Melee | 8 | 3 | 9 | 3 | 7 | 4 | 3 | 3 | **40** |
| Heaven's Gong | Monk | Holy | 7 | 3 | 4 | 7 | 5 | 7 | 4 | 3 | **40** |
| Hundred Hand Slap | prototype | Neutral | 7 | 5 | 1 | 4 | 6 | 4 | 8 | 1 | **36** |
| Hundred Hands of Heaven | Monk | Ranged | 10 | 5 | 1 | 4 | 6 | 2 | 8 | 1 | **37** |
| Hunter's Requiem | Ranger | Ranged | 10 | 5 | 6 | 7 | 8 | 0 | 8 | 1 | **45** |
| Hymn of the Faithful | Cleric | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Impaler | Gladiator | Melee | 5 | 5 | 2 | 4 | 5 | 4 | 8 | 1 | **34** |
| Inquisitor's Grasp | Crusader | Holy | 7 | 4 | 7 | 6 | 8 | 0 | 8 | 2 | **42** |
| Iron Body | prototype | Neutral | 3 | 6 | 0 | 7 | 5 | 2 | 7 | 8 | **38** |
| Iron Penance | Crusader | Melee | 7 | 5 | 2 | 5 | 7 | 7 | 4 | 1 | **38** |
| Landslide | Barbarian | Melee | 6 | 3 | 8 | 5 | 5 | 7 | 2 | 3 | **39** |
| Laying of Hands | Cleric | Neutral | 6 | 5 | 1 | 4 | 7 | 4 | 7 | 6 | **40** |
| Lightfall | Cleric | Holy | 8 | 2 | 6 | 7 | 5 | 2 | 3 | 3 | **36** |
| Lightning Legs | prototype | Neutral | 7 | 5 | 1 | 5 | 5 | 2 | 8 | 1 | **34** |
| Lightning Lotus | Monk | Holy | 7 | 4 | 0 | 8 | 5 | 7 | 3 | 6 | **40** |
| Lion's Roar | prototype | Neutral | 6 | 3 | 6 | 6 | 4 | 7 | 4 | 2 | **38** |
| Mantra of the Thunder King | Monk | Holy | 4 | 2 | 3 | 6 | 8 | 7 | 3 | 5 | **38** |
| Meteor | Scholar, Wizard | Magic | 6 | 2 | 4 | 6 | 8 | 2 | 5 | 8 | **41** |
| Meteor Drop Kick | prototype | Neutral | 7 | 4 | 6 | 3 | 6 | 7 | 9 | 2 | **44** |
| Mirage Pilgrim | Monk | Neutral | 6 | 6 | 6 | 5 | 5 | 0 | 5 | 6 | **39** |
| Mirror Step | Assassin, Wizard | Magic | 5 | 3 | 4 | 7 | 8 | 2 | 3 | 4 | **36** |
| Monsoon Scythe | Monk | Ranged | 6 | 5 | 3 | 8 | 4 | 7 | 1 | 4 | **38** |
| Moon Reaper's Pursuit | Monk | Ranged | 8 | 4 | 6 | 5 | 7 | 4 | 9 | 2 | **45** |
| Moonwell Renewal | Druid | Magic | 2 | 6 | 0 | 8 | 5 | 4 | 8 | 8 | **41** |
| Mountain Breaker | Barbarian | Melee | 7 | 1 | 3 | 7 | 7 | 4 | 5 | 8 | **42** |
| Night Ambush | Assassin | Ranged | 9 | 6 | 6 | 4 | 7 | 0 | 5 | 1 | **38** |
| Nightshade Volley | Assassin | Ranged | 7 | 5 | 7 | 3 | 4 | 6 | 3 | 2 | **37** |
| Oath of Radiance | Cleric | Holy | 3 | 4 | 0 | 7 | 5 | 4 | 6 | 6 | **35** |
| Omniscient Index | Scholar | Magic | 8 | 5 | 0 | 10 | 6 | 8 | 5 | 5 | **47** |
| Opening Shot | Ranger | Ranged | 6 | 7 | 5 | 2 | 7 | 0 | 5 | 6 | **38** |
| Phoenix Oath | Crusader | Holy | 6 | 5 | 0 | 7 | 5 | 2 | 8 | 8 | **41** |
| Polar Vortex | Wizard | Magic | 7 | 3 | 0 | 9 | 4 | 8 | 6 | 2 | **39** |
| Prayer Wheel | Monk | Holy | 8 | 5 | 0 | 7 | 4 | 2 | 2 | 7 | **35** |
| Pressure Points | prototype | Neutral | 7 | 5 | 1 | 3 | 7 | 7 | 2 | 1 | **33** |
| Prismatic Ray | Wizard | Magic | 10 | 2 | 9 | 3 | 5 | 4 | 1 | 2 | **36** |
| Purifying Ray | Crusader | Holy | 8 | 2 | 9 | 4 | 6 | 2 | 2 | 3 | **36** |
| Quill Barrage | Scholar | Neutral | 6 | 7 | 7 | 3 | 4 | 4 | 3 | 1 | **35** |
| Rain of Daggers | Assassin | Ranged | 7 | 3 | 5 | 7 | 5 | 6 | 2 | 3 | **38** |
| Ray of Absolution | Cleric | Holy | 8 | 2 | 8 | 4 | 3 | 7 | 5 | 5 | **42** |
| Reaper's Tempest | Monk | Ranged | 9 | 8 | 3 | 5 | 7 | 2 | 1 | 3 | **38** |
| Retiarius Snare | Gladiator | Ranged | 3 | 4 | 6 | 6 | 5 | 4 | 5 | 2 | **35** |
| Rift Strike | Wizard | Magic | 7 | 5 | 4 | 7 | 6 | 4 | 8 | 1 | **42** |
| Rime Lance | Assassin | Magic | 6 | 3 | 8 | 4 | 6 | 0 | 8 | 3 | **38** |
| Rimebound Thesis | Scholar | Magic | 6 | 6 | 6 | 5 | 4 | 8 | 4 | 2 | **41** |
| Roar of the Colosseum | Gladiator | Neutral | 2 | 4 | 0 | 8 | 5 | 4 | 9 | 7 | **39** |
| Rootbind Grasp | Druid | Magic | 5 | 5 | 5 | 6 | 7 | 4 | 8 | 2 | **42** |
| Sacrament of Flame | Cleric | Holy | 7 | 3 | 0 | 8 | 5 | 2 | 5 | 6 | **36** |
| Sanctuary | Cleric | Holy | 2 | 3 | 0 | 8 | 8 | 4 | 5 | 5 | **35** |
| Scholar's Rebuke | Scholar | Holy | 6 | 7 | 0 | 7 | 5 | 7 | 7 | 1 | **40** |
| Scripture | Scholar | Holy | 9 | 3 | 0 | 7 | 5 | 4 | 1 | 8 | **37** |
| Seraph's Descent | Cleric | Holy | 6 | 2 | 3 | 7 | 8 | 2 | 4 | 4 | **36** |
| Seraph's Wrath | Crusader | Holy | 9 | 2 | 9 | 7 | 8 | 2 | 5 | 3 | **45** |
| Seraphim Charge | Cleric | Holy | 6 | 5 | 7 | 5 | 5 | 4 | 4 | 4 | **40** |
| Shadowrend | Assassin | Ranged | 5 | 7 | 6 | 4 | 4 | 0 | 5 | 3 | **34** |
| Sigil of Judgment | Scholar | Holy | 10 | 2 | 4 | 6 | 5 | 2 | 0 | 5 | **34** |
| Skull Cracker | Barbarian | Neutral | 7 | 6 | 0 | 4 | 7 | 7 | 7 | 1 | **39** |
| Sky-Splitting Crescent | Monk | Ranged | 6 | 3 | 9 | 6 | 4 | 7 | 4 | 3 | **42** |
| Skyward Dragon | Monk | Ranged | 8 | 5 | 1 | 4 | 8 | 2 | 3 | 1 | **32** |
| Spear of the Sun | Cleric | Holy | 6 | 5 | 9 | 3 | 5 | 4 | 5 | 2 | **39** |
| Spinning Bird Kick | prototype | Neutral | 6 | 5 | 5 | 5 | 3 | 2 | 2 | 4 | **32** |
| Spirit Cannon | prototype | Neutral | 7 | 3 | 8 | 4 | 3 | 2 | 1 | 3 | **31** |
| Spirit Stampede | Druid | Magic | 3 | 2 | 7 | 4 | 4 | 4 | 4 | 3 | **31** |
| Sporeburst | Druid | Magic | 7 | 5 | 0 | 8 | 6 | 6 | 7 | 2 | **41** |
| Stag King's Charge | Druid | Melee | 7 | 6 | 7 | 5 | 5 | 4 | 4 | 4 | **42** |
| Stampede | Barbarian | Melee | 6 | 5 | 7 | 5 | 5 | 7 | 2 | 4 | **41** |
| Strafing Run | Ranger | Ranged | 6 | 8 | 4 | 5 | 4 | 4 | 1 | 5 | **37** |
| Strangling Briars | Druid | Magic | 5 | 5 | 3 | 6 | 3 | 4 | 1 | 2 | **29** |
| Sunfall Palm | Monk | Holy | 8 | 2 | 8 | 4 | 3 | 4 | 5 | 8 | **42** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 3 | 0 | 5 | 3 | **32** |
| Tempest of Leaves | Druid | Magic | 6 | 4 | 8 | 5 | 5 | 0 | 5 | 2 | **35** |
| Thousand Knives | Ranger | Ranged | 7 | 2 | 1 | 4 | 7 | 7 | 8 | 2 | **38** |
| Thousand Verses | Scholar | Magic | 8 | 2 | 9 | 3 | 3 | 4 | 4 | 3 | **36** |
| Thunder Cage | Wizard | Magic | 7 | 3 | 5 | 6 | 5 | 4 | 3 | 3 | **36** |
| Thunder Spear | Wizard | Magic | 9 | 2 | 8 | 3 | 6 | 4 | 7 | 3 | **42** |
| Thurible Storm | Cleric | Holy | 8 | 5 | 3 | 7 | 5 | 2 | 3 | 2 | **35** |
| Time Slip | Assassin, Wizard | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Titan Toss | Barbarian | Neutral | 7 | 5 | 5 | 4 | 9 | 0 | 6 | 1 | **37** |
| Triune Pillars | Cleric | Holy | 6 | 2 | 4 | 5 | 8 | 2 | 5 | 3 | **35** |
| Twin Fangs | Ranger | Ranged | 6 | 7 | 9 | 0 | 5 | 4 | 5 | 1 | **37** |
| Vine Lasso | Druid | Magic | 6 | 6 | 6 | 5 | 8 | 0 | 9 | 2 | **42** |
| Wall of Hatchets | Gladiator | Ranged | 7 | 3 | 9 | 7 | 7 | 7 | 4 | 2 | **46** |
| War Drums | Barbarian | Neutral | 5 | 5 | 0 | 8 | 5 | 4 | 3 | 7 | **37** |
| Whirling Chakrams | Ranger | Ranged | 6 | 5 | 5 | 7 | 4 | 7 | 2 | 4 | **40** |
| Whirlwind | Barbarian, Gladiator | Melee | 6 | 8 | 3 | 5 | 5 | 7 | 1 | 3 | **38** |
| Whiteout Veil | Assassin | Magic | 3 | 5 | 0 | 7 | 4 | 8 | 3 | 5 | **35** |
| Wings of Flame | Crusader | Holy | 7 | 6 | 6 | 5 | 5 | 2 | 3 | 3 | **37** |
| Winter Moon | Assassin | Magic | 5 | 2 | 8 | 5 | 5 | 8 | 2 | 3 | **38** |
| Winter's Codex | Scholar | Magic | 7 | 4 | 6 | 5 | 4 | 8 | 2 | 3 | **39** |
| Winter's Verdict | Assassin | Magic | 8 | 2 | 9 | 6 | 7 | 8 | 5 | 3 | **48** |
| Wolfpack Frenzy | Druid | Melee | 7 | 7 | 4 | 5 | 5 | 4 | 1 | 1 | **34** |
| Wrath of the Ancients | Barbarian | Neutral | 10 | 4 | 0 | 10 | 9 | 0 | 10 | 2 | **45** |
| Zealot's Fury | Crusader | Melee | 8 | 7 | 1 | 4 | 5 | 2 | 8 | 1 | **36** |

## Ultimates

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Absolute Zero | Assassin | Magic | 2 | 6 | 0 | 9 | 10 | 8 | 2 | 3 | **40** |
| Apex Predator | Ranger | Ranged | 9 | 8 | 6 | 6 | 8 | 4 | 3 | 10 | **54** |
| Apotheosis | Cleric | Holy | 9 | 4 | 6 | 7 | 7 | 4 | 8 | 8 | **53** |
| Archmage | Wizard | Magic | 9 | 6 | 0 | 8 | 7 | 4 | 9 | 9 | **52** |
| Arrow Eclipse | Ranger | Ranged | 9 | 3 | 4 | 8 | 4 | 7 | 1 | 3 | **39** |
| Avalanche of Iron | Barbarian | Melee | 8 | 4 | 10 | 5 | 7 | 0 | 2 | 10 | **46** |
| Avatar of the Wild | Druid | Melee | 8 | 5 | 7 | 8 | 8 | 4 | 8 | 7 | **55** |
| Berserker's End | Barbarian | Melee | 10 | 4 | 7 | 9 | 10 | 0 | 10 | 4 | **54** |
| Blade Tempest | Ranger | Ranged | 8 | 7 | 0 | 8 | 8 | 4 | 6 | 4 | **45** |
| Blood Games | Gladiator | Melee | 8 | 6 | 6 | 7 | 7 | 4 | 6 | 6 | **50** |
| Boundless Verse | Scholar | Magic | 9 | 4 | 10 | 5 | 7 | 4 | 5 | 2 | **46** |
| Call of the Great Herd | Druid | Magic | 10 | 3 | 9 | 6 | 8 | 4 | 5 | 4 | **49** |
| Cataclysm | Barbarian | Melee | 9 | 3 | 0 | 10 | 4 | 7 | 2 | 6 | **41** |
| Crusade | Crusader | Melee | 5 | 9 | 5 | 4 | 9 | 2 | 3 | 10 | **47** |
| Cyclone Ascension | prototype | Neutral | 8 | 6 | 1 | 6 | 7 | 2 | 10 | 5 | **45** |
| Day of Judgment | Crusader | Holy | 10 | 2 | 0 | 10 | 8 | 7 | 9 | 8 | **54** |
| Deadeye | Ranger | Ranged | 4 | 3 | 10 | 2 | 9 | 4 | 9 | 10 | **51** |
| Divine Intervention | Cleric | Holy | 5 | 3 | 0 | 9 | 8 | 2 | 9 | 10 | **46** |
| Dragon of the Western Wind | Monk | Ranged | 9 | 3 | 9 | 7 | 5 | 7 | 5 | 4 | **49** |
| Execution | Gladiator | Melee | 10 | 3 | 4 | 5 | 10 | 4 | 7 | 9 | **52** |
| Eye of the Storm | Monk | Holy | 8 | 3 | 0 | 10 | 7 | 7 | 9 | 5 | **49** |
| Final Harvest | Monk | Ranged | 10 | 4 | 7 | 7 | 7 | 7 | 8 | 4 | **54** |
| Final Inquisition | Crusader | Melee | 8 | 4 | 6 | 4 | 8 | 7 | 9 | 4 | **50** |
| Halo of Judgment | Cleric | Holy | 7 | 6 | 0 | 9 | 8 | 7 | 6 | 2 | **45** |
| Heaven's Verdict | Cleric | Holy | 10 | 5 | 3 | 7 | 4 | 2 | 1 | 7 | **39** |
| Heaven-Splitting Roar | prototype | Neutral | 4 | 1 | 0 | 10 | 7 | 7 | 10 | 4 | **43** |
| Hunt's End | Ranger | Ranged | 9 | 6 | 5 | 4 | 10 | 4 | 9 | 3 | **50** |
| Inner Awakening | prototype | Neutral | 3 | 6 | 0 | 8 | 7 | 4 | 8 | 10 | **46** |
| Lance of Heaven | Cleric | Holy | 7 | 4 | 10 | 5 | 7 | 7 | 5 | 2 | **47** |
| Moonlit Javelin | Assassin | Magic | 8 | 3 | 10 | 5 | 9 | 0 | 9 | 3 | **47** |
| Morituri | Gladiator | Ranged | 8 | 6 | 8 | 7 | 8 | 4 | 4 | 8 | **53** |
| Mountain Toss | Barbarian | Neutral | 9 | 1 | 6 | 9 | 9 | 0 | 10 | 4 | **48** |
| Nightfall Execution | Assassin | Ranged | 7 | 9 | 6 | 4 | 9 | 6 | 3 | 8 | **52** |
| Nine Bells of Heaven | Monk | Holy | 9 | 3 | 6 | 8 | 5 | 7 | 3 | 4 | **45** |
| Nirvana Rush | Monk | Ranged | 7 | 7 | 5 | 4 | 4 | 2 | 1 | 6 | **36** |
| One-Inch Finale | prototype | Neutral | 7 | 5 | 0 | 3 | 10 | 4 | 10 | 2 | **41** |
| Phoenix Dive | prototype | Neutral | 7 | 5 | 6 | 8 | 8 | 7 | 7 | 5 | **53** |
| Pollice Verso | Gladiator | Ranged | 4 | 3 | 8 | 4 | 4 | 7 | 5 | 9 | **44** |
| Primal Hunt | Druid | Melee | 6 | 9 | 5 | 4 | 9 | 6 | 5 | 8 | **52** |
| Pyre | Crusader | Holy | 9 | 6 | 0 | 9 | 4 | 2 | 1 | 8 | **39** |
| Rage Grab | Barbarian | Neutral | 5 | 9 | 5 | 4 | 9 | 4 | 3 | 10 | **49** |
| Raging Demon | prototype | Neutral | 8 | 7 | 5 | 6 | 10 | 7 | 6 | 4 | **53** |
| Rebirth of the Grove | Druid | Magic | 5 | 6 | 0 | 8 | 6 | 4 | 9 | 9 | **47** |
| Requiem of Light | Cleric | Holy | 9 | 3 | 0 | 9 | 4 | 2 | 1 | 6 | **34** |
| Sentence of the Sands | Gladiator | Ranged | 8 | 5 | 6 | 8 | 7 | 4 | 4 | 2 | **44** |
| Siege Volley | Ranger | Ranged | 8 | 3 | 9 | 7 | 7 | 7 | 2 | 3 | **46** |
| Singularity | Assassin, Scholar, Wizard | Magic | 7 | 3 | 0 | 10 | 7 | 4 | 9 | 6 | **46** |
| Starfall | Wizard | Magic | 10 | 3 | 0 | 10 | 4 | 2 | 1 | 6 | **36** |
| Stilled Eternity | Scholar | Magic | 10 | 5 | 0 | 10 | 9 | 7 | 9 | 4 | **54** |
| Sun's Judgment | Crusader | Holy | 7 | 1 | 6 | 8 | 8 | 7 | 5 | 4 | **46** |
| Sunfall | Crusader | Holy | 8 | 3 | 3 | 6 | 7 | 2 | 1 | 3 | **33** |
| Sunlance | Wizard | Magic | 10 | 5 | 9 | 7 | 9 | 2 | 8 | 5 | **55** |
| The Forbidden Chapter | Scholar | Holy | 10 | 3 | 3 | 7 | 7 | 2 | 0 | 9 | **41** |
| The Long Night | Assassin | Magic | 8 | 1 | 6 | 9 | 8 | 8 | 6 | 6 | **52** |
| The Seventh Seal | Scholar | Holy | 9 | 3 | 6 | 8 | 7 | 2 | 6 | 3 | **44** |
| Thousand Shadows | Assassin | Ranged | 10 | 5 | 7 | 5 | 9 | 4 | 7 | 3 | **50** |
| Thunder God | Monk | Holy | 7 | 6 | 0 | 8 | 6 | 2 | 8 | 9 | **46** |
| Time Warp | Scholar | Magic | 10 | 5 | 0 | 8 | 6 | 7 | 8 | 10 | **54** |
| Titan's Wrath | Barbarian, Gladiator | Melee | 5 | 4 | 0 | 9 | 9 | 4 | 3 | 10 | **44** |
| Verdant Cataclysm | Druid | Magic | 9 | 2 | 6 | 9 | 9 | 4 | 6 | 4 | **49** |
| Winter's Lance | Wizard | Magic | 9 | 5 | 8 | 6 | 5 | 8 | 3 | 2 | **46** |
| Wrath of the Storm | Wizard | Magic | 9 | 5 | 6 | 9 | 7 | 4 | 5 | 2 | **47** |
| Wrath of the Wild | Druid | Magic | 8 | 3 | 0 | 10 | 6 | 6 | 1 | 10 | **44** |

## Archetype averages

Each archetype's average score on each axis, per category: the shape of its star. A balanced archetype has no axis near 0 and none far above the rest.

**Specials**

| Archetype | Damage | Cast time | Range | Area | Hitstun | CC | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin | 4.2 | 5.7 | 4.2 | 3.3 | 4.1 | 3.4 | 3.6 | 2.1 |
| Scholar | 4.4 | 4.4 | 3.1 | 3.8 | 4.4 | 3.4 | 3.6 | 1.9 |
| Wizard | 5.1 | 4.1 | 4.3 | 3.6 | 4.0 | 3.0 | 3.3 | 1.9 |
| Monk | 4.8 | 4.4 | 3.6 | 3.8 | 4.1 | 3.4 | 3.5 | 1.9 |
| Ranger | 4.1 | 5.8 | 4.1 | 2.8 | 4.6 | 2.8 | 3.5 | 2.2 |
| Barbarian | 4.4 | 4.1 | 2.7 | 4.1 | 4.4 | 2.9 | 4.2 | 1.4 |
| Crusader | 4.7 | 4.5 | 2.7 | 3.9 | 4.1 | 2.2 | 3.6 | 1.8 |
| Druid | 4.0 | 4.9 | 3.0 | 4.1 | 4.4 | 2.6 | 3.5 | 2.4 |
| Gladiator | 4.0 | 5.1 | 3.4 | 3.8 | 4.4 | 2.8 | 3.6 | 2.5 |
| Cleric | 4.1 | 3.7 | 3.2 | 3.7 | 4.3 | 2.9 | 3.8 | 2.0 |

**Supers**

| Archetype | Damage | Cast time | Range | Area | Hitstun | CC | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin | 5.7 | 4.2 | 4.4 | 5.0 | 4.9 | 4.1 | 4.2 | 3.1 |
| Scholar | 7.1 | 4.6 | 3.7 | 5.6 | 5.1 | 4.6 | 4.8 | 3.8 |
| Wizard | 7.0 | 3.4 | 4.2 | 5.7 | 5.4 | 3.5 | 4.8 | 3.4 |
| Monk | 7.1 | 4.0 | 4.3 | 5.6 | 5.3 | 4.6 | 4.2 | 3.9 |
| Ranger | 6.8 | 4.7 | 5.7 | 4.4 | 5.6 | 3.8 | 4.5 | 3.2 |
| Barbarian | 6.9 | 4.2 | 3.5 | 5.9 | 6.3 | 4.1 | 4.8 | 3.2 |
| Crusader | 7.1 | 3.9 | 4.4 | 5.8 | 5.9 | 3.1 | 4.8 | 3.1 |
| Druid | 5.8 | 4.8 | 4.4 | 5.4 | 5.7 | 3.8 | 4.5 | 3.2 |
| Gladiator | 6.3 | 4.6 | 4.4 | 5.4 | 5.4 | 4.2 | 4.9 | 3.1 |
| Cleric | 5.8 | 4.1 | 3.8 | 5.4 | 5.4 | 3.8 | 4.9 | 3.8 |

**Ultimates**

| Archetype | Damage | Cast time | Range | Area | Hitstun | CC | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin | 7.0 | 4.5 | 4.8 | 7.0 | 8.7 | 5.0 | 6.0 | 4.8 |
| Scholar | 9.2 | 3.8 | 3.2 | 8.0 | 7.2 | 4.3 | 6.2 | 5.7 |
| Wizard | 9.0 | 4.5 | 3.8 | 8.3 | 6.5 | 4.0 | 5.8 | 5.0 |
| Monk | 8.3 | 4.3 | 4.5 | 7.3 | 5.7 | 5.3 | 5.7 | 5.3 |
| Ranger | 7.8 | 5.0 | 5.7 | 5.8 | 7.7 | 5.0 | 5.0 | 5.5 |
| Barbarian | 7.7 | 4.2 | 4.7 | 7.7 | 8.0 | 2.5 | 5.0 | 7.3 |
| Crusader | 7.8 | 4.2 | 3.3 | 6.8 | 7.3 | 4.5 | 4.7 | 6.2 |
| Druid | 7.7 | 4.7 | 4.5 | 7.5 | 7.7 | 4.7 | 5.7 | 7.0 |
| Gladiator | 7.2 | 4.5 | 5.3 | 6.7 | 7.5 | 4.5 | 4.8 | 7.3 |
| Cleric | 7.8 | 4.2 | 3.2 | 7.7 | 6.3 | 4.0 | 5.0 | 5.8 |
