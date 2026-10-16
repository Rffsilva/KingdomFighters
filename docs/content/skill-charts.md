# Skill Charts

Every Skill's **star chart** values (see the [Skill design guide](../design/skill-design-guide.md)), so the next Skill can be compared with what each archetype already has. The `create-skill` Claude skill uses it to compare every new Skill.

Axes: **Dmg** Damage, **Cast** Cast time, **Rng** Range, **Area**, **Hit** Hitstun, **CC**, **Disp** Displacement, **Util** Utility, **Poise** (Specials only). **Budget** is the sum.

Scale: each axis is 0 to 10 (the user, 2026-10-16); Poise is light 0, medium 3, heavy 6 (the user).

**Generated**: `python3 tools/skill_chart.py` scores every Skill a preset learns or the Training Room offers from its data and rewrites the tables below. Run it after adding or changing a Skill. The breakpoints that turn the numbers into scores are at the top of the script (**Proposed**, set so the built Skills spread over the scale); an attack Skill is scored against a reference weapon with 15 base damage. Archetypes lists the presets that learn the Skill; "prototype" Skills are only in the Training Room's Character tab.

## Specials

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Poise | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Faith | Cleric | Holy | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | **10** |
| Arcane Beam | Wizard | Magic | 5 | 5 | 6 | 2 | 3 | 0 | 1 | 0 | 3 | **25** |
| Arcane Lance | Wizard | Magic | 8 | 2 | 8 | 1 | 6 | 0 | 4 | 0 | 6 | **35** |
| Arcane Nova | Wizard | Magic | 4 | 4 | 0 | 7 | 3 | 0 | 7 | 0 | 3 | **28** |
| Arcane Orb | Wizard | Magic | 6 | 4 | 7 | 2 | 3 | 0 | 1 | 0 | 0 | **23** |
| Arcane Rune | Scholar, Wizard | Magic | 3 | 5 | 3 | 3 | 6 | 0 | 3 | 0 | 3 | **26** |
| Arrow Rain | Fencer | Ranged | 3 | 4 | 3 | 5 | 4 | 0 | 1 | 0 | 3 | **23** |
| Ascending Dragon | Monk | Ranged | 8 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **35** |
| Barkskin | Druid | Magic | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **12** |
| Benediction | Cleric | Holy | 3 | 4 | 0 | 7 | 4 | 0 | 6 | 5 | 3 | **32** |
| Blightspore | Druid | Magic | 7 | 5 | 6 | 3 | 2 | 6 | 1 | 0 | 0 | **30** |
| Blink | Assassin, Wizard | Magic | 0 | 9 | 4 | 0 | 0 | 0 | 0 | 3 | 0 | **16** |
| Boulder Toss | Barbarian, Druid | Neutral | 5 | 3 | 6 | 2 | 5 | 0 | 5 | 0 | 6 | **32** |
| Briar Ward | Druid | Magic | 3 | 6 | 1 | 7 | 4 | 0 | 2 | 0 | 3 | **26** |
| Burning Charge | Crusader | Melee | 6 | 6 | 3 | 4 | 5 | 2 | 5 | 0 | 3 | **34** |
| Censer Storm | Crusader | Melee | 6 | 5 | 0 | 7 | 3 | 0 | 1 | 0 | 3 | **25** |
| Chains of Penance | Cleric | Holy | 5 | 5 | 7 | 2 | 6 | 4 | 8 | 0 | 3 | **40** |
| Circle of Warding | Scholar | Holy | 6 | 6 | 0 | 6 | 4 | 0 | 2 | 0 | 3 | **27** |
| Consecrated Ground | Cleric | Holy | 3 | 4 | 1 | 6 | 3 | 0 | 0 | 0 | 0 | **17** |
| Creeping Sigil | Scholar | Magic | 5 | 5 | 7 | 3 | 4 | 0 | 2 | 0 | 3 | **29** |
| Crimson Gash | Gladiator | Melee | 5 | 6 | 1 | 4 | 3 | 4 | 1 | 0 | 3 | **27** |
| Crowd's Roar | Gladiator | Neutral | 0 | 3 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **9** |
| Cyclone Slash | Barbarian, Gladiator | Melee | 5 | 5 | 0 | 7 | 5 | 0 | 5 | 0 | 6 | **33** |
| Dragon Punch | prototype | Melee | 6 | 3 | 1 | 4 | 5 | 0 | 8 | 0 | 6 | **33** |
| Earthquake | Barbarian, Druid | Melee | 3 | 2 | 0 | 8 | 7 | 0 | 3 | 0 | 3 | **26** |
| En Garde | Fencer | Neutral | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **13** |
| Entangling Roots | Druid | Magic | 2 | 5 | 5 | 3 | 7 | 4 | 0 | 0 | 3 | **29** |
| Falling Star | Crusader | Melee | 6 | 3 | 3 | 7 | 6 | 0 | 5 | 0 | 6 | **36** |
| Feint Step | Fencer | Neutral | 0 | 10 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | **12** |
| Feral Pounce | Druid | Melee | 2 | 7 | 3 | 4 | 5 | 0 | 4 | 0 | 3 | **28** |
| Fireball | prototype | Magic | 2 | 6 | 9 | 1 | 2 | 0 | 2 | 0 | 0 | **22** |
| Flèche | Fencer | Ranged | 2 | 8 | 3 | 2 | 4 | 0 | 2 | 0 | 3 | **24** |
| Frost Crescent | Assassin | Magic | 3 | 6 | 7 | 3 | 4 | 8 | 1 | 0 | 3 | **35** |
| Glyph Bolt | Scholar | Magic | 3 | 8 | 8 | 1 | 3 | 0 | 2 | 0 | 0 | **25** |
| Ground Slam | Barbarian, Crusader, Druid | Melee | 6 | 3 | 2 | 5 | 5 | 0 | 5 | 0 | 6 | **32** |
| Hallowed Embers | Crusader | Holy | 7 | 5 | 2 | 5 | 3 | 2 | 0 | 0 | 0 | **24** |
| Headsman's Cleave | Gladiator | Melee | 5 | 2 | 3 | 4 | 6 | 0 | 5 | 0 | 6 | **31** |
| Heal | Cleric, Crusader, Monk, Scholar | Holy | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **8** |
| Heartseeker | Fencer | Ranged | 4 | 3 | 10 | 1 | 6 | 0 | 4 | 0 | 6 | **34** |
| Hoarfrost Sigil | Assassin | Magic | 2 | 5 | 2 | 3 | 6 | 8 | 0 | 0 | 3 | **29** |
| Holy Pillar | Cleric, Crusader, Monk, Scholar | Holy | 3 | 5 | 2 | 4 | 6 | 0 | 0 | 0 | 3 | **23** |
| Hurled Hatchet | Gladiator | Ranged | 3 | 7 | 8 | 1 | 4 | 0 | 2 | 0 | 3 | **28** |
| Inscribed Ward | Scholar | Holy | 2 | 5 | 0 | 6 | 4 | 0 | 5 | 5 | 3 | **30** |
| Iron Skin | Barbarian | Neutral | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **11** |
| Leap Slam | Barbarian | Melee | 5 | 3 | 3 | 6 | 6 | 0 | 5 | 0 | 6 | **34** |
| Lightning Dash | Monk | Neutral | 3 | 9 | 3 | 4 | 6 | 0 | 0 | 2 | 3 | **30** |
| Lumen Shard | Cleric | Holy | 2 | 8 | 8 | 1 | 2 | 0 | 2 | 0 | 0 | **23** |
| Lunge | Gladiator | Melee | 3 | 8 | 3 | 2 | 4 | 0 | 2 | 0 | 3 | **25** |
| Magic Missile | Assassin, Scholar, Wizard | Magic | 3 | 8 | 9 | 0 | 2 | 0 | 1 | 0 | 0 | **23** |
| Mana Surge | Wizard | Magic | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **11** |
| Miracle of Mending | Cleric | Holy | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 0 | **8** |
| Passata Sotto | Fencer | Ranged | 2 | 8 | 3 | 4 | 6 | 0 | 0 | 3 | 3 | **29** |
| Pillar of Judgment | Cleric | Holy | 3 | 2 | 3 | 5 | 7 | 0 | 4 | 0 | 6 | **30** |
| Pinning Shot | Fencer, Gladiator, Monk | Ranged | 5 | 4 | 10 | 1 | 8 | 4 | 0 | 0 | 6 | **38** |
| Reaping Gale | Monk | Ranged | 4 | 5 | 8 | 2 | 4 | 0 | 3 | 0 | 3 | **29** |
| Reaping Hook | Gladiator | Melee | 5 | 6 | 2 | 2 | 6 | 4 | 5 | 0 | 3 | **33** |
| Repulse | Wizard | Magic | 1 | 6 | 0 | 7 | 4 | 0 | 7 | 0 | 3 | **28** |
| Retreating Shot | Assassin, Fencer, Monk | Ranged | 2 | 8 | 9 | 0 | 3 | 0 | 1 | 0 | 0 | **23** |
| Rime Knife | Assassin | Ranged | 2 | 8 | 7 | 1 | 2 | 8 | 1 | 0 | 0 | **29** |
| Riposte | Fencer | Ranged | 3 | 5 | 1 | 2 | 5 | 0 | 6 | 1 | 6 | **29** |
| Sacred Rebuke | Cleric | Holy | 4 | 3 | 0 | 7 | 5 | 0 | 7 | 1 | 3 | **30** |
| Sacred Rune | Scholar | Holy | 2 | 6 | 2 | 4 | 5 | 0 | 3 | 0 | 3 | **25** |
| Shadow Step | Assassin | Magic | 2 | 8 | 4 | 4 | 4 | 0 | 0 | 3 | 3 | **28** |
| Shatter | Assassin | Magic | 5 | 5 | 0 | 7 | 5 | 0 | 5 | 0 | 6 | **33** |
| Shoulder Charge | Barbarian, Crusader, Gladiator | Melee | 4 | 6 | 3 | 4 | 5 | 0 | 6 | 0 | 3 | **31** |
| Skull Splitter | Barbarian | Melee | 6 | 2 | 4 | 3 | 6 | 0 | 5 | 0 | 6 | **32** |
| Snap Shot | Fencer | Ranged | 2 | 9 | 8 | 0 | 2 | 0 | 1 | 0 | 0 | **22** |
| Spark | Assassin, Scholar, Wizard | Magic | 1 | 9 | 7 | 0 | 1 | 0 | 1 | 0 | 0 | **19** |
| Stomp | Barbarian, Crusader, Druid, Gladiator | Neutral | 2 | 8 | 0 | 6 | 3 | 0 | 4 | 0 | 3 | **26** |
| Thorn Lash | Druid | Magic | 1 | 7 | 4 | 2 | 3 | 0 | 4 | 0 | 0 | **21** |
| Thunderclap Palm | Monk | Holy | 6 | 6 | 0 | 6 | 5 | 0 | 7 | 0 | 3 | **33** |
| War Cry | Barbarian, Crusader | Melee | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | **10** |
| Whirling Reap | Monk | Ranged | 5 | 5 | 0 | 7 | 5 | 0 | 2 | 0 | 6 | **30** |
| Wraith Thrust | Assassin | Ranged | 5 | 6 | 4 | 3 | 4 | 0 | 5 | 1 | 3 | **31** |
| Zephyr Step | Monk | Neutral | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | **11** |

