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
| Speed | movement and action speed, on top of Dexterity | 12 |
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
| Demon | 70% | 150% | 100% | 130% | 120% | 90% | 100% | 60% | +700 | -580 | **+120** | Searing Touch: Their hits set whoever they hit on fire, unless an attack has a status of its own or the target already has one. | net +120 is past the tolerance of 60 |
| Dragonkin | 130% | 60% | 100% | 100% | 118% | 80% | 125% | 100% | +645 | -440 | **+205** | Dragon Scales: A dragonkin takes 10% less damage from every hit. | net +205 is past the tolerance of 60 |
| Goblin | 90% | 130% | 100% | 80% | 90% | 120% | 80% | 100% | +390 | -410 | **-20** | Slippery: Their dash goes 20% faster. | — |
| Orc | 115% | 60% | 100% | 70% | 105% | 90% | 110% | 130% | +375 | -470 | **-95** | Bloodrage: Under half Health, an orc deals 25% more damage. | net -95 is past the tolerance of 60 |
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
Stamina       ██████████··········  100%  +0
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
Stamina       ██████████··········  100%  +0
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
Stamina       ██████████··········  100%  +0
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
| Vexara the Ashen Witch | 700% | 100% | 78% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Azrakul the Forgelord | 850% | 100% | 72% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Malphas the Pit Warden | 900% | 100% | 72% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Skarn the Ember Drake | 850% | 100% | 74% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Nyssara the Frost Wyrm | 850% | 100% | 72% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Vyrathax the Elder Wyrm | 900% | 100% | 70% | 175% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Boom the Bomb King | 900% | 100% | 60% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Zhog the Hexmaster | 600% | 100% | 90% | 110% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Gruk Crown-of-Nails | 1000% | 100% | 70% | 200% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Hex Acolyte | 40% | 100% | 100% | 85% | any attack | light; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Soul Thrall | 45% | 100% | 100% | 80% | any attack | light; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Grasha the Bonecaller | 700% | 100% | 78% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Dukar Ironjaw the Siege Breaker | 1000% | 100% | 68% | 175% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Throk Bloodaxe | 900% | 100% | 75% | 170% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Bone King | 700% | 100% | 65% | 190% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Grave Knight | 1000% | 100% | 75% | 150% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| The Lich | 800% | 100% | 85% | 115% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Murkgut the Bog Troll | 1000% | 100% | 70% | 180% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Frostgrim the Ice Troll | 1050% | 100% | 66% | 185% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |
| Mogrash the Mountain | 1100% | 100% | 65% | 185% | Ultimates | light, medium, heavy; can't block; can't dodge; Skills; no Mana; no Super gauge |

### Race and unit together

The percents a unit of each race ends up with (race × unit).

