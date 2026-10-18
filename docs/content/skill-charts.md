# Skill Charts

Every Skill's **star chart** values (see the [Skill design guide](../design/skill-design-guide.md)), so the next Skill can be compared with what each archetype already has. The `create-skill` Claude skill uses it to compare every new Skill.

Axes: **Dmg** Damage, **Cast** Cast time, **Rng** Range, **Area**, **Hit** Hitstun, **CC**, **Disp** Displacement, **Util** Utility, **Poise** (Specials only). **Budget** is the sum.

Scale: each axis is 0 to 10 (the user, 2026-10-16); Poise is light 0, medium 3, heavy 6 (the user).

**Generated**: `python3 tools/skill_chart.py` scores every Skill a preset learns or the Training Room offers from its data and rewrites the tables below, plus `data/skill_charts.json`, the scores the Characters screen draws as each Skill's star chart. Run it after adding or changing a Skill. The breakpoints that turn the numbers into scores are at the top of the script (**Proposed**, set so the built Skills spread over the scale); an attack Skill is scored against a reference weapon with 15 base damage. Archetypes lists the presets that learn the Skill; "prototype" Skills are only in the Training Room's Character tab.

## Specials

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Faith | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **13** |
| Arcane Beam | Wizard | Magic | 4 | 4 | 6 | 2 | 5 | 4 | 1 | 0 | 3 | **29** |
| Arcane Lance | Wizard | Magic | 10 | 1 | 8 | 1 | 6 | 0 | 4 | 0 | 6 | **36** |
| Arcane Nova | Wizard | Magic | 6 | 2 | 0 | 7 | 4 | 4 | 7 | 1 | 3 | **34** |
| Arcane Orb | Wizard | Magic | 10 | 2 | 7 | 2 | 4 | 0 | 1 | 4 | 0 | **30** |
| Arcane Rune | Scholar, Wizard | Magic | 3 | 3 | 3 | 3 | 7 | 4 | 4 | 0 | 3 | **30** |
| Arrow Rain | Fencer | Ranged | 1 | 4 | 3 | 5 | 6 | 0 | 1 | 0 | 3 | **23** |
| Ascending Dragon | Monk | Ranged | 9 | 4 | 1 | 4 | 4 | 0 | 7 | 0 | 6 | **35** |
| Axe Kick | prototype | Neutral | 5 | 5 | 1 | 3 | 6 | 7 | 1 | 0 | 6 | **34** |
| Barkskin | Druid | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Battle Cry | prototype | Neutral | 1 | 6 | 0 | 7 | 2 | 4 | 6 | 3 | 0 | **29** |
| Bellow | Barbarian | Neutral | 1 | 6 | 0 | 7 | 4 | 4 | 6 | 0 | 0 | **28** |
| Benediction | Cleric | Holy | 5 | 2 | 0 | 7 | 6 | 0 | 4 | 5 | 3 | **32** |
| Blightspore | Druid | Magic | 6 | 5 | 6 | 3 | 2 | 6 | 1 | 0 | 0 | **29** |
| Blink | Assassin, Wizard | Magic | 0 | 7 | 4 | 0 | 0 | 0 | 0 | 7 | 0 | **18** |
| Blood Frenzy | Barbarian | Neutral | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **12** |
| Bloodletter | Barbarian | Melee | 7 | 5 | 1 | 4 | 5 | 4 | 5 | 0 | 3 | **34** |
| Boulder Toss | Barbarian, Druid | Neutral | 7 | 1 | 6 | 2 | 6 | 4 | 4 | 0 | 6 | **36** |
| Boulder Volley | Barbarian | Neutral | 7 | 1 | 7 | 4 | 5 | 7 | 5 | 0 | 3 | **39** |
| Briar Ward | Druid | Magic | 1 | 4 | 1 | 7 | 5 | 0 | 2 | 0 | 3 | **23** |
| Burning Charge | Crusader | Melee | 7 | 4 | 3 | 4 | 6 | 2 | 7 | 0 | 3 | **36** |
| Censer Storm | Crusader | Melee | 7 | 3 | 0 | 7 | 4 | 2 | 1 | 0 | 3 | **27** |
| Chains of Penance | Cleric | Holy | 5 | 3 | 7 | 2 | 7 | 4 | 7 | 0 | 3 | **38** |
| Circle of Warding | Scholar | Holy | 9 | 4 | 0 | 6 | 5 | 0 | 1 | 4 | 3 | **32** |
| Clothesline | Barbarian | Melee | 4 | 5 | 2 | 5 | 5 | 4 | 5 | 0 | 0 | **30** |
| Consecrated Ground | Cleric | Holy | 5 | 4 | 1 | 6 | 3 | 4 | 0 | 0 | 0 | **23** |
| Creeping Sigil | Scholar | Magic | 6 | 5 | 7 | 3 | 4 | 0 | 2 | 0 | 3 | **30** |
| Crimson Gash | Gladiator | Melee | 6 | 6 | 1 | 4 | 3 | 4 | 1 | 0 | 3 | **28** |
| Crowd's Roar | Gladiator | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **12** |
| Cyclone Slash | Barbarian, Gladiator | Melee | 3 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 6 | **32** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **33** |
| Earthquake | Barbarian, Druid | Melee | 5 | 2 | 0 | 8 | 7 | 4 | 4 | 0 | 3 | **33** |
| En Garde | Fencer | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Entangling Roots | Druid | Magic | 1 | 5 | 5 | 3 | 7 | 4 | 1 | 4 | 3 | **33** |
| Falling Star | Crusader | Melee | 6 | 1 | 3 | 7 | 7 | 2 | 4 | 0 | 6 | **36** |
| Fault Line | Barbarian | Melee | 4 | 3 | 6 | 3 | 5 | 7 | 4 | 0 | 3 | **35** |
| Feint Step | Fencer | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **15** |
| Feral Pounce | Druid | Melee | 1 | 7 | 3 | 4 | 5 | 0 | 2 | 7 | 3 | **32** |
| Fireball | prototype | Magic | 2 | 6 | 9 | 1 | 2 | 0 | 2 | 0 | 0 | **22** |
| Flying Knee | prototype | Neutral | 3 | 6 | 2 | 2 | 6 | 2 | 3 | 0 | 6 | **30** |
| Flèche | Fencer | Ranged | 3 | 7 | 3 | 2 | 5 | 7 | 4 | 0 | 3 | **34** |
| Force Palm | prototype | Neutral | 3 | 6 | 3 | 3 | 4 | 4 | 7 | 0 | 3 | **33** |
| Frost Crescent | Assassin | Magic | 5 | 4 | 7 | 3 | 6 | 8 | 1 | 0 | 3 | **37** |
| Giant's Hurl | Barbarian | Melee | 7 | 2 | 9 | 3 | 6 | 4 | 4 | 0 | 6 | **41** |
| Glyph Bolt | Scholar | Magic | 7 | 6 | 8 | 1 | 4 | 2 | 1 | 0 | 0 | **29** |
| Godfall | Barbarian | Melee | 9 | 2 | 6 | 10 | 8 | 0 | 9 | 0 | 6 | **50** |
| Grapple Toss | Barbarian | Neutral | 5 | 5 | 1 | 4 | 7 | 0 | 8 | 0 | 3 | **33** |
| Ground Slam | Barbarian, Crusader, Druid | Melee | 7 | 3 | 2 | 5 | 5 | 0 | 7 | 0 | 6 | **35** |
| Hallowed Embers | Crusader | Holy | 7 | 5 | 2 | 5 | 3 | 2 | 0 | 0 | 0 | **24** |
| Headbutt | prototype | Neutral | 4 | 6 | 1 | 2 | 7 | 4 | 3 | 0 | 6 | **33** |
| Headsman's Cleave | Gladiator | Melee | 2 | 1 | 3 | 4 | 7 | 0 | 7 | 0 | 6 | **30** |
| Heal | Cleric, Crusader, Monk, Scholar | Holy | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **11** |
| Heartseeker | Fencer | Ranged | 2 | 1 | 10 | 1 | 7 | 0 | 4 | 0 | 6 | **31** |
| Hoarfrost Sigil | Assassin | Magic | 1 | 3 | 2 | 3 | 7 | 8 | 1 | 4 | 3 | **32** |
| Holy Pillar | Cleric, Crusader, Monk, Scholar | Holy | 3 | 3 | 2 | 4 | 7 | 7 | 1 | 0 | 3 | **30** |
| Hook and Haul | Barbarian | Melee | 5 | 5 | 3 | 3 | 7 | 4 | 7 | 0 | 3 | **37** |
| Hurled Hatchet | Gladiator | Ranged | 6 | 7 | 8 | 1 | 4 | 0 | 4 | 0 | 3 | **33** |
| Hurricane Kick | prototype | Neutral | 4 | 7 | 2 | 5 | 2 | 2 | 2 | 2 | 3 | **29** |
| Inscribed Ward | Scholar | Holy | 2 | 3 | 0 | 6 | 5 | 4 | 7 | 6 | 3 | **36** |
| Iron Skin | Barbarian | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Ki Wave | prototype | Neutral | 2 | 6 | 6 | 2 | 3 | 2 | 3 | 0 | 0 | **24** |
| Leap Slam | Barbarian | Melee | 6 | 3 | 3 | 6 | 6 | 7 | 4 | 0 | 6 | **41** |
| Leg Sweep | prototype | Neutral | 2 | 6 | 1 | 6 | 5 | 4 | 2 | 0 | 3 | **29** |
| Lightning Dash | Monk | Neutral | 4 | 9 | 3 | 4 | 6 | 0 | 1 | 7 | 3 | **37** |
| Low Sweep | Barbarian | Melee | 3 | 4 | 0 | 7 | 4 | 7 | 4 | 0 | 3 | **32** |
| Lumen Shard | Cleric | Holy | 3 | 6 | 8 | 1 | 3 | 7 | 4 | 0 | 0 | **32** |
| Lunge | Gladiator | Melee | 5 | 7 | 3 | 2 | 4 | 4 | 1 | 7 | 3 | **36** |
| Magic Missile | Assassin, Scholar, Wizard | Magic | 3 | 7 | 9 | 0 | 3 | 4 | 1 | 4 | 0 | **31** |
| Mana Surge | Wizard | Magic | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |
| Meteor Hammer | Barbarian | Melee | 7 | 1 | 5 | 7 | 6 | 7 | 5 | 0 | 3 | **41** |
| Miracle of Mending | Cleric | Holy | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **10** |
| Passata Sotto | Fencer | Ranged | 3 | 7 | 3 | 4 | 6 | 0 | 1 | 3 | 3 | **30** |
| Pillar of Judgment | Cleric | Holy | 4 | 1 | 3 | 5 | 7 | 0 | 2 | 0 | 6 | **28** |
| Pinning Shot | Fencer, Gladiator, Monk | Ranged | 3 | 2 | 10 | 1 | 8 | 4 | 1 | 4 | 6 | **39** |
| Rampage | Barbarian | Melee | 6 | 5 | 3 | 5 | 3 | 7 | 1 | 0 | 6 | **36** |
| Reaping Gale | Monk | Ranged | 5 | 4 | 8 | 2 | 4 | 0 | 4 | 0 | 3 | **30** |
| Reaping Hook | Gladiator | Melee | 6 | 4 | 2 | 2 | 7 | 4 | 4 | 0 | 3 | **32** |
| Repulse | Wizard | Magic | 3 | 4 | 0 | 7 | 5 | 0 | 7 | 0 | 3 | **29** |
| Retreating Shot | Assassin, Fencer, Monk | Ranged | 3 | 7 | 9 | 0 | 4 | 0 | 3 | 0 | 0 | **26** |
| Rime Knife | Assassin | Ranged | 1 | 8 | 7 | 1 | 2 | 8 | 1 | 0 | 0 | **28** |
| Riposte | Fencer | Ranged | 6 | 4 | 1 | 2 | 6 | 0 | 7 | 1 | 6 | **33** |
| Rock Throw | Barbarian | Neutral | 3 | 6 | 6 | 1 | 3 | 0 | 3 | 0 | 0 | **22** |
| Sacred Rebuke | Cleric | Holy | 3 | 1 | 0 | 7 | 7 | 0 | 7 | 4 | 3 | **32** |
| Sacred Rune | Scholar | Holy | 2 | 4 | 2 | 4 | 7 | 4 | 5 | 0 | 3 | **31** |
| Second Wind | prototype | Neutral | 1 | 6 | 0 | 6 | 2 | 2 | 4 | 6 | 0 | **27** |
| Shadow Step | Assassin | Magic | 1 | 7 | 4 | 4 | 4 | 0 | 2 | 7 | 3 | **32** |
| Shatter | Assassin | Magic | 5 | 3 | 0 | 7 | 6 | 4 | 7 | 0 | 6 | **38** |
| Shoulder Charge | Barbarian, Crusader, Gladiator | Melee | 3 | 6 | 3 | 4 | 5 | 0 | 7 | 4 | 3 | **35** |
| Skull Splitter | Barbarian | Melee | 9 | 2 | 4 | 3 | 6 | 4 | 3 | 0 | 6 | **37** |
| Snap Shot | Fencer | Ranged | 5 | 9 | 8 | 0 | 2 | 4 | 1 | 4 | 0 | **33** |
| Somersault Kick | prototype | Neutral | 3 | 5 | 0 | 3 | 5 | 2 | 5 | 1 | 3 | **27** |
| Spark | Assassin, Scholar, Wizard | Magic | 2 | 7 | 7 | 0 | 2 | 8 | 1 | 0 | 0 | **27** |
| Spinning Hurl | Barbarian | Melee | 6 | 4 | 7 | 3 | 4 | 4 | 3 | 0 | 3 | **34** |
| Stomp | Barbarian, Crusader, Druid, Gladiator | Neutral | 3 | 6 | 0 | 6 | 5 | 0 | 2 | 4 | 3 | **29** |
| Thick Hide | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **14** |
| Thorn Lash | Druid | Magic | 1 | 7 | 4 | 2 | 4 | 0 | 4 | 0 | 0 | **22** |
| Thunder Clap | prototype | Neutral | 2 | 6 | 1 | 6 | 4 | 4 | 5 | 0 | 3 | **31** |
| Thunderclap Palm | Monk | Holy | 8 | 4 | 0 | 6 | 6 | 4 | 7 | 0 | 3 | **38** |
| Tiger Knuckle | prototype | Neutral | 3 | 7 | 1 | 2 | 4 | 2 | 5 | 0 | 3 | **27** |
| Trample | Barbarian | Melee | 2 | 5 | 4 | 5 | 4 | 2 | 4 | 2 | 3 | **31** |
| Unbreakable | Barbarian | Neutral | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **15** |
| War Cry | Barbarian, Crusader | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **11** |
| Whirling Reap | Monk | Ranged | 5 | 3 | 0 | 7 | 6 | 7 | 1 | 4 | 6 | **39** |
| Worldbreaker | Barbarian | Melee | 8 | 0 | 0 | 8 | 7 | 7 | 8 | 0 | 6 | **44** |
| Wraith Thrust | Assassin | Ranged | 8 | 4 | 4 | 3 | 6 | 0 | 7 | 2 | 3 | **37** |
| Zephyr Step | Monk | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | **14** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Flame | Crusader | Holy | 6 | 5 | 0 | 7 | 4 | 2 | 1 | 8 | **33** |
| Afterimage | Fencer | Ranged | 6 | 8 | 4 | 5 | 4 | 4 | 1 | 5 | **37** |
| Arcane Barrage | Scholar, Wizard | Magic | 6 | 5 | 8 | 1 | 4 | 2 | 5 | 5 | **36** |
| Arcane Storm | Wizard | Magic | 7 | 5 | 0 | 8 | 4 | 8 | 1 | 2 | **35** |
| Arrow Storm | Fencer | Ranged | 5 | 5 | 4 | 6 | 3 | 4 | 1 | 8 | **36** |
| Avalanche | Barbarian, Druid | Melee | 8 | 3 | 6 | 4 | 5 | 4 | 3 | 2 | **35** |
| Axe Storm | Gladiator | Ranged | 10 | 5 | 7 | 3 | 3 | 4 | 4 | 8 | **44** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **34** |
| Bear Form | Druid | Magic | 2 | 5 | 0 | 7 | 5 | 4 | 3 | 8 | **34** |
| Berserker Rush | Barbarian, Gladiator | Melee | 7 | 8 | 5 | 4 | 3 | 4 | 2 | 5 | **38** |
| Binding Litany | Scholar | Holy | 5 | 7 | 1 | 5 | 5 | 4 | 8 | 1 | **36** |
| Bolt Storm | Fencer | Ranged | 8 | 5 | 9 | 2 | 2 | 4 | 5 | 2 | **37** |
| Bone Crusher | Barbarian, Crusader, Gladiator | Melee | 6 | 3 | 1 | 5 | 8 | 4 | 8 | 2 | **37** |
| Boulder Rain | Barbarian | Neutral | 7 | 2 | 5 | 7 | 6 | 7 | 3 | 3 | **40** |
| Cleansing Fire | Crusader | Holy | 8 | 4 | 8 | 5 | 2 | 2 | 4 | 2 | **35** |
| Colossus Swing | Barbarian | Melee | 7 | 3 | 0 | 9 | 7 | 0 | 9 | 2 | **37** |
| Crushing Grip | Barbarian | Neutral | 7 | 5 | 1 | 5 | 7 | 7 | 8 | 1 | **41** |
| Divine Verdict | Crusader | Melee | 6 | 5 | 2 | 8 | 6 | 2 | 8 | 2 | **39** |
| Earth Shaker | Barbarian | Melee | 6 | 4 | 5 | 9 | 8 | 0 | 5 | 2 | **39** |
| Earthsplitter | Barbarian, Crusader, Druid, Gladiator | Melee | 8 | 2 | 7 | 4 | 5 | 4 | 2 | 5 | **37** |
| Flagellant's Fury | Cleric | Holy | 10 | 5 | 2 | 4 | 6 | 2 | 8 | 1 | **38** |
| Frost Flurry | Assassin | Ranged | 7 | 5 | 1 | 4 | 5 | 4 | 8 | 1 | **35** |
| Frozen Waltz | Assassin | Ranged | 7 | 5 | 2 | 5 | 4 | 4 | 8 | 1 | **36** |
| Gale Arrow | Fencer | Ranged | 5 | 2 | 9 | 3 | 7 | 4 | 4 | 5 | **39** |
| Gale of the Ninth Heaven | Monk | Holy | 7 | 2 | 7 | 5 | 4 | 4 | 2 | 5 | **36** |
| Giant Swing | prototype | Neutral | 6 | 6 | 3 | 6 | 9 | 4 | 9 | 1 | **44** |
| Hail of Knives | Assassin | Magic | 6 | 2 | 8 | 3 | 3 | 4 | 4 | 3 | **33** |
| Heartwood Impaler | Druid | Melee | 3 | 6 | 3 | 3 | 8 | 4 | 2 | 5 | **34** |
| Hundred Hand Slap | prototype | Neutral | 7 | 5 | 1 | 4 | 6 | 4 | 8 | 1 | **36** |
| Hundred Hands of Heaven | Monk | Ranged | 10 | 5 | 1 | 4 | 6 | 2 | 8 | 1 | **37** |
| Hymn of the Faithful | Cleric | Holy | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Impaler | Gladiator | Melee | 5 | 5 | 2 | 4 | 5 | 4 | 8 | 1 | **34** |
| Iron Body | prototype | Neutral | 3 | 6 | 0 | 7 | 5 | 2 | 7 | 8 | **38** |
| Landslide | Barbarian | Melee | 6 | 3 | 8 | 5 | 5 | 7 | 2 | 3 | **39** |
| Lightning Legs | prototype | Neutral | 7 | 5 | 1 | 5 | 5 | 2 | 8 | 1 | **34** |
| Lion's Roar | prototype | Neutral | 6 | 3 | 6 | 6 | 4 | 7 | 4 | 2 | **38** |
| Mantra of the Thunder King | Monk | Holy | 4 | 2 | 3 | 6 | 8 | 7 | 3 | 5 | **38** |
| Meteor | Scholar, Wizard | Magic | 6 | 2 | 4 | 6 | 8 | 2 | 5 | 8 | **41** |
| Meteor Drop Kick | prototype | Neutral | 7 | 4 | 6 | 3 | 6 | 7 | 9 | 2 | **44** |
| Mirror Step | Assassin, Wizard | Magic | 5 | 3 | 4 | 7 | 8 | 2 | 3 | 4 | **36** |
| Mountain Breaker | Barbarian | Melee | 7 | 1 | 3 | 7 | 7 | 4 | 5 | 8 | **42** |
| Pressure Points | prototype | Neutral | 7 | 5 | 1 | 3 | 7 | 7 | 2 | 1 | **33** |
| Prismatic Ray | Wizard | Magic | 10 | 2 | 9 | 3 | 5 | 4 | 1 | 2 | **36** |
| Ray of Absolution | Cleric | Holy | 8 | 2 | 8 | 4 | 3 | 7 | 5 | 5 | **42** |
| Reaper's Tempest | Monk | Ranged | 9 | 8 | 3 | 5 | 7 | 2 | 1 | 3 | **38** |
| Rending Fury | Barbarian | Melee | 6 | 6 | 3 | 5 | 5 | 7 | 1 | 1 | **34** |
| Sanctuary | Cleric | Holy | 2 | 3 | 0 | 8 | 8 | 4 | 5 | 5 | **35** |
| Scripture | Scholar | Holy | 7 | 3 | 0 | 7 | 5 | 4 | 1 | 8 | **35** |
| Seraph's Descent | Cleric | Holy | 6 | 2 | 3 | 7 | 8 | 2 | 4 | 4 | **36** |
| Sigil of Judgment | Scholar | Holy | 10 | 2 | 4 | 6 | 5 | 2 | 0 | 5 | **34** |
| Skull Cracker | Barbarian | Neutral | 7 | 6 | 0 | 4 | 7 | 7 | 7 | 1 | **39** |
| Skyward Dragon | Monk | Ranged | 8 | 5 | 1 | 4 | 8 | 2 | 3 | 1 | **32** |
| Spinning Bird Kick | prototype | Neutral | 6 | 5 | 5 | 5 | 3 | 2 | 2 | 4 | **32** |
| Spirit Cannon | prototype | Neutral | 7 | 3 | 8 | 4 | 3 | 2 | 1 | 3 | **31** |
| Spirit Stampede | Druid | Magic | 3 | 2 | 7 | 4 | 4 | 4 | 4 | 3 | **31** |
| Stampede | Barbarian | Melee | 6 | 5 | 7 | 5 | 5 | 7 | 2 | 4 | **41** |
| Strangling Briars | Druid | Magic | 5 | 5 | 3 | 6 | 3 | 4 | 1 | 2 | **29** |
| Sunfall Palm | Monk | Holy | 8 | 2 | 8 | 4 | 3 | 4 | 5 | 8 | **42** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 3 | 0 | 5 | 3 | **32** |
| Thousand Cuts | Fencer | Ranged | 7 | 2 | 1 | 4 | 7 | 7 | 8 | 2 | **38** |
| Thousand Verses | Scholar | Magic | 6 | 2 | 9 | 3 | 3 | 4 | 4 | 3 | **34** |
| Time Slip | Assassin, Wizard | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Titan Toss | Barbarian | Neutral | 7 | 5 | 5 | 4 | 9 | 0 | 6 | 1 | **37** |
| Triune Pillars | Cleric | Holy | 6 | 2 | 4 | 5 | 8 | 2 | 5 | 3 | **35** |
| Twin Fangs | Fencer | Ranged | 6 | 7 | 9 | 0 | 5 | 4 | 5 | 1 | **37** |
| War Drums | Barbarian | Neutral | 5 | 5 | 0 | 8 | 5 | 4 | 3 | 7 | **37** |
| Whirlwind | Barbarian, Gladiator | Melee | 6 | 8 | 3 | 5 | 5 | 7 | 1 | 3 | **38** |
| Winter Moon | Assassin | Magic | 6 | 2 | 8 | 5 | 5 | 8 | 2 | 3 | **39** |
| Wrath of the Ancients | Barbarian | Neutral | 10 | 4 | 0 | 10 | 9 | 0 | 10 | 2 | **45** |
| Zealot's Fury | Crusader | Melee | 8 | 7 | 1 | 4 | 5 | 2 | 8 | 1 | **36** |