## Supers

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Aegis of Flame | Crusader | Holy | 6 | 6 | 0 | 7 | 4 | 0 | 1 | 6 | **30** |
| Afterimage | Fencer | Ranged | 6 | 6 | 4 | 5 | 5 | 0 | 1 | 3 | **30** |
| Arcane Barrage | Scholar, Wizard | Magic | 7 | 4 | 8 | 1 | 5 | 0 | 5 | 2 | **32** |
| Arcane Storm | Wizard | Magic | 6 | 5 | 0 | 8 | 4 | 0 | 1 | 2 | **26** |
| Arrow Storm | Fencer | Ranged | 5 | 3 | 4 | 6 | 4 | 0 | 1 | 3 | **26** |
| Avalanche | Barbarian, Druid | Melee | 8 | 3 | 6 | 4 | 5 | 0 | 3 | 2 | **31** |
| Axe Storm | Gladiator | Ranged | 6 | 3 | 7 | 3 | 4 | 0 | 4 | 2 | **29** |
| Barrage | prototype | Melee | 8 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **34** |
| Bear Form | Druid | Magic | 4 | 5 | 0 | 7 | 5 | 0 | 5 | 8 | **34** |
| Berserker Rush | Barbarian, Gladiator | Melee | 7 | 6 | 5 | 4 | 4 | 0 | 2 | 1 | **29** |
| Binding Litany | Scholar | Holy | 8 | 5 | 1 | 5 | 6 | 0 | 8 | 1 | **34** |
| Bolt Storm | Fencer | Ranged | 7 | 3 | 9 | 2 | 3 | 0 | 5 | 2 | **31** |
| Bone Crusher | Barbarian, Crusader, Gladiator | Melee | 7 | 3 | 1 | 5 | 6 | 0 | 8 | 2 | **32** |
| Cleansing Fire | Crusader | Holy | 10 | 2 | 8 | 5 | 3 | 2 | 4 | 3 | **37** |
| Divine Verdict | Crusader | Melee | 7 | 3 | 2 | 8 | 7 | 0 | 8 | 2 | **37** |
| Earthsplitter | Barbarian, Crusader, Druid, Gladiator | Melee | 8 | 2 | 7 | 4 | 4 | 0 | 3 | 3 | **31** |
| Flagellant's Fury | Cleric | Holy | 9 | 5 | 2 | 4 | 6 | 0 | 9 | 1 | **36** |
| Frost Flurry | Assassin | Ranged | 8 | 5 | 1 | 4 | 5 | 0 | 8 | 1 | **32** |
| Frozen Waltz | Assassin | Ranged | 8 | 4 | 2 | 5 | 5 | 0 | 8 | 2 | **34** |
| Gale Arrow | Fencer | Ranged | 5 | 3 | 9 | 3 | 5 | 0 | 6 | 2 | **33** |
| Gale of the Ninth Heaven | Monk | Holy | 8 | 2 | 7 | 5 | 4 | 0 | 3 | 3 | **32** |
| Hail of Knives | Assassin | Magic | 7 | 3 | 8 | 3 | 3 | 0 | 4 | 2 | **30** |
| Heartwood Impaler | Druid | Melee | 6 | 4 | 3 | 3 | 7 | 0 | 2 | 2 | **27** |
| Hundred Hands of Heaven | Monk | Ranged | 9 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **35** |
| Hymn of the Faithful | Cleric | Holy | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 9 | **16** |
| Impaler | Gladiator | Melee | 6 | 3 | 2 | 4 | 6 | 0 | 9 | 2 | **32** |
| Mantra of the Thunder King | Monk | Holy | 7 | 2 | 3 | 6 | 7 | 0 | 5 | 4 | **34** |
| Meteor | Scholar, Wizard | Magic | 7 | 1 | 4 | 6 | 7 | 0 | 5 | 4 | **34** |
| Mirror Step | Assassin, Wizard | Magic | 6 | 5 | 4 | 7 | 7 | 0 | 5 | 4 | **38** |
| Mountain Breaker | Barbarian | Melee | 7 | 1 | 3 | 7 | 7 | 0 | 6 | 5 | **36** |
| Prismatic Ray | Wizard | Magic | 9 | 2 | 9 | 3 | 4 | 0 | 1 | 2 | **30** |
| Ray of Absolution | Cleric | Holy | 8 | 2 | 8 | 4 | 3 | 0 | 5 | 3 | **33** |
| Reaper's Tempest | Monk | Ranged | 7 | 6 | 3 | 5 | 5 | 0 | 1 | 3 | **30** |
| Sanctuary | Cleric | Holy | 4 | 5 | 0 | 8 | 7 | 0 | 7 | 5 | **36** |
| Scripture | Scholar | Holy | 6 | 5 | 0 | 7 | 3 | 0 | 1 | 8 | **30** |
| Seraph's Descent | Cleric | Holy | 7 | 2 | 3 | 7 | 7 | 0 | 6 | 4 | **36** |
| Sigil of Judgment | Scholar | Holy | 8 | 2 | 4 | 6 | 5 | 0 | 0 | 4 | **29** |
| Skyward Dragon | Monk | Ranged | 7 | 4 | 1 | 4 | 6 | 0 | 3 | 1 | **26** |
| Spirit Stampede | Druid | Magic | 5 | 3 | 7 | 4 | 4 | 0 | 4 | 2 | **29** |
| Strangling Briars | Druid | Magic | 7 | 3 | 3 | 6 | 4 | 4 | 1 | 2 | **30** |
| Sunfall Palm | Monk | Holy | 9 | 2 | 8 | 4 | 3 | 0 | 5 | 3 | **34** |
| Super Fireball | prototype | Magic | 7 | 2 | 8 | 4 | 3 | 0 | 5 | 3 | **32** |
| Thousand Cuts | Fencer | Ranged | 6 | 4 | 1 | 4 | 6 | 0 | 8 | 1 | **30** |
| Thousand Verses | Scholar | Magic | 8 | 3 | 9 | 3 | 3 | 0 | 4 | 2 | **32** |
| Time Slip | Assassin, Wizard | Magic | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 8 | **16** |
| Triune Pillars | Cleric | Holy | 7 | 3 | 4 | 5 | 6 | 0 | 5 | 2 | **32** |
| Twin Fangs | Fencer | Ranged | 7 | 5 | 9 | 0 | 5 | 0 | 5 | 2 | **33** |
| Whirlwind | Barbarian, Gladiator | Melee | 7 | 6 | 3 | 5 | 5 | 0 | 1 | 3 | **30** |
| Winter Moon | Assassin | Magic | 7 | 2 | 8 | 5 | 4 | 0 | 4 | 3 | **33** |
| Zealot's Fury | Crusader | Melee | 7 | 5 | 1 | 4 | 6 | 0 | 9 | 1 | **33** |

