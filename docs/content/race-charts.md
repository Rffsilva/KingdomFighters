# Race Charts

Every race's **star chart** (see the [races design](../design/races.md)), scored against the budget so no race ends up better than the others without a price. Humans are 100% on every stat and the frame of reference.

**Generated**: `python3 tools/race_chart.py` rewrites this page from `data/races/` and `data/units/`. Run it after adding or changing a race or a unit type; `python3 tools/race_chart.py --check` fails when a race is out of budget, and `tests/test_races.gd` checks the same rules on every race.

## The budget

The budget is **flexible** (decided 2026-10-24): the stats are not worth the same, so each has a weight (**Proposed**, in `data/races/budget.tres`), in points per percent away from the humans' 100%. A race's **net** is its stats' points added up (humans: 0). The passive is flavor and sits outside the budget.

| Stat | What it multiplies | Points per 1% |
|---|---|---|
| Health | the amount of Health | 10 |
| Mana | Mana and its regeneration | 5 |
| Stamina | Stamina and its regeneration | 8 |
| Spirit | the Super gauge's capacity and how fast it fills | 5 |
| Damage | all damage dealt | 15 |
| Speed | movement and action speed, on top of Speed | 12 |
| Size | the body, its hitbox and the reach of attacks and Skills | 3 |
| Carry Weight | carry capacity, so how heavy an armor | 4 |

Rules checked (flags):

- **Net** within **±60** points of the humans (a race is neither strictly better nor strictly worse).
- **Every benefit has a con**: any stat over 100% needs at least 1 stat under 100%.
- Every stat within **50% to 200%**.
- Every race but the humans has a **passive**.

## Races

| Race | Health | Mana | Stamina | Spirit | Damage | Speed | Size | Carry Weight | Benefits | Cons | Net | Passive | Flags |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Human | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | +0 | 0 | **+0** | — | — |
| Demon | 70% | 150% | 80% | 130% | 120% | 90% | 100% | 60% | +700 | -740 | **-40** | Searing Touch: Their hits set whoever they hit on fire, unless an attack has a status of its own or the target already has one. | — |
| Dragonkin | 130% | 60% | 80% | 100% | 118% | 80% | 125% | 100% | +645 | -600 | **+45** | Dragon Scales: A dragonkin takes 10% less damage from every hit. | — |
| Goblin | 90% | 130% | 100% | 80% | 90% | 120% | 80% | 100% | +390 | -410 | **-20** | Slippery: Their dash goes 20% faster. | — |
| Orc | 115% | 60% | 110% | 70% | 105% | 90% | 110% | 130% | +455 | -470 | **-15** | Bloodrage: Under half Health, an orc deals 25% more damage. | — |
| Skeleton | 70% | 60% | 140% | 60% | 115% | 100% | 100% | 130% | +665 | -700 | **-35** | Rattling Bones: When defeated, falls in a pile of bones and gets up again after 5 seconds with half its Health, unless the bones are hit first. | — |
| Troll | 140% | 50% | 100% | 60% | 100% | 80% | 140% | 150% | +720 | -690 | **+30** | Regeneration: A troll regains 1% of its Health every second. | — |

### Star charts

Each block is 10%; the first 10 blocks are the humans' 100%.

**Human**

```
Health        ██████████··········  100%  +0
Mana          ██████████··········  100%  +0
Stamina       ██████████··········  100%  +0
Spirit        ██████████··········  100%  +0
Damage        ██████████··········  100%  +0
Speed         ██████████··········  100%  +0
Size          ██████████··········  100%  +0
Carry Weight  ██████████··········  100%  +0
```

**Demon**

```
Health        ███████·············   70%  -300
Mana          ███████████████·····  150%  +250
Stamina       ████████············   80%  -160
Spirit        █████████████·······  130%  +150
Damage        ████████████········  120%  +300
Speed         █████████···········   90%  -120
Size          ██████████··········  100%  +0
Carry Weight  ██████··············   60%  -160
```

**Dragonkin**

```
Health        █████████████·······  130%  +300
Mana          ██████··············   60%  -200
Stamina       ████████············   80%  -160
Spirit        ██████████··········  100%  +0
Damage        ████████████········  118%  +270
Speed         ████████············   80%  -240
Size          ████████████········  125%  +75
Carry Weight  ██████████··········  100%  +0
```

**Goblin**

```
Health        █████████···········   90%  -100
Mana          █████████████·······  130%  +150
Stamina       ██████████··········  100%  +0
Spirit        ████████············   80%  -100
Damage        █████████···········   90%  -150
Speed         ████████████········  120%  +240
Size          ████████············   80%  -60
Carry Weight  ██████████··········  100%  +0
```

**Orc**

```
Health        ████████████········  115%  +150
Mana          ██████··············   60%  -200
Stamina       ███████████·········  110%  +80
Spirit        ███████·············   70%  -150
Damage        ██████████··········  105%  +75
Speed         █████████···········   90%  -120
Size          ███████████·········  110%  +30
Carry Weight  █████████████·······  130%  +120
```

**Skeleton**

```
Health        ███████·············   70%  -300
Mana          ██████··············   60%  -200
Stamina       ██████████████······  140%  +320
Spirit        ██████··············   60%  -200
Damage        ████████████········  115%  +225
Speed         ██████████··········  100%  +0
Size          ██████████··········  100%  +0
Carry Weight  █████████████·······  130%  +120
```

**Troll**

```
Health        ██████████████······  140%  +400
Mana          █████···············   50%  -250
Stamina       ██████████··········  100%  +0
Spirit        ██████··············   60%  -200
Damage        ██████████··········  100%  +0
Speed         ████████············   80%  -240
Size          ██████████████······  140%  +120
Carry Weight  ███████████████·····  150%  +200
```

## Unit types

Unit types change a few numbers and what a unit can do. Their percents **stack** on the race's: an Elite human is 130% of a human's size, an Elite goblin 130% of a goblin's (**Proposed** numbers, a first pass).