## Ultimates

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Absolute Zero | Assassin | Magic | 3 | 6 | 0 | 9 | 10 | 8 | 2 | 3 | **41** |
| Archmage | Wizard | Magic | 8 | 6 | 0 | 8 | 7 | 4 | 9 | 9 | **51** |
| Arrow Eclipse | Fencer | Ranged | 9 | 3 | 4 | 8 | 4 | 7 | 1 | 3 | **39** |
| Avalanche of Iron | Barbarian | Melee | 8 | 4 | 10 | 5 | 7 | 0 | 2 | 10 | **46** |
| Berserker's End | Barbarian | Melee | 10 | 4 | 7 | 9 | 10 | 0 | 10 | 4 | **54** |
| Cataclysm | Barbarian | Melee | 9 | 3 | 0 | 10 | 4 | 7 | 2 | 6 | **41** |
| Crusade | Crusader | Melee | 5 | 9 | 5 | 4 | 9 | 2 | 3 | 10 | **47** |
| Cyclone Ascension | prototype | Neutral | 8 | 6 | 1 | 6 | 7 | 2 | 10 | 5 | **45** |
| Deadeye | Fencer | Ranged | 4 | 3 | 10 | 2 | 9 | 4 | 9 | 10 | **51** |
| Divine Intervention | Cleric | Holy | 5 | 3 | 0 | 9 | 8 | 2 | 9 | 10 | **46** |
| Execution | Gladiator | Melee | 10 | 3 | 4 | 5 | 10 | 4 | 7 | 10 | **53** |
| Eye of the Storm | Monk | Holy | 8 | 3 | 0 | 10 | 7 | 7 | 9 | 5 | **49** |
| Heaven's Verdict | Cleric | Holy | 10 | 5 | 3 | 7 | 4 | 2 | 1 | 7 | **39** |
| Heaven-Splitting Roar | prototype | Neutral | 4 | 1 | 0 | 10 | 7 | 7 | 10 | 4 | **43** |
| Inner Awakening | prototype | Neutral | 3 | 6 | 0 | 8 | 7 | 4 | 8 | 10 | **46** |
| Mountain Toss | Barbarian | Neutral | 9 | 1 | 6 | 9 | 9 | 0 | 10 | 4 | **48** |
| Nightfall Execution | Assassin | Ranged | 7 | 9 | 6 | 4 | 9 | 6 | 3 | 9 | **53** |
| Nirvana Rush | Monk | Ranged | 7 | 7 | 5 | 4 | 4 | 2 | 1 | 6 | **36** |
| One-Inch Finale | prototype | Neutral | 7 | 5 | 0 | 3 | 10 | 4 | 10 | 2 | **41** |
| Perfect Duel | Fencer | Ranged | 9 | 6 | 5 | 4 | 10 | 4 | 9 | 3 | **50** |
| Phoenix Dive | prototype | Neutral | 7 | 5 | 6 | 8 | 8 | 7 | 7 | 5 | **53** |
| Pollice Verso | Gladiator | Ranged | 4 | 3 | 8 | 4 | 4 | 7 | 5 | 9 | **44** |
| Primal Hunt | Druid | Melee | 6 | 9 | 5 | 4 | 9 | 6 | 5 | 8 | **52** |
| Pyre | Crusader | Holy | 10 | 6 | 0 | 9 | 4 | 2 | 1 | 8 | **40** |
| Rage Grab | Barbarian | Neutral | 5 | 9 | 5 | 4 | 9 | 4 | 3 | 10 | **49** |
| Raging Demon | prototype | Neutral | 8 | 7 | 5 | 6 | 10 | 7 | 6 | 4 | **53** |
| Rebirth of the Grove | Druid | Magic | 5 | 6 | 0 | 8 | 6 | 4 | 9 | 9 | **47** |
| Requiem of Light | Cleric | Holy | 9 | 3 | 0 | 9 | 4 | 2 | 1 | 6 | **34** |
| Singularity | Assassin, Scholar, Wizard | Magic | 7 | 3 | 0 | 10 | 7 | 4 | 9 | 6 | **46** |
| Starfall | Wizard | Magic | 9 | 3 | 0 | 10 | 4 | 2 | 1 | 6 | **35** |
| Sunfall | Crusader | Holy | 9 | 3 | 3 | 6 | 7 | 2 | 1 | 3 | **34** |
| The Forbidden Chapter | Scholar | Holy | 8 | 3 | 3 | 7 | 7 | 2 | 0 | 10 | **40** |
| Thunder God | Monk | Holy | 7 | 6 | 0 | 8 | 6 | 2 | 8 | 9 | **46** |
| Time Warp | Scholar | Magic | 8 | 5 | 0 | 8 | 6 | 7 | 8 | 10 | **52** |
| Titan's Wrath | Barbarian, Gladiator | Melee | 5 | 4 | 0 | 9 | 9 | 4 | 3 | 10 | **44** |
| Wrath of the Wild | Druid | Magic | 8 | 3 | 0 | 10 | 6 | 6 | 1 | 10 | **44** |

