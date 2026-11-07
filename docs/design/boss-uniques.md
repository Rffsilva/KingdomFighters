# Boss Uniques (proposal, 2026-11-05, Ricardo)

**Status: approved by Ricardo 2026-11-05 (numbers Proposed). Built so far: the boss rules (never stunned or moved), the unique system (`UniqueData`, `UniqueTable`, `Uniques`, `data/loot/uniques.tres` from `tools/gen_boss_uniques.py`, the drop roll with its bad-luck count, rarity Unique, one attribute) and the Crypt's three uniques (Crown of Nails, Hexmaster's Focus, Helm of Bombardment) with `tests/test_boss_uniques.gd`, plus two Crypt reworks: Boom's bombs can be batted back by a hit (`ProjectileData.hit_back_*`) and Zhog's Curse Circle hexes the fighters it hits, each hexed fighter's damage feeding his Ward Barrier (`ActionData.hex_frames`). Graveyard (built 2026-11-05): the Ribcage of the Bone King (Rise Again), Gloves of the Grasping Dead (Grasping Hands) and Aegis of the Grave Knight (Mirror Wall), the Lich's Grave Circle as a lasting zone and the Grave Knight's Shield Wall reflecting projectiles (`UnitData.reflect_percent`); the Bone King's own rework is still to do. Warcamp (built 2026-11-05): Throk's Bloodmaul (Bloodrage; the Barbarian has no axe, so it is a two-handed maul), Bonecaller's Skullmask (Raise the Fallen: bone thrall fighters raised in the sim, `thrall_ticks`), Siegebreaker Greaves (Ram); Dukar's Ram Charge crashes into a wall and he is stunned 3 s (`ActionData.wall_crash_frames`, the one time a boss can be stunned), Throk's Blood Moon phase (three swings then 3 s exhausted), Grasha's Spirit Totems feeding his Ward. Not built of the Warcamp's design: Throk's Hunted player and thrown axe, Grasha's corpses and ghost form, Dukar's Siege Gate slab, Ram's wall-or-enemy smash. Troll Caverns (built 2026-11-05): Stoneskin Slab (Stand Your Ground), Bogrot Gauntlets (Plague), Bracers of the Ice Troll (Freeze), and a rain move for each troll (`ProjectileData.rain_count`: Mogrash's Rockfall, Murkgut's Bog Flood pools, Frostgrim's Ice Spikes); not built of the design: Mogrash's crack bar and rubble pillars, Murkgut's submerge and plague spread, Frostgrim's ice walls and Whiteout. Ember Forge (built 2026-11-05): Forgelord's Hammer (Heat; the Druid's tier 4 club), Ashen Step Boots (Ash Step), Warden's Chainhook (Hook), and Azrakul's Forge Anvils, Vexara's Ashfall and Malphas's Executioner's Verdict (rain moves); not built of the design: lava tiles and the Heat gauge on Azrakul, Vexara's ash doubles and blink, Malphas's Chain Lash pulling and the closing hellfire walls. Dragon's Roost (built 2026-11-05): Wyrmwing Mantle (Wings), Drakeheel Greaves (Ember Trail), Seal of Winter (Whiteout), and Dragonstorm, Ember Floor and Frost Crystals rain moves; not built of the design: flight (untargetable), the shrinking ring, eggs and wyrmlings, Nyssara's bouncing beam. **All 18 uniques are built.** Second pass (built 2026-11-05): Gruk's banner bearer (his Rallied lasts only while a grunt bearer lives, `UnitData.banner_buff`), Mogrash's Stone Shell with a crack bar (`BuffData.damage_taken_percent`, `crack_percent`), Malphas's Chain Lash drags you to him (negative push), the Elder Wyrm is untargetable during Dragonstorm, Vexara's ash doubles that burst when they fall (`UnitData.death_burst_*`), Frostgrim's third chill freezes a player (`UnitData.chill_freezes`). Still not built: Throk's Hunted player and thrown axe, Frostgrim's ice walls and Whiteout (the sim has no walls that appear mid-fight), Nyssara's bouncing beam, Murkgut's submerge, Skarn's eggs, Azrakul's Heat gauge. Bone King (built 2026-11-06): Bone Spires, a rain move that bursts bleeding spires under every fighter and across the room (his rising stays his signature). **Third pass (built 2026-11-07, Ricardo's "do all the ready ones", numbers Proposed):** Throk's **Hunted** (he marks one living player for 12 s, then the next; `CombatSim.nearest_opponent` returns the prey for him, so his charges and leaps go there; a red ring under the prey), Murkgut's **Submerge** (a long telegraph, then he is invulnerable for 80 frames while he swims 380 px toward the nearest fighter and erupts in a poison ring), Azrakul's **Heat gauge** (each hit he lands adds 20 of 100; at full he vents a 190 px **Molten Vent** ring and lava opens across the room; his feet glow with the gauge), Frostgrim's **ice walls** (every 14 s a 280 px slab stands for 12 s between him and the nearest fighter, at most 3; they stop every body, his too: `CombatSim.ice_walls`, saved with the state), Nyssara's **Frost Crystals and Frost Beam** (crystals grow at the start and at half Health; the beam runs on his facing line, bends off every crystal it meets onto the next and then to the nearest fighter, and hurts every fighter near a line once: `ActionData.beam_bounces`, `BossRules._beam`) and Skarn's **Clutch** (at half Health three eggs lie along the walls, each hatches into a wyrmling after 10 s unless smashed: `DungeonRunner._eggs`). Not built of those designs: Throk's thrown axe, Whiteout, lava tiles that stay, Absolute Zero. Not built (older list): Gruk's banner bearer, the other 15 uniques, the boss reworks (Part 1), Survivors drops, the Jewel of Shuffle (it is in the to-do list), art for the three pieces beyond a copy of their base piece's look.** Numbers are Claude's picks. Asked by Ricardo (2026-11-05): rare drops that only a boss gives, each tied to what that boss does, with an ability or rule change no attribute can give (a mirror shield that reflects projectiles, a helm of bombardment that drops bombs on kills), plus one normal random attribute that the Jewel of Shuffle can reroll. First a review of every boss's mechanics so each one is really unique, then a unique per boss, spread across the archetypes.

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
| 19 | Aurelion (Open World god) | **Sky-Father's Crown** | Helm | **Skyfall.** Your Dodge opens a dive for 2 s: the next Combo or Unique hit lands as a ring of 180 px for 120% of that hit, then it rests 6 s. A boss in the ring takes the damage and is never moved. | Druid |
| 20 | Zul'Vahar, the Ember Crown (Open World god) | **Gloves of the Ash Contract** | Gloves | **Collect.** Every 6th Combo or Unique hit you land falls due: it lands again on the target for 60% as ash and you mend 3% of your Health. A boss takes the damage and is never moved. | Monk |
| 21 | Morwen (Open World god) | **Veil of the Hollow Queen** | Chest | **Black Veil.** The first hit you take once the veil is up has 70% of its damage swallowed, then the veil rests 20 s (only damage, nobody is moved or stunned). | Assassin |
| 22 | Hollow Choir (Barrowfields field boss) | **Choirmaster's Mantle** | Helm | **Dirge.** A hit of another kind than your last (Combo, Unique, Special) hits 30% harder. | Wizard |
| 23 | Knell (Barrowfields field boss) | **Knell's Tolling Gauntlets** | Gloves | **Death Knell.** A kill by you tolls: every enemy within 260 px of the fallen is slowed. | Crusader |
| 24 | Sir Marrow-and-Wren (Barrowfields field boss) | **Marrow's Plume** | Helm | **Plume.** Each Combo or Unique hit on a different enemy than your last adds a plume worth 4% more damage (5 at most); the same enemy twice drops them. | Gladiator |
| 25 | Bone Cartographer (Barrowfields field boss) | **Cartographer's Inked Vestments** | Chest | **Ink Burn.** Your Unique sets every enemy within 160 px of the target burning. | Druid |
| 26 | Gor'Thak, the Red Maw (Open World god) | **Red Maw Gauntlets** | Gloves | **Line Breaker.** Your melee hit on a guard breaks it: a block lets 60% of the hit through, cannot be raised again for 0.8 s and gives no counter; a boss's shield wall takes the hit whole. It rests 5 s. Nothing is moved. | Monk |
| 27 | Cinderwick the Contractor (Ember Marches field boss) | **Cinderwick's Ledger** | Gloves | **Brand.** Your Combo hits burn the target; a Special that hits a burning enemy deals 60% more. | Wizard |
| 28 | Lady Brimstone (Ember Marches field boss) | **Lady Brimstone's Veil** | Chest | **Molten Skin.** Whoever hits you in melee catches fire and takes 20% of their own hit back. | Cleric |
| 29 | the Ashen Magistrate (Ember Marches field boss) | **Magistrate's Ashen Helm** | Helm | **Verdict.** Combo and Unique hits on an enemy under 30% Health deal 60% more. | Crusader |
| 30 | Forgeborn Axel (Ember Marches field boss) | **Axel's Reforged Greaves** | Pants | **Reforge.** Each Combo or Unique hit hardens your arm (5 stacks), each adding 6% of the hit; a hit you take breaks them. | Gladiator |
| 32 | Brakka Skullbanner (Bloodfields field boss) | **Skullbanner Helm** | Helm | **Hold the Line.** Every enemy within 220 px of you (4 at most) cuts 6% of the damage you take. | Barbarian |
| 33 | Urzha Warchanter (Bloodfields field boss) | **Warchanter's Greaves** | Pants | **Drumbeat.** With an enemy near, the chant beats every 5 s: you and allies within 250 px recover 40 Stamina. | Cleric |
| 34 | Gorrek Cleaver-Twin (Bloodfields field boss) | **Cleaver-Twin's Gauntlets** | Gloves | **Blood Bond.** 30% of the damage you take is dealt, too, to the enemy you last hit. A boss takes it but is never moved. | Gladiator |
| 35 | Bloodrage Hakka (Bloodfields field boss) | **Hakka's Feast Plate** | Chest | **Feast.** An enemy you defeat feeds your Barrier with 25% of its Health, up to 40% of yours. | Ranger |

### The overlap, plainly

Only six bosses have a mechanic that is theirs alone: Boom (bombs), Zhog (Ward), the Bone King (rising), the Lich (roots), the Grave Knight (guard and shield) and, a little, Gruk (Rally). The twelve bosses of the late dungeons are one template with a new skin:

1. **Phases 1 and 2 are the same move in 10 of the 12.** Every late boss "calls N grunts and gets faster" at 66% and 33%. The grunts are the race's grunt. The calls only differ in name.
2. **A ring slam that staggers or applies the dungeon's status** appears on 11 of 18 bosses (Gruk, Bone King, Throk, Grasha, Dukar, Mogrash, Murkgut, Frostgrim, Azrakul, Vexara, Malphas, Tail Sweep).
3. **A breath cone** appears three times in the Dragon's Roost (Vyrathax, Skarn, Nyssara).
4. **A thrown burst** (bone, boulder, bog, ice) is one `ProjectileData` with a different color on five bosses.
5. **The Ward** is on both the Hexmaster and the Lich.
6. **Status as identity** (burn, poison, slow) is the demon, troll and dragonkin races' passive plus a status on every move, so the three trolls and three demons feel the same apart from the color.

### The boss rules (Ricardo, 2026-11-05)

A boss is a **real boss**: something the player is a little afraid of and excited to see.

1. **Unique.** No two bosses share a rule. Every boss has one signature mechanic nobody else has, that changes how the room is fought (not "a ring slam and some grunts"). A new boss must pass the same check against all existing ones before it is built.
2. **Scary.** A silhouette and a tell to remember, a room that gets worse as the fight goes on, and phases that change what the player has to do, not just the numbers.
3. **Never stunned, never moved.** No hit, Skill, Super, Perfect parry, status or unique ever staggers, flinches, stuns, roots, knocks back, pushes or pulls a boss. (Built 2026-11-05: `_push` ignores a boss, `apply_status` refuses Staggered and any root; the hitstun and Perfect-parry stun refusals were already there.) Slow and damage over time still work. The fight is won by reading telegraphs and punishing the boss's own recoveries, and by a few deliberate **exposed states the boss walks into itself** (Dukar's wall crash, Throk's exhausted berserk), never by crowd control.
4. **Telegraphed, slow, heavy** (unchanged, from `bosses.md`).

### The twelve of the late dungeons, reworked

Grunt calls go from every late boss. Each gets a signature (the phase table is the new script; every number Proposed). Their old moves stay where they fit the idea.

| # | Boss | Signature | Phases |
|---|---|---|---|
| 7 | **Throk Bloodaxe**, orc Warchief | **The Hunt.** Paints one player with war paint (Hunted): his Savage Leap and charges go for that player, and every 10% Health he loses adds damage, speed and size to his Whirling Axes ring (Bloodrage ramp, he turns visibly redder). | 66%: **Blood Moon**, the arena tints red and he chains three heavy swings, then stands **exhausted for 3 s** (the punish window). 33%: he throws the axe (it comes back like a boomerang) and fights on with a fist |
| 8 | **Grasha the Bonecaller**, orc shaman | **Totems and the fallen.** Keeps his distance behind **Spirit Totems** (3 at a time, each a bone pillar that shields him and fires slow bolts; break them to reach him). Raises the dead: only corpses on the floor, anyone's, rise as ghost orcs. | 66%: he sacrifices his own raised dead to **Ghost Wail** (a ring of screaming skulls that drifts across the room). 33%: the room fills with corpses to raise; he becomes a fast ghost for 8 s between totems |
| 9 | **Dukar Ironjaw**, Siege Breaker | **The Ram.** Charges the length of the room, through pillars (they break and leave rubble). **If he hits a wall he is stunned for 3 s, the one time he can be.** Breaching Slam cracks the floor in lines. | 50%: **Siege Gate**, he drags a slab of a gate as a shield (frontal guard, the Grave Knight's rule) and charges with it faster; the crash is longer when he hits a wall with it (4 s) |
| 10 | **Mogrash the Mountain**, troll | **A mountain wearing a troll.** Stoneskin shell: after each Ground Pound he hardens (40% less damage) until a **crack bar** fills from hits; shell intact lets his Regeneration run, so it must be cracked. **Rockfall:** boulders drop in telegraphed circles over the room and stay as rubble pillars (cover, and they block his charges). | 66%: the ceiling starts to give (Rockfall every 12 s). 33%: **Avalanche**, a wall of boulders rolls across the room, you break through the gaps; the rubble left makes a maze |
| 11 | **Murkgut the Bog Troll** | **The flood.** The room floods with poisonous bog pools as the fight goes on (the safe ground shrinks). He **submerges** (a ripple, untargetable) and **erupts under a player** after a long telegraph. **Plague:** poison spreads from a poisoned fighter to anyone near. | 66%: pools spread. 33%: **Rot Frenzy**, he is a poison cloud walking, every step leaves a pool, only the platforms of dry stone are safe |
| 12 | **Frostgrim the Ice Troll** | **The ice maze.** Raises **ice walls** (`CombatSim.doors`) that cut the room into lanes and trap you with him; ice spikes erupt along lines. Chills **stack to a Freeze** on players (his moves chill, the third freezes: rooted 2 s, shattered by the next hit) | 66%: walls close. 33%: **Whiteout**, he shatters all walls at once (ice shrapnel rings), then a blizzard hides the arena's edge (vision shrinks) |
| 13 | **Azrakul the Forgelord**, demon | **The forge.** A **Heat gauge** on his armor (visible glow): every hit he lands adds heat; at full he vents a Molten Slam ring and the floor tiles near him turn to lava. He hammers **Forge Anvils** that stay and spew fireballs until broken, and he tempers imps into **armored imps** at them. | 66%: lava tiles. 30%: **Unbound**, he removes his helm, the room is lit by fire, Heat never cools, and each vent is bigger |
| 14 | **Vexara the Ashen Witch**, demon | **Which one is real?** When you get close she **blinks** away and leaves an **ash double** that explodes when hit (the real one has a tell: a flicker of the scythe). She summons 3 doubles at once, and ash clouds burn where she vanished. | 66%: 2 doubles. 33%: **Veil of Ash**, the screen dims, doubles whisper her moves a half-second early (a puzzle in sound and sight) |
| 15 | **Malphas the Pit Warden**, demon | **Chain and verdict.** **Chain Lash** hooks you and drags you to him (you move, he does not) into a Hellfire Slam. **Executioner's Verdict:** marks a player; 3 s later an axe falls from above on the spot with a huge lane, the mark follows the player until the last second. | 66%: **The Pit Closes**, hellfire walls close in from the edges. 33%: two chains at once; the verdict marks everyone in turn |
| 16 | **Vyrathax the Elder Wyrm**, dragonkin | **Flight.** At each phase he takes off (untargetable) and **rains fire in lanes** while the shadow of his wings crosses the floor, then lands on a spot you can see coming. On the ground: Tail Sweep, and a **Dragonfire breath that sweeps** across the room slowly. | 66%: first flight, 33%: **Dragonstorm**, the edge of the arena ignites and the ring shrinks as he circles overhead |
| 17 | **Skarn the Ember Drake** | **Hit and run.** He dashes across the room and **leaves embers** that set the floor alight; the room slowly catches fire so standing still is death. Ember Breath (the one cone left) and a **molt**: his hits crack his scales (a visible bar) and he is faster with every crack. | 50%: **Clutch**, he lays eggs that hatch into wyrmlings in 10 s unless smashed. 25%: the whole floor is embers except 3 stone islands |
| 18 | **Nyssara the Frost Wyrm** | **Mirrors.** Frost crystals stand in the room; her **frost beam** hits a crystal and **bounces** (chain) along the crystals, so the beam crosses the room in angles you must read; break a crystal to cut it. **Whiteout:** a cold field round her slows everyone inside and projectiles that enter. | 66%: more crystals. 33%: **Absolute Zero**, the field grows to the whole room, warm braziers are the only safe spots, the beam never stops while she flies |

The first six keep their identity (Gruk's rally banner, Zhog's Ward and hex marks, Boom's bombs which you can now hit back, the Bone King's rising, the Lich's lasting Grave Circle zones (the thralls' Ward goes, Zhog keeps the Ward) and the Grave Knight's reflecting Shield Wall) and get the scary treatment too: a longer, readable arc of phases that change the room.

Build cost: new sim rules (totems, corpses, walls that break, crack bar, lava and ember tiles, submerge, doubles, flight, beam bounce, mark-and-drop) are each small and data-driven, but together large, so they come **one dungeon at a time**, each boss in the same PR as its unique.

## Part 2: The 18 uniques

One unique per boss. A unique is a **piece of gear with a fixed effect** that no attribute gives, one normal random attribute (rolled when it drops, rerollable with the planned Jewel of Shuffle), and its own name and look (boss-themed, the boss's armor or weapon recolored for the first ones). Rarity name: **Unique** (a new color, orange). A Unique has 1 attribute, takes upgrade levels +1 to +12 (they Increase the piece's values and the effect's numbers by 5% a level, never cooldowns), and the Jewel of Upgrade does not work on it (no rarity above Unique).

Tier follows the dungeon (built 2026-11-06: `tools/gen_boss_uniques.py` sets each piece's requirement from its dungeon, not from the piece it was copied from): Crypt 1, Graveyard 2, Warcamp and Troll Caverns 3, Ember Forge and Dragon's Roost 4 (requirements 6 / 30 / 60 / 90 in the archetype's stat, half each for a hybrid). All durations and chances below are Proposed.

| # | Boss | Unique | Slot | Effect | Built for |
|---|---|---|---|---|---|
| 1 | Gruk | **Crown of Nails** | Helm | **Rally.** 5 kills within 10 s Rally you and allies within 400 px for 15 s: +10% move and attack speed. (Needs a new kill streak count.) | Gladiator |
| 2 | Zhog | **Hexmaster's Focus** | Off hand (Catalyst) | **Hex Siphon.** While an enemy within 500 px has a status your Skills put on it, your Barrier recovers 20 a second and your Specials cost 10% less Mana. | Wizard |
| 3 | Boom | **Helm of Bombardment** | Helm | **Bombardment.** An enemy you kill drops a bomb: after 1.2 s it bursts for 60% of your Combo damage in a 110 px ring, hitting enemies only. A bomb that kills drops another, at most 3 in a chain. | Ranger |
| 4 | Bone King | **Ribcage of the Bone King** | Chest | **Rise Again.** Once per run, a killing blow leaves you as a bone pile for 4 s (nothing can hit or target you), then you rise with 50% Health. Co-op: a teammate breaking the pile (4 hits) gets you up at once. | Barbarian |
| 5 | Lich | **Gloves of the Grasping Dead** | Gloves | **Grasping Hands.** Your Specials that hit raise a Grave Circle at the target, 140 px, roots whoever is in it 1 s (once per enemy, 8 s cooldown). A boss is slowed 40% instead of rooted. | Scholar |
| 6 | Grave Knight | **Aegis of the Grave Knight** | Off hand (Shield) | **Mirror Wall.** While you block, a projectile that hits the shield is reflected at the shooter for its full damage. A Perfect parry also Shield Bashes (dazes) the attacker. | Crusader |
| 7 | Throk | **Bloodaxe** | Weapon (two-handed axe) | **Bloodrage.** For every 10% Health you lack, +4% damage and +3% attack speed (up to +40% and +30% at 0). Under 30% Health your Combo hits heal 2%. | Barbarian |
| 8 | Grasha | **Bonecaller's Skullmask** | Helm | **Raise the Fallen.** A kill has a 20% chance to raise the dead as a bone thrall for 20 s (up to 3) that fights with its Combo, 50% of your Combo damage. | Scholar |
| 9 | Dukar | **Siegebreaker Greaves** | Pants | **Ram.** A Dodge into an enemy becomes a shoulder charge: knocks it back 200 px; smashing it into a wall or another enemy hurts both for 100% of your Combo damage and stuns the other enemy 2 s. A boss is not moved: the charge hits it for the same damage instead. | Crusader |
| 10 | Mogrash | **Stoneskin Slab** | Chest | **Stand Your Ground.** After standing still for 1 s (no move, no attack) you cannot be pushed or staggered and take 30% less damage until you move. | Cleric |
| 11 | Murkgut | **Bogrot Gauntlets** | Gloves | **Plague.** When an enemy you poisoned dies, it bursts into a cloud (150 px): everyone near it is poisoned for the time left on the dead one. | Assassin |
| 12 | Frostgrim | **Bracers of the Ice Troll** | Gloves | **Freeze.** Your third chill on an enemy within 6 s freezes it solid for 2 s; the next hit on it shatters the ice for +25% damage and a 100 px ring of chill. A boss is not frozen: the third chill shatters on the spot for the same bonus. | Assassin |
| 13 | Azrakul | **Forgelord's Hammer** | Weapon (two-handed hammer) | **Heat.** Each Combo hit you land without being hit adds Heat (5 at most). At 5, the next hit vents a Molten Slam ring for 150% weapon damage, burning, and resets. Getting hit resets. | Druid |
| 14 | Vexara | **Ashen Step Boots** | Pants | **Ash Step.** Your Dodge becomes a blink 220 px (same cost, same invulnerable frames) and leaves an ash cloud for 3 s that burns whoever stands in it. | Wizard |
| 15 | Malphas | **Warden's Chainhook** | Weapon (flail or whip) | **Hook.** Your Unique pulls the first enemy it hits 120 px toward you. Bosses cannot be pulled: the hook bites for +15% damage instead. | Gladiator |
| 16 | Vyrathax | **Wyrmwing Mantle** | Chest | **Wings.** Your Dodge goes 50% farther and you are airborne through it and for 0.5 s after: floor rings, spikes, bombs and ground zones cannot hurt you. | Ranger |
| 17 | Skarn | **Drakeheel Greaves** | Pants | **Ember Trail.** Moving fast (dash, sprint, charge) leaves burning ground for 3 s that burns enemies, not you or allies. | Monk |
| 18 | Nyssara | **Seal of Winter** | Off hand (Seal) | **Whiteout.** A cold field of 250 px round you: enemies in it are 15% slower and the projectiles they fire into it are 50% slower. Allies are unaffected. | Cleric |
| god | Ulgrim, the Mountain | **Ulgrim's Cairn Gauntlets** | Gloves | **Cairn.** Every Combo or Unique hit you land stacks a stone (up to 5, they crumble after 4 s without a hit): each takes 4% off the damage you take. A hit on a full cairn topples it: a 150 px ring round the target for 150% of that hit. A boss in the ring takes the damage and is never moved. | Monk |

Each effect is something no attribute does: an attribute is a number on an existing rule (Frost makes a hit slow; Freeze adds a new state that other hits can cash in). Where an effect leans on an existing system (statuses, Barrier, Dodge) it only adds a trigger.

### Distribution

Every archetype has at least one unique built for it, and all four stats appear equally often (a pure archetype counts for its stat, a hybrid for both).

| Archetype | Uniques | Count |
|---|---|---|
| Barbarian (Str) | Ribcage of the Bone King, Bloodaxe, Skullbanner Helm, Boulderchin's Rockhide Greaves (Boulderchin) | 4 |
| Wizard (Int) | Hexmaster's Focus, Ashen Step Boots, Choirmaster's Mantle | 3 |
| Ranger (Dex) | Helm of Bombardment, Wyrmwing Mantle, Hakka's Feast Plate | 3 |
| Cleric (Spirit) | Stoneskin Slab, Seal of Winter, Warchanter's Greaves | 3 |
| Crusader (Str + Spirit) | Aegis of the Grave Knight, Siegebreaker Greaves, Knell's Tolling Gauntlets | 3 |
| Gladiator (Str + Dex) | Crown of Nails, Warden's Chainhook, Marrow's Plume, Cleaver-Twin's Gauntlets | 4 |
| Assassin (Int + Dex) | Bogrot Gauntlets, Bracers of the Ice Troll, Veil of the Hollow Queen, Greasetooth's Slick Apron (Greasetooth) | 4 |
| Scholar (Int + Spirit) | Gloves of the Grasping Dead, Bonecaller's Skullmask, Stalagmaw's Cave-In Greaves (Stalagmaw) | 3 |
| Druid (Str + Int) | Forgelord's Hammer, Sky-Father's Crown (Aurelion, Open World god, 2026-11-07), Cartographer's Inked Vestments, Mossback Bark Greaves (Mossback) | 4 |
| Monk (Dex + Spirit) | Drakeheel Greaves, Gloves of the Ash Contract (Zul'Vahar, Open World god, 2026-11-07), Red Maw Gauntlets (Gor'Thak, Open World god, 2026-11-07), Ulgrim's Cairn Gauntlets (Ulgrim, 2026-11-07) | 4 |

Stat pull (full for a pure archetype, shared for a hybrid): Strength 7, Intelligence 7, Dexterity 7, Spirit 7. Slots: 3 helms, 3 gloves, 3 chests, 3 pants, 3 weapons and 3 off hands. Any archetype can wear any piece it meets the requirement for, so the Druid and Monk (one each) can also take a parent's unique; if the next batch grows, they come first.

## Part 3: How it works

**Drop.** Only from the boss itself, one roll per player per kill (`ChestRoller`, seeded from the dungeon seed and the player's slot, so every machine agrees): **10% base**, and a bad-luck counter per boss adds **+5% for every kill without it**, up to 50%, reset when it drops. A dungeon draws one of three bosses by seed, so a player meets each about a third of runs; with the counter a unique shows within a few kills of one boss. A boss drops only its own unique (no loot table of other uniques). It lands in the loot summary and the Armory like any piece, a Survivor run's act boss drops it at half the rate (**built 2026-11-06**: every act boss that falls rolls its own unique when the run's chest opens, 5% base and +2.5% a miss, the same bad-luck count per boss, `UniqueTable.survivors_percent`, `ChestRoller` `boss_kills`; online the keeper rolls it for each party member from the act bosses their game names). A chest nobody opened in an Online descent finds its boss from the seed, so it rolls too. **Legendaries and uniques drop only from bosses** (Ricardo, 2026-11-06): no Champion, Elite, chest, shop or craft gives one; the Open World's Skrabba chest has no unique yet (it has none of the 18). Drop rate decided: Ricardo, 2026-11-05. It is never in the end chest, in shops, or craftable.

**Attribute and Shuffle.** One attribute rolled on drop like Uncommon gear (the boss's room already guarantees Uncommon): kind from the piece's face, size from `attribute_weights`. Jewel of Shuffle rerolls it; nothing else changes the effect.

**Every mode.** Uniques are never silent (Ricardo, 2026-11-05): their effects work wherever the piece is worn, Versus and the Duel Pit included. Versus presets carry no uniques, so a match only has them when a player brings a character. PvP balance is handled by the effects' numbers, not by switching them off.

**Upgrade levels** Increase a unique's effect numbers by 5% a level, like everything else the piece gives (decided 2026-11-05); cooldowns and counts stay.

**Sim cost** (the sim stays integer and deterministic; each effect is a small rule on `FighterStats` or `GearGems`'s sibling, read by `CombatSim`, copyable by `StateUtil`): a **unique id on the piece** (`GearInstance.unique`), a table `data/loot/uniques.tres` for numbers, and per effect:
- Small: Rally (kill streak buff), Hex Siphon, Bloodrage, Stand Your Ground, Wings, Seal of Winter (an aura), Ash Step (dodge variant), Hook (a pull on one hit).
- Medium: Bombardment, Rise Again (a revive state), Raise the Fallen (allied units, caps), Plague, Freeze (a new state), Heat, Grasping Hands, Ember Trail (`trail_action` already exists for fire carpets), Mirror Wall (a deflect on block, parry rewards deflect already exists), Ram.
- Boss changes (Part 1) add: banner bearer, corpses, wall crash, shell and crack bar, freeze, heat gauge, blink, pull, flight, trail, field.

**Everything else to do when built** (the `add-anything` list): an icon and name per piece (low poly models in `tools/lowpoly/`), a sound per effect, a rarity color, Glossary part (Uniques), a plain sentence on each card (`PlainText`), Quests ("Hunt the Bomb King's helm" as side quests), the tutorial untouched, tests per effect, saves (old saves unaffected), Online (effects run in the sim, so rollback agrees), the loot summary, the Armory's Character panel preview, `docs/dependency-map.md`, the to-do list.

## Build order if approved
1. Unique pieces (new rarity, table, drop roll, Shuffle hook, Glossary, empty effect) and the first 3 of the Crypt: Crown, Hexmaster's Focus, Helm of Bombardment, with Boom's hit-back bombs.
2. The Graveyard 3, with the Lich's lasting zones and the Grave Knight's reflect.
3. One dungeon at a time after that, with each boss's signature change in the same PR as its unique.

## Per-archetype ledger (keep it when bosses are added)

Ricardo (2026-11-05): when new bosses come, **keep the number of uniques per archetype even**. The ledger above is the count today (pure archetypes 2 each, Crusader, Gladiator, Assassin and Scholar 2, Druid and Monk 1). Rule for each new boss: its unique is built for the archetype with the **fewest** uniques (Druid and Monk first), then by slot with the fewest pieces, and the boss's signature must be something that archetype's play would enjoy. Update the table and `UNIQUES` in `tools/gen_boss_uniques.py` (rerun it) with the new boss.

## Decided (Ricardo, 2026-11-05)
Rework the 12 late bosses (done in this design); drop rates 10% plus 5% per miss up to 50%; uniques never silent; upgrade levels raise unique numbers; keep archetype counts as bosses are added.

### The Deepmoss field bosses (2026-11-07)
Each is a pair of pants for the archetype with the fewest uniques, and each leans on its boss's mechanic: **Mossback Bark Greaves** (Druid, *Regrowth*: 40% of the damage you take comes back as Health over 6 s), **Boulderchin's Rockhide Greaves** (Barbarian, *Rockhide*: projectiles and spells take 50% less on you), **Greasetooth's Slick Apron** (Assassin, *Slick*: a melee attacker has a 40% chance to slip, Slowed) and **Stalagmaw's Cave-In Greaves** (Scholar, *Cave-In*: a kill drops stalactites on everything within 200 px for 25% of the fallen's Health; a boss takes it and is never moved). `tools/gen_boss_uniques.py`, `tests/test_boss_uniques.gd` `_test_troll_field`.