| Unit | Health | Damage | Speed | Size | Poise breaks on | Can do |
|---|---|---|---|---|---|---|
| Fighter | 100% | 100% | 100% | 100% | any attack | light, medium, heavy; blocks; dodges; Skills; Mana; Super gauge |
| Grunt | 50% | 100% | 80% | 85% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Champion | 150% | 100% | 75% | 115% | mediums and up | light, medium, heavy; can't block; dodges; no Skills; no Mana; no Super gauge |
| Elite | 300% | 100% | 70% | 130% | heavies and up | light, medium, heavy; blocks; dodges; no Skills; no Mana; no Super gauge |
| Ash Double | 40% | 100% | 115% | 100% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Bomb Larva | 120% | 0% | 1% | 70% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Collector | 450% | 0% | 1% | 85% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Vexara the Ashen Witch | 700% | 100% | 78% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Forgeborn Axel | 850% | 100% | 68% | 175% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Lady Brimstone | 680% | 100% | 85% | 135% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Cinderwick the Contractor | 720% | 100% | 95% | 140% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Azrakul the Forgelord | 850% | 100% | 72% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Ashen Magistrate | 780% | 100% | 70% | 165% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Malphas the Pit Warden | 900% | 100% | 72% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Zul'Vahar, the Ember Crown | 6527% | 100% | 30% | 340% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Dragon Egg | 90% | 0% | 1% | 80% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Aurelion, the Sky-Father | 5847% | 100% | 35% | 380% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Skarn the Ember Drake | 850% | 100% | 74% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Emberquill the Cinder Mother | 2558% | 100% | 80% | 190% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Nyssara the Frost Wyrm | 850% | 100% | 72% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Wyrm-Priest Ossuun | 2558% | 100% | 75% | 160% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Skaldrake the Storm Drake | 2558% | 100% | 85% | 210% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Glacial Vael | 2558% | 100% | 70% | 215% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Vyrathax the Elder Wyrm | 900% | 100% | 70% | 175% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Forge Anvil | 70% | 100% | 1% | 110% | any attack | light; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Frost Crystal | 220% | 0% | 1% | 90% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Boom the Bomb King | 900% | 100% | 60% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Old Fenwick Trapwright | 650% | 100% | 45% | 120% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Gutrot the Cart Baron | 800% | 100% | 70% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Zhog the Hexmaster | 600% | 100% | 90% | 110% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Mazka Flamecaller | 600% | 100% | 90% | 110% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Skrabba, the Hoard Mother | 13473% | 100% | 30% | 320% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Snaggle the Pit Queen | 700% | 100% | 85% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Gruk Crown-of-Nails | 1000% | 100% | 70% | 200% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Gold Plate | 400% | 0% | 1% | 90% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Grease Blob | 40% | 0% | 100% | 60% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Hex Acolyte | 40% | 100% | 100% | 85% | any attack | light; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Soul Thrall | 45% | 100% | 100% | 80% | any attack | light; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Moss Patch | 800% | 0% | 1% | 70% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Offering Cart | 300% | 0% | 1% | 100% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Open Grave | 800% | 0% | 1% | 70% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Grasha the Bonecaller | 700% | 100% | 78% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Brakka Skullbanner | 900% | 100% | 80% | 165% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Siege Catapult | 250% | 0% | 1% | 150% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Hakka's Escort | 300% | 100% | 100% | 115% | mediums and up | light, heavy; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Gorrek Cleaver-Twin | 520% | 100% | 95% | 140% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Gor'Thak, the Red Maw | 6750% | 100% | 30% | 340% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Banner Guard | 140% | 100% | 100% | 100% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Bloodrage Hakka | 850% | 100% | 85% | 155% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Pikeman | 100% | 0% | 1% | 105% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Shieldbearer | 100% | 0% | 1% | 110% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Dukar Ironjaw the Siege Breaker | 1000% | 100% | 68% | 175% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Standard Bearer | 150% | 0% | 1% | 115% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Gorrek's Twin | 520% | 100% | 95% | 140% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Urzha Warchanter | 820% | 100% | 90% | 135% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Throk Bloodaxe | 900% | 100% | 75% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Wolf Rider | 100% | 0% | 1% | 120% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Piglet | 30% | 100% | 125% | 60% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Ritual Fire | 800% | 0% | 1% | 70% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| The Bone King | 700% | 100% | 65% | 190% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Bone Cartographer | 680% | 100% | 85% | 130% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Hollow Choir | 700% | 100% | 80% | 140% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Grave Knight | 1000% | 100% | 75% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Knell the Gravedigger | 720% | 100% | 75% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Lich | 800% | 100% | 85% | 115% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Sir Marrow-and-Wren | 650% | 100% | 95% | 120% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Morwen, the Hollow Queen | 66315% | 100% | 30% | 300% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Hand of the Heap | 1500% | 0% | 1% | 160% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Spirit Totem | 80% | 100% | 1% | 120% | any attack | light; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Storm Rod | 160% | 0% | 1% | 90% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Murkgut the Bog Troll | 1000% | 100% | 70% | 180% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Boulder | 1000% | 0% | 1% | 100% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Boulderchin | 900% | 100% | 65% | 180% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Cauldron | 5000% | 0% | 1% | 110% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Frostgrim the Ice Troll | 1050% | 100% | 66% | 185% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Old Greasetooth | 900% | 100% | 70% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Mossback | 1000% | 100% | 60% | 185% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Mogrash the Mountain | 1100% | 100% | 65% | 185% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Stalagmaw | 950% | 100% | 62% | 190% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Ulgrim, the Mountain | 8035% | 100% | 30% | 360% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| War Drum | 800% | 0% | 1% | 80% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Wing Pinion | 260% | 0% | 1% | 150% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Wyrmling | 140% | 100% | 125% | 70% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |

### Race and unit together

The percents a unit of each race ends up with (race × unit).