## Archetype averages

Each archetype's average score on each axis, per category: the shape of its star. A balanced archetype has no axis near 0 and none far above the rest.

**Specials**

| Archetype | Damage | Cast time | Range | Area | Hitstun | CC | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin | 2.9 | 5.7 | 5.3 | 2.1 | 4.0 | 4.0 | 2.4 | 2.4 |
| Scholar | 3.7 | 4.6 | 3.8 | 2.7 | 4.4 | 3.3 | 2.3 | 2.1 |
| Wizard | 4.1 | 4.4 | 4.4 | 2.2 | 3.6 | 2.4 | 2.6 | 2.3 |
| Fencer | 2.6 | 5.6 | 4.7 | 1.5 | 4.4 | 1.5 | 2.2 | 2.6 |
| Monk | 4.0 | 4.7 | 3.3 | 2.8 | 4.5 | 2.2 | 2.5 | 2.9 |
| Barbarian | 4.4 | 4.1 | 2.7 | 4.1 | 4.4 | 3.0 | 4.1 | 1.5 |
| Crusader | 4.3 | 3.9 | 1.5 | 4.2 | 4.2 | 1.5 | 2.9 | 2.2 |
| Druid | 3.2 | 4.7 | 2.7 | 4.0 | 4.6 | 1.8 | 2.7 | 2.2 |
| Gladiator | 3.7 | 4.8 | 3.0 | 3.1 | 4.8 | 1.6 | 3.4 | 2.6 |
| Cleric | 2.8 | 3.3 | 2.1 | 3.2 | 4.0 | 2.2 | 2.5 | 3.0 |

