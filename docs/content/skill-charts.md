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
| Ankle Hook | Gladiator | Melee | 3 | 5 | 2 | 3 | 5 | 0 | 5 | 4 | 3 | **30** |
| Arc Step | Wizard | Magic | 5 | 6 | 5 | 4 | 4 | 0 | 3 | 3 | 0 | **30** |
| Arcane Beam | Wizard Staff, Wizard Wand | Magic | 5 | 4 | 6 | 2 | 5 | 0 | 1 | 4 | 3 | **30** |
| Arcane Lance | Wizard Wand | Magic | 10 | 1 | 8 | 1 | 6 | 0 | 4 | 0 | 6 | **36** |
| Arcane Nova | Wizard Staff, Wizard Wand | Magic | 8 | 2 | 0 | 7 | 4 | 0 | 7 | 4 | 3 | **35** |
| Arcane Orb | Wizard Wand | Magic | 10 | 2 | 7 | 2 | 4 | 0 | 1 | 2 | 0 | **28** |
| Arcane Rune | Scholar Codex, Scholar Scroll, Wizard Wand | Magic | 3 | 3 | 3 | 3 | 7 | 3 | 4 | 4 | 3 | **33** |
| Arcane Tether | Wizard | Magic | 6 | 5 | 5 | 2 | 6 | 0 | 7 | 5 | 3 | **39** |
| Arena Kick | Gladiator Axe, Gladiator | Neutral | 2 | 6 | 1 | 4 | 4 | 0 | 7 | 6 | 3 | **33** |
| Arrow Rain | Ranger Knives | Ranged | 1 | 4 | 3 | 5 | 6 | 0 | 1 | 0 | 3 | **23** |
| Ascending Dragon | Monk Scythe | Ranged | 9 | 4 | 1 | 4 | 4 | 0 | 7 | 0 | 6 | **35** |
| Ashen Retreat | Crusader | Holy | 6 | 7 | 0 | 7 | 5 | 0 | 7 | 4 | 3 | **39** |
| Axe Kick | prototype | Neutral | 5 | 5 | 1 | 3 | 6 | 0 | 1 | 6 | 6 | **33** |
| Barbed Quarrel | Ranger Bow, Ranger | Ranged | 5 | 6 | 6 | 2 | 3 | 0 | 2 | 4 | 0 | **28** |
| Barkskin | Druid Spear | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Battering Shove | Barbarian | Melee | 2 | 6 | 1 | 5 | 3 | 0 | 9 | 0 | 3 | **29** |
| Battle Cry | prototype | Neutral | 1 | 6 | 0 | 7 | 2 | 0 | 6 | 6 | 0 | **28** |
| Beckoning Sigil | Scholar | Magic | 3 | 4 | 4 | 5 | 5 | 0 | 7 | 0 | 3 | **31** |
| Benediction | Cleric Lash | Holy | 5 | 2 | 0 | 7 | 6 | 0 | 4 | 3 | 3 | **30** |
| Binding Chain | Crusader | Holy | 3 | 5 | 6 | 1 | 4 | 0 | 4 | 4 | 3 | **30** |
| Black Ice Glide | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 3 | 6 | 5 | 4 | 4 | 0 | 3 | 7 | 0 | **32** |
| Blessed Javelin | Crusader | Holy | 6 | 5 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **32** |
| Blightspore | Druid Spear, Druid Cudgel | Magic | 6 | 5 | 6 | 3 | 2 | 0 | 1 | 5 | 0 | **28** |
| Blink | Assassin Spellblade, Wizard Wand | Magic | 0 | 7 | 4 | 0 | 0 | 0 | 0 | 5 | 0 | **16** |
| Blood Frenzy | Barbarian | Neutral | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **10** |
| Blood and Sand | Gladiator | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **14** |
| Bloodletter | Barbarian | Melee | 7 | 5 | 1 | 4 | 5 | 0 | 5 | 4 | 3 | **34** |
| Boar Rush | Druid | Melee | 5 | 5 | 4 | 4 | 5 | 0 | 8 | 2 | 6 | **39** |
| Boulder Toss | Barbarian Hammer, Druid Spear, Druid Cudgel | Neutral | 7 | 1 | 6 | 2 | 6 | 0 | 4 | 4 | 6 | **36** |
| Boulder Volley | Barbarian Maul, Barbarian | Neutral | 7 | 1 | 7 | 4 | 5 | 0 | 5 | 6 | 3 | **38** |
| Bramble Burst | Druid | Magic | 6 | 4 | 0 | 8 | 6 | 0 | 5 | 4 | 6 | **39** |
| Brand of Heaven | Crusader | Holy | 6 | 3 | 5 | 6 | 5 | 0 | 3 | 4 | 3 | **35** |
| Briar Ward | Druid Spear | Magic | 1 | 4 | 1 | 7 | 5 | 0 | 2 | 0 | 3 | **23** |
| Burning Charge | Crusader Morning Star | Melee | 7 | 4 | 3 | 4 | 6 | 0 | 7 | 3 | 3 | **37** |
| Burning Lattice | Scholar Scroll, Scholar | Holy | 8 | 5 | 0 | 7 | 4 | 0 | 4 | 3 | 6 | **37** |
| Butcher's Dance | Gladiator | Melee | 7 | 5 | 4 | 5 | 3 | 0 | 3 | 4 | 3 | **34** |
| Caltrop Scatter | Ranger | Ranged | 2 | 7 | 0 | 6 | 3 | 0 | 4 | 1 | 0 | **23** |
| Celestial Judgment | Cleric Sceptre, Cleric | Holy | 8 | 1 | 5 | 8 | 8 | 0 | 5 | 4 | 6 | **45** |
| Censer Comet | Crusader Flail, Crusader | Melee | 7 | 3 | 6 | 4 | 5 | 0 | 4 | 3 | 6 | **38** |
| Censer Storm | Crusader Morning Star | Melee | 7 | 3 | 0 | 7 | 4 | 0 | 1 | 3 | 3 | **28** |
| Chain Sash Lash | Monk | Ranged | 2 | 7 | 4 | 1 | 2 | 0 | 2 | 4 | 0 | **22** |
| Chains of Penance | Cleric Sceptre, Cleric Lash | Holy | 5 | 3 | 7 | 2 | 7 | 0 | 7 | 4 | 3 | **38** |
| Chakram Ring | Ranger | Ranged | 7 | 6 | 0 | 7 | 6 | 0 | 5 | 5 | 3 | **39** |
| Champion's Gambit | Gladiator | Melee | 6 | 5 | 5 | 6 | 7 | 0 | 6 | 3 | 3 | **41** |
| Chastise | Crusader | Melee | 7 | 5 | 2 | 4 | 5 | 0 | 6 | 4 | 3 | **36** |
| Chilling Footnote | Scholar Scroll, Scholar | Magic | 2 | 5 | 5 | 2 | 3 | 0 | 2 | 6 | 0 | **25** |
| Circle of Warding | Scholar Codex | Holy | 10 | 4 | 0 | 6 | 5 | 2 | 1 | 2 | 3 | **33** |
| Clothesline | Barbarian Maul, Barbarian | Melee | 4 | 5 | 2 | 5 | 5 | 0 | 5 | 6 | 0 | **32** |
| Comet | Wizard | Magic | 10 | 1 | 7 | 5 | 6 | 0 | 6 | 3 | 6 | **44** |
| Consecrated Ground | Cleric Lash | Holy | 5 | 4 | 1 | 6 | 3 | 3 | 0 | 4 | 0 | **26** |
| Counter Shot | Ranger Knives | Ranged | 6 | 4 | 2 | 2 | 6 | 0 | 7 | 1 | 6 | **34** |
| Crane's Hook | Monk | Ranged | 3 | 6 | 2 | 3 | 4 | 0 | 6 | 0 | 3 | **27** |
| Crawling Script | Scholar | Holy | 2 | 5 | 5 | 2 | 4 | 0 | 2 | 4 | 0 | **24** |
| Creeping Sigil | Scholar Codex | Magic | 8 | 5 | 7 | 3 | 4 | 0 | 2 | 0 | 3 | **32** |
| Crimson Gash | Gladiator Halberd | Melee | 6 | 6 | 1 | 4 | 3 | 0 | 1 | 4 | 3 | **28** |
| Crimson Kris | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 8 | 6 | 1 | 3 | 5 | 0 | 5 | 4 | 0 | **32** |
| Crippling Quarrel | Ranger Bow, Ranger | Ranged | 3 | 5 | 7 | 2 | 4 | 0 | 2 | 6 | 3 | **32** |
| Crowd's Roar | Gladiator Halberd | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **9** |
| Crucible Smash | Crusader Flail, Crusader | Melee | 7 | 2 | 0 | 8 | 7 | 0 | 3 | 4 | 6 | **37** |
| Cyclone Slash | Barbarian Hammer, Gladiator Halberd | Melee | 3 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 6 | **32** |
| Dawn Vigil | Cleric | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **13** |
| Dawnbreaker Beam | Cleric | Holy | 6 | 2 | 8 | 4 | 4 | 0 | 5 | 4 | 3 | **36** |
| Death Spiral | Gladiator Axe, Gladiator | Melee | 5 | 4 | 3 | 7 | 4 | 0 | 3 | 7 | 3 | **36** |
| Decapitator | Gladiator Axe, Gladiator | Melee | 8 | 1 | 3 | 6 | 7 | 0 | 7 | 4 | 6 | **42** |
| Delayed Verdict | Scholar | Holy | 8 | 1 | 3 | 6 | 7 | 0 | 6 | 3 | 3 | **37** |
| Disengage | Ranger Knives | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **33** |
| Dust Devil | Gladiator | Neutral | 3 | 6 | 1 | 7 | 3 | 0 | 4 | 6 | 3 | **33** |
| Eagle Eye | Ranger Knives | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Earthquake | Barbarian Maul, Barbarian Hammer, Druid Spear | Melee | 5 | 2 | 0 | 8 | 7 | 0 | 4 | 4 | 3 | **33** |
| Eclipse Step | Assassin | Magic | 5 | 5 | 6 | 5 | 7 | 0 | 8 | 3 | 3 | **42** |
| Ember Toss | Crusader Flail, Crusader | Holy | 5 | 6 | 6 | 2 | 3 | 0 | 2 | 3 | 0 | **27** |
| Entangling Roots | Druid Spear, Druid Cudgel | Magic | 1 | 5 | 5 | 3 | 7 | 0 | 1 | 5 | 3 | **30** |
| Falling Star | Crusader Flail, Crusader Morning Star | Melee | 6 | 1 | 3 | 7 | 7 | 0 | 4 | 3 | 6 | **37** |
| Fault Line | Barbarian Maul, Barbarian | Melee | 4 | 3 | 6 | 3 | 5 | 0 | 4 | 6 | 3 | **34** |
| Felled Oak | Druid Cudgel, Druid | Melee | 9 | 1 | 3 | 5 | 7 | 0 | 7 | 4 | 6 | **42** |
| Feral Pounce | Druid Spear | Melee | 1 | 7 | 3 | 4 | 5 | 0 | 2 | 5 | 3 | **30** |
| Fetters of Heaven | Cleric | Holy | 5 | 3 | 8 | 2 | 5 | 0 | 7 | 4 | 3 | **37** |
| Final Rites | Cleric | Holy | 8 | 1 | 1 | 5 | 8 | 0 | 7 | 3 | 6 | **39** |
| Fireball | prototype | Magic | 2 | 6 | 9 | 1 | 2 | 0 | 2 | 0 | 0 | **22** |
| Flail Snap | Crusader Flail, Crusader | Melee | 5 | 6 | 3 | 2 | 4 | 0 | 3 | 4 | 0 | **27** |
| Flying Knee | prototype | Neutral | 3 | 6 | 2 | 2 | 6 | 0 | 3 | 6 | 6 | **34** |
| Force Palm | prototype | Neutral | 3 | 6 | 3 | 3 | 4 | 0 | 7 | 6 | 3 | **35** |
| Force Wave | Wizard | Magic | 2 | 5 | 6 | 2 | 4 | 0 | 7 | 1 | 0 | **27** |
| Frost Crescent | Assassin Spellblade | Magic | 5 | 4 | 7 | 3 | 6 | 0 | 1 | 6 | 3 | **35** |
| Frost Nova | Wizard | Magic | 3 | 4 | 0 | 7 | 4 | 0 | 3 | 7 | 3 | **31** |
| Frost Ray | Wizard Staff, Wizard | Magic | 7 | 2 | 8 | 3 | 5 | 0 | 3 | 6 | 6 | **40** |
| Frost Snare | Wizard | Magic | 2 | 4 | 5 | 5 | 4 | 0 | 0 | 4 | 0 | **24** |
| Frostbite Fan | Assassin | Ranged | 6 | 6 | 5 | 4 | 3 | 0 | 4 | 4 | 0 | **32** |
| Frostbitten Page | Scholar | Magic | 5 | 4 | 6 | 3 | 4 | 0 | 3 | 7 | 3 | **35** |
| Gale of Pages | Scholar | Magic | 5 | 3 | 6 | 4 | 6 | 0 | 8 | 0 | 3 | **35** |
| Giant's Hurl | Barbarian | Melee | 7 | 2 | 9 | 3 | 6 | 0 | 4 | 4 | 6 | **41** |
| Glacial Assassination | Assassin Kris, Assassin | Magic | 7 | 4 | 5 | 8 | 6 | 0 | 7 | 5 | 3 | **45** |
| Glacial Gust | Assassin | Magic | 3 | 6 | 1 | 5 | 3 | 0 | 9 | 0 | 0 | **27** |
| Glyph Bolt | Scholar Codex, Scholar Scroll | Magic | 8 | 6 | 8 | 1 | 4 | 0 | 1 | 3 | 0 | **31** |
| Godfall | Barbarian | Melee | 9 | 2 | 6 | 10 | 8 | 0 | 9 | 0 | 6 | **50** |
| Grand Treatise | Scholar | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **11** |
| Grapple Toss | Barbarian | Neutral | 5 | 5 | 1 | 4 | 7 | 0 | 8 | 0 | 3 | **33** |
| Grasping Vine | Druid Cudgel, Druid | Magic | 2 | 5 | 6 | 2 | 6 | 0 | 7 | 4 | 3 | **35** |
| Gravity Orb | Wizard Staff, Wizard | Magic | 6 | 4 | 6 | 5 | 5 | 0 | 4 | 4 | 0 | **34** |
| Great Monastery Bell | Monk Wraps, Monk | Holy | 8 | 1 | 0 | 9 | 6 | 0 | 5 | 4 | 6 | **39** |
| Ground Slam | Barbarian Hammer, Crusader Morning Star, Druid Spear | Melee | 7 | 3 | 2 | 5 | 5 | 0 | 7 | 0 | 6 | **35** |
| Hailstorm | Wizard | Magic | 6 | 2 | 6 | 7 | 3 | 1 | 2 | 6 | 3 | **36** |
| Hallowed Embers | Crusader Flail, Crusader Morning Star | Holy | 6 | 5 | 2 | 5 | 3 | 2 | 0 | 3 | 0 | **26** |
| Hallowed Inferno | Crusader Flail, Crusader | Holy | 9 | 1 | 4 | 8 | 7 | 0 | 6 | 4 | 6 | **45** |
| Halo Chakram | Monk Wraps, Monk | Holy | 8 | 4 | 7 | 3 | 4 | 0 | 4 | 4 | 3 | **37** |
| Halo Toss | Cleric | Holy | 3 | 5 | 6 | 2 | 3 | 0 | 4 | 4 | 0 | **27** |
| Hamstring Cut | Gladiator Axe, Gladiator | Melee | 2 | 7 | 1 | 3 | 4 | 0 | 2 | 6 | 0 | **25** |
| Hamstring Shot | Ranger | Ranged | 3 | 6 | 5 | 2 | 3 | 0 | 2 | 4 | 0 | **25** |
| Harvest Moon | Monk Wraps, Monk | Ranged | 4 | 4 | 0 | 7 | 4 | 0 | 4 | 6 | 3 | **32** |
| Hatchet Fan | Gladiator Axe, Gladiator | Ranged | 5 | 4 | 6 | 5 | 4 | 0 | 3 | 6 | 3 | **36** |
| Headbutt | prototype | Neutral | 4 | 6 | 1 | 2 | 7 | 0 | 3 | 6 | 6 | **35** |
| Headsman's Cleave | Gladiator Halberd | Melee | 2 | 1 | 3 | 4 | 7 | 0 | 7 | 0 | 6 | **30** |
| Heal | Cleric Lash, Crusader Morning Star, Monk Scythe, Scholar Codex | Holy | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **10** |
| Heart of the Wild | Druid | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Heartseeker | Ranger Knives | Ranged | 2 | 1 | 10 | 1 | 7 | 0 | 4 | 0 | 6 | **31** |
| Heaven's Tether | Monk Wraps, Monk | Holy | 5 | 3 | 8 | 2 | 5 | 0 | 8 | 4 | 3 | **38** |
| Heavenfall | Cleric | Holy | 6 | 0 | 5 | 6 | 7 | 0 | 3 | 4 | 6 | **37** |
| Heavenspear | Crusader Flail, Crusader | Holy | 8 | 2 | 9 | 3 | 6 | 0 | 5 | 3 | 6 | **42** |
| Hoarfrost Sigil | Assassin Spellblade | Magic | 1 | 3 | 2 | 3 | 7 | 2 | 1 | 7 | 3 | **29** |
| Hoarfrost Spire | Assassin | Magic | 6 | 4 | 6 | 7 | 7 | 0 | 3 | 4 | 3 | **40** |
| Holy Pillar | Cleric Sceptre, Cleric Lash, Crusader Morning Star, Monk Scythe, Scholar Codex | Holy | 3 | 3 | 2 | 4 | 7 | 0 | 1 | 4 | 3 | **27** |
| Hook and Haul | Barbarian Maul, Barbarian | Melee | 5 | 5 | 3 | 3 | 7 | 0 | 7 | 4 | 3 | **37** |
| Hunter's Focus | Ranger | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 3 | 0 | **12** |
| Hunter's Reprisal | Ranger | Ranged | 8 | 5 | 1 | 3 | 7 | 0 | 9 | 5 | 3 | **41** |
| Hurled Hatchet | Gladiator Halberd | Ranged | 6 | 7 | 8 | 1 | 4 | 0 | 4 | 0 | 3 | **33** |
| Hurricane Kick | prototype | Neutral | 4 | 7 | 2 | 5 | 2 | 0 | 2 | 6 | 3 | **31** |
| Impaling Shot | Ranger Bow, Ranger | Ranged | 6 | 3 | 9 | 4 | 6 | 0 | 2 | 6 | 6 | **42** |
| Inferno | Wizard Staff, Wizard | Magic | 8 | 3 | 0 | 8 | 5 | 0 | 4 | 4 | 6 | **38** |
| Inkblot Retreat | Scholar | Neutral | 2 | 7 | 0 | 4 | 4 | 0 | 5 | 5 | 0 | **27** |
| Inner Sun | Monk | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **10** |
| Inscribed Ward | Scholar Codex, Scholar Scroll | Holy | 4 | 3 | 0 | 6 | 5 | 0 | 7 | 6 | 3 | **34** |
| Iron Skin | Barbarian Hammer | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Ki Wave | prototype | Neutral | 2 | 6 | 6 | 2 | 3 | 0 | 3 | 6 | 0 | **28** |
| Killshot | Ranger | Ranged | 8 | 6 | 7 | 2 | 9 | 0 | 9 | 1 | 3 | **45** |
| Kindle the Blade | Crusader | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 3 | 0 | **11** |
| Knife Ring | Ranger Bow, Ranger | Ranged | 7 | 6 | 0 | 7 | 5 | 0 | 3 | 4 | 6 | **38** |
| Knifepoint Rush | Assassin | Ranged | 4 | 7 | 3 | 3 | 4 | 0 | 4 | 2 | 0 | **27** |
| Lance of Dawn | Cleric Sceptre, Cleric | Holy | 3 | 5 | 8 | 1 | 4 | 0 | 2 | 4 | 0 | **27** |
| Lance of Scripture | Scholar Scroll, Scholar | Holy | 8 | 2 | 8 | 4 | 6 | 0 | 5 | 3 | 6 | **42** |
| Leafstorm | Druid | Magic | 4 | 5 | 6 | 5 | 5 | 0 | 7 | 1 | 3 | **36** |
| Leap Slam | Barbarian Maul, Barbarian Hammer | Melee | 6 | 3 | 3 | 6 | 6 | 0 | 4 | 6 | 6 | **40** |
| Leaping Kunai | Ranger | Ranged | 4 | 6 | 6 | 2 | 5 | 0 | 8 | 1 | 3 | **35** |
| Leg Sweep | prototype | Neutral | 2 | 6 | 1 | 6 | 5 | 0 | 2 | 4 | 3 | **29** |
| Lightning Dash | Monk Scythe | Neutral | 4 | 9 | 3 | 4 | 6 | 0 | 1 | 5 | 3 | **35** |
| Lotus Breath | Monk | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |
| Lotus Reaping | Monk | Ranged | 6 | 5 | 3 | 5 | 3 | 0 | 1 | 6 | 6 | **35** |
| Low Sweep | Barbarian Maul, Barbarian | Melee | 3 | 4 | 0 | 7 | 4 | 0 | 4 | 6 | 3 | **31** |
| Lumen Shard | Cleric Sceptre, Cleric Lash | Holy | 3 | 6 | 8 | 1 | 3 | 0 | 4 | 4 | 0 | **29** |
| Lunge | Gladiator Axe, Gladiator Halberd | Melee | 5 | 7 | 3 | 2 | 4 | 0 | 1 | 6 | 3 | **31** |
| Magic Missile | Assassin Spellblade, Assassin Kris, Assassin Twin Kris, Scholar Codex, Wizard Wand | Magic | 3 | 7 | 9 | 0 | 3 | 0 | 1 | 5 | 0 | **28** |
| Magnum Opus | Scholar Scroll, Scholar | Magic | 9 | 1 | 5 | 8 | 7 | 0 | 7 | 4 | 3 | **44** |
| Mana Surge | Wizard Wand | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Mana Ward | Wizard | Magic | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **13** |
| Martyr's Resolve | Crusader | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **11** |
| Martyr's Vow | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |
| Meteor Hammer | Barbarian Maul, Barbarian | Melee | 7 | 1 | 5 | 7 | 6 | 0 | 5 | 6 | 3 | **40** |
| Miracle of Mending | Cleric Lash | Holy | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **8** |
| Nightblade Dance | Assassin | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **12** |
| Nightfrost Burst | Assassin | Magic | 2 | 7 | 0 | 6 | 3 | 0 | 5 | 1 | 0 | **24** |
| Oaken Swat | Druid | Melee | 4 | 7 | 1 | 5 | 4 | 0 | 7 | 2 | 0 | **30** |
| Oblivion Ray | Wizard Staff, Wizard | Magic | 10 | 0 | 9 | 6 | 7 | 0 | 7 | 4 | 6 | **49** |
| Palimpsest | Scholar | Holy | 4 | 4 | 0 | 7 | 5 | 0 | 5 | 6 | 3 | **34** |
| Penance Hook | Crusader Flail, Crusader | Melee | 5 | 4 | 6 | 2 | 6 | 0 | 9 | 4 | 3 | **39** |
| Phantom Backstab | Assassin | Ranged | 8 | 7 | 5 | 3 | 6 | 0 | 6 | 2 | 0 | **37** |
| Pilgrim's Rush | Cleric Sceptre, Cleric | Holy | 4 | 6 | 5 | 5 | 5 | 0 | 6 | 4 | 0 | **35** |
| Pillar of Judgment | Cleric Lash | Holy | 4 | 1 | 3 | 5 | 7 | 0 | 2 | 0 | 6 | **28** |
| Pinning Shot | Gladiator Axe, Gladiator Halberd, Monk Wraps, Monk Scythe, Ranger Knives | Ranged | 3 | 2 | 10 | 1 | 8 | 0 | 1 | 5 | 6 | **36** |
| Pinning Volley | Ranger Bow, Ranger | Ranged | 5 | 4 | 5 | 7 | 5 | 0 | 1 | 5 | 6 | **38** |
| Pit Javelin | Gladiator | Ranged | 6 | 5 | 8 | 2 | 4 | 0 | 3 | 4 | 3 | **35** |
| Point-Blank Shot | Ranger Bow, Ranger | Ranged | 6 | 5 | 1 | 2 | 6 | 0 | 6 | 6 | 3 | **35** |
| Primeval Thicket | Druid Cudgel, Druid | Magic | 8 | 4 | 0 | 9 | 6 | 0 | 5 | 6 | 6 | **44** |
| Purging Rush | Crusader Flail, Crusader | Melee | 7 | 5 | 5 | 5 | 4 | 0 | 2 | 4 | 3 | **35** |
| Quickcast | Wizard | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Quickdraw | Ranger | Ranged | 3 | 9 | 3 | 1 | 2 | 0 | 3 | 2 | 3 | **26** |
| Radiant Crown | Cleric | Holy | 6 | 4 | 0 | 8 | 7 | 0 | 5 | 4 | 3 | **37** |
| Radiant Volley | Cleric | Holy | 6 | 4 | 7 | 2 | 3 | 0 | 4 | 3 | 3 | **32** |
| Rampage | Barbarian Maul, Barbarian | Melee | 6 | 5 | 3 | 5 | 3 | 0 | 1 | 6 | 6 | **35** |
| Reaping Gale | Monk Scythe | Ranged | 5 | 4 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **30** |
| Reaping Hook | Gladiator Axe, Gladiator Halberd | Melee | 6 | 4 | 2 | 2 | 7 | 0 | 4 | 4 | 3 | **32** |
| Rebuking Palm | Cleric Sceptre, Cleric | Neutral | 2 | 6 | 0 | 4 | 3 | 0 | 8 | 6 | 0 | **29** |
| Relic Hurl | Cleric Sceptre, Cleric | Neutral | 6 | 3 | 7 | 3 | 6 | 0 | 6 | 4 | 3 | **38** |
| Rending Crescent | Gladiator Axe, Gladiator | Ranged | 7 | 4 | 7 | 6 | 5 | 0 | 4 | 4 | 6 | **43** |
| Repulse | Wizard Wand | Magic | 4 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 3 | **30** |
| Repulsor Pulse | Wizard | Magic | 3 | 5 | 1 | 5 | 3 | 0 | 9 | 0 | 0 | **26** |
| Retiarius Net | Gladiator | Ranged | 1 | 6 | 6 | 5 | 6 | 0 | 5 | 4 | 3 | **36** |
| Retreating Shot | Assassin Spellblade, Monk Scythe, Ranger Knives | Ranged | 3 | 7 | 9 | 0 | 4 | 0 | 3 | 0 | 0 | **26** |
| Rime Knife | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Ranged | 1 | 8 | 7 | 1 | 2 | 0 | 1 | 6 | 0 | **26** |
| Rime Shard | Wizard Staff, Wizard | Magic | 7 | 5 | 7 | 3 | 5 | 0 | 2 | 4 | 3 | **36** |
| Rimeblade Flurry | Assassin Twin Kris, Assassin | Ranged | 8 | 6 | 3 | 5 | 5 | 0 | 1 | 5 | 6 | **39** |
| Rimeshard Storm | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 8 | 3 | 6 | 4 | 4 | 0 | 3 | 4 | 3 | **35** |
| Rock Throw | Barbarian | Neutral | 3 | 6 | 6 | 1 | 3 | 0 | 3 | 0 | 0 | **22** |
| Sacred Rebuke | Cleric Lash | Holy | 3 | 1 | 0 | 7 | 7 | 0 | 7 | 3 | 3 | **31** |
| Sacred Rune | Scholar Codex, Scholar Scroll | Holy | 4 | 4 | 2 | 4 | 7 | 4 | 5 | 4 | 3 | **37** |
| Saffron Ember | Monk Wraps, Monk | Holy | 6 | 6 | 6 | 2 | 3 | 0 | 3 | 3 | 0 | **29** |
| Sand Toss | Gladiator | Neutral | 1 | 8 | 2 | 3 | 3 | 0 | 2 | 6 | 0 | **25** |
| Sap Mend | Druid | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |
| Scourging Lash | Cleric | Holy | 5 | 7 | 2 | 3 | 3 | 0 | 3 | 3 | 0 | **26** |
| Scythe Vault | Monk | Ranged | 4 | 5 | 5 | 5 | 5 | 0 | 5 | 2 | 3 | **34** |
| Sealing Word | Scholar | Holy | 3 | 5 | 1 | 4 | 5 | 0 | 3 | 4 | 3 | **28** |
| Searing Brand | Crusader | Holy | 6 | 8 | 1 | 4 | 3 | 0 | 2 | 3 | 0 | **27** |
| Searing Psalter | Scholar Scroll, Scholar | Holy | 6 | 4 | 5 | 2 | 5 | 0 | 3 | 4 | 3 | **32** |
| Second Wind | prototype | Neutral | 1 | 6 | 0 | 6 | 2 | 0 | 4 | 7 | 0 | **26** |
| Severing Moon | Monk | Ranged | 8 | 2 | 9 | 6 | 6 | 0 | 6 | 6 | 6 | **49** |
| Shadewalk | Assassin | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 3 | 0 | **12** |
| Shadow Hook | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 2 | 5 | 4 | 3 | 6 | 0 | 7 | 4 | 3 | **34** |
| Shadow Step | Assassin Spellblade | Magic | 1 | 7 | 4 | 4 | 4 | 0 | 2 | 5 | 3 | **30** |
| Shatter | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Magic | 5 | 3 | 0 | 7 | 6 | 0 | 7 | 4 | 6 | **38** |
| Shatterpoint | Assassin | Magic | 4 | 3 | 0 | 8 | 5 | 0 | 6 | 7 | 3 | **36** |
| Shoulder Charge | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 3 | 6 | 3 | 4 | 5 | 0 | 7 | 2 | 3 | **33** |
| Showboat | Gladiator | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **11** |
| Sidestep Slash | Gladiator | Melee | 2 | 8 | 3 | 3 | 3 | 0 | 2 | 2 | 0 | **23** |
| Skirmish Throw | Ranger Bow, Ranger Knives | Ranged | 3 | 7 | 4 | 2 | 5 | 0 | 4 | 6 | 3 | **34** |
| Skull Splitter | Barbarian Hammer | Melee | 9 | 2 | 4 | 3 | 6 | 0 | 3 | 4 | 6 | **37** |
| Skyreaver Leap | Monk | Ranged | 6 | 1 | 5 | 7 | 6 | 0 | 7 | 6 | 3 | **41** |
| Smiting Shove | Crusader | Melee | 2 | 6 | 1 | 5 | 3 | 0 | 9 | 0 | 3 | **29** |
| Snap Shot | Ranger Bow, Ranger Knives | Ranged | 5 | 9 | 8 | 0 | 2 | 0 | 1 | 5 | 0 | **30** |
| Snare Line | Ranger Bow, Ranger | Ranged | 7 | 7 | 3 | 2 | 5 | 0 | 5 | 4 | 0 | **33** |
| Snaring Tendril | Druid Cudgel, Druid | Magic | 1 | 5 | 5 | 2 | 3 | 0 | 1 | 4 | 0 | **21** |
| Somersault Kick | prototype | Neutral | 3 | 5 | 0 | 3 | 5 | 0 | 5 | 6 | 3 | **30** |
| Spark | Assassin Spellblade, Scholar Codex, Wizard Staff, Wizard Wand | Magic | 2 | 7 | 7 | 0 | 2 | 0 | 1 | 6 | 0 | **25** |
| Spectacle of Blades | Gladiator | Melee | 9 | 4 | 3 | 7 | 7 | 0 | 7 | 5 | 6 | **48** |
| Spinning Hurl | Barbarian Maul, Barbarian | Melee | 6 | 4 | 7 | 3 | 4 | 0 | 3 | 4 | 3 | **34** |
| Stag Charge | Druid | Melee | 4 | 5 | 5 | 5 | 3 | 0 | 4 | 4 | 3 | **33** |
| Static Shock | Wizard | Magic | 4 | 6 | 5 | 3 | 5 | 0 | 2 | 4 | 0 | **29** |
| Stillness Rune | Scholar | Holy | 6 | 3 | 0 | 8 | 6 | 0 | 4 | 5 | 3 | **35** |
| Stomp | Barbarian Hammer, Crusader Morning Star, Druid Spear, Gladiator Halberd | Neutral | 3 | 6 | 0 | 6 | 5 | 0 | 2 | 2 | 3 | **27** |
| Storm Lotus | Monk | Holy | 7 | 4 | 3 | 5 | 4 | 0 | 3 | 6 | 3 | **35** |
| Storm of Knives | Ranger | Ranged | 6 | 5 | 0 | 8 | 5 | 0 | 4 | 6 | 6 | **40** |
| Studied Focus | Scholar | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | **11** |
| Sunrise Wheel | Monk | Holy | 8 | 2 | 0 | 8 | 5 | 0 | 7 | 3 | 3 | **36** |
| Temple Bell | Monk | Holy | 5 | 5 | 0 | 6 | 3 | 0 | 6 | 1 | 0 | **26** |
| Tether Bolt | Ranger | Ranged | 3 | 4 | 7 | 3 | 7 | 0 | 9 | 4 | 3 | **40** |
| Thick Hide | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | **12** |
| Thorn Lash | Druid Spear | Magic | 1 | 7 | 4 | 2 | 4 | 0 | 4 | 0 | 0 | **22** |
| Thornshot | Druid Cudgel, Druid | Magic | 4 | 7 | 7 | 1 | 3 | 0 | 3 | 4 | 0 | **29** |
| Thornspire | Druid | Magic | 5 | 4 | 5 | 6 | 5 | 0 | 4 | 4 | 3 | **36** |
| Thunder Clap | prototype | Neutral | 2 | 6 | 1 | 6 | 4 | 0 | 5 | 6 | 3 | **33** |
| Thunderbolt | Wizard | Magic | 8 | 1 | 6 | 4 | 6 | 0 | 4 | 4 | 3 | **36** |
| Thunderclap Palm | Monk Wraps, Monk Scythe | Holy | 8 | 4 | 0 | 6 | 6 | 0 | 7 | 4 | 3 | **38** |
| Thunderstorm | Wizard Staff, Wizard | Magic | 9 | 2 | 0 | 8 | 5 | 0 | 3 | 5 | 6 | **38** |
| Tiger Knuckle | prototype | Neutral | 3 | 7 | 1 | 2 | 4 | 0 | 5 | 6 | 3 | **31** |
| Tolling Bell | Crusader | Holy | 6 | 4 | 0 | 8 | 6 | 0 | 7 | 3 | 3 | **37** |
| Trample | Barbarian | Melee | 2 | 5 | 4 | 5 | 4 | 0 | 4 | 6 | 3 | **33** |
| Tumbling Throw | Ranger Bow, Ranger | Ranged | 6 | 6 | 5 | 4 | 5 | 0 | 2 | 5 | 0 | **33** |
| Twin Moon Reap | Monk Wraps, Monk | Ranged | 6 | 5 | 7 | 3 | 5 | 0 | 5 | 4 | 3 | **38** |
| Typhoon Reaper | Monk Wraps, Monk | Ranged | 7 | 4 | 8 | 6 | 4 | 0 | 2 | 4 | 6 | **41** |
| Unbreakable | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **13** |
| Unbroken Vow | Crusader | Holy | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **14** |
| Ursine Maul | Druid Cudgel, Druid | Melee | 7 | 6 | 1 | 5 | 6 | 0 | 5 | 5 | 3 | **38** |
| Vaulting Shot | Ranger Knives | Ranged | 3 | 7 | 3 | 4 | 6 | 0 | 1 | 2 | 3 | **29** |
| Venom Barb | Druid | Melee | 6 | 6 | 1 | 2 | 3 | 0 | 2 | 5 | 0 | **25** |
| Verdant Bloom | Druid Cudgel, Druid | Magic | 2 | 4 | 0 | 7 | 5 | 0 | 4 | 6 | 3 | **31** |
| Viper Knife | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 6 | 7 | 5 | 1 | 2 | 0 | 1 | 5 | 0 | **27** |
| Votive Flames | Cleric | Holy | 6 | 4 | 2 | 5 | 5 | 0 | 3 | 3 | 3 | **31** |
| Wall of Fire | Wizard Staff, Wizard | Magic | 7 | 4 | 5 | 6 | 3 | 1 | 3 | 3 | 3 | **35** |
| War Cry | Barbarian Hammer, Crusader Morning Star | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **9** |
| Warding Word | Scholar | Holy | 1 | 6 | 0 | 6 | 3 | 0 | 6 | 1 | 0 | **23** |
| Wasp Swarm | Druid | Magic | 6 | 5 | 5 | 3 | 3 | 0 | 1 | 5 | 3 | **31** |
| Whirling Glaive | Gladiator Axe, Gladiator | Ranged | 7 | 2 | 9 | 4 | 5 | 0 | 3 | 5 | 6 | **41** |
| Whirling Reap | Monk Wraps, Monk Scythe | Ranged | 5 | 3 | 0 | 7 | 6 | 0 | 1 | 7 | 6 | **35** |
| Wings of Wrath | Cleric Sceptre, Cleric | Holy | 7 | 5 | 6 | 6 | 5 | 0 | 5 | 4 | 3 | **41** |
| Winter's Edge | Assassin | Magic | 5 | 2 | 7 | 5 | 5 | 0 | 5 | 6 | 3 | **38** |
| Wintry Margin | Scholar Scroll, Scholar | Magic | 5 | 4 | 0 | 8 | 5 | 0 | 7 | 6 | 3 | **38** |
| Witchfire Knife | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 8 | 6 | 6 | 2 | 4 | 0 | 4 | 3 | 3 | **36** |
| Worldbreaker | Barbarian | Melee | 8 | 0 | 0 | 8 | 7 | 0 | 8 | 6 | 6 | **43** |
| Worldroot Eruption | Druid | Magic | 7 | 2 | 7 | 5 | 7 | 0 | 2 | 5 | 6 | **41** |
| Wraith Thrust | Assassin Spellblade | Ranged | 8 | 4 | 4 | 3 | 6 | 0 | 7 | 1 | 3 | **36** |
| Wrathful Sun | Cleric Sceptre, Cleric | Holy | 6 | 1 | 0 | 8 | 5 | 0 | 7 | 3 | 6 | **36** |
| Zephyr Step | Monk Scythe | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **12** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Flame | Crusader Flail, Crusader Morning Star | Holy | 5 | 5 | 0 | 7 | 4 | 0 | 1 | 7 | **29** |
| Ambush | Ranger Bow, Ranger | Ranged | 9 | 2 | 3 | 3 | 8 | 0 | 8 | 5 | **38** |
| Arcane Barrage | Scholar Codex, Wizard Wand | Magic | 6 | 5 | 8 | 1 | 4 | 0 | 5 | 5 | **34** |
| Arcane Storm | Wizard Staff, Wizard Wand | Magic | 9 | 5 | 0 | 8 | 4 | 0 | 1 | 7 | **34** |
| Arrow Storm | Ranger Knives | Ranged | 5 | 5 | 4 | 6 | 3 | 0 | 1 | 7 | **31** |
| Avalanche | Barbarian Hammer, Druid Spear | Melee | 8 | 3 | 6 | 4 | 5 | 0 | 3 | 4 | **33** |
| Axe Storm | Gladiator Halberd | Ranged | 10 | 5 | 7 | 3 | 3 | 0 | 4 | 7 | **39** |
| Ballista Bolt | Ranger Bow, Ranger | Ranged | 6 | 3 | 9 | 4 | 6 | 0 | 2 | 5 | **35** |
| Barbed Downpour | Ranger Bow, Ranger | Ranged | 7 | 3 | 5 | 7 | 5 | 0 | 1 | 5 | **33** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **34** |
| Bear Form | Druid Spear, Druid Cudgel | Magic | 2 | 5 | 0 | 7 | 5 | 0 | 3 | 8 | **30** |
| Bell of Judgment | Cleric | Holy | 4 | 7 | 0 | 8 | 5 | 0 | 5 | 4 | **33** |
| Berserker Rush | Barbarian Hammer, Gladiator Halberd | Melee | 7 | 8 | 5 | 4 | 3 | 0 | 2 | 5 | **34** |
| Binding Litany | Scholar Codex | Holy | 7 | 7 | 1 | 5 | 5 | 0 | 8 | 4 | **37** |
| Blazing Pyre | Wizard Staff, Wizard | Magic | 8 | 2 | 5 | 6 | 5 | 1 | 4 | 4 | **35** |
| Bloodbath | Gladiator Axe, Gladiator | Melee | 7 | 6 | 4 | 6 | 5 | 0 | 3 | 5 | **36** |
| Bolt Storm | Ranger Bow, Ranger Knives | Ranged | 8 | 5 | 9 | 2 | 2 | 0 | 5 | 4 | **35** |
| Bone Crusher | Barbarian Hammer, Crusader Morning Star, Gladiator Halberd | Melee | 6 | 3 | 1 | 5 | 8 | 0 | 8 | 4 | **35** |
| Boulder Rain | Barbarian Maul, Barbarian | Neutral | 7 | 2 | 5 | 7 | 6 | 0 | 3 | 6 | **36** |
| Bramble Maelstrom | Druid Cudgel, Druid | Magic | 6 | 7 | 0 | 7 | 6 | 0 | 4 | 4 | **34** |
| Chain of Heaven | Monk Wraps, Monk | Holy | 6 | 3 | 8 | 3 | 4 | 0 | 8 | 5 | **37** |
| Chained Codex | Scholar | Holy | 5 | 4 | 6 | 3 | 5 | 0 | 8 | 5 | **36** |
| Chains of Heaven | Crusader | Holy | 6 | 3 | 8 | 2 | 7 | 0 | 6 | 5 | **37** |
| Chakram Throw | Ranger Bow, Ranger | Ranged | 5 | 5 | 6 | 6 | 5 | 0 | 3 | 6 | **36** |
| Champion's Charge | Gladiator | Melee | 7 | 5 | 6 | 5 | 8 | 0 | 7 | 1 | **39** |
| Charging Shot | Ranger | Ranged | 7 | 5 | 7 | 3 | 7 | 0 | 10 | 1 | **40** |
| Cleansing Fire | Crusader Flail, Crusader Morning Star | Holy | 8 | 4 | 8 | 5 | 2 | 0 | 4 | 4 | **35** |
| Colossus Swing | Barbarian | Melee | 7 | 3 | 0 | 9 | 7 | 0 | 9 | 1 | **36** |
| Concussion | Wizard | Magic | 5 | 4 | 0 | 8 | 7 | 0 | 9 | 1 | **34** |
| Consuming Halo | Crusader | Holy | 8 | 4 | 0 | 8 | 6 | 0 | 5 | 4 | **35** |
| Crescent Moon Execution | Monk | Ranged | 7 | 3 | 5 | 7 | 6 | 0 | 5 | 6 | **39** |
| Crescent Storm | Gladiator Axe, Gladiator | Ranged | 7 | 3 | 9 | 5 | 4 | 0 | 3 | 4 | **35** |
| Crimson Triad | Gladiator | Melee | 8 | 6 | 1 | 4 | 7 | 0 | 7 | 4 | **37** |
| Crushing Grip | Barbarian | Neutral | 7 | 5 | 1 | 5 | 7 | 0 | 8 | 6 | **39** |
| Death Lotus | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 7 | 6 | 2 | 7 | 4 | 0 | 4 | 4 | **34** |
| Deathfrost Requiem | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 5 | 3 | 0 | 8 | 6 | 0 | 5 | 7 | **34** |
| Descent of Dawn | Crusader Flail, Crusader | Melee | 6 | 4 | 6 | 8 | 6 | 0 | 3 | 4 | **37** |
| Divine Shackles | Cleric | Holy | 5 | 4 | 8 | 3 | 5 | 0 | 8 | 5 | **38** |
| Divine Verdict | Crusader Morning Star | Melee | 6 | 5 | 2 | 8 | 6 | 0 | 8 | 4 | **39** |
| Doomsday Clause | Scholar Scroll, Scholar | Magic | 7 | 1 | 4 | 7 | 6 | 0 | 5 | 5 | **35** |
| Dragon's Breath | Wizard | Magic | 9 | 4 | 2 | 7 | 7 | 0 | 8 | 4 | **41** |
| Earth Shaker | Barbarian | Melee | 6 | 4 | 5 | 9 | 8 | 0 | 5 | 1 | **38** |
| Earthsplitter | Barbarian Hammer, Crusader Morning Star, Druid Spear, Gladiator Halberd | Melee | 8 | 2 | 7 | 4 | 5 | 0 | 2 | 5 | **33** |
| Elder Treant's Grasp | Druid | Magic | 9 | 4 | 5 | 7 | 7 | 0 | 8 | 6 | **46** |
| Ember Rain | Crusader Flail, Crusader | Holy | 8 | 2 | 5 | 7 | 6 | 0 | 2 | 4 | **34** |
| Event Horizon | Wizard Staff, Wizard | Magic | 8 | 1 | 6 | 7 | 6 | 0 | 5 | 5 | **38** |
| Expulsion Clause | Scholar | Holy | 8 | 5 | 4 | 6 | 7 | 0 | 10 | 1 | **41** |
| Falling Heavens | Wizard | Magic | 10 | 2 | 6 | 8 | 7 | 1 | 7 | 4 | **45** |
| Fan of Knives | Ranger | Ranged | 8 | 5 | 3 | 7 | 7 | 0 | 7 | 4 | **41** |
| Flagellant's Fury | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 2 | 4 | 6 | 0 | 8 | 3 | **38** |
| Flash Annotation | Scholar Scroll, Scholar | Magic | 6 | 8 | 0 | 7 | 5 | 0 | 6 | 5 | **37** |
| Frost Flurry | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Ranged | 7 | 5 | 1 | 4 | 5 | 0 | 8 | 4 | **34** |
| Frozen Coffin | Assassin | Magic | 5 | 3 | 5 | 6 | 7 | 0 | 2 | 5 | **33** |
| Frozen Waltz | Assassin Spellblade | Ranged | 7 | 5 | 2 | 5 | 4 | 0 | 8 | 4 | **35** |
| Gale Arrow | Ranger Knives | Ranged | 5 | 2 | 9 | 3 | 7 | 0 | 4 | 5 | **35** |
| Gale of the Ninth Heaven | Monk Scythe | Holy | 7 | 2 | 7 | 5 | 4 | 0 | 2 | 5 | **32** |
| Gates of Dawn | Cleric | Holy | 8 | 3 | 9 | 6 | 7 | 0 | 5 | 5 | **43** |
| Ghost of the Woods | Ranger | Ranged | 7 | 6 | 6 | 4 | 4 | 0 | 2 | 5 | **34** |
| Giant Swing | prototype | Neutral | 6 | 6 | 3 | 6 | 9 | 0 | 9 | 6 | **45** |
| Gilded Manuscript | Scholar Scroll, Scholar | Holy | 8 | 5 | 0 | 8 | 5 | 0 | 3 | 6 | **35** |
| Glacial Wave | Wizard | Magic | 6 | 3 | 7 | 5 | 4 | 0 | 4 | 7 | **36** |
| Gladiator's Triumph | Gladiator | Melee | 8 | 4 | 4 | 5 | 8 | 0 | 9 | 1 | **39** |
| Hail of Knives | Assassin Spellblade | Magic | 5 | 2 | 8 | 3 | 3 | 0 | 4 | 5 | **30** |
| Halberd Maelstrom | Gladiator | Melee | 5 | 5 | 1 | 8 | 4 | 0 | 4 | 6 | **33** |
| Hatchet Hail | Gladiator Axe, Gladiator | Ranged | 5 | 3 | 6 | 7 | 5 | 0 | 2 | 6 | **34** |
| Heartwood Impaler | Druid Spear | Melee | 3 | 6 | 3 | 3 | 8 | 0 | 2 | 5 | **30** |
| Heartwood Javelin | Druid Cudgel, Druid | Melee | 8 | 3 | 9 | 3 | 7 | 0 | 3 | 5 | **38** |
| Heaven's Gong | Monk Wraps, Monk | Holy | 7 | 3 | 4 | 7 | 5 | 0 | 4 | 5 | **35** |
| Hundred Hand Slap | prototype | Neutral | 7 | 5 | 1 | 4 | 6 | 0 | 8 | 6 | **37** |
| Hundred Hands of Heaven | Monk Scythe | Ranged | 10 | 5 | 1 | 4 | 6 | 0 | 8 | 3 | **37** |
| Hunter's Requiem | Ranger | Ranged | 10 | 5 | 6 | 7 | 8 | 0 | 8 | 1 | **45** |
| Hymn of the Faithful | Cleric Lash | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | **14** |
| Impaler | Gladiator Halberd | Melee | 5 | 5 | 2 | 4 | 5 | 0 | 8 | 4 | **33** |
| Inquisitor's Grasp | Crusader | Holy | 7 | 4 | 7 | 6 | 8 | 0 | 8 | 1 | **41** |
| Iron Body | prototype | Neutral | 3 | 6 | 0 | 7 | 5 | 0 | 7 | 8 | **36** |
| Iron Penance | Crusader | Melee | 7 | 5 | 2 | 5 | 7 | 0 | 4 | 4 | **34** |
| Landslide | Barbarian Maul, Barbarian | Melee | 6 | 3 | 8 | 5 | 5 | 0 | 2 | 6 | **35** |
| Laying of Hands | Cleric Sceptre, Cleric | Neutral | 6 | 5 | 1 | 4 | 7 | 0 | 7 | 7 | **37** |
| Lightfall | Cleric Sceptre, Cleric | Holy | 8 | 2 | 6 | 7 | 5 | 0 | 3 | 4 | **35** |
| Lightning Legs | prototype | Neutral | 7 | 5 | 1 | 5 | 5 | 0 | 8 | 6 | **37** |
| Lightning Lotus | Monk | Holy | 7 | 4 | 0 | 8 | 5 | 0 | 3 | 7 | **34** |
| Lion's Roar | prototype | Neutral | 6 | 3 | 6 | 6 | 4 | 0 | 4 | 6 | **35** |
| Mantra of the Thunder King | Monk Scythe | Holy | 4 | 2 | 3 | 6 | 8 | 0 | 3 | 7 | **33** |
| Meteor | Scholar Codex, Scholar Scroll, Wizard Staff, Wizard Wand | Magic | 6 | 2 | 4 | 6 | 8 | 0 | 5 | 7 | **38** |
| Meteor Drop Kick | prototype | Neutral | 7 | 4 | 6 | 3 | 6 | 0 | 9 | 6 | **41** |
| Mirage Pilgrim | Monk | Neutral | 6 | 6 | 6 | 5 | 5 | 0 | 5 | 5 | **38** |
| Mirror Step | Assassin Spellblade, Wizard Wand | Magic | 5 | 3 | 4 | 7 | 8 | 0 | 3 | 4 | **34** |
| Monsoon Scythe | Monk | Ranged | 6 | 5 | 3 | 8 | 4 | 0 | 1 | 6 | **33** |
| Moon Reaper's Pursuit | Monk | Ranged | 8 | 4 | 6 | 5 | 7 | 0 | 9 | 4 | **43** |
| Moonwell Renewal | Druid Cudgel, Druid | Magic | 2 | 6 | 0 | 8 | 5 | 0 | 8 | 8 | **37** |
| Mountain Breaker | Barbarian Maul, Barbarian Hammer | Melee | 7 | 1 | 3 | 7 | 7 | 0 | 5 | 8 | **38** |
| Night Ambush | Assassin | Ranged | 9 | 6 | 6 | 4 | 7 | 0 | 5 | 1 | **38** |
| Nightshade Volley | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 7 | 5 | 7 | 3 | 4 | 0 | 3 | 6 | **35** |
| Oath of Radiance | Cleric Sceptre, Cleric | Holy | 3 | 4 | 0 | 7 | 5 | 0 | 6 | 6 | **31** |
| Omniscient Index | Scholar | Magic | 8 | 5 | 0 | 10 | 6 | 0 | 5 | 7 | **41** |
| Opening Shot | Ranger | Ranged | 6 | 7 | 5 | 2 | 7 | 0 | 5 | 5 | **37** |
| Phoenix Oath | Crusader | Holy | 6 | 5 | 0 | 7 | 5 | 0 | 8 | 7 | **38** |
| Polar Vortex | Wizard | Magic | 7 | 3 | 0 | 9 | 4 | 0 | 6 | 7 | **36** |
| Prayer Wheel | Monk Wraps, Monk | Holy | 8 | 5 | 0 | 7 | 4 | 0 | 2 | 7 | **33** |
| Pressure Points | prototype | Neutral | 7 | 5 | 1 | 3 | 7 | 0 | 2 | 4 | **29** |
| Prismatic Ray | Wizard Wand | Magic | 10 | 2 | 9 | 3 | 5 | 0 | 1 | 4 | **34** |
| Purifying Ray | Crusader Flail, Crusader | Holy | 8 | 2 | 9 | 4 | 6 | 0 | 2 | 4 | **35** |
| Quill Barrage | Scholar | Neutral | 6 | 7 | 7 | 3 | 4 | 0 | 3 | 4 | **34** |
| Rain of Daggers | Assassin Kris, Assassin Twin Kris, Assassin | Ranged | 7 | 3 | 5 | 7 | 5 | 1 | 2 | 6 | **36** |
| Ray of Absolution | Cleric Lash | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 5 | **35** |
| Reaper's Tempest | Monk Wraps, Monk Scythe | Ranged | 9 | 8 | 3 | 5 | 7 | 0 | 1 | 4 | **37** |
| Retiarius Snare | Gladiator Axe, Gladiator | Ranged | 3 | 4 | 6 | 6 | 5 | 0 | 5 | 4 | **33** |
| Rift Strike | Wizard Staff, Wizard | Magic | 7 | 5 | 4 | 7 | 6 | 0 | 8 | 4 | **41** |
| Rime Lance | Assassin | Magic | 6 | 3 | 8 | 4 | 6 | 0 | 8 | 2 | **37** |
| Rimebound Thesis | Scholar | Magic | 6 | 6 | 6 | 5 | 4 | 0 | 4 | 7 | **38** |
| Roar of the Colosseum | Gladiator | Neutral | 2 | 4 | 0 | 8 | 5 | 0 | 9 | 8 | **36** |
| Rootbind Grasp | Druid | Magic | 5 | 5 | 5 | 6 | 7 | 0 | 8 | 4 | **40** |
| Sacrament of Flame | Cleric Sceptre, Cleric | Holy | 7 | 3 | 0 | 8 | 5 | 0 | 5 | 6 | **34** |
| Sanctuary | Cleric Lash | Holy | 2 | 3 | 0 | 8 | 8 | 0 | 5 | 5 | **31** |
| Scholar's Rebuke | Scholar Scroll, Scholar | Holy | 6 | 7 | 0 | 7 | 5 | 0 | 7 | 4 | **36** |
| Scripture | Scholar Codex | Holy | 9 | 3 | 0 | 7 | 5 | 0 | 1 | 8 | **33** |
| Seraph's Descent | Cleric Lash | Holy | 6 | 2 | 3 | 7 | 8 | 0 | 4 | 4 | **34** |
| Seraph's Wrath | Crusader | Holy | 9 | 2 | 9 | 7 | 8 | 0 | 5 | 4 | **44** |
| Seraphim Charge | Cleric Sceptre, Cleric | Holy | 6 | 5 | 7 | 5 | 5 | 0 | 4 | 5 | **37** |
| Shadowrend | Assassin | Ranged | 5 | 7 | 6 | 4 | 4 | 0 | 5 | 2 | **33** |
| Sigil of Judgment | Scholar Codex | Holy | 10 | 2 | 4 | 6 | 5 | 0 | 0 | 5 | **32** |
| Skull Cracker | Barbarian Maul, Barbarian | Neutral | 7 | 6 | 0 | 4 | 7 | 0 | 7 | 6 | **37** |
| Sky-Splitting Crescent | Monk | Ranged | 6 | 3 | 9 | 6 | 4 | 0 | 4 | 6 | **38** |
| Skyward Dragon | Monk Wraps, Monk Scythe | Ranged | 8 | 5 | 1 | 4 | 8 | 0 | 3 | 3 | **32** |
| Spear of the Sun | Cleric | Holy | 6 | 5 | 9 | 3 | 5 | 0 | 5 | 4 | **37** |
| Spinning Bird Kick | prototype | Neutral | 6 | 5 | 5 | 5 | 3 | 0 | 2 | 6 | **32** |
| Spirit Cannon | prototype | Neutral | 7 | 3 | 8 | 4 | 3 | 0 | 1 | 6 | **32** |
| Spirit Stampede | Druid Spear | Magic | 3 | 2 | 7 | 4 | 4 | 0 | 4 | 5 | **29** |
| Sporeburst | Druid Cudgel, Druid | Magic | 7 | 5 | 0 | 8 | 6 | 0 | 7 | 6 | **39** |
| Stag King's Charge | Druid Cudgel, Druid | Melee | 7 | 6 | 7 | 5 | 5 | 0 | 4 | 5 | **39** |
| Stampede | Barbarian Maul, Barbarian | Melee | 6 | 5 | 7 | 5 | 5 | 0 | 2 | 6 | **36** |
| Strafing Run | Ranger Bow, Ranger Knives | Ranged | 6 | 8 | 4 | 5 | 4 | 0 | 1 | 5 | **33** |
| Strangling Briars | Druid Spear | Magic | 5 | 5 | 3 | 6 | 3 | 0 | 1 | 4 | **27** |
| Sunfall Palm | Monk Wraps, Monk Scythe | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 7 | **37** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 3 | 0 | 5 | 2 | **31** |
| Tempest of Leaves | Druid | Magic | 6 | 4 | 8 | 5 | 5 | 0 | 5 | 1 | **34** |
| Thousand Knives | Ranger Knives | Ranged | 7 | 2 | 1 | 4 | 7 | 0 | 8 | 6 | **35** |
| Thousand Verses | Scholar Codex | Magic | 8 | 2 | 9 | 3 | 3 | 0 | 4 | 5 | **34** |
| Thunder Cage | Wizard | Magic | 7 | 3 | 5 | 6 | 5 | 0 | 3 | 5 | **34** |
| Thunder Spear | Wizard Staff, Wizard | Magic | 9 | 2 | 8 | 3 | 6 | 0 | 7 | 5 | **40** |
| Thurible Storm | Cleric | Holy | 8 | 5 | 3 | 7 | 5 | 0 | 3 | 4 | **35** |
| Time Slip | Assassin Spellblade, Wizard Wand | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | **14** |
| Titan Toss | Barbarian | Neutral | 7 | 5 | 5 | 4 | 9 | 0 | 6 | 1 | **37** |
| Triune Pillars | Cleric Lash | Holy | 6 | 2 | 4 | 5 | 8 | 0 | 5 | 4 | **34** |
| Twin Fangs | Ranger Knives | Ranged | 6 | 7 | 9 | 0 | 5 | 0 | 5 | 4 | **36** |
| Vine Lasso | Druid | Magic | 6 | 6 | 6 | 5 | 8 | 0 | 9 | 1 | **41** |
| Wall of Hatchets | Gladiator Axe, Gladiator | Ranged | 7 | 3 | 9 | 7 | 7 | 0 | 4 | 6 | **43** |
| War Drums | Barbarian Maul, Barbarian | Neutral | 5 | 5 | 0 | 8 | 5 | 0 | 3 | 8 | **34** |
| Whirling Chakrams | Ranger | Ranged | 6 | 5 | 5 | 7 | 4 | 0 | 2 | 6 | **35** |
| Whirlwind | Barbarian Hammer, Gladiator Axe, Gladiator Halberd | Melee | 6 | 8 | 3 | 5 | 5 | 0 | 1 | 6 | **34** |
| Whiteout Veil | Assassin | Magic | 3 | 5 | 0 | 7 | 4 | 0 | 3 | 7 | **29** |
| Wings of Flame | Crusader Flail, Crusader | Holy | 7 | 6 | 6 | 5 | 5 | 0 | 3 | 4 | **36** |
| Winter Moon | Assassin Spellblade | Magic | 5 | 2 | 8 | 5 | 5 | 0 | 2 | 7 | **34** |
| Winter's Codex | Scholar Scroll, Scholar | Magic | 7 | 4 | 6 | 5 | 4 | 0 | 2 | 7 | **35** |
| Winter's Verdict | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 8 | 2 | 9 | 6 | 7 | 0 | 5 | 7 | **44** |
| Wolfpack Frenzy | Druid | Melee | 7 | 7 | 4 | 5 | 5 | 0 | 1 | 4 | **33** |
| Wrath of the Ancients | Barbarian | Neutral | 10 | 4 | 0 | 10 | 9 | 0 | 10 | 1 | **44** |
| Zealot's Fury | Crusader Morning Star | Melee | 8 | 7 | 1 | 4 | 5 | 0 | 8 | 3 | **36** |

