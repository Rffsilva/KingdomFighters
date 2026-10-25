# Race Charts

Every race's **star chart** (see the [races design](../design/races.md)), scored against the budget so no race ends up better than the others without a price. Humans are 100% on every stat and the frame of reference.

**Generated**: `python3 tools/race_chart.py` rewrites this page from `data/races/` and `data/units/`. Run it after adding or changing a race or a unit type; `python3 tools/race_chart.py --check` fails when a race is out of budget, and `tests/test_races.gd` checks the same rules on every race.

## The budget

The budget is **flexible** (decided 2026-10-24): the stats are not worth the same, so each has a weight (**Proposed**, in `data/races/budget.tres`), in points per percent away from the humans' 100%. A race's **net** is its stats' points added up (humans: 0). The passive is flavor and sits outside the budget.

| Stat | What it multiplies | Points per 1% |
|---|---|---|
| Health | the amount of Health | 10 |
| Mana | Mana and its regeneration | 5 |
| Endurance | Stamina and its regeneration | 8 |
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

| Race | Health | Mana | Endurance | Spirit | Damage | Speed | Size | Carry Weight | Benefits | Cons | Net | Passive | Flags |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Human | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | +0 | 0 | **+0** | — | — |
| Goblin | 90% | 130% | 100% | 80% | 90% | 120% | 80% | 100% | +390 | -410 | **-20** | Slippery: Their dash goes 20% faster. | — |
| Skeleton | 70% | 60% | 140% | 60% | 115% | 100% | 100% | 130% | +665 | -700 | **-35** | Rattling Bones: When defeated, falls in a pile of bones and gets up again after 5 seconds with half its Health, unless the bones are hit first. | — |

### Star charts

Each block is 10%; the first 10 blocks are the humans' 100%.

**Human**

```
Health        ██████████··········  100%  +0
Mana          ██████████··········  100%  +0
Endurance     ██████████··········  100%  +0
Spirit        ██████████··········  100%  +0
Damage        ██████████··········  100%  +0
Speed         ██████████··········  100%  +0
Size          ██████████··········  100%  +0
Carry Weight  ██████████··········  100%  +0
```

**Goblin**

```
Health        █████████···········   90%  -100
Mana          █████████████·······  130%  +150
Endurance     ██████████··········  100%  +0
Spirit        ████████············   80%  -100
Damage        █████████···········   90%  -150
Speed         ████████████········  120%  +240
Size          ████████············   80%  -60
Carry Weight  ██████████··········  100%  +0
```

**Skeleton**

```
Health        ███████·············   70%  -300
Mana          ██████··············   60%  -200
Endurance     ██████████████······  140%  +320
Spirit        ██████··············   60%  -200
Damage        ████████████········  115%  +225
Speed         ██████████··········  100%  +0
Size          ██████████··········  100%  +0
Carry Weight  █████████████·······  130%  +120
```

## Unit types

Unit types change a few numbers and what a unit can do. Their percents **stack** on the race's: an Elite human is 130% of a human's size, an Elite goblin 130% of a goblin's (**Proposed** numbers, a first pass).

| Unit | Health | Damage | Speed | Size | Poise breaks on | Can do |
|---|---|---|---|---|---|---|
| Fighter | 100% | 100% | 100% | 100% | any attack | light, medium, heavy; blocks; dodges; Skills; Mana; Super gauge |
| Grunt | 50% | 100% | 110% | 85% | any attack | light; can't block; can't dodge; no Skills; no Mana; no Super gauge |
| Champion | 150% | 100% | 100% | 115% | mediums and up | light, medium, heavy; can't block; dodges; no Skills; no Mana; no Super gauge |
| Elite | 300% | 100% | 80% | 130% | heavies and up | light, medium, heavy; blocks; dodges; no Skills; no Mana; no Super gauge |

### Race and unit together

The percents a unit of each race ends up with (race × unit).

| Race | Unit | Health | Damage | Speed | Size |
|---|---|---|---|---|---|
| Human | Fighter | 100% | 100% | 100% | 100% |
| Human | Grunt | 50% | 100% | 110% | 85% |
| Human | Champion | 150% | 100% | 100% | 115% |
| Human | Elite | 300% | 100% | 80% | 130% |
| Goblin | Fighter | 90% | 90% | 120% | 80% |
| Goblin | Grunt | 45% | 90% | 132% | 68% |
| Goblin | Champion | 135% | 90% | 120% | 92% |
| Goblin | Elite | 270% | 90% | 96% | 104% |
| Skeleton | Fighter | 70% | 115% | 100% | 100% |
| Skeleton | Grunt | 35% | 115% | 110% | 85% |
| Skeleton | Champion | 105% | 115% | 100% | 115% |
| Skeleton | Elite | 210% | 115% | 80% | 130% |
