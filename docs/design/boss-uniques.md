# Boss Uniques (proposal, 2026-11-05, Ricardo)

**Status: Proposed, design only. Nothing here is built.** Numbers are Claude's picks. Asked by Ricardo (2026-11-05): rare drops that only a boss gives, each tied to what that boss does, with an ability or rule change no attribute can give (a mirror shield that reflects projectiles, a helm of bombardment that drops bombs on kills), plus one normal random attribute that the Jewel of Shuffle can reroll. First a review of every boss's mechanics so each one is really unique, then a unique per boss, spread across the archetypes.

Game rule that holds for all of it: **a player needs zero configuration from level 1 to 30.** Uniques are optional depth. No new inputs, no new menu a player must visit, nothing in the sim that a fighter without one notices.

## Part 1: Review of the 18 bosses

Read from `docs/design/bosses.md`, `tools/gen_goblin_bosses.py`, `gen_skeleton_bosses.py`, `gen_late_bosses.py`.

### What each does today

| # | Boss (dungeon) | Mechanics today |
|---|---|---|
| 1 | Gruk Crown-of-Nails, goblin Warlord (Crypt) | big ring (Skull Crusher), long charge lane, War Drum calls 3 grunts and Rallies, Bloodied Roar at 15% |
| 2 | Zhog the Hexmaster (Crypt) | hovers, poison bolt, chilling Curse Circle, calls acolytes, **Ward** (Barrier refills while acolytes live) |
| 3 | Boom the Bomb King (Crypt) | **bombs** with a fuse and a ring, three planted bombs in a row, Chain Blast, Light the Fuse |
| 4 | The Bone King (Graveyard) | halberd, Grave Slam ring, bleeding Bone Toss, Bone Roar calls grunts, **rises twice** from a pile |
| 5 | The Lich (Graveyard) | hovers, Soul Orb, Grave Circle (roots), calls thralls, **Ward** fed by thralls |
| 6 | The Grave Knight (Graveyard) | **Shield Wall** frontal guard then Shield Bash, Grave Charge, **Shield Toss** at 50% |
| 7 | Throk Bloodaxe, orc Warchief (Warcamp) | Whirling Axes ring (stagger), Savage Leap, War Cry calls 3 grunts, Blood Roar calls 4 and speeds up |
| 8 | Grasha the Bonecaller (Warcamp) | keeps distance, Bone Volley, Ghost Wail ring (stagger), calls grunts twice |
| 9 | Dukar Ironjaw (Warcamp) | Ram Charge (long lane), Breaching Slam ring (stagger), Battle Horn calls grunts twice |
| 10 | Mogrash the Mountain (Troll Caverns) | Boulder Throw, Ground Pound ring (stagger), Call of the Deep (grunts + Stoneskin buff), Cave-In calls 4 |
| 11 | Murkgut the Bog Troll (Troll Caverns) | Bog Spit (poison burst), Mire Pound ring (poison), Swamp Call twice |
| 12 | Frostgrim the Ice Troll (Troll Caverns) | Ice Boulder (slow burst), Frost Pound ring (slow), Glacier Call twice |
| 13 | Azrakul the Forgelord (Ember Forge) | Molten Slam ring (burn), Fire Wave, Summon Imps, Overheat calls 2 and speeds up |
| 14 | Vexara the Ashen Witch (Ember Forge) | scythe, Ash Bolt (burn), Cinder Ring (burn), Call the Cinders twice |
| 15 | Malphas the Pit Warden (Ember Forge) | long burning Chain Lash, Hellfire Slam ring (burn), Warden's Whistle twice |
| 16 | Vyrathax the Elder Wyrm (Dragon's Roost) | Fire Breath cone (burn), Tail Sweep ring (stagger), Wing Gust (slow), Dragon's Roar, Elder Wrath |
| 17 | Skarn the Ember Drake (Dragon's Roost) | Ember Breath cone (burn), Wing Buffet ring (stagger), Drake's Roar twice |
| 18 | Nyssara the Frost Wyrm (Dragon's Roost) | Frost Breath cone (slow), Ice Shards, Winter's Roar twice |

### The overlap, plainly

Only six bosses have a mechanic that is theirs alone: Boom (bombs), Zhog (Ward), the Bone King (rising), the Lich (roots), the Grave Knight (guard and shield) and, a little, Gruk (Rally). The twelve bosses of the late dungeons are one template with a new skin:

1. **Phases 1 and 2 are the same move in 10 of the 12.** Every late boss "calls N grunts and gets faster" at 66% and 33%. The grunts are the race's grunt. The calls only differ in name.
2. **A ring slam that staggers or applies the dungeon's status** appears on 11 of 18 bosses (Gruk, Bone King, Throk, Grasha, Dukar, Mogrash, Murkgut, Frostgrim, Azrakul, Vexara, Malphas, Tail Sweep).
3. **A breath cone** appears three times in the Dragon's Roost (Vyrathax, Skarn, Nyssara).
4. **A thrown burst** (bone, boulder, bog, ice) is one `ProjectileData` with a different color on five bosses.
5. **The Ward** is on both the Hexmaster and the Lich.
6. **Status as identity** (burn, poison, slow) is the demon, troll and dragonkin races' passive plus a status on every move, so the three trolls and three demons feel the same apart from the color.

### Proposed changes (each boss gets one signature rule nobody else has)

Most are data plus one small sim rule each. They are also what the uniques in Part 2 are built on, so the boss and its drop teach the same idea. Grunt calls stay on bosses that fit (Gruk, Zhog, Bone King, Lich) and go from the others.

| # | Boss | Signature (new or kept) | Replaces |
|---|---|---|---|
| 1 | Gruk | **Rally banner**: his grunts carry one banner bearer; the Rallied buff on all his soldiers lasts only while the bearer lives | War Drum's flat buff |
| 2 | Zhog | **Ward** (kept, his alone) and **hex marks**: Curse Circle marks players; a marked player's hits feed his Ward | keeps |
| 3 | Boom | **Bombs** (kept); bombs can be hit back at him (already on the to-do list) | keeps |
| 4 | Bone King | **Rises** (kept) | keeps |
| 5 | Lich | **Grasping hands**: Grave Circle becomes a lasting zone that roots whoever stands in it; the thralls' Ward goes (Zhog keeps the Ward); thralls instead orbit and are consumed by Soul Storm | Ward, 10 s ring |
| 6 | Grave Knight | **Shield Wall reflects projectiles** while it is up; the shield returns when thrown (a boomerang) | plain guard |
| 7 | Throk | **Bloodrage ramp**: every 10% of Health he loses adds damage and speed, and his Whirling Axes ring grows; no grunt calls | phase 1 and 2 summons |
| 8 | Grasha | **Raise the Fallen**: calls only work on corpses on the floor (soldiers, any fighter's kills); no corpses, no call; Ghost Wail stays | grunt calls from nothing |
| 9 | Dukar | **Wall crash**: Ram Charge into a wall (or a pillar) stuns him 3 s, the one boss opening a punish window; no grunt calls | summons |
| 10 | Mogrash | **Stoneskin shell**: after Ground Pound he hardens (40% less damage, can't be pushed) until a crack bar fills from hits | Stoneskin buff + Cave-In |
| 11 | Murkgut | **Plague**: his poison spreads from a poisoned target to anyone near it, players included; no ring slam, a poison cloud zone instead | ring slam, grunt calls |
| 12 | Frostgrim | **Freeze and shatter**: three chills in 6 s freeze a fighter solid (rooted 2 s, takes +25% from the next hit, which shatters into a ring) | grunt calls |
| 13 | Azrakul | **Heat gauge**: every hit he lands adds Heat; at full he vents a Molten Slam ring and resets | Overheat buff + imps |
| 14 | Vexara | **Ash step**: when you get close she blinks 250 px away and leaves a burning ash cloud; no ring | Cinder Ring, grunt calls |
| 15 | Malphas | **Chain hook**: Chain Lash pulls whoever it hits to him; no ring slam | Hellfire Slam ring, grunt calls |
| 16 | Vyrathax | **Flight**: at 66% and 33% he takes off (untargetable, ground-immune you) and rains fire down in lanes, then lands | Dragon's Roar, Elder Wrath |
| 17 | Skarn | **Ember trail**: he leaves burning ground wherever he walks or charges; keeps Ember Breath (the one cone) | Wing Buffet ring, grunt calls |
| 18 | Nyssara | **Whiteout**: a cold field round her slows everything inside and slows projectiles that enter; Ice Shards stays; no breath cone | Frost Breath, grunt calls |

Result: the ring slam stays on 4 bosses (Gruk, Bone King, Throk, Azrakul's vent), the breath cone on one, summons on five, and every boss has a rule you can name. Cost: each is a small sim rule (listed in Part 3). Doing Part 1 is optional for uniques but strongly recommended: a unique themed on a boss's mechanic is only exciting if the boss has the mechanic.

## Part 2: The 18 uniques

One unique per boss. A unique is a **piece of gear with a fixed effect** that no attribute gives, one normal random attribute (rolled when it drops, rerollable with the planned Jewel of Shuffle), and its own name and look (boss-themed, the boss's armor or weapon recolored for the first ones). Rarity name: **Unique** (a new color, orange). A Unique has 1 attribute, takes upgrade levels +1 to +12 (they Increase the piece's values and the effect's numbers by 5% a level, never cooldowns), and the Jewel of Upgrade does not work on it (no rarity above Unique).

Tier follows the dungeon: Crypt 1, Graveyard 2, Warcamp and Troll Caverns 3, Ember Forge and Dragon's Roost 4 (requirements 6 / 30 / 60 / 90 in the archetype's stat, half each for a hybrid). All durations and chances below are Proposed.

| # | Boss | Unique | Slot | Effect | Built for |
|---|---|---|---|---|---|
| 1 | Gruk | **Crown of Nails** | Helm | **Rally.** 5 kills within 10 s Rally you and allies within 400 px for 15 s: +10% move and attack speed. (Needs a new kill streak count.) | Gladiator |
| 2 | Zhog | **Hexmaster's Focus** | Off hand (Catalyst) | **Hex Siphon.** While an enemy within 500 px has a status your Skills put on it, your Barrier recovers 20 a second and your Specials cost 10% less Mana. | Wizard |
| 3 | Boom | **Helm of Bombardment** | Helm | **Bombardment.** An enemy you kill drops a bomb: after 1.2 s it bursts for 60% of your Combo damage in a 110 px ring, hitting enemies only. A bomb that kills drops another, at most 3 in a chain. | Ranger |
| 4 | Bone King | **Ribcage of the Bone King** | Chest | **Rise Again.** Once per run, a killing blow leaves you as a bone pile for 4 s (nothing can hit or target you), then you rise with 50% Health. Co-op: a teammate breaking the pile (4 hits) gets you up at once. | Barbarian |
| 5 | Lich | **Gloves of the Grasping Dead** | Gloves | **Grasping Hands.** Your Specials that hit raise a Grave Circle at the target, 140 px, roots whoever is in it 1 s (once per enemy, 8 s cooldown). | Scholar |
| 6 | Grave Knight | **Aegis of the Grave Knight** | Off hand (Shield) | **Mirror Wall.** While you block, a projectile that hits the shield is reflected at the shooter for its full damage. A Perfect parry also Shield Bashes (dazes) the attacker. | Crusader |
| 7 | Throk | **Bloodaxe** | Weapon (two-handed axe) | **Bloodrage.** For every 10% Health you lack, +4% damage and +3% attack speed (up to +40% and +30% at 0). Under 30% Health your Combo hits heal 2%. | Barbarian |
| 8 | Grasha | **Bonecaller's Skullmask** | Helm | **Raise the Fallen.** A kill has a 20% chance to raise the dead as a bone thrall for 20 s (up to 3) that fights with its Combo, 50% of your Combo damage. | Scholar |
| 9 | Dukar | **Siegebreaker Greaves** | Pants | **Ram.** A Dodge into an enemy becomes a shoulder charge: knocks it back 200 px, and smashing it into a wall or another enemy stuns both for 2 s and hurts both for 100% of your Combo damage. | Crusader |
| 10 | Mogrash | **Stoneskin Slab** | Chest | **Stand Your Ground.** After standing still for 1 s (no move, no attack) you cannot be pushed or staggered and take 30% less damage until you move. | Cleric |
| 11 | Murkgut | **Bogrot Gauntlets** | Gloves | **Plague.** When an enemy you poisoned dies, it bursts into a cloud (150 px): everyone near it is poisoned for the time left on the dead one. | Assassin |
| 12 | Frostgrim | **Bracers of the Ice Troll** | Gloves | **Freeze.** Your third chill on an enemy within 6 s freezes it solid for 2 s; the next hit on it shatters the ice for +25% damage and a 100 px ring of chill. | Assassin |
| 13 | Azrakul | **Forgelord's Hammer** | Weapon (two-handed hammer) | **Heat.** Each Combo hit you land without being hit adds Heat (5 at most). At 5, the next hit vents a Molten Slam ring for 150% weapon damage, burning, and resets. Getting hit resets. | Druid |
| 14 | Vexara | **Ashen Step Boots** | Pants | **Ash Step.** Your Dodge becomes a blink 220 px (same cost, same invulnerable frames) and leaves an ash cloud for 3 s that burns whoever stands in it. | Wizard |
| 15 | Malphas | **Warden's Chainhook** | Weapon (flail or whip) | **Hook.** Your Unique pulls the first enemy it hits 120 px toward you. Bosses and heavy units cannot be pulled, but take +15% from the pull. | Gladiator |
| 16 | Vyrathax | **Wyrmwing Mantle** | Chest | **Wings.** Your Dodge goes 50% farther and you are airborne through it and for 0.5 s after: floor rings, spikes, bombs and ground zones cannot hurt you. | Ranger |
| 17 | Skarn | **Drakeheel Greaves** | Pants | **Ember Trail.** Moving fast (dash, sprint, charge) leaves burning ground for 3 s that burns enemies, not you or allies. | Monk |
| 18 | Nyssara | **Seal of Winter** | Off hand (Seal) | **Whiteout.** A cold field of 250 px round you: enemies in it are 15% slower and the projectiles they fire into it are 50% slower. Allies are unaffected. | Cleric |

Each effect is something no attribute does: an attribute is a number on an existing rule (Frost makes a hit slow; Freeze adds a new state that other hits can cash in). Where an effect leans on an existing system (statuses, Barrier, Dodge) it only adds a trigger.

### Distribution

Every archetype has at least one unique built for it, and all four stats appear equally often (a pure archetype counts for its stat, a hybrid for both).

| Archetype | Uniques | Count |
|---|---|---|
| Barbarian (Str) | Ribcage of the Bone King, Bloodaxe | 2 |
| Wizard (Int) | Hexmaster's Focus, Ashen Step Boots | 2 |
| Ranger (Dex) | Helm of Bombardment, Wyrmwing Mantle | 2 |
| Cleric (Spirit) | Stoneskin Slab, Seal of Winter | 2 |
| Crusader (Str + Spirit) | Aegis of the Grave Knight, Siegebreaker Greaves | 2 |
| Gladiator (Str + Dex) | Crown of Nails, Warden's Chainhook | 2 |
| Assassin (Int + Dex) | Bogrot Gauntlets, Bracers of the Ice Troll | 2 |
| Scholar (Int + Spirit) | Gloves of the Grasping Dead, Bonecaller's Skullmask | 2 |
| Druid (Str + Int) | Forgelord's Hammer | 1 |
| Monk (Dex + Spirit) | Drakeheel Greaves | 1 |

Stat pull (full for a pure archetype, shared for a hybrid): Strength 7, Intelligence 7, Dexterity 7, Spirit 7. Slots: 3 helms/chests/gloves/pants... precisely helm 3, gloves 3, chest 3, pants 3, weapon 3, off hand 3. Any archetype can wear any piece it meets the requirement for, so the Druid and Monk (one each) can also take a parent's unique; if the next batch grows, they come first.

## Part 3: How it works

**Drop.** Only from the boss itself, one roll per player per kill (`ChestRoller`, seeded from the dungeon seed and the player's slot, so every machine agrees): **10% base**, and a bad-luck counter per boss adds **+5% for every kill without it**, up to 50%, reset when it drops. A dungeon draws one of three bosses by seed, so a player meets each about a third of runs; with the counter a unique shows within a few kills of one boss. A boss drops only its own unique (no loot table of other uniques). It lands in the loot summary and the Armory like any piece, a Survivor run's act boss drops it at half the rate (Survivors has a boss at the end of each act on the same themes). It is never in the end chest, in shops, or craftable.

**Attribute and Shuffle.** One attribute rolled on drop like Uncommon gear (the boss's room already guarantees Uncommon): kind from the piece's face, size from `attribute_weights`. Jewel of Shuffle rerolls it; nothing else changes the effect.

**Versus, Duel Pit, Training Room.** Uniques work in dungeons, Survivor runs and the Training pen (to try them); Versus and the Duel Pit use the shown gear without the effect, so PvP stays even. (Decision for Ricardo below.)

**Sim cost** (the sim stays integer and deterministic; each effect is a small rule on `FighterStats` or `GearGems`'s sibling, read by `CombatSim`, copyable by `StateUtil`): a **unique id on the piece** (`GearInstance.unique`), a table `data/loot/uniques.tres` for numbers, and per effect:
- Small: Rally (kill streak buff), Hex Siphon, Bloodrage, Stand Your Ground, Wings, Seal of Winter (an aura), Ash Step (dodge variant), Hook (a pull on one hit).
- Medium: Bombardment, Rise Again (a revive state), Raise the Fallen (allied units, caps), Plague, Freeze (a new state), Heat, Grasping Hands, Ember Trail (`trail_action` already exists for fire carpets), Mirror Wall (a deflect on block, parry rewards deflect already exists), Ram.
- Boss changes (Part 1) add: banner bearer, corpses, wall crash, shell and crack bar, freeze, heat gauge, blink, pull, flight, trail, field.

**Everything else to do when built** (the `add-anything` list): an icon and name per piece (low poly models in `tools/lowpoly/`), a sound per effect, a rarity color, Glossary part (Uniques), a plain sentence on each card (`PlainText`), Quests ("Hunt the Bomb King's helm" as side quests), the tutorial untouched, tests per effect, saves (old saves unaffected), Online (effects run in the sim, so rollback agrees), the loot summary, the Armory's Character panel preview, `docs/dependency-map.md`, the to-do list.

## Build order if approved
1. Unique pieces (new rarity, table, drop roll, Shuffle hook, Glossary, empty effect) and the first 3 of the Crypt: Crown, Hexmaster's Focus, Helm of Bombardment, with Boom's hit-back bombs.
2. The Graveyard 3, with the Lich's lasting zones and the Grave Knight's reflect.
3. One dungeon at a time after that, with each boss's signature change in the same PR as its unique.

## Questions for Ricardo
1. Part 1 (changing the 12 late bosses so each has its own rule) in or out? Recommended in; the uniques then mean more. It can follow the first batch.
2. Drop rate 10% plus 5% per miss up to 50%: right feel, or rarer?
3. Uniques silent in Versus and the Duel Pit (recommended), or fully on?
4. Upgrade levels raise a Unique's effect numbers (recommended), or only the piece's own values?
5. Druid and Monk have one unique each. Add a second boss drop for them later, or is wearing a parent's fine?
