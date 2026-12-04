# Skill tree balance pass (2026-12-04, numbers Proposed)

Ricardo asked for it after the hand-designed trees were built. Measured with `tools/skill_tree_sim.gd`, read and tuned with `tools/skill_tree_balance.py` (both in [commands.md](../commands.md)).

## How a Skill is measured
A level 30 preset of the class casts the Skill once at five training dummies (one ahead, four packed behind it; a second try with the pack 50 px nearer, the better cast counts) with a wounded ally beside it, and the sim runs 15 seconds. Each Skill is cast with its four plain nodes maxed and no capstone ("plain"), then once with each capstone.

- **Worth** of a cast = damage on the first dummy + 35% of the damage on the other four + healing.
- **Cost** of a Special = its Mana + 10 for every second of cast time. Cost of a Super = its bars.
- **The band**: a plain Skill stays between **0.5 and 2.5 times** the median worth per cost of all ten classes (a Mana point, or a bar, buys about the same in every class). Above it the damage is cut to 2.5; below it the damage is raised to 0.5 when damage is the Skill's job (not control, mobility, displacement, a buff or a heal) and the cast landed.
- **Capstones**: a Skill with a capstone stays under about **4 times** the median; the ones above were trimmed.

What the sim cannot see: the dummies never hit back and never move, so guards, taunts, thorns, pulls and anything that needs a second button press measure as nothing, and ground and summons that last get their full time on target. Read those by hand.

## Classes against each other (median worth per cost of the plain Skills, 1.0 = all classes)
| Class | Specials before | after | Supers before | after |
|---|---|---|---|---|
| Assassin | 1.0 | 1.0 | 0.8 | 0.8 |
| Barbarian | 1.2 | 1.2 | 1.3 | 1.3 |
| Cleric | 1.0 | 1.0 | 1.4 | 1.4 |
| Crusader | 1.3 | 1.3 | 1.1 | 1.1 |
| Druid | 1.1 | 1.1 | 0.6 | 0.6 |
| Gladiator | 1.0 | 1.0 | 0.5 | 0.5 |
| Monk | 0.7 | 0.7 | 0.7 | 0.7 |
| Ranger | 0.4 | 0.5 | 0.9 | 0.9 |
| Scholar | 0.8 | 0.8 | 2.1 | 2.1 |
| Wizard | 2.0 | 2.0 | 2.5 | 2.5 |

The Ranger's Specials were the weakest set and the Wizard's and Scholar's the strongest; the band pulls the ends in, it does not make the classes equal.

## Base Skills changed (worth per cost against the median)
| Class | Skill | Before | After | Damage |
|---|---|---|---|---|
| Assassin | Black Frost | 0.4 | 0.5 | 139% |
| Assassin | Ghost Kunai | 0.2 | 0.5 | 289% |
| Assassin | Shadow Clones | 9.2 | 2.3 | 25% |
| Barbarian | Colossus Fist | 3.6 | 2.5 | 71% |
| Barbarian | Titan Drop | 2.9 | 2.5 | 87% |
| Cleric | Consecrate | 5.3 | 3.4 | 64% |
| Cleric | Holy Spark | 0.5 | 0.5 | 111% |
| Crusader | Ember Censer | 0.4 | 0.5 | 112% |
| Crusader | Judgment Smite | 0.4 | 0.5 | 115% |
| Crusader | Morning Star Crush | 3.8 | 2.5 | 64% |
| Druid | Stampede (Super) | 0.2 | 0.5 | 237% |
| Gladiator | Hatchet Toss | 0.2 | 0.5 | 208% |
| Gladiator | Javelin Pin | 0.4 | 0.5 | 117% |
| Gladiator | Net Throw | 0.1 | 0.5 | 403% |
| Gladiator | Ave Imperator (Super) | 0.2 | 0.5 | 296% |
| Monk | Crescent Moon Flash | 3.6 | 2.4 | 61% |
| Monk | Saffron Ember | 0.4 | 0.5 | 109% |
| Monk | Thousand Prayers | 3.5 | 2.3 | 62% |
| Monk | Black Moon (Super) | 0.4 | 0.5 | 121% |
| Monk | Moon Reaver (Super) | 0.3 | 0.5 | 173% |
| Ranger | Backflip Shot | 0.3 | 0.5 | 151% |
| Ranger | Dead Aim | 4.5 | 2.5 | 56% |
| Ranger | Hunters Mark | 0.3 | 0.5 | 171% |
| Ranger | Mark For Death | 0.4 | 0.5 | 130% |
| Ranger | Rolling Volley | 0.3 | 0.5 | 133% |
| Ranger | Snare Wire | 0.2 | 0.5 | 261% |
| Ranger | Perfect Kill (Super) | 4.2 | 2.5 | 61% |
| Scholar | Burning Familiar | 4.5 | 2.6 | 58% |
| Scholar | Cathedral Beam | 3.3 | 2.6 | 77% |
| Scholar | Familiar Tome | 3.6 | 2.7 | 69% |
| Scholar | Last Rites (Super) | 3.4 | 2.5 | 73% |
| Wizard | Black Hole | 6.0 | 2.8 | 47% |
| Wizard | Frost Circle | 3.2 | 2.6 | 82% |
| Wizard | Gravity Well | 4.9 | 3.1 | 64% |
| Wizard | Blizzard (Super) | 3.2 | 2.7 | 86% |
| Wizard | Hyperbeam (Super) | 3.3 | 2.6 | 79% |