**Supers**

| Archetype | Damage | Cast time | Range | Area | Hitstun | CC | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin | 5.2 | 4.2 | 3.8 | 4.0 | 4.2 | 3.7 | 4.2 | 3.3 |
| Scholar | 6.7 | 3.5 | 4.3 | 4.7 | 5.0 | 3.0 | 3.8 | 5.0 |
| Wizard | 5.7 | 4.2 | 4.2 | 4.2 | 4.8 | 3.0 | 2.5 | 4.8 |
| Fencer | 6.2 | 4.8 | 6.0 | 3.3 | 4.7 | 4.5 | 4.0 | 3.8 |
| Monk | 7.7 | 4.0 | 3.8 | 4.7 | 6.0 | 3.5 | 3.7 | 3.8 |
| Barbarian | 6.8 | 4.3 | 3.5 | 5.9 | 6.2 | 4.3 | 4.5 | 3.1 |
| Crusader | 7.0 | 4.3 | 3.2 | 5.5 | 5.0 | 2.7 | 5.2 | 3.3 |
| Druid | 4.8 | 3.8 | 4.3 | 4.7 | 5.0 | 4.0 | 2.5 | 4.2 |
| Gladiator | 7.0 | 5.2 | 4.2 | 4.2 | 4.8 | 4.5 | 4.2 | 4.0 |
| Cleric | 5.3 | 3.7 | 2.8 | 4.7 | 5.5 | 2.8 | 4.5 | 4.3 |