## Ultimates

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Absolute Zero | Assassin Spellblade, Assassin Kris, Assassin Twin Kris | Magic | 2 | 6 | 0 | 9 | 10 | 0 | 2 | 7 | **36** |
| Apex Predator | Ranger | Ranged | 9 | 8 | 6 | 6 | 8 | 0 | 3 | 10 | **50** |
| Apotheosis | Cleric Sceptre, Cleric | Holy | 9 | 4 | 6 | 7 | 7 | 0 | 8 | 8 | **49** |
| Archmage | Wizard Wand | Magic | 9 | 6 | 0 | 8 | 7 | 0 | 9 | 9 | **48** |
| Arrow Eclipse | Ranger Bow, Ranger Knives | Ranged | 9 | 3 | 4 | 8 | 4 | 0 | 1 | 6 | **35** |
| Avalanche of Iron | Barbarian | Melee | 8 | 4 | 10 | 5 | 7 | 0 | 2 | 9 | **45** |
| Avatar of the Wild | Druid Cudgel, Druid | Melee | 8 | 5 | 7 | 8 | 8 | 0 | 8 | 7 | **51** |
| Berserker's End | Barbarian | Melee | 10 | 4 | 7 | 9 | 10 | 0 | 10 | 2 | **52** |
| Blade Tempest | Ranger Bow, Ranger | Ranged | 8 | 7 | 0 | 8 | 8 | 0 | 6 | 5 | **42** |
| Blood Games | Gladiator Axe, Gladiator | Melee | 8 | 6 | 6 | 7 | 7 | 0 | 6 | 6 | **46** |
| Boundless Verse | Scholar | Magic | 9 | 4 | 10 | 5 | 7 | 0 | 5 | 5 | **45** |
| Call of the Great Herd | Druid Cudgel, Druid | Magic | 10 | 3 | 9 | 6 | 8 | 0 | 5 | 5 | **46** |
| Cataclysm | Barbarian Maul, Barbarian Hammer | Melee | 9 | 3 | 0 | 10 | 4 | 0 | 2 | 7 | **35** |
| Crusade | Crusader Morning Star | Melee | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 9 | **44** |
| Cyclone Ascension | prototype | Neutral | 8 | 6 | 1 | 6 | 7 | 0 | 10 | 7 | **45** |
| Day of Judgment | Crusader | Holy | 10 | 2 | 0 | 10 | 8 | 0 | 9 | 8 | **47** |
| Deadeye | Ranger Bow, Ranger Knives | Ranged | 4 | 3 | 10 | 2 | 9 | 0 | 9 | 9 | **46** |
| Divine Intervention | Cleric Lash | Holy | 5 | 3 | 0 | 9 | 8 | 0 | 9 | 10 | **44** |
| Dragon of the Western Wind | Monk | Ranged | 9 | 3 | 9 | 7 | 5 | 0 | 5 | 6 | **44** |
| Execution | Gladiator Axe, Gladiator Halberd | Melee | 10 | 3 | 4 | 5 | 10 | 0 | 7 | 9 | **48** |
| Eye of the Storm | Monk Wraps, Monk Scythe | Holy | 8 | 3 | 0 | 10 | 7 | 0 | 9 | 7 | **44** |
| Final Harvest | Monk | Ranged | 10 | 4 | 7 | 7 | 7 | 0 | 8 | 6 | **49** |
| Final Inquisition | Crusader Flail, Crusader | Melee | 8 | 4 | 6 | 4 | 8 | 0 | 9 | 5 | **44** |
| Halo of Judgment | Cleric Sceptre, Cleric | Holy | 7 | 6 | 0 | 9 | 8 | 0 | 6 | 5 | **41** |
| Heaven's Verdict | Cleric Sceptre, Cleric Lash | Holy | 10 | 5 | 3 | 7 | 4 | 0 | 1 | 6 | **36** |
| Heaven-Splitting Roar | prototype | Neutral | 4 | 1 | 0 | 10 | 7 | 0 | 10 | 7 | **39** |
| Hunt's End | Ranger Knives | Ranged | 9 | 6 | 5 | 4 | 10 | 0 | 9 | 5 | **48** |
| Inner Awakening | prototype | Neutral | 3 | 6 | 0 | 8 | 7 | 0 | 8 | 10 | **42** |
| Lance of Heaven | Cleric | Holy | 7 | 4 | 10 | 5 | 7 | 0 | 5 | 5 | **43** |
| Moonlit Javelin | Assassin | Magic | 8 | 3 | 10 | 5 | 9 | 0 | 9 | 2 | **46** |
| Morituri | Gladiator | Ranged | 8 | 6 | 8 | 7 | 8 | 0 | 4 | 8 | **49** |
| Mountain Toss | Barbarian | Neutral | 9 | 1 | 6 | 9 | 9 | 0 | 10 | 2 | **46** |
| Nightfall Execution | Assassin Spellblade, Assassin Twin Kris | Ranged | 7 | 9 | 6 | 4 | 9 | 0 | 3 | 9 | **47** |
| Nine Bells of Heaven | Monk Wraps, Monk | Holy | 9 | 3 | 6 | 8 | 5 | 1 | 3 | 5 | **40** |
| Nirvana Rush | Monk Scythe | Ranged | 7 | 7 | 5 | 4 | 4 | 0 | 1 | 6 | **34** |
| One-Inch Finale | prototype | Neutral | 7 | 5 | 0 | 3 | 10 | 0 | 10 | 6 | **41** |
| Phoenix Dive | prototype | Neutral | 7 | 5 | 6 | 8 | 8 | 0 | 7 | 6 | **47** |
| Pollice Verso | Gladiator Axe, Gladiator Halberd | Ranged | 4 | 3 | 8 | 4 | 4 | 0 | 5 | 10 | **38** |
| Primal Hunt | Druid Spear | Melee | 6 | 9 | 5 | 4 | 9 | 0 | 5 | 8 | **46** |
| Pyre | Crusader Morning Star | Holy | 9 | 6 | 0 | 9 | 4 | 0 | 1 | 7 | **36** |
| Rage Grab | Barbarian Maul, Barbarian Hammer | Neutral | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 9 | **44** |
| Raging Demon | prototype | Neutral | 8 | 7 | 5 | 6 | 10 | 0 | 6 | 7 | **49** |
| Rebirth of the Grove | Druid Spear | Magic | 5 | 6 | 0 | 8 | 6 | 0 | 9 | 9 | **43** |
| Requiem of Light | Cleric Lash | Holy | 9 | 3 | 0 | 9 | 4 | 0 | 1 | 5 | **31** |
| Sentence of the Sands | Gladiator | Ranged | 8 | 5 | 6 | 8 | 7 | 0 | 4 | 4 | **42** |
| Siege Volley | Ranger | Ranged | 8 | 3 | 9 | 7 | 7 | 0 | 2 | 6 | **42** |
| Singularity | Assassin Spellblade, Assassin Kris, Scholar Codex, Wizard Wand | Magic | 7 | 3 | 0 | 10 | 7 | 0 | 9 | 6 | **42** |
| Starfall | Wizard Staff, Wizard Wand | Magic | 10 | 3 | 0 | 10 | 4 | 0 | 1 | 5 | **33** |
| Stilled Eternity | Scholar | Magic | 10 | 5 | 0 | 10 | 9 | 0 | 9 | 5 | **48** |
| Sun's Judgment | Crusader Flail, Crusader | Holy | 7 | 1 | 6 | 8 | 8 | 0 | 5 | 5 | **40** |
| Sunfall | Crusader Flail, Crusader Morning Star | Holy | 8 | 3 | 3 | 6 | 7 | 0 | 1 | 4 | **32** |
| Sunlance | Wizard Staff, Wizard | Magic | 10 | 5 | 9 | 7 | 9 | 0 | 8 | 5 | **53** |
| The Forbidden Chapter | Scholar Codex, Scholar Scroll | Holy | 10 | 3 | 3 | 7 | 7 | 1 | 0 | 9 | **40** |
| The Long Night | Assassin Kris, Assassin Twin Kris, Assassin | Magic | 8 | 1 | 6 | 9 | 8 | 1 | 6 | 8 | **47** |
| The Seventh Seal | Scholar Scroll, Scholar | Holy | 9 | 3 | 6 | 8 | 7 | 0 | 6 | 4 | **43** |
| Thousand Shadows | Assassin | Ranged | 10 | 5 | 7 | 5 | 9 | 0 | 7 | 5 | **48** |
| Thunder God | Monk Wraps, Monk Scythe | Holy | 7 | 6 | 0 | 8 | 6 | 0 | 8 | 8 | **43** |
| Time Warp | Scholar Codex, Scholar Scroll | Magic | 10 | 5 | 0 | 8 | 6 | 0 | 8 | 9 | **46** |
| Titan's Wrath | Barbarian Maul, Barbarian Hammer, Gladiator Halberd | Melee | 5 | 4 | 0 | 9 | 9 | 0 | 3 | 9 | **39** |
| Verdant Cataclysm | Druid Cudgel, Druid | Magic | 9 | 2 | 6 | 9 | 9 | 0 | 6 | 5 | **46** |
| Winter's Lance | Wizard | Magic | 9 | 5 | 8 | 6 | 5 | 0 | 3 | 7 | **43** |
| Wrath of the Storm | Wizard Staff, Wizard | Magic | 9 | 5 | 6 | 9 | 7 | 1 | 5 | 5 | **47** |
| Wrath of the Wild | Druid Spear | Magic | 8 | 3 | 0 | 10 | 6 | 0 | 1 | 10 | **38** |