36 Skills. Consecrate, Gravity Well and Black Hole still sit a little above the band (2.8 to 3.4): their ground ticks for 2 or 3 damage, one less is a third off.

## Capstones trimmed (the Skill with that capstone, against the median)
| Class | Skill | Capstone | Before | After | What changed |
|---|---|---|---|---|---|
| Assassin | Eclipse | Totality (default) | 4.3 | 3.5 | Shades hit for 5, was 10 |
| Assassin | Shadow Clones | Long Night (default) | 18.4 | 3.4 | Shades last and hit 50% more, was 100% |
| Cleric | Judgment Day | Seven Seals | 8.9 | 3.8 | each pillar 20% of the blow, was 100% |
| Crusader | Avatar Of Dawn | Second Dawn (default) | 4.1 | 3.3 | the second burst at 35%, was 60% |
| Crusader | Templar Storm | Hundred Blows | 9.8 | 4.6 | each repeat costs 30 Mana, was 10 |
| Monk | Thousand Prayers | Open Palm (default) | 5.9 | 3.7 | 4 Health for each enemy struck, was 8 |
| Ranger | Dead Aim | Held Breath (default) | 7.7 | 3.5 | +60% damage, was +100% |
| Scholar | Burning Familiar | Inferno (default) | 15.8 | 4.1 | fire patches 40% for 3 s -> 6% for 1 s |
| Wizard | Ember Motes | Ember Sprites | 7.2 | 3.6 | each mote hits 5 times, was 10 |
| Wizard | Flame Stride | Wildfire (default) | 5.4 | 3.1 | starts 10% wider and grows 10 px a second, was 20% and 30 px |
| Wizard | Frost Circle | Shattering Ice (default) | 4.8 | 3.5 | end burst 2x its damage, was 3x |
| Wizard | Frost Circle | Frozen Ground | 6.4 | 3.5 | lasts 30% longer, was twice as long |
| Wizard | Gravity Well | Crushing Well (default) | 7.7 | 3.5 | end burst 1x its damage, was 4x |
| Wizard | Hyperbeam | Overload | 9.7 | 3.9 | +40% damage, was +150% |

Hundred Blows is still about 4.6: the sim only counts the Mana of its first two seconds, so its real cost is higher than measured.

## Left alone, for Ricardo to judge
- **Revives measure as huge heals** (Divine Resurrection / Martyr's Gift, Samsara / Nirvana): the ally in the sim has a giant Health bar. Not a real outlier.
- **Capstones that turn a single hit into an area hit** (Force Wave, Thunder Hook, Bowling, Returning Blades, Verdict for All) are worth 2.4 to 3.8 times their plain Skill against a pack, by design; in absolute terms they stay inside the band.
- **Skills that do nothing in this sim** (Juggernaut, Unbreakable, Unyielding Gladiator, Wolf Form, Hunter's Shadow Step, Assassinate, Final Contract, Hunter's Verdict): buffs, steps and Skills that need a mark, a back or a wounded target.
- **Capstones that trade damage for healing or safety** read as weaker (104 of 510 are under 0.9 times their plain Skill); most are that trade (Nurse Owl, Bodyguards, Blink), a few may be real misses (Druid Pounce and Thorn Hide measured no damage).
- **Classes are not equal**: see the table above.


## Classes pulled toward each other (second step, Ricardo 2026-12-04: "Only the far ends", numbers Proposed)
A class whose own median sat outside 0.7 to 1.5 times the median of all classes had the damage of all its Specials, or all its Supers, scaled to the edge (`skill_tree_balance.py --level 0.7 1.5 --apply`, twice): Wizard Specials x0.75 and Supers x0.49, Scholar Supers x0.70, Ranger Specials x1.38, Gladiator Supers x1.43, Druid Supers x1.14. Small damage numbers move in whole steps, so a class lands near the edge, not on it.

| Class | Specials before | after | Supers before | after |
|---|---|---|---|---|
| Assassin | 1.0 | 1.0 | 0.8 | 0.8 |
| Barbarian | 1.2 | 1.2 | 1.3 | 1.3 |
| Cleric | 1.0 | 1.2 | 1.4 | 1.6 |
| Crusader | 1.3 | 1.3 | 1.1 | 1.1 |
| Druid | 1.1 | 1.1 | 0.6 | 0.7 |
| Gladiator | 1.0 | 1.0 | 0.5 | 0.7 |
| Monk | 0.7 | 0.7 | 0.7 | 0.6 |
| Ranger | 0.5 | 0.7 | 0.9 | 0.9 |
| Scholar | 0.8 | 0.8 | 2.1 | 1.6 |
| Wizard | 2.0 | 1.5 | 2.5 | 1.5 |

## After the weapon scaling change (same day)
"Weapons carry the scaling" (#1116) landed between the two steps and moved ten base Skills out of the band and the Cleric's Supers to 1.9. One more pass of both tools brought them back (Viper Nest, Eclipse, Miracle, Divine Resurrection, Burning Ground, Thousand Prayers, Cathedral Beam down; Raging Bull and Black Moon up; Moon Reaver stays at 0.4, more would kill a training dummy in one cast and its worth is in the Orbit capstone; Cleric Supers x0.80, Gladiator Supers x1.17), and Moon Reaver's Orbit lasts 6 seconds, was 8. Every class now sits between 0.7 and 1.6. Still a little high with their capstone: Fan of Blades / Returning Blades (4.9), Miracle / Wrath (4.5), Lexicon Storm / Wandering Storm (4.3). **Rerun both tools after any change to stat or weapon scaling.**