**Ultimates**

| Archetype | Damage | Cast time | Range | Area | Hitstun | CC | Displacement | Utility |
|---|---|---|---|---|---|---|---|---|
| Assassin | 5.7 | 6.0 | 2.0 | 7.7 | 8.7 | 6.0 | 4.7 | 6.0 |
| Scholar | 7.7 | 3.7 | 1.0 | 8.3 | 6.7 | 4.3 | 5.7 | 8.7 |
| Wizard | 8.0 | 4.0 | 0.0 | 9.3 | 6.0 | 3.3 | 6.3 | 7.0 |
| Fencer | 7.3 | 4.0 | 6.3 | 4.7 | 7.7 | 5.0 | 6.3 | 5.3 |
| Monk | 7.3 | 5.3 | 1.7 | 7.3 | 5.7 | 3.7 | 6.0 | 6.7 |
| Barbarian | 7.7 | 4.2 | 4.7 | 7.7 | 8.0 | 2.5 | 5.0 | 7.3 |
| Crusader | 8.0 | 6.0 | 2.7 | 6.3 | 6.7 | 2.0 | 1.7 | 7.0 |
| Druid | 6.3 | 6.0 | 1.7 | 7.3 | 7.0 | 5.3 | 5.0 | 9.0 |
| Gladiator | 6.3 | 3.3 | 4.0 | 6.0 | 7.7 | 5.0 | 5.0 | 9.7 |
| Cleric | 8.0 | 3.7 | 1.0 | 8.3 | 5.3 | 2.0 | 3.7 | 7.7 |