## Archetype averages

Each archetype's average score on each axis, per category: the shape of its star. A balanced archetype has no axis near 0 and none far above the rest.

**Specials**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 2.9 | 5.7 | 5.3 | 2.1 | 4.0 | 0.2 | 2.4 | 4.5 |
| Scholar Codex | 4.5 | 4.6 | 3.8 | 2.7 | 4.4 | 0.9 | 2.3 | 4.0 |
| Wizard Staff | 6.9 | 3.3 | 4.8 | 4.8 | 4.6 | 0.1 | 3.5 | 4.4 |
| Wizard Wand | 4.5 | 4.4 | 4.4 | 2.2 | 3.6 | 0.3 | 2.6 | 3.5 |
| Assassin Kris | 5.1 | 5.5 | 4.8 | 3.3 | 4.2 | 0.0 | 3.9 | 4.7 |
| Assassin Twin Kris | 5.2 | 5.7 | 4.6 | 3.0 | 4.1 | 0.0 | 3.3 | 4.7 |
| Monk Scythe | 4.0 | 4.7 | 3.3 | 2.8 | 4.5 | 0.0 | 2.5 | 3.6 |
| Ranger Knives | 2.6 | 5.6 | 4.9 | 1.5 | 4.4 | 0.0 | 2.2 | 2.9 |
| Assassin | 4.9 | 5.6 | 3.6 | 4.0 | 4.2 | 0.0 | 4.3 | 3.8 |
| Barbarian Maul | 5.3 | 3.3 | 3.6 | 5.1 | 5.2 | 0.0 | 4.2 | 5.4 |
| Barbarian | 4.5 | 4.3 | 3.2 | 4.1 | 4.3 | 0.0 | 4.4 | 4.1 |
| Barbarian Hammer | 4.3 | 3.8 | 1.8 | 4.1 | 4.5 | 0.0 | 3.8 | 3.2 |
| Druid Spear | 3.2 | 4.7 | 2.7 | 4.0 | 4.6 | 0.0 | 2.7 | 3.0 |
| Gladiator Halberd | 3.7 | 4.8 | 3.0 | 3.1 | 4.8 | 0.0 | 3.4 | 2.7 |
| Crusader Morning Star | 4.2 | 3.9 | 1.5 | 4.2 | 4.2 | 0.2 | 2.9 | 3.1 |
| Druid Cudgel | 4.7 | 4.3 | 3.9 | 3.9 | 5.1 | 0.0 | 3.8 | 4.7 |
| Gladiator Axe | 5.0 | 4.1 | 4.5 | 4.0 | 5.2 | 0.0 | 3.5 | 5.3 |
| Cleric Sceptre | 4.7 | 3.9 | 4.8 | 4.2 | 5.3 | 0.0 | 5.1 | 4.1 |
| Cleric | 4.8 | 3.9 | 3.9 | 4.0 | 4.5 | 0.0 | 4.4 | 4.1 |
| Cleric Lash | 2.8 | 3.3 | 2.1 | 3.2 | 4.0 | 0.3 | 2.5 | 3.9 |
| Crusader Flail | 6.5 | 3.5 | 4.4 | 4.6 | 5.2 | 0.2 | 3.8 | 3.5 |
| Crusader | 5.0 | 4.8 | 3.3 | 3.7 | 4.1 | 0.0 | 4.0 | 3.5 |
| Druid | 4.4 | 4.9 | 3.1 | 4.1 | 4.3 | 0.0 | 4.0 | 4.1 |
| Gladiator | 4.1 | 5.3 | 3.6 | 4.2 | 4.1 | 0.0 | 3.7 | 4.8 |
| Monk Wraps | 6.0 | 3.6 | 4.6 | 4.6 | 5.1 | 0.0 | 4.0 | 4.5 |
| Monk | 5.2 | 4.2 | 3.7 | 4.3 | 3.8 | 0.0 | 4.1 | 4.0 |
| Ranger Bow | 5.3 | 5.8 | 4.8 | 3.2 | 4.6 | 0.0 | 2.8 | 5.1 |
| Ranger | 4.9 | 5.8 | 3.6 | 3.6 | 4.8 | 0.0 | 4.2 | 4.0 |
| Scholar Scroll | 5.7 | 3.7 | 3.6 | 4.5 | 5.3 | 0.7 | 4.5 | 4.3 |
| Scholar | 4.3 | 4.3 | 2.7 | 4.4 | 4.4 | 0.0 | 4.3 | 3.8 |
| Wizard | 5.4 | 4.0 | 4.3 | 4.4 | 4.2 | 0.1 | 3.6 | 4.0 |