| Race | Unit | Health | Damage | Speed | Size |
|---|---|---|---|---|---|
| Human | Fighter | 100% | 100% | 100% | 100% |
| Human | Grunt | 50% | 100% | 80% | 85% |
| Human | Champion | 150% | 100% | 75% | 115% |
| Human | Elite | 300% | 100% | 70% | 130% |
| Human | Vexara the Ashen Witch | 700% | 100% | 78% | 150% |
| Human | Azrakul the Forgelord | 850% | 100% | 72% | 170% |
| Human | Malphas the Pit Warden | 900% | 100% | 72% | 170% |
| Human | Skarn the Ember Drake | 850% | 100% | 74% | 170% |
| Human | Nyssara the Frost Wyrm | 850% | 100% | 72% | 170% |
| Human | Vyrathax the Elder Wyrm | 900% | 100% | 70% | 175% |
| Human | Boom the Bomb King | 900% | 100% | 60% | 170% |
| Human | Zhog the Hexmaster | 600% | 100% | 90% | 110% |
| Human | Gruk Crown-of-Nails | 1000% | 100% | 70% | 200% |
| Human | Hex Acolyte | 40% | 100% | 100% | 85% |
| Human | Soul Thrall | 45% | 100% | 100% | 80% |
| Human | Grasha the Bonecaller | 700% | 100% | 78% | 150% |
| Human | Dukar Ironjaw the Siege Breaker | 1000% | 100% | 68% | 175% |
| Human | Throk Bloodaxe | 900% | 100% | 75% | 170% |
| Human | The Bone King | 700% | 100% | 65% | 190% |
| Human | The Grave Knight | 1000% | 100% | 75% | 150% |
| Human | The Lich | 800% | 100% | 85% | 115% |
| Human | Murkgut the Bog Troll | 1000% | 100% | 70% | 180% |
| Human | Frostgrim the Ice Troll | 1050% | 100% | 66% | 185% |
| Human | Mogrash the Mountain | 1100% | 100% | 65% | 185% |
| Demon | Fighter | 70% | 120% | 90% | 100% |
| Demon | Grunt | 35% | 120% | 72% | 85% |
| Demon | Champion | 105% | 120% | 67% | 115% |
| Demon | Elite | 210% | 120% | 63% | 130% |
| Demon | Vexara the Ashen Witch | 490% | 120% | 70% | 150% |
| Demon | Azrakul the Forgelord | 595% | 120% | 64% | 170% |
| Demon | Malphas the Pit Warden | 630% | 120% | 64% | 170% |
| Demon | Skarn the Ember Drake | 595% | 120% | 66% | 170% |
| Demon | Nyssara the Frost Wyrm | 595% | 120% | 64% | 170% |
| Demon | Vyrathax the Elder Wyrm | 630% | 120% | 63% | 175% |
| Demon | Boom the Bomb King | 630% | 120% | 54% | 170% |
| Demon | Zhog the Hexmaster | 420% | 120% | 81% | 110% |
| Demon | Gruk Crown-of-Nails | 700% | 120% | 63% | 200% |
| Demon | Hex Acolyte | 28% | 120% | 90% | 85% |
| Demon | Soul Thrall | 31% | 120% | 90% | 80% |
| Demon | Grasha the Bonecaller | 490% | 120% | 70% | 150% |
| Demon | Dukar Ironjaw the Siege Breaker | 700% | 120% | 61% | 175% |
| Demon | Throk Bloodaxe | 630% | 120% | 67% | 170% |
| Demon | The Bone King | 490% | 120% | 58% | 190% |
| Demon | The Grave Knight | 700% | 120% | 67% | 150% |
| Demon | The Lich | 560% | 120% | 76% | 115% |
| Demon | Murkgut the Bog Troll | 700% | 120% | 63% | 180% |
| Demon | Frostgrim the Ice Troll | 735% | 120% | 59% | 185% |
| Demon | Mogrash the Mountain | 770% | 120% | 58% | 185% |
| Dragonkin | Fighter | 130% | 118% | 80% | 125% |
| Dragonkin | Grunt | 65% | 118% | 64% | 106% |
| Dragonkin | Champion | 195% | 118% | 60% | 143% |
| Dragonkin | Elite | 390% | 118% | 56% | 162% |
| Dragonkin | Vexara the Ashen Witch | 910% | 118% | 62% | 187% |
| Dragonkin | Azrakul the Forgelord | 1105% | 118% | 57% | 212% |
| Dragonkin | Malphas the Pit Warden | 1170% | 118% | 57% | 212% |
| Dragonkin | Skarn the Ember Drake | 1105% | 118% | 59% | 212% |
| Dragonkin | Nyssara the Frost Wyrm | 1105% | 118% | 57% | 212% |
| Dragonkin | Vyrathax the Elder Wyrm | 1170% | 118% | 56% | 218% |
| Dragonkin | Boom the Bomb King | 1170% | 118% | 48% | 212% |
| Dragonkin | Zhog the Hexmaster | 780% | 118% | 72% | 137% |
| Dragonkin | Gruk Crown-of-Nails | 1300% | 118% | 56% | 250% |
| Dragonkin | Hex Acolyte | 52% | 118% | 80% | 106% |
| Dragonkin | Soul Thrall | 58% | 118% | 80% | 100% |
| Dragonkin | Grasha the Bonecaller | 910% | 118% | 62% | 187% |
| Dragonkin | Dukar Ironjaw the Siege Breaker | 1300% | 118% | 54% | 218% |
| Dragonkin | Throk Bloodaxe | 1170% | 118% | 60% | 212% |
| Dragonkin | The Bone King | 910% | 118% | 52% | 237% |
| Dragonkin | The Grave Knight | 1300% | 118% | 60% | 187% |
| Dragonkin | The Lich | 1040% | 118% | 68% | 143% |
| Dragonkin | Murkgut the Bog Troll | 1300% | 118% | 56% | 225% |
| Dragonkin | Frostgrim the Ice Troll | 1365% | 118% | 52% | 231% |
| Dragonkin | Mogrash the Mountain | 1430% | 118% | 52% | 231% |
| Goblin | Fighter | 90% | 90% | 120% | 80% |
| Goblin | Grunt | 45% | 90% | 96% | 68% |
| Goblin | Champion | 135% | 90% | 90% | 92% |
| Goblin | Elite | 270% | 90% | 84% | 104% |
| Goblin | Vexara the Ashen Witch | 630% | 90% | 93% | 120% |
| Goblin | Azrakul the Forgelord | 765% | 90% | 86% | 136% |
| Goblin | Malphas the Pit Warden | 810% | 90% | 86% | 136% |
| Goblin | Skarn the Ember Drake | 765% | 90% | 88% | 136% |
| Goblin | Nyssara the Frost Wyrm | 765% | 90% | 86% | 136% |
| Goblin | Vyrathax the Elder Wyrm | 810% | 90% | 84% | 140% |
| Goblin | Boom the Bomb King | 810% | 90% | 72% | 136% |
| Goblin | Zhog the Hexmaster | 540% | 90% | 108% | 88% |
| Goblin | Gruk Crown-of-Nails | 900% | 90% | 84% | 160% |
| Goblin | Hex Acolyte | 36% | 90% | 120% | 68% |
| Goblin | Soul Thrall | 40% | 90% | 120% | 64% |
| Goblin | Grasha the Bonecaller | 630% | 90% | 93% | 120% |
| Goblin | Dukar Ironjaw the Siege Breaker | 900% | 90% | 81% | 140% |
| Goblin | Throk Bloodaxe | 810% | 90% | 90% | 136% |
| Goblin | The Bone King | 630% | 90% | 78% | 152% |
| Goblin | The Grave Knight | 900% | 90% | 90% | 120% |
| Goblin | The Lich | 720% | 90% | 102% | 92% |
| Goblin | Murkgut the Bog Troll | 900% | 90% | 84% | 144% |
| Goblin | Frostgrim the Ice Troll | 945% | 90% | 79% | 148% |
| Goblin | Mogrash the Mountain | 990% | 90% | 78% | 148% |
| Orc | Fighter | 115% | 105% | 90% | 110% |
| Orc | Grunt | 57% | 105% | 72% | 93% |
| Orc | Champion | 172% | 105% | 67% | 126% |
| Orc | Elite | 345% | 105% | 63% | 143% |
| Orc | Vexara the Ashen Witch | 805% | 105% | 70% | 165% |
| Orc | Azrakul the Forgelord | 977% | 105% | 64% | 187% |
| Orc | Malphas the Pit Warden | 1035% | 105% | 64% | 187% |
| Orc | Skarn the Ember Drake | 977% | 105% | 66% | 187% |
| Orc | Nyssara the Frost Wyrm | 977% | 105% | 64% | 187% |
| Orc | Vyrathax the Elder Wyrm | 1035% | 105% | 63% | 192% |
| Orc | Boom the Bomb King | 1035% | 105% | 54% | 187% |
| Orc | Zhog the Hexmaster | 690% | 105% | 81% | 121% |
| Orc | Gruk Crown-of-Nails | 1150% | 105% | 63% | 220% |
| Orc | Hex Acolyte | 46% | 105% | 90% | 93% |
| Orc | Soul Thrall | 51% | 105% | 90% | 88% |
| Orc | Grasha the Bonecaller | 805% | 105% | 70% | 165% |
| Orc | Dukar Ironjaw the Siege Breaker | 1150% | 105% | 61% | 192% |
| Orc | Throk Bloodaxe | 1035% | 105% | 67% | 187% |
| Orc | The Bone King | 805% | 105% | 58% | 209% |
| Orc | The Grave Knight | 1150% | 105% | 67% | 165% |
| Orc | The Lich | 920% | 105% | 76% | 126% |
| Orc | Murkgut the Bog Troll | 1150% | 105% | 63% | 198% |
| Orc | Frostgrim the Ice Troll | 1207% | 105% | 59% | 203% |
| Orc | Mogrash the Mountain | 1265% | 105% | 58% | 203% |
| Skeleton | Fighter | 70% | 115% | 100% | 100% |
| Skeleton | Grunt | 35% | 115% | 80% | 85% |
| Skeleton | Champion | 105% | 115% | 75% | 115% |
| Skeleton | Elite | 210% | 115% | 70% | 130% |
| Skeleton | Vexara the Ashen Witch | 490% | 115% | 78% | 150% |
| Skeleton | Azrakul the Forgelord | 595% | 115% | 72% | 170% |
| Skeleton | Malphas the Pit Warden | 630% | 115% | 72% | 170% |
| Skeleton | Skarn the Ember Drake | 595% | 115% | 74% | 170% |
| Skeleton | Nyssara the Frost Wyrm | 595% | 115% | 72% | 170% |
| Skeleton | Vyrathax the Elder Wyrm | 630% | 115% | 70% | 175% |
| Skeleton | Boom the Bomb King | 630% | 115% | 60% | 170% |
| Skeleton | Zhog the Hexmaster | 420% | 115% | 90% | 110% |
| Skeleton | Gruk Crown-of-Nails | 700% | 115% | 70% | 200% |
| Skeleton | Hex Acolyte | 28% | 115% | 100% | 85% |
| Skeleton | Soul Thrall | 31% | 115% | 100% | 80% |
| Skeleton | Grasha the Bonecaller | 490% | 115% | 78% | 150% |
| Skeleton | Dukar Ironjaw the Siege Breaker | 700% | 115% | 68% | 175% |
| Skeleton | Throk Bloodaxe | 630% | 115% | 75% | 170% |
| Skeleton | The Bone King | 490% | 115% | 65% | 190% |
| Skeleton | The Grave Knight | 700% | 115% | 75% | 150% |
| Skeleton | The Lich | 560% | 115% | 85% | 115% |
| Skeleton | Murkgut the Bog Troll | 700% | 115% | 70% | 180% |
| Skeleton | Frostgrim the Ice Troll | 735% | 115% | 66% | 185% |
| Skeleton | Mogrash the Mountain | 770% | 115% | 65% | 185% |
| Troll | Fighter | 140% | 100% | 80% | 140% |
| Troll | Grunt | 70% | 100% | 64% | 119% |
| Troll | Champion | 210% | 100% | 60% | 161% |
| Troll | Elite | 420% | 100% | 56% | 182% |
| Troll | Vexara the Ashen Witch | 980% | 100% | 62% | 210% |
| Troll | Azrakul the Forgelord | 1190% | 100% | 57% | 238% |
| Troll | Malphas the Pit Warden | 1260% | 100% | 57% | 238% |
| Troll | Skarn the Ember Drake | 1190% | 100% | 59% | 238% |
| Troll | Nyssara the Frost Wyrm | 1190% | 100% | 57% | 238% |
| Troll | Vyrathax the Elder Wyrm | 1260% | 100% | 56% | 245% |
| Troll | Boom the Bomb King | 1260% | 100% | 48% | 238% |
| Troll | Zhog the Hexmaster | 840% | 100% | 72% | 154% |
| Troll | Gruk Crown-of-Nails | 1400% | 100% | 56% | 280% |
| Troll | Hex Acolyte | 56% | 100% | 80% | 119% |
| Troll | Soul Thrall | 63% | 100% | 80% | 112% |
| Troll | Grasha the Bonecaller | 980% | 100% | 62% | 210% |
| Troll | Dukar Ironjaw the Siege Breaker | 1400% | 100% | 54% | 245% |
| Troll | Throk Bloodaxe | 1260% | 100% | 60% | 238% |
| Troll | The Bone King | 980% | 100% | 52% | 266% |
| Troll | The Grave Knight | 1400% | 100% | 60% | 210% |
| Troll | The Lich | 1120% | 100% | 68% | 161% |
| Troll | Murkgut the Bog Troll | 1400% | 100% | 56% | 252% |
| Troll | Frostgrim the Ice Troll | 1470% | 100% | 52% | 259% |
| Troll | Mogrash the Mountain | 1540% | 100% | 52% | 259% |