## Ultimates

| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | CC | Disp | Util | Budget |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Absolute Zero | Assassin | Magic | 6 | 5 | 0 | 9 | 10 | 0 | 0 | 3 | **33** |
| Archmage | Wizard | Magic | 5 | 5 | 0 | 8 | 7 | 0 | 7 | 10 | **42** |
| Arrow Eclipse | Fencer | Ranged | 8 | 2 | 4 | 8 | 5 | 0 | 1 | 4 | **32** |
| Cataclysm | Barbarian | Melee | 9 | 2 | 0 | 10 | 5 | 0 | 2 | 6 | **34** |
| Crusade | Crusader | Melee | 5 | 9 | 5 | 4 | 9 | 0 | 3 | 10 | **45** |
| Deadeye | Fencer | Ranged | 3 | 5 | 10 | 2 | 9 | 0 | 7 | 10 | **46** |
| Divine Intervention | Cleric | Holy | 5 | 4 | 0 | 9 | 7 | 0 | 8 | 10 | **43** |
| Execution | Gladiator | Melee | 7 | 4 | 4 | 5 | 10 | 0 | 7 | 10 | **47** |
| Eye of the Storm | Monk | Holy | 8 | 3 | 0 | 10 | 7 | 0 | 9 | 5 | **42** |
| Heaven's Verdict | Cleric | Holy | 9 | 3 | 3 | 7 | 5 | 0 | 1 | 9 | **37** |
| Nightfall Execution | Assassin | Ranged | 7 | 9 | 6 | 4 | 9 | 0 | 3 | 10 | **48** |
| Nirvana Rush | Monk | Ranged | 7 | 5 | 5 | 4 | 5 | 0 | 1 | 8 | **35** |
| Perfect Duel | Fencer | Ranged | 8 | 5 | 5 | 4 | 10 | 0 | 9 | 4 | **45** |
| Pollice Verso | Gladiator | Ranged | 7 | 2 | 8 | 4 | 5 | 0 | 5 | 10 | **41** |
| Primal Hunt | Druid | Melee | 3 | 9 | 5 | 4 | 9 | 0 | 3 | 10 | **43** |
| Pyre | Crusader | Holy | 10 | 6 | 0 | 9 | 4 | 0 | 1 | 8 | **38** |
| Rage Grab | Barbarian | Neutral | 5 | 9 | 5 | 4 | 9 | 0 | 4 | 10 | **46** |
| Rebirth of the Grove | Druid | Magic | 5 | 4 | 0 | 8 | 7 | 0 | 7 | 8 | **39** |
| Requiem of Light | Cleric | Holy | 8 | 2 | 0 | 9 | 5 | 0 | 1 | 6 | **31** |
| Singularity | Assassin, Scholar, Wizard | Magic | 8 | 2 | 0 | 10 | 7 | 0 | 9 | 6 | **42** |
| Starfall | Wizard | Magic | 8 | 2 | 0 | 10 | 5 | 0 | 1 | 6 | **32** |
| Sunfall | Crusader | Holy | 8 | 2 | 3 | 6 | 7 | 0 | 1 | 3 | **30** |
| The Forbidden Chapter | Scholar | Holy | 8 | 2 | 3 | 7 | 7 | 0 | 0 | 10 | **37** |
| Thunder God | Monk | Holy | 5 | 4 | 0 | 8 | 7 | 0 | 6 | 10 | **40** |
| Time Warp | Scholar | Magic | 5 | 3 | 0 | 8 | 7 | 0 | 6 | 10 | **39** |
| Titan's Wrath | Barbarian, Gladiator | Melee | 5 | 4 | 0 | 9 | 9 | 0 | 3 | 10 | **40** |
| Wrath of the Wild | Druid | Magic | 8 | 2 | 0 | 10 | 5 | 0 | 1 | 10 | **36** |