**Supers**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 4.8 | 4.2 | 3.8 | 4.0 | 4.2 | 0.0 | 4.2 | 5.0 |
| Scholar Codex | 7.7 | 3.5 | 4.3 | 4.7 | 5.0 | 0.0 | 3.8 | 5.7 |
| Wizard Staff | 7.8 | 2.8 | 4.5 | 6.2 | 5.8 | 0.2 | 5.0 | 5.3 |
| Wizard Wand | 6.0 | 4.2 | 4.2 | 4.2 | 4.8 | 0.0 | 2.5 | 5.5 |
| Assassin Kris | 6.8 | 4.0 | 4.0 | 5.8 | 5.2 | 0.2 | 4.5 | 5.7 |
| Assassin Twin Kris | 6.8 | 4.0 | 4.0 | 5.8 | 5.2 | 0.2 | 4.5 | 5.7 |
| Monk Scythe | 7.7 | 4.0 | 3.8 | 4.7 | 6.0 | 0.0 | 3.7 | 4.8 |
| Ranger Knives | 6.2 | 4.8 | 6.0 | 3.3 | 4.7 | 0.0 | 4.0 | 5.2 |
| Assassin | 6.2 | 4.3 | 4.8 | 5.6 | 5.4 | 0.1 | 4.2 | 4.7 |
| Barbarian Maul | 6.3 | 3.7 | 3.8 | 6.0 | 5.8 | 0.0 | 3.7 | 6.7 |
| Barbarian | 6.8 | 4.2 | 3.1 | 6.6 | 6.8 | 0.0 | 5.5 | 4.2 |
| Barbarian Hammer | 7.0 | 4.2 | 4.2 | 4.8 | 5.5 | 0.0 | 3.5 | 5.3 |
| Druid Spear | 4.8 | 3.8 | 4.3 | 4.7 | 5.0 | 0.0 | 2.5 | 5.2 |
| Gladiator Halberd | 7.0 | 5.2 | 4.2 | 4.2 | 4.8 | 0.0 | 4.2 | 5.2 |
| Crusader Morning Star | 6.8 | 4.3 | 3.2 | 5.5 | 5.0 | 0.0 | 5.2 | 4.5 |
| Druid Cudgel | 5.3 | 5.3 | 2.7 | 6.3 | 5.7 | 0.0 | 4.8 | 6.0 |
| Gladiator Axe | 5.8 | 4.5 | 6.2 | 6.0 | 5.2 | 0.0 | 3.0 | 5.2 |
| Cleric Sceptre | 6.7 | 4.0 | 2.7 | 5.8 | 5.5 | 0.0 | 5.5 | 5.2 |
| Cleric | 6.1 | 4.3 | 4.3 | 5.8 | 5.4 | 0.0 | 5.1 | 5.0 |
| Cleric Lash | 5.3 | 3.7 | 2.8 | 4.7 | 5.5 | 0.0 | 4.5 | 4.5 |
| Crusader Flail | 7.0 | 3.8 | 5.7 | 6.0 | 4.8 | 0.0 | 2.5 | 4.5 |
| Crusader | 7.2 | 3.7 | 5.2 | 5.9 | 6.4 | 0.0 | 4.6 | 4.1 |
| Druid | 6.3 | 5.3 | 4.4 | 5.9 | 6.1 | 0.0 | 5.7 | 4.4 |
| Gladiator | 5.9 | 4.3 | 4.6 | 6.1 | 5.8 | 0.0 | 5.3 | 4.5 |
| Monk Wraps | 7.7 | 4.3 | 4.0 | 5.0 | 5.2 | 0.0 | 3.8 | 5.2 |
| Monk | 6.8 | 4.0 | 4.6 | 6.2 | 4.9 | 0.0 | 4.6 | 5.7 |
| Ranger Bow | 6.8 | 4.3 | 6.0 | 4.5 | 5.0 | 0.0 | 3.3 | 5.0 |
| Ranger | 7.1 | 4.6 | 5.5 | 5.0 | 6.1 | 0.0 | 4.8 | 4.3 |
| Scholar Scroll | 6.7 | 4.5 | 2.3 | 6.7 | 5.5 | 0.0 | 4.7 | 5.7 |
| Scholar | 6.7 | 5.2 | 3.3 | 6.1 | 5.1 | 0.0 | 5.3 | 5.1 |
| Wizard | 7.6 | 2.9 | 4.3 | 6.6 | 5.7 | 0.2 | 6.1 | 4.6 |

