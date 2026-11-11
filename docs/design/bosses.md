# Bosses

The monster at the end of a dungeon. Built 2026-10-25 for both dungeons: the Crypt's three goblin bosses and the Graveyard's three skeleton bosses, one of them drawn (per seed) as the final encounter of every level 4 dungeon, guarding the chests in the chest room. Numbers are **Proposed** (Claude's picks, to tweak); the generators that write the data are `tools/gen_goblin_bosses.py` and `tools/gen_skeleton_bosses.py`.

## The design rule

Ricardo (2026-10-25): *"I like the bosses being more telegraphed and slow but heavy hitting as a concept in general."* So every boss, whatever it is:

- **Slow**: long startups and long recoveries (a boss's moves start at 20 SF for its weapon's light and 40+ SF for its Skills, and never recover in under 26 RF, except the first links of a chained move) and a low Speed, so a fight is a dance of reading a wind-up, stepping out and punishing the recovery.
- **Telegraphed**: every move has a long startup, flagged `ActionData.telegraphed` (the sim skips aim assist for it). The red floor zones the view drew for it were **removed 2026-11-01**: Settings > Attack timing now draws the hitbox (orange) for the enemy types you tick (Bosses, Soldiers, Fighters); **Bosses is on by default for everyone** (2026-11-01, saves from before gain it once). Projectile-only moves and bomb landing rings are no longer drawn.
- **Never stunned, never moved** (Ricardo, 2026-11-05): no hit, Skill, Super, parry, status or item staggers, flinches, stuns, roots, knocks back, pushes or pulls a boss (`CombatSim._push` and `apply_status` refuse a boss; slow and damage over time still work). Only exposed states the boss enters itself (a wall crash, an exhausted berserk) open it up.
- **Unique and scary** (2026-11-05): every boss has a signature mechanic no other boss has; the plan is in [boss-uniques.md](boss-uniques.md).
- **Heavy hitting**: its weapon's heavy is worth 150% or more, its Skills are the biggest single hits a soldier has, and it never flinches (2026-10-30: no hit, Ultimates included, staggers or interrupts a boss, and the Staggered status does not take).

## How a boss is built

A boss is a **unit** (`UnitData`, category Boss, `data/units/<id>.tres`) with a **kit** in the same file: `weapon`, `specials` (its three moves, `FighterStats.equipped_as_soldier` puts them on), `ai` (an `AiProfile`, with `special_weight` so it opens with its own moves), `phases`, an optional `ward_unit` and `hover_px`. It is drawn as a goblin in its own armor (`data/armor/bosses/`, 12 pieces) at a bigger size, with the Brigand's gear left at home. Nothing in the sim is a special case for a boss by id; a Graveyard boss will be more data.

- **Phases** (`BossPhase`: a `health_percent` and an `ActionData`): when its Health first falls to a threshold, the boss queues the action; when it is next free, it does it (`BossRules`). The notches on the boss bar show them.
- **Summons** (`ActionData.summon_unit`, `summon_count`): a move that calls soldiers sends a `summon` event; the host (`DungeonRunner`, the Training Room) spawns them around the room on the boss's side, awake, at the level of the boss less its offset, at most 8 alive at once (`MAX_REINFORCEMENTS`). The boss room stays locked until the boss and all its soldiers are dead.
- **Ward** (`ward_unit`, `ward_gain_per_second`, `ward_max`): the boss's Barrier refills while soldiers of that unit live, so the Hexmaster's acolytes must die first.
- **Bombs** (`ProjectileData.burst_radius`): a bomb does nothing on the way; when its fuse (lifetime) ends it bursts and hits everyone hostile in the ring once (a block or parry still counts). Speed 0 plants it where the boss stands.
- **Rising bones** (`UnitData.revives`, `bones_hits`, `rise_action`): a boss of the skeletons falls into a pile like any skeleton, but its pile takes `bones_hits` hits to break (the hits show as `bones_hit` events), it comes back only `revives` times (-1: as often as the race does, 0: never, so a boss without bones is simply defeated), and its `rise_action` is queued when it gets up.
- **Guard** (`ActionData.guard_cut_percent`): during the active frames of a guarding move, a hit from the front (inside the move's `block_arc`) takes that percent off its damage, never interrupts the move and never makes the fighter flinch; it is seen and heard as a block. The view draws a bright arc on the floor in front of it.
- **Phase-gated moves** (`ActionData.min_boss_phase`, `max_boss_phase`): a move the boss can use only from, or only until, a phase (the Grave Knight loses his Shield Wall and gains the Dread Rend when his shield flies off).
- **Drops**: the boss room's boss drops a burst of coins and potions (`DungeonTheme.boss_coins`, `boss_potions`).

## The three of the Crypt

| Boss | Size | Health | Speed | Weapon | Moves | Phases |
|---|---|---|---|---|---|---|
| **Gruk Crown-of-Nails**, the Warlord (`goblin_warlord`) | 200% | 1000% | 70% | Warlord Cleaver (light 24 SF, medium 36, heavy Crown Smash 52, 48 RF) | **Skull Crusher** (60 SF, a big ring around him), **Warlord's Charge** (50 SF, a long lane), **War Drum** (80 SF, calls 3 grunts, Rallied buff) | 66% and 33% War Drum, 15% **Bloodied Roar** |
| **Zhog the Hexmaster** (`goblin_hexmaster`) | 110% | 600% | 90% | Hexmaster Staff, hovers 36 px | **Hex Bolt** (50 SF, poisons), **Curse Circle** (64 SF, a ring that chills), **Call Acolytes** (72 SF, calls 2 hex acolytes) | 100% and 55% Call Acolytes, 25% **Frenzied Hex**; Ward from the acolytes (30 a second, up to 400) |
| **Boom the Bomb King** (`goblin_bomb_king`) | 170% | 900% | 60% | Bomb King Maul | **Bomb Lob** (44 SF, one bomb with a ring, burns), **Bomb Line** (three planted bombs in a row that go off one after another), **Chain Blast** (80 SF, a huge ring, 90 damage) | 60% **Light the Fuse** (buff), 25% Chain Blast |

The **hex acolyte** (`hex_acolyte`) is a Soldier with 40% Health, a Curse Bolt (40 SF, chills) and its own AI, only ever summoned.

## The three of the Graveyard

| Boss | Size | Health | Speed | Weapon | Moves | Phases |
|---|---|---|---|---|---|---|
| **The Bone King** (`skeleton_bone_king`) | 190% | 700% | 65% | Bone King's Halberd (light 28 SF, medium 40, heavy Executioner's Drop 56 SF, 52 RF) | **Grave Slam** (64 SF, a big ring), **Bone Toss** (48 SF, a heavy thrown bone, bleeds), **Bone Roar** (80 SF, calls 3 skeleton grunts) | 66% and 33% Bone Roar; **rises twice** from a pile that takes 4 hits to break, with half his Health, **Rise Again** (calls 4 grunts, faster) |
| **The Lich** (`skeleton_lich`) | 115% | 800% | 85% | Lich's Staff, hovers 40 px | **Soul Orb** (52 SF, a slow orb that bursts in a ring where it stops, chills), **Grave Circle** (66 SF, a ring of hands that roots), **Raise Thralls** (72 SF, calls 3 Soul Thralls) | 100% and 60% Raise Thralls, 25% **Soul Storm** (4 more thralls, casts faster); Ward from the thralls (24 a second, up to 450) |
| **The Grave Knight** (`skeleton_grave_knight`) | 150% | 1000% | 75% | Grave Knight's Greatsword | **Shield Wall** (40 SF, then walks 160 px with the shield up, a full guard of the front, then the **Shield Bash**, 74 damage, dazes), **Grave Charge** (56 SF, a long lane), **Dread Rend** (62 SF, a long thrust, only after the shield is gone) | 50% **Shield Toss** (flings the shield, 64 damage, and fights faster); no more Shield Wall |

The **Soul Thrall** (`lich_thrall`) is a Soldier with 45% Health that floats, throws a small slow chilling bolt and leaves no bones. (The pitch's phylactery became the Soul Storm: a second wave of thralls feeds the Barrier the same way.)

## The twelve of the late dungeons (built 2026-10-27, numbers Proposed)
Three bosses end each dungeon from level 11 to 30 (one picked by the dungeon's seed) (`tools/gen_late_bosses.py`, `data/bosses/`, art in `tools/lowpoly/late_boss_armor.py` and `late_boss_weapons.py`), with phases, summons and telegraphed heavy moves like the others: **Throk Bloodaxe** (orc Warchief, Warcamp), **Mogrash the Mountain** (troll, Troll Caverns), **Azrakul the Forgelord** (demon, Ember Forge) and **Vyrathax the Elder Wyrm** (dragonkin, Dragon's Roost). The other two of each race, with their own kits (ranged casters keep their distance; charges, chains, breaths and poison or frost on hit):
- **Warcamp:** **Grasha the Bonecaller** (a shaman with a bone spear: Bone Volley, Ghost Wail, Call the Fallen) and **Dukar Ironjaw the Siege Breaker** (a hammer and a Ram Charge: Breaching Slam, Battle Horn).
- **Troll Caverns:** **Murkgut the Bog Troll** (poison: Bog Spit, Mire Pound, Swamp Call) and **Frostgrim the Ice Troll** (chilling: Ice Boulder, Frost Pound, Glacier Call).
- **Ember Forge:** **Vexara the Ashen Witch** (a scythe and bolts of violet fire: Ash Bolt, Cinder Ring, Call the Cinders) and **Malphas the Pit Warden** (a long burning Chain Lash, Hellfire Slam, Warden's Whistle).
- **Dragon's Roost:** **Skarn the Ember Drake** (Ember Breath, Wing Buffet, Drake's Roar) and **Nyssara the Frost Wyrm** (Frost Breath, Ice Shards, Winter's Roar).
Each has armor and a weapon model of its own (`tools/lowpoly/more_boss_armor.py`, `more_boss_weapons.py`; the first bosses' are in `late_boss_armor.py` and `late_boss_weapons.py`). `tests/test_late_bosses.gd` checks all twelve. Since the boss reworks of 2026-11-11 each of the twelve also has the signature mechanic of [boss-uniques.md](boss-uniques.md) (Bloodrage ramp, Raise the Fallen, Siege Gate, rubble, plague, Whiteout, Unbound, the blink, the closing ring, flight, ember islands, Absolute Zero), checked by `tests/test_boss_reworks.gd`.

## Trying them

Training Room, Esc menu, Dummy tab: pick the Goblin race and the unit **Boss: Warlord / Hexmaster / Bomb King**, or the Skeleton race and **Boss: Bone King / Lich / Grave Knight**, and the **Full AI** dummy. The dungeon: a level 4 Crypt or Graveyard with a boss room; the boss is one of its three.

## Not built yet

The boss room's reward (the end chest and a boss-only drop), bombs that can be hit back, (Online co-op for boss fights works since the co-op descents: bosses are in the shared game.) See [../todo.md](../todo.md).


## Every boss has a model of its own (built 2026-11-07, Ricardo)
Armor, weapon and body: the Scrapmoor's four field bosses (Snaggle, Fenwick, Gutrot, Mazka) got armor sets and weapons of their own (they wore the Grunt's rags under a borrowed helm and held nothing), Gorrek's Twin got his own cleavers, and every other boss got a body of its own (`tools/lowpoly/boss_bodies.py`, `troll_boss_bodies.py`, drawn from `art/human/<unit id>/`). `tests/test_boss_models.gd` keeps it so.