| Race | Unit | Health | Damage | Speed | Size |
|---|---|---|---|---|---|
| Human | Fighter | 100% | 100% | 100% | 100% |
| Human | Grunt | 50% | 100% | 80% | 85% |
| Human | Champion | 150% | 100% | 75% | 115% |
| Human | Elite | 300% | 100% | 70% | 130% |
| Human | Ash Double | 40% | 100% | 115% | 100% |
| Human | Bomb Larva | 120% | 0% | 1% | 70% |
| Human | Collector | 450% | 0% | 1% | 85% |
| Human | Vexara the Ashen Witch | 700% | 100% | 78% | 150% |
| Human | Forgeborn Axel | 850% | 100% | 68% | 175% |
| Human | Lady Brimstone | 680% | 100% | 85% | 135% |
| Human | Cinderwick the Contractor | 720% | 100% | 95% | 140% |
| Human | Azrakul the Forgelord | 850% | 100% | 72% | 170% |
| Human | The Ashen Magistrate | 780% | 100% | 70% | 165% |
| Human | Malphas the Pit Warden | 900% | 100% | 72% | 170% |
| Human | Zul'Vahar, the Ember Crown | 6527% | 100% | 30% | 340% |
| Human | Dragon Egg | 90% | 0% | 1% | 80% |
| Human | Aurelion, the Sky-Father | 5847% | 100% | 35% | 380% |
| Human | Skarn the Ember Drake | 850% | 100% | 74% | 170% |
| Human | Emberquill the Cinder Mother | 2558% | 100% | 80% | 190% |
| Human | Nyssara the Frost Wyrm | 850% | 100% | 72% | 170% |
| Human | Wyrm-Priest Ossuun | 2558% | 100% | 75% | 160% |
| Human | Skaldrake the Storm Drake | 2558% | 100% | 85% | 210% |
| Human | Glacial Vael | 2558% | 100% | 70% | 215% |
| Human | Vyrathax the Elder Wyrm | 900% | 100% | 70% | 175% |
| Human | Forge Anvil | 70% | 100% | 1% | 110% |
| Human | Frost Crystal | 220% | 0% | 1% | 90% |
| Human | Boom the Bomb King | 900% | 100% | 60% | 170% |
| Human | Old Fenwick Trapwright | 650% | 100% | 45% | 120% |
| Human | Gutrot the Cart Baron | 800% | 100% | 70% | 170% |
| Human | Zhog the Hexmaster | 600% | 100% | 90% | 110% |
| Human | Mazka Flamecaller | 600% | 100% | 90% | 110% |
| Human | Skrabba, the Hoard Mother | 13473% | 100% | 30% | 320% |
| Human | Snaggle the Pit Queen | 700% | 100% | 85% | 150% |
| Human | Gruk Crown-of-Nails | 1000% | 100% | 70% | 200% |
| Human | Gold Plate | 400% | 0% | 1% | 90% |
| Human | Grease Blob | 40% | 0% | 100% | 60% |
| Human | Hex Acolyte | 40% | 100% | 100% | 85% |
| Human | Soul Thrall | 45% | 100% | 100% | 80% |
| Human | Moss Patch | 800% | 0% | 1% | 70% |
| Human | Offering Cart | 300% | 0% | 1% | 100% |
| Human | Open Grave | 800% | 0% | 1% | 70% |
| Human | Grasha the Bonecaller | 700% | 100% | 78% | 150% |
| Human | Brakka Skullbanner | 900% | 100% | 80% | 165% |
| Human | Siege Catapult | 250% | 0% | 1% | 150% |
| Human | Hakka's Escort | 300% | 100% | 100% | 115% |
| Human | Gorrek Cleaver-Twin | 520% | 100% | 95% | 140% |
| Human | Gor'Thak, the Red Maw | 6750% | 100% | 30% | 340% |
| Human | Banner Guard | 140% | 100% | 100% | 100% |
| Human | Bloodrage Hakka | 850% | 100% | 85% | 155% |
| Human | Pikeman | 100% | 0% | 1% | 105% |
| Human | Shieldbearer | 100% | 0% | 1% | 110% |
| Human | Dukar Ironjaw the Siege Breaker | 1000% | 100% | 68% | 175% |
| Human | Standard Bearer | 150% | 0% | 1% | 115% |
| Human | Gorrek's Twin | 520% | 100% | 95% | 140% |
| Human | Urzha Warchanter | 820% | 100% | 90% | 135% |
| Human | Throk Bloodaxe | 900% | 100% | 75% | 170% |
| Human | Wolf Rider | 100% | 0% | 1% | 120% |
| Human | Piglet | 30% | 100% | 125% | 60% |
| Human | Ritual Fire | 800% | 0% | 1% | 70% |
| Human | The Bone King | 700% | 100% | 65% | 190% |
| Human | The Bone Cartographer | 680% | 100% | 85% | 130% |
| Human | The Hollow Choir | 700% | 100% | 80% | 140% |
| Human | The Grave Knight | 1000% | 100% | 75% | 150% |
| Human | Knell the Gravedigger | 720% | 100% | 75% | 150% |
| Human | The Lich | 800% | 100% | 85% | 115% |
| Human | Sir Marrow-and-Wren | 650% | 100% | 95% | 120% |
| Human | Morwen, the Hollow Queen | 66315% | 100% | 30% | 300% |
| Human | Hand of the Heap | 1500% | 0% | 1% | 160% |
| Human | Spirit Totem | 80% | 100% | 1% | 120% |
| Human | Storm Rod | 160% | 0% | 1% | 90% |
| Human | Murkgut the Bog Troll | 1000% | 100% | 70% | 180% |
| Human | Boulder | 1000% | 0% | 1% | 100% |
| Human | Boulderchin | 900% | 100% | 65% | 180% |
| Human | Cauldron | 5000% | 0% | 1% | 110% |
| Human | Frostgrim the Ice Troll | 1050% | 100% | 66% | 185% |
| Human | Old Greasetooth | 900% | 100% | 70% | 170% |
| Human | Mossback | 1000% | 100% | 60% | 185% |
| Human | Mogrash the Mountain | 1100% | 100% | 65% | 185% |
| Human | Stalagmaw | 950% | 100% | 62% | 190% |
| Human | Ulgrim, the Mountain | 8035% | 100% | 30% | 360% |
| Human | War Drum | 800% | 0% | 1% | 80% |
| Human | Wing Pinion | 260% | 0% | 1% | 150% |
| Human | Wyrmling | 140% | 100% | 125% | 70% |
| Demon | Fighter | 70% | 120% | 90% | 100% |
| Demon | Grunt | 35% | 120% | 72% | 85% |
| Demon | Champion | 105% | 120% | 67% | 115% |
| Demon | Elite | 210% | 120% | 63% | 130% |
| Demon | Ash Double | 28% | 120% | 103% | 100% |
| Demon | Bomb Larva | 84% | 0% | 0% | 70% |
| Demon | Collector | 315% | 0% | 0% | 85% |
| Demon | Vexara the Ashen Witch | 490% | 120% | 70% | 150% |
| Demon | Forgeborn Axel | 595% | 120% | 61% | 175% |
| Demon | Lady Brimstone | 476% | 120% | 76% | 135% |
| Demon | Cinderwick the Contractor | 504% | 120% | 85% | 140% |
| Demon | Azrakul the Forgelord | 595% | 120% | 64% | 170% |
| Demon | The Ashen Magistrate | 546% | 120% | 63% | 165% |
| Demon | Malphas the Pit Warden | 630% | 120% | 64% | 170% |
| Demon | Zul'Vahar, the Ember Crown | 4568% | 120% | 27% | 340% |
| Demon | Dragon Egg | 63% | 0% | 0% | 80% |
| Demon | Aurelion, the Sky-Father | 4092% | 120% | 31% | 380% |
| Demon | Skarn the Ember Drake | 595% | 120% | 66% | 170% |
| Demon | Emberquill the Cinder Mother | 1790% | 120% | 72% | 190% |
| Demon | Nyssara the Frost Wyrm | 595% | 120% | 64% | 170% |
| Demon | Wyrm-Priest Ossuun | 1790% | 120% | 67% | 160% |
| Demon | Skaldrake the Storm Drake | 1790% | 120% | 76% | 210% |
| Demon | Glacial Vael | 1790% | 120% | 63% | 215% |
| Demon | Vyrathax the Elder Wyrm | 630% | 120% | 63% | 175% |
| Demon | Forge Anvil | 49% | 120% | 0% | 110% |
| Demon | Frost Crystal | 154% | 0% | 0% | 90% |
| Demon | Boom the Bomb King | 630% | 120% | 54% | 170% |
| Demon | Old Fenwick Trapwright | 455% | 120% | 40% | 120% |
| Demon | Gutrot the Cart Baron | 560% | 120% | 63% | 170% |
| Demon | Zhog the Hexmaster | 420% | 120% | 81% | 110% |
| Demon | Mazka Flamecaller | 420% | 120% | 81% | 110% |
| Demon | Skrabba, the Hoard Mother | 9431% | 120% | 27% | 320% |
| Demon | Snaggle the Pit Queen | 490% | 120% | 76% | 150% |
| Demon | Gruk Crown-of-Nails | 700% | 120% | 63% | 200% |
| Demon | Gold Plate | 280% | 0% | 0% | 90% |
| Demon | Grease Blob | 28% | 0% | 90% | 60% |
| Demon | Hex Acolyte | 28% | 120% | 90% | 85% |
| Demon | Soul Thrall | 31% | 120% | 90% | 80% |
| Demon | Moss Patch | 560% | 0% | 0% | 70% |
| Demon | Offering Cart | 210% | 0% | 0% | 100% |
| Demon | Open Grave | 560% | 0% | 0% | 70% |
| Demon | Grasha the Bonecaller | 490% | 120% | 70% | 150% |
| Demon | Brakka Skullbanner | 630% | 120% | 72% | 165% |
| Demon | Siege Catapult | 175% | 0% | 0% | 150% |
| Demon | Hakka's Escort | 210% | 120% | 90% | 115% |
| Demon | Gorrek Cleaver-Twin | 364% | 120% | 85% | 140% |
| Demon | Gor'Thak, the Red Maw | 4725% | 120% | 27% | 340% |
| Demon | Banner Guard | 98% | 120% | 90% | 100% |
| Demon | Bloodrage Hakka | 595% | 120% | 76% | 155% |
| Demon | Pikeman | 70% | 0% | 0% | 105% |
| Demon | Shieldbearer | 70% | 0% | 0% | 110% |
| Demon | Dukar Ironjaw the Siege Breaker | 700% | 120% | 61% | 175% |
| Demon | Standard Bearer | 105% | 0% | 0% | 115% |
| Demon | Gorrek's Twin | 364% | 120% | 85% | 140% |
| Demon | Urzha Warchanter | 574% | 120% | 81% | 135% |
| Demon | Throk Bloodaxe | 630% | 120% | 67% | 170% |
| Demon | Wolf Rider | 70% | 0% | 0% | 120% |
| Demon | Piglet | 21% | 120% | 112% | 60% |
| Demon | Ritual Fire | 560% | 0% | 0% | 70% |
| Demon | The Bone King | 490% | 120% | 58% | 190% |
| Demon | The Bone Cartographer | 476% | 120% | 76% | 130% |
| Demon | The Hollow Choir | 490% | 120% | 72% | 140% |
| Demon | The Grave Knight | 700% | 120% | 67% | 150% |
| Demon | Knell the Gravedigger | 504% | 120% | 67% | 150% |
| Demon | The Lich | 560% | 120% | 76% | 115% |
| Demon | Sir Marrow-and-Wren | 455% | 120% | 85% | 120% |
| Demon | Morwen, the Hollow Queen | 46420% | 120% | 27% | 300% |
| Demon | Hand of the Heap | 1050% | 0% | 0% | 160% |
| Demon | Spirit Totem | 56% | 120% | 0% | 120% |
| Demon | Storm Rod | 112% | 0% | 0% | 90% |
| Demon | Murkgut the Bog Troll | 700% | 120% | 63% | 180% |
| Demon | Boulder | 700% | 0% | 0% | 100% |
| Demon | Boulderchin | 630% | 120% | 58% | 180% |
| Demon | Cauldron | 3500% | 0% | 0% | 110% |
| Demon | Frostgrim the Ice Troll | 735% | 120% | 59% | 185% |
| Demon | Old Greasetooth | 630% | 120% | 63% | 170% |
| Demon | Mossback | 700% | 120% | 54% | 185% |
| Demon | Mogrash the Mountain | 770% | 120% | 58% | 185% |
| Demon | Stalagmaw | 665% | 120% | 55% | 190% |
| Demon | Ulgrim, the Mountain | 5624% | 120% | 27% | 360% |
| Demon | War Drum | 560% | 0% | 0% | 80% |
| Demon | Wing Pinion | 182% | 0% | 0% | 150% |
| Demon | Wyrmling | 98% | 120% | 112% | 70% |
| Dragonkin | Fighter | 130% | 118% | 80% | 125% |
| Dragonkin | Grunt | 65% | 118% | 64% | 106% |
| Dragonkin | Champion | 195% | 118% | 60% | 143% |
| Dragonkin | Elite | 390% | 118% | 56% | 162% |
| Dragonkin | Ash Double | 52% | 118% | 92% | 125% |
| Dragonkin | Bomb Larva | 156% | 0% | 0% | 87% |
| Dragonkin | Collector | 585% | 0% | 0% | 106% |
| Dragonkin | Vexara the Ashen Witch | 910% | 118% | 62% | 187% |
| Dragonkin | Forgeborn Axel | 1105% | 118% | 54% | 218% |
| Dragonkin | Lady Brimstone | 884% | 118% | 68% | 168% |
| Dragonkin | Cinderwick the Contractor | 936% | 118% | 76% | 175% |
| Dragonkin | Azrakul the Forgelord | 1105% | 118% | 57% | 212% |
| Dragonkin | The Ashen Magistrate | 1014% | 118% | 56% | 206% |
| Dragonkin | Malphas the Pit Warden | 1170% | 118% | 57% | 212% |
| Dragonkin | Zul'Vahar, the Ember Crown | 8485% | 118% | 24% | 425% |
| Dragonkin | Dragon Egg | 117% | 0% | 0% | 100% |
| Dragonkin | Aurelion, the Sky-Father | 7601% | 118% | 28% | 475% |
| Dragonkin | Skarn the Ember Drake | 1105% | 118% | 59% | 212% |
| Dragonkin | Emberquill the Cinder Mother | 3325% | 118% | 64% | 237% |
| Dragonkin | Nyssara the Frost Wyrm | 1105% | 118% | 57% | 212% |
| Dragonkin | Wyrm-Priest Ossuun | 3325% | 118% | 60% | 200% |
| Dragonkin | Skaldrake the Storm Drake | 3325% | 118% | 68% | 262% |
| Dragonkin | Glacial Vael | 3325% | 118% | 56% | 268% |
| Dragonkin | Vyrathax the Elder Wyrm | 1170% | 118% | 56% | 218% |
| Dragonkin | Forge Anvil | 91% | 118% | 0% | 137% |
| Dragonkin | Frost Crystal | 286% | 0% | 0% | 112% |
| Dragonkin | Boom the Bomb King | 1170% | 118% | 48% | 212% |
| Dragonkin | Old Fenwick Trapwright | 845% | 118% | 36% | 150% |
| Dragonkin | Gutrot the Cart Baron | 1040% | 118% | 56% | 212% |
| Dragonkin | Zhog the Hexmaster | 780% | 118% | 72% | 137% |
| Dragonkin | Mazka Flamecaller | 780% | 118% | 72% | 137% |
| Dragonkin | Skrabba, the Hoard Mother | 17514% | 118% | 24% | 400% |
| Dragonkin | Snaggle the Pit Queen | 910% | 118% | 68% | 187% |
| Dragonkin | Gruk Crown-of-Nails | 1300% | 118% | 56% | 250% |
| Dragonkin | Gold Plate | 520% | 0% | 0% | 112% |
| Dragonkin | Grease Blob | 52% | 0% | 80% | 75% |
| Dragonkin | Hex Acolyte | 52% | 118% | 80% | 106% |
| Dragonkin | Soul Thrall | 58% | 118% | 80% | 100% |
| Dragonkin | Moss Patch | 1040% | 0% | 0% | 87% |
| Dragonkin | Offering Cart | 390% | 0% | 0% | 125% |
| Dragonkin | Open Grave | 1040% | 0% | 0% | 87% |
| Dragonkin | Grasha the Bonecaller | 910% | 118% | 62% | 187% |
| Dragonkin | Brakka Skullbanner | 1170% | 118% | 64% | 206% |
| Dragonkin | Siege Catapult | 325% | 0% | 0% | 187% |
| Dragonkin | Hakka's Escort | 390% | 118% | 80% | 143% |
| Dragonkin | Gorrek Cleaver-Twin | 676% | 118% | 76% | 175% |
| Dragonkin | Gor'Thak, the Red Maw | 8775% | 118% | 24% | 425% |
| Dragonkin | Banner Guard | 182% | 118% | 80% | 125% |
| Dragonkin | Bloodrage Hakka | 1105% | 118% | 68% | 193% |
| Dragonkin | Pikeman | 130% | 0% | 0% | 131% |
| Dragonkin | Shieldbearer | 130% | 0% | 0% | 137% |
| Dragonkin | Dukar Ironjaw the Siege Breaker | 1300% | 118% | 54% | 218% |
| Dragonkin | Standard Bearer | 195% | 0% | 0% | 143% |
| Dragonkin | Gorrek's Twin | 676% | 118% | 76% | 175% |
| Dragonkin | Urzha Warchanter | 1066% | 118% | 72% | 168% |
| Dragonkin | Throk Bloodaxe | 1170% | 118% | 60% | 212% |
| Dragonkin | Wolf Rider | 130% | 0% | 0% | 150% |
| Dragonkin | Piglet | 39% | 118% | 100% | 75% |
| Dragonkin | Ritual Fire | 1040% | 0% | 0% | 87% |
| Dragonkin | The Bone King | 910% | 118% | 52% | 237% |
| Dragonkin | The Bone Cartographer | 884% | 118% | 68% | 162% |
| Dragonkin | The Hollow Choir | 910% | 118% | 64% | 175% |
| Dragonkin | The Grave Knight | 1300% | 118% | 60% | 187% |
| Dragonkin | Knell the Gravedigger | 936% | 118% | 60% | 187% |
| Dragonkin | The Lich | 1040% | 118% | 68% | 143% |
| Dragonkin | Sir Marrow-and-Wren | 845% | 118% | 76% | 150% |
| Dragonkin | Morwen, the Hollow Queen | 86209% | 118% | 24% | 375% |
| Dragonkin | Hand of the Heap | 1950% | 0% | 0% | 200% |
| Dragonkin | Spirit Totem | 104% | 118% | 0% | 150% |
| Dragonkin | Storm Rod | 208% | 0% | 0% | 112% |
| Dragonkin | Murkgut the Bog Troll | 1300% | 118% | 56% | 225% |
| Dragonkin | Boulder | 1300% | 0% | 0% | 125% |
| Dragonkin | Boulderchin | 1170% | 118% | 52% | 225% |
| Dragonkin | Cauldron | 6500% | 0% | 0% | 137% |
| Dragonkin | Frostgrim the Ice Troll | 1365% | 118% | 52% | 231% |
| Dragonkin | Old Greasetooth | 1170% | 118% | 56% | 212% |
| Dragonkin | Mossback | 1300% | 118% | 48% | 231% |
| Dragonkin | Mogrash the Mountain | 1430% | 118% | 52% | 231% |
| Dragonkin | Stalagmaw | 1235% | 118% | 49% | 237% |
| Dragonkin | Ulgrim, the Mountain | 10445% | 118% | 24% | 450% |
| Dragonkin | War Drum | 1040% | 0% | 0% | 100% |
| Dragonkin | Wing Pinion | 338% | 0% | 0% | 187% |
| Dragonkin | Wyrmling | 182% | 118% | 100% | 87% |
| Goblin | Fighter | 90% | 90% | 120% | 80% |
| Goblin | Grunt | 45% | 90% | 96% | 68% |
| Goblin | Champion | 135% | 90% | 90% | 92% |
| Goblin | Elite | 270% | 90% | 84% | 104% |
| Goblin | Ash Double | 36% | 90% | 138% | 80% |
| Goblin | Bomb Larva | 108% | 0% | 1% | 56% |
| Goblin | Collector | 405% | 0% | 1% | 68% |
| Goblin | Vexara the Ashen Witch | 630% | 90% | 93% | 120% |
| Goblin | Forgeborn Axel | 765% | 90% | 81% | 140% |
| Goblin | Lady Brimstone | 612% | 90% | 102% | 108% |
| Goblin | Cinderwick the Contractor | 648% | 90% | 114% | 112% |
| Goblin | Azrakul the Forgelord | 765% | 90% | 86% | 136% |
| Goblin | The Ashen Magistrate | 702% | 90% | 84% | 132% |
| Goblin | Malphas the Pit Warden | 810% | 90% | 86% | 136% |
| Goblin | Zul'Vahar, the Ember Crown | 5874% | 90% | 36% | 272% |
| Goblin | Dragon Egg | 81% | 0% | 1% | 64% |
| Goblin | Aurelion, the Sky-Father | 5262% | 90% | 42% | 304% |
| Goblin | Skarn the Ember Drake | 765% | 90% | 88% | 136% |
| Goblin | Emberquill the Cinder Mother | 2302% | 90% | 96% | 152% |
| Goblin | Nyssara the Frost Wyrm | 765% | 90% | 86% | 136% |
| Goblin | Wyrm-Priest Ossuun | 2302% | 90% | 90% | 128% |
| Goblin | Skaldrake the Storm Drake | 2302% | 90% | 102% | 168% |
| Goblin | Glacial Vael | 2302% | 90% | 84% | 172% |
| Goblin | Vyrathax the Elder Wyrm | 810% | 90% | 84% | 140% |
| Goblin | Forge Anvil | 63% | 90% | 1% | 88% |
| Goblin | Frost Crystal | 198% | 0% | 1% | 72% |
| Goblin | Boom the Bomb King | 810% | 90% | 72% | 136% |
| Goblin | Old Fenwick Trapwright | 585% | 90% | 54% | 96% |
| Goblin | Gutrot the Cart Baron | 720% | 90% | 84% | 136% |
| Goblin | Zhog the Hexmaster | 540% | 90% | 108% | 88% |
| Goblin | Mazka Flamecaller | 540% | 90% | 108% | 88% |
| Goblin | Skrabba, the Hoard Mother | 12125% | 90% | 36% | 256% |
| Goblin | Snaggle the Pit Queen | 630% | 90% | 102% | 120% |
| Goblin | Gruk Crown-of-Nails | 900% | 90% | 84% | 160% |
| Goblin | Gold Plate | 360% | 0% | 1% | 72% |
| Goblin | Grease Blob | 36% | 0% | 120% | 48% |
| Goblin | Hex Acolyte | 36% | 90% | 120% | 68% |
| Goblin | Soul Thrall | 40% | 90% | 120% | 64% |
| Goblin | Moss Patch | 720% | 0% | 1% | 56% |
| Goblin | Offering Cart | 270% | 0% | 1% | 80% |
| Goblin | Open Grave | 720% | 0% | 1% | 56% |
| Goblin | Grasha the Bonecaller | 630% | 90% | 93% | 120% |
| Goblin | Brakka Skullbanner | 810% | 90% | 96% | 132% |
| Goblin | Siege Catapult | 225% | 0% | 1% | 120% |
| Goblin | Hakka's Escort | 270% | 90% | 120% | 92% |
| Goblin | Gorrek Cleaver-Twin | 468% | 90% | 114% | 112% |
| Goblin | Gor'Thak, the Red Maw | 6075% | 90% | 36% | 272% |
| Goblin | Banner Guard | 126% | 90% | 120% | 80% |
| Goblin | Bloodrage Hakka | 765% | 90% | 102% | 124% |
| Goblin | Pikeman | 90% | 0% | 1% | 84% |
| Goblin | Shieldbearer | 90% | 0% | 1% | 88% |
| Goblin | Dukar Ironjaw the Siege Breaker | 900% | 90% | 81% | 140% |
| Goblin | Standard Bearer | 135% | 0% | 1% | 92% |
| Goblin | Gorrek's Twin | 468% | 90% | 114% | 112% |
| Goblin | Urzha Warchanter | 738% | 90% | 108% | 108% |
| Goblin | Throk Bloodaxe | 810% | 90% | 90% | 136% |
| Goblin | Wolf Rider | 90% | 0% | 1% | 96% |
| Goblin | Piglet | 27% | 90% | 150% | 48% |
| Goblin | Ritual Fire | 720% | 0% | 1% | 56% |
| Goblin | The Bone King | 630% | 90% | 78% | 152% |
| Goblin | The Bone Cartographer | 612% | 90% | 102% | 104% |
| Goblin | The Hollow Choir | 630% | 90% | 96% | 112% |
| Goblin | The Grave Knight | 900% | 90% | 90% | 120% |
| Goblin | Knell the Gravedigger | 648% | 90% | 90% | 120% |
| Goblin | The Lich | 720% | 90% | 102% | 92% |
| Goblin | Sir Marrow-and-Wren | 585% | 90% | 114% | 96% |
| Goblin | Morwen, the Hollow Queen | 59683% | 90% | 36% | 240% |
| Goblin | Hand of the Heap | 1350% | 0% | 1% | 128% |
| Goblin | Spirit Totem | 72% | 90% | 1% | 96% |
| Goblin | Storm Rod | 144% | 0% | 1% | 72% |
| Goblin | Murkgut the Bog Troll | 900% | 90% | 84% | 144% |
| Goblin | Boulder | 900% | 0% | 1% | 80% |
| Goblin | Boulderchin | 810% | 90% | 78% | 144% |
| Goblin | Cauldron | 4500% | 0% | 1% | 88% |
| Goblin | Frostgrim the Ice Troll | 945% | 90% | 79% | 148% |
| Goblin | Old Greasetooth | 810% | 90% | 84% | 136% |
| Goblin | Mossback | 900% | 90% | 72% | 148% |
| Goblin | Mogrash the Mountain | 990% | 90% | 78% | 148% |
| Goblin | Stalagmaw | 855% | 90% | 74% | 152% |
| Goblin | Ulgrim, the Mountain | 7231% | 90% | 36% | 288% |
| Goblin | War Drum | 720% | 0% | 1% | 64% |
| Goblin | Wing Pinion | 234% | 0% | 1% | 120% |
| Goblin | Wyrmling | 126% | 90% | 150% | 56% |
| Orc | Fighter | 115% | 105% | 90% | 110% |
| Orc | Grunt | 57% | 105% | 72% | 93% |
| Orc | Champion | 172% | 105% | 67% | 126% |
| Orc | Elite | 345% | 105% | 63% | 143% |
| Orc | Ash Double | 46% | 105% | 103% | 110% |
| Orc | Bomb Larva | 138% | 0% | 0% | 77% |
| Orc | Collector | 517% | 0% | 0% | 93% |
| Orc | Vexara the Ashen Witch | 805% | 105% | 70% | 165% |
| Orc | Forgeborn Axel | 977% | 105% | 61% | 192% |
| Orc | Lady Brimstone | 782% | 105% | 76% | 148% |
| Orc | Cinderwick the Contractor | 828% | 105% | 85% | 154% |
| Orc | Azrakul the Forgelord | 977% | 105% | 64% | 187% |
| Orc | The Ashen Magistrate | 897% | 105% | 63% | 181% |
| Orc | Malphas the Pit Warden | 1035% | 105% | 64% | 187% |
| Orc | Zul'Vahar, the Ember Crown | 7506% | 105% | 27% | 374% |
| Orc | Dragon Egg | 103% | 0% | 0% | 88% |
| Orc | Aurelion, the Sky-Father | 6724% | 105% | 31% | 418% |
| Orc | Skarn the Ember Drake | 977% | 105% | 66% | 187% |
| Orc | Emberquill the Cinder Mother | 2941% | 105% | 72% | 209% |
| Orc | Nyssara the Frost Wyrm | 977% | 105% | 64% | 187% |
| Orc | Wyrm-Priest Ossuun | 2941% | 105% | 67% | 176% |
| Orc | Skaldrake the Storm Drake | 2941% | 105% | 76% | 231% |
| Orc | Glacial Vael | 2941% | 105% | 63% | 236% |
| Orc | Vyrathax the Elder Wyrm | 1035% | 105% | 63% | 192% |
| Orc | Forge Anvil | 80% | 105% | 0% | 121% |
| Orc | Frost Crystal | 253% | 0% | 0% | 99% |
| Orc | Boom the Bomb King | 1035% | 105% | 54% | 187% |
| Orc | Old Fenwick Trapwright | 747% | 105% | 40% | 132% |
| Orc | Gutrot the Cart Baron | 920% | 105% | 63% | 187% |
| Orc | Zhog the Hexmaster | 690% | 105% | 81% | 121% |
| Orc | Mazka Flamecaller | 690% | 105% | 81% | 121% |
| Orc | Skrabba, the Hoard Mother | 15493% | 105% | 27% | 352% |
| Orc | Snaggle the Pit Queen | 805% | 105% | 76% | 165% |
| Orc | Gruk Crown-of-Nails | 1150% | 105% | 63% | 220% |
| Orc | Gold Plate | 460% | 0% | 0% | 99% |
| Orc | Grease Blob | 46% | 0% | 90% | 66% |
| Orc | Hex Acolyte | 46% | 105% | 90% | 93% |
| Orc | Soul Thrall | 51% | 105% | 90% | 88% |
| Orc | Moss Patch | 920% | 0% | 0% | 77% |
| Orc | Offering Cart | 345% | 0% | 0% | 110% |
| Orc | Open Grave | 920% | 0% | 0% | 77% |
| Orc | Grasha the Bonecaller | 805% | 105% | 70% | 165% |
| Orc | Brakka Skullbanner | 1035% | 105% | 72% | 181% |
| Orc | Siege Catapult | 287% | 0% | 0% | 165% |
| Orc | Hakka's Escort | 345% | 105% | 90% | 126% |
| Orc | Gorrek Cleaver-Twin | 598% | 105% | 85% | 154% |
| Orc | Gor'Thak, the Red Maw | 7762% | 105% | 27% | 374% |
| Orc | Banner Guard | 161% | 105% | 90% | 110% |
| Orc | Bloodrage Hakka | 977% | 105% | 76% | 170% |
| Orc | Pikeman | 115% | 0% | 0% | 115% |
| Orc | Shieldbearer | 115% | 0% | 0% | 121% |
| Orc | Dukar Ironjaw the Siege Breaker | 1150% | 105% | 61% | 192% |
| Orc | Standard Bearer | 172% | 0% | 0% | 126% |
| Orc | Gorrek's Twin | 598% | 105% | 85% | 154% |
| Orc | Urzha Warchanter | 943% | 105% | 81% | 148% |
| Orc | Throk Bloodaxe | 1035% | 105% | 67% | 187% |
| Orc | Wolf Rider | 115% | 0% | 0% | 132% |
| Orc | Piglet | 34% | 105% | 112% | 66% |
| Orc | Ritual Fire | 920% | 0% | 0% | 77% |
| Orc | The Bone King | 805% | 105% | 58% | 209% |
| Orc | The Bone Cartographer | 782% | 105% | 76% | 143% |
| Orc | The Hollow Choir | 805% | 105% | 72% | 154% |
| Orc | The Grave Knight | 1150% | 105% | 67% | 165% |
| Orc | Knell the Gravedigger | 828% | 105% | 67% | 165% |
| Orc | The Lich | 920% | 105% | 76% | 126% |
| Orc | Sir Marrow-and-Wren | 747% | 105% | 85% | 132% |
| Orc | Morwen, the Hollow Queen | 76262% | 105% | 27% | 330% |
| Orc | Hand of the Heap | 1725% | 0% | 0% | 176% |
| Orc | Spirit Totem | 92% | 105% | 0% | 132% |
| Orc | Storm Rod | 184% | 0% | 0% | 99% |
| Orc | Murkgut the Bog Troll | 1150% | 105% | 63% | 198% |
| Orc | Boulder | 1150% | 0% | 0% | 110% |
| Orc | Boulderchin | 1035% | 105% | 58% | 198% |
| Orc | Cauldron | 5750% | 0% | 0% | 121% |
| Orc | Frostgrim the Ice Troll | 1207% | 105% | 59% | 203% |
| Orc | Old Greasetooth | 1035% | 105% | 63% | 187% |
| Orc | Mossback | 1150% | 105% | 54% | 203% |
| Orc | Mogrash the Mountain | 1265% | 105% | 58% | 203% |
| Orc | Stalagmaw | 1092% | 105% | 55% | 209% |
| Orc | Ulgrim, the Mountain | 9240% | 105% | 27% | 396% |
| Orc | War Drum | 920% | 0% | 0% | 88% |
| Orc | Wing Pinion | 299% | 0% | 0% | 165% |
| Orc | Wyrmling | 161% | 105% | 112% | 77% |
| Skeleton | Fighter | 70% | 115% | 100% | 100% |
| Skeleton | Grunt | 35% | 115% | 80% | 85% |
| Skeleton | Champion | 105% | 115% | 75% | 115% |
| Skeleton | Elite | 210% | 115% | 70% | 130% |
| Skeleton | Ash Double | 28% | 115% | 115% | 100% |
| Skeleton | Bomb Larva | 84% | 0% | 1% | 70% |
| Skeleton | Collector | 315% | 0% | 1% | 85% |
| Skeleton | Vexara the Ashen Witch | 490% | 115% | 78% | 150% |
| Skeleton | Forgeborn Axel | 595% | 115% | 68% | 175% |
| Skeleton | Lady Brimstone | 476% | 115% | 85% | 135% |
| Skeleton | Cinderwick the Contractor | 504% | 115% | 95% | 140% |
| Skeleton | Azrakul the Forgelord | 595% | 115% | 72% | 170% |
| Skeleton | The Ashen Magistrate | 546% | 115% | 70% | 165% |
| Skeleton | Malphas the Pit Warden | 630% | 115% | 72% | 170% |
| Skeleton | Zul'Vahar, the Ember Crown | 4568% | 115% | 30% | 340% |
| Skeleton | Dragon Egg | 63% | 0% | 1% | 80% |
| Skeleton | Aurelion, the Sky-Father | 4092% | 115% | 35% | 380% |
| Skeleton | Skarn the Ember Drake | 595% | 115% | 74% | 170% |
| Skeleton | Emberquill the Cinder Mother | 1790% | 115% | 80% | 190% |
| Skeleton | Nyssara the Frost Wyrm | 595% | 115% | 72% | 170% |
| Skeleton | Wyrm-Priest Ossuun | 1790% | 115% | 75% | 160% |
| Skeleton | Skaldrake the Storm Drake | 1790% | 115% | 85% | 210% |
| Skeleton | Glacial Vael | 1790% | 115% | 70% | 215% |
| Skeleton | Vyrathax the Elder Wyrm | 630% | 115% | 70% | 175% |
| Skeleton | Forge Anvil | 49% | 115% | 1% | 110% |
| Skeleton | Frost Crystal | 154% | 0% | 1% | 90% |
| Skeleton | Boom the Bomb King | 630% | 115% | 60% | 170% |
| Skeleton | Old Fenwick Trapwright | 455% | 115% | 45% | 120% |
| Skeleton | Gutrot the Cart Baron | 560% | 115% | 70% | 170% |
| Skeleton | Zhog the Hexmaster | 420% | 115% | 90% | 110% |
| Skeleton | Mazka Flamecaller | 420% | 115% | 90% | 110% |
| Skeleton | Skrabba, the Hoard Mother | 9431% | 115% | 30% | 320% |
| Skeleton | Snaggle the Pit Queen | 490% | 115% | 85% | 150% |
| Skeleton | Gruk Crown-of-Nails | 700% | 115% | 70% | 200% |
| Skeleton | Gold Plate | 280% | 0% | 1% | 90% |
| Skeleton | Grease Blob | 28% | 0% | 100% | 60% |
| Skeleton | Hex Acolyte | 28% | 115% | 100% | 85% |
| Skeleton | Soul Thrall | 31% | 115% | 100% | 80% |
| Skeleton | Moss Patch | 560% | 0% | 1% | 70% |
| Skeleton | Offering Cart | 210% | 0% | 1% | 100% |
| Skeleton | Open Grave | 560% | 0% | 1% | 70% |
| Skeleton | Grasha the Bonecaller | 490% | 115% | 78% | 150% |
| Skeleton | Brakka Skullbanner | 630% | 115% | 80% | 165% |
| Skeleton | Siege Catapult | 175% | 0% | 1% | 150% |
| Skeleton | Hakka's Escort | 210% | 115% | 100% | 115% |
| Skeleton | Gorrek Cleaver-Twin | 364% | 115% | 95% | 140% |
| Skeleton | Gor'Thak, the Red Maw | 4725% | 115% | 30% | 340% |
| Skeleton | Banner Guard | 98% | 115% | 100% | 100% |
| Skeleton | Bloodrage Hakka | 595% | 115% | 85% | 155% |
| Skeleton | Pikeman | 70% | 0% | 1% | 105% |
| Skeleton | Shieldbearer | 70% | 0% | 1% | 110% |
| Skeleton | Dukar Ironjaw the Siege Breaker | 700% | 115% | 68% | 175% |
| Skeleton | Standard Bearer | 105% | 0% | 1% | 115% |
| Skeleton | Gorrek's Twin | 364% | 115% | 95% | 140% |
| Skeleton | Urzha Warchanter | 574% | 115% | 90% | 135% |
| Skeleton | Throk Bloodaxe | 630% | 115% | 75% | 170% |
| Skeleton | Wolf Rider | 70% | 0% | 1% | 120% |
| Skeleton | Piglet | 21% | 115% | 125% | 60% |
| Skeleton | Ritual Fire | 560% | 0% | 1% | 70% |
| Skeleton | The Bone King | 490% | 115% | 65% | 190% |
| Skeleton | The Bone Cartographer | 476% | 115% | 85% | 130% |
| Skeleton | The Hollow Choir | 490% | 115% | 80% | 140% |
| Skeleton | The Grave Knight | 700% | 115% | 75% | 150% |
| Skeleton | Knell the Gravedigger | 504% | 115% | 75% | 150% |
| Skeleton | The Lich | 560% | 115% | 85% | 115% |
| Skeleton | Sir Marrow-and-Wren | 455% | 115% | 95% | 120% |
| Skeleton | Morwen, the Hollow Queen | 46420% | 115% | 30% | 300% |
| Skeleton | Hand of the Heap | 1050% | 0% | 1% | 160% |
| Skeleton | Spirit Totem | 56% | 115% | 1% | 120% |
| Skeleton | Storm Rod | 112% | 0% | 1% | 90% |
| Skeleton | Murkgut the Bog Troll | 700% | 115% | 70% | 180% |
| Skeleton | Boulder | 700% | 0% | 1% | 100% |
| Skeleton | Boulderchin | 630% | 115% | 65% | 180% |
| Skeleton | Cauldron | 3500% | 0% | 1% | 110% |
| Skeleton | Frostgrim the Ice Troll | 735% | 115% | 66% | 185% |
| Skeleton | Old Greasetooth | 630% | 115% | 70% | 170% |
| Skeleton | Mossback | 700% | 115% | 60% | 185% |
| Skeleton | Mogrash the Mountain | 770% | 115% | 65% | 185% |
| Skeleton | Stalagmaw | 665% | 115% | 62% | 190% |
| Skeleton | Ulgrim, the Mountain | 5624% | 115% | 30% | 360% |
| Skeleton | War Drum | 560% | 0% | 1% | 80% |
| Skeleton | Wing Pinion | 182% | 0% | 1% | 150% |
| Skeleton | Wyrmling | 98% | 115% | 125% | 70% |
| Troll | Fighter | 140% | 100% | 80% | 140% |
| Troll | Grunt | 70% | 100% | 64% | 119% |
| Troll | Champion | 210% | 100% | 60% | 161% |
| Troll | Elite | 420% | 100% | 56% | 182% |
| Troll | Ash Double | 56% | 100% | 92% | 140% |
| Troll | Bomb Larva | 168% | 0% | 0% | 98% |
| Troll | Collector | 630% | 0% | 0% | 119% |
| Troll | Vexara the Ashen Witch | 980% | 100% | 62% | 210% |
| Troll | Forgeborn Axel | 1190% | 100% | 54% | 245% |
| Troll | Lady Brimstone | 952% | 100% | 68% | 189% |
| Troll | Cinderwick the Contractor | 1008% | 100% | 76% | 196% |
| Troll | Azrakul the Forgelord | 1190% | 100% | 57% | 238% |
| Troll | The Ashen Magistrate | 1092% | 100% | 56% | 231% |
| Troll | Malphas the Pit Warden | 1260% | 100% | 57% | 238% |
| Troll | Zul'Vahar, the Ember Crown | 9137% | 100% | 24% | 476% |
| Troll | Dragon Egg | 126% | 0% | 0% | 112% |
| Troll | Aurelion, the Sky-Father | 8185% | 100% | 28% | 532% |
| Troll | Skarn the Ember Drake | 1190% | 100% | 59% | 238% |
| Troll | Emberquill the Cinder Mother | 3581% | 100% | 64% | 266% |
| Troll | Nyssara the Frost Wyrm | 1190% | 100% | 57% | 238% |
| Troll | Wyrm-Priest Ossuun | 3581% | 100% | 60% | 224% |
| Troll | Skaldrake the Storm Drake | 3581% | 100% | 68% | 294% |
| Troll | Glacial Vael | 3581% | 100% | 56% | 301% |
| Troll | Vyrathax the Elder Wyrm | 1260% | 100% | 56% | 245% |
| Troll | Forge Anvil | 98% | 100% | 0% | 154% |
| Troll | Frost Crystal | 308% | 0% | 0% | 126% |
| Troll | Boom the Bomb King | 1260% | 100% | 48% | 238% |
| Troll | Old Fenwick Trapwright | 910% | 100% | 36% | 168% |
| Troll | Gutrot the Cart Baron | 1120% | 100% | 56% | 238% |
| Troll | Zhog the Hexmaster | 840% | 100% | 72% | 154% |
| Troll | Mazka Flamecaller | 840% | 100% | 72% | 154% |
| Troll | Skrabba, the Hoard Mother | 18862% | 100% | 24% | 448% |
| Troll | Snaggle the Pit Queen | 980% | 100% | 68% | 210% |
| Troll | Gruk Crown-of-Nails | 1400% | 100% | 56% | 280% |
| Troll | Gold Plate | 560% | 0% | 0% | 126% |
| Troll | Grease Blob | 56% | 0% | 80% | 84% |
| Troll | Hex Acolyte | 56% | 100% | 80% | 119% |
| Troll | Soul Thrall | 63% | 100% | 80% | 112% |
| Troll | Moss Patch | 1120% | 0% | 0% | 98% |
| Troll | Offering Cart | 420% | 0% | 0% | 140% |
| Troll | Open Grave | 1120% | 0% | 0% | 98% |
| Troll | Grasha the Bonecaller | 980% | 100% | 62% | 210% |
| Troll | Brakka Skullbanner | 1260% | 100% | 64% | 231% |
| Troll | Siege Catapult | 350% | 0% | 0% | 210% |
| Troll | Hakka's Escort | 420% | 100% | 80% | 161% |
| Troll | Gorrek Cleaver-Twin | 728% | 100% | 76% | 196% |
| Troll | Gor'Thak, the Red Maw | 9450% | 100% | 24% | 476% |
| Troll | Banner Guard | 196% | 100% | 80% | 140% |
| Troll | Bloodrage Hakka | 1190% | 100% | 68% | 217% |
| Troll | Pikeman | 140% | 0% | 0% | 147% |
| Troll | Shieldbearer | 140% | 0% | 0% | 154% |
| Troll | Dukar Ironjaw the Siege Breaker | 1400% | 100% | 54% | 245% |
| Troll | Standard Bearer | 210% | 0% | 0% | 161% |
| Troll | Gorrek's Twin | 728% | 100% | 76% | 196% |
| Troll | Urzha Warchanter | 1148% | 100% | 72% | 189% |
| Troll | Throk Bloodaxe | 1260% | 100% | 60% | 238% |
| Troll | Wolf Rider | 140% | 0% | 0% | 168% |
| Troll | Piglet | 42% | 100% | 100% | 84% |
| Troll | Ritual Fire | 1120% | 0% | 0% | 98% |
| Troll | The Bone King | 980% | 100% | 52% | 266% |
| Troll | The Bone Cartographer | 952% | 100% | 68% | 182% |
| Troll | The Hollow Choir | 980% | 100% | 64% | 196% |
| Troll | The Grave Knight | 1400% | 100% | 60% | 210% |
| Troll | Knell the Gravedigger | 1008% | 100% | 60% | 210% |
| Troll | The Lich | 1120% | 100% | 68% | 161% |
| Troll | Sir Marrow-and-Wren | 910% | 100% | 76% | 168% |
| Troll | Morwen, the Hollow Queen | 92841% | 100% | 24% | 420% |
| Troll | Hand of the Heap | 2100% | 0% | 0% | 224% |
| Troll | Spirit Totem | 112% | 100% | 0% | 168% |
| Troll | Storm Rod | 224% | 0% | 0% | 126% |
| Troll | Murkgut the Bog Troll | 1400% | 100% | 56% | 252% |
| Troll | Boulder | 1400% | 0% | 0% | 140% |
| Troll | Boulderchin | 1260% | 100% | 52% | 252% |
| Troll | Cauldron | 7000% | 0% | 0% | 154% |
| Troll | Frostgrim the Ice Troll | 1470% | 100% | 52% | 259% |
| Troll | Old Greasetooth | 1260% | 100% | 56% | 238% |
| Troll | Mossback | 1400% | 100% | 48% | 259% |
| Troll | Mogrash the Mountain | 1540% | 100% | 52% | 259% |
| Troll | Stalagmaw | 1330% | 100% | 49% | 266% |
| Troll | Ulgrim, the Mountain | 11249% | 100% | 24% | 504% |
| Troll | War Drum | 1120% | 0% | 0% | 112% |
| Troll | Wing Pinion | 364% | 0% | 0% | 210% |
| Troll | Wyrmling | 196% | 100% | 100% | 98% |