**Ultimates**

| Archetype | Damage | Cast time | Range | Area | Hitstun | Duration | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin Spellblade | 5.3 | 6.0 | 2.0 | 7.7 | 8.7 | 0.0 | 4.7 | 7.3 |
| Scholar Codex | 9.0 | 3.7 | 1.0 | 8.3 | 6.7 | 0.3 | 5.7 | 8.0 |
| Wizard Staff | 9.7 | 4.3 | 5.0 | 8.7 | 6.7 | 0.3 | 4.7 | 5.0 |
| Wizard Wand | 8.7 | 4.0 | 0.0 | 9.3 | 6.0 | 0.0 | 6.3 | 6.7 |
| Assassin Kris | 5.7 | 3.3 | 2.0 | 9.3 | 8.3 | 0.3 | 5.7 | 7.0 |
| Assassin Twin Kris | 5.7 | 5.3 | 4.0 | 7.3 | 9.0 | 0.3 | 3.7 | 8.0 |
| Monk Scythe | 7.3 | 5.3 | 1.7 | 7.3 | 5.7 | 0.0 | 6.0 | 7.0 |
| Ranger Knives | 7.3 | 4.0 | 6.3 | 4.7 | 7.7 | 0.0 | 6.3 | 6.7 |
| Assassin | 8.7 | 3.0 | 7.7 | 6.3 | 8.7 | 0.3 | 7.3 | 5.0 |
| Barbarian Maul | 6.3 | 5.3 | 1.7 | 7.7 | 7.3 | 0.0 | 2.7 | 8.3 |
| Barbarian | 9.0 | 3.0 | 7.7 | 7.7 | 8.7 | 0.0 | 7.3 | 4.3 |
| Barbarian Hammer | 6.3 | 5.3 | 1.7 | 7.7 | 7.3 | 0.0 | 2.7 | 8.3 |
| Druid Spear | 6.3 | 6.0 | 1.7 | 7.3 | 7.0 | 0.0 | 5.0 | 9.0 |
| Gladiator Halberd | 6.3 | 3.3 | 4.0 | 6.0 | 7.7 | 0.0 | 5.0 | 9.3 |
| Crusader Morning Star | 7.3 | 6.0 | 2.7 | 6.3 | 6.7 | 0.0 | 1.7 | 6.7 |
| Druid Cudgel | 9.0 | 3.3 | 7.3 | 7.7 | 8.3 | 0.0 | 6.3 | 5.7 |
| Gladiator Axe | 7.3 | 4.0 | 6.0 | 5.3 | 7.0 | 0.0 | 6.0 | 8.3 |
| Cleric Sceptre | 8.7 | 5.0 | 3.0 | 7.7 | 6.3 | 0.0 | 5.0 | 6.3 |
| Cleric | 7.7 | 4.7 | 5.3 | 7.0 | 7.3 | 0.0 | 6.3 | 6.0 |
| Cleric Lash | 8.0 | 3.7 | 1.0 | 8.3 | 5.3 | 0.0 | 3.7 | 7.0 |
| Crusader Flail | 7.7 | 2.7 | 5.0 | 6.0 | 7.7 | 0.0 | 5.0 | 4.7 |
| Crusader | 8.3 | 2.3 | 4.0 | 7.3 | 8.0 | 0.0 | 7.7 | 6.0 |
| Druid | 9.0 | 3.3 | 7.3 | 7.7 | 8.3 | 0.0 | 6.3 | 5.7 |
| Gladiator | 8.0 | 5.7 | 6.7 | 7.3 | 7.3 | 0.0 | 4.7 | 6.0 |
| Monk Wraps | 8.0 | 4.0 | 2.0 | 8.7 | 6.0 | 0.3 | 6.7 | 6.7 |
| Monk | 9.3 | 3.3 | 7.3 | 7.3 | 5.7 | 0.3 | 5.3 | 5.7 |
| Ranger Bow | 7.0 | 4.3 | 4.7 | 6.0 | 7.0 | 0.0 | 5.3 | 6.7 |
| Ranger | 8.3 | 6.0 | 5.0 | 7.0 | 7.7 | 0.0 | 3.7 | 7.0 |
| Scholar Scroll | 9.7 | 3.7 | 3.0 | 7.7 | 6.7 | 0.3 | 4.7 | 7.3 |
| Scholar | 9.3 | 4.0 | 5.3 | 7.7 | 7.7 | 0.0 | 6.7 | 4.7 |
| Wizard | 9.3 | 5.0 | 7.7 | 7.3 | 7.0 | 0.3 | 5.3 | 5.7 |
