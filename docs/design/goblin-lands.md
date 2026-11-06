# The Scrapmoor: the goblin lands and their god (proposal, 2026-11-05)

Ricardo, 2026-11-05: "Ok lets start with the goblin area. Make art animations and everything to make the world feel alive. Think of what a goblin god would be, design him to be a god." This is the first region of the [Open World](open-world.md) (section 7b): the Crypt lands, levels 1 to 5. **Decided 2026-11-05 (Ricardo): the god Skrabba, the muddy comic tone, untouchable civilians and the build order below are approved; numbers Proposed. Stages 1 and 2 built 2026-11-05 (section 8); stages 3 to 5 (field bosses, Skrabba, Online) built the same day.** The dungeon beside it is the Crypt.

## 1. What a goblin world feels like

Goblins in the game are small, fast, greedy, cunning, a bit comic and dangerous in numbers. The land should feel **lived in by something that scavenges**: nothing is made, everything is found, patched, stacked and hung up. Where the Crypt is stone and dark, the Scrapmoor is **bright, muddy and cluttered**, a swamp-meadow at dusk with fires. The mood is "funny until it isn't": cheerful junk, drums at night, and then something enormous under all of it.

Palette: moss green, mud brown, rust orange, bone white, a warm fire yellow; gold glints (goblins love shiny) so the eye finds loot, camps and the god's offerings. Pennants in red and ochre rags.

### The map (one region, 6000 x 6000 px, generated from the seed)
- **Outpost: Rattletown Gate.** A salvaged safe corner (ring of cart-walls, a lit sign, the waypoint, the Quartermaster, a bounty board of nailed scraps). Not a goblin town; a human-held stop in goblin land.
- **Terrain bands**: reed marsh and shallow water (slow shallows, visual only in v1), mud flats, scrap hills, a **Midden** (the garbage heap field), tilled-by-pigs meadow. Obstacles: reed walls, rotted wagons, stacked crate towers, a drained boat. Sparse fat rectangles, as the zone rules say.
- **Camps** (4 to 6), each with a *purpose* that decides its look and its dressing:
  1. **Cook camp**: cauldrons, a drying rack of frogs, a goblin chef who stirs; the soldiers eat when asleep.
  2. **Gambling den**: dice on a barrel, a ring of goblins shouting; a sleeping pack with a pot of gold coins on show.
  3. **Smithy scrap**: tinkers hammer a "sword" made from a door; sparks.
  4. **Bomb shed** (Boom's trade): crates of round bombs, one slow fuse always burning, the cart explodes if shot (a visible hazard, not a sim mechanic in v1).
  5. **Pig pen / stable**: hogs and boar mounts (art only) around the Race Fighter's tent.
  6. **Shrine camp**: a pile of offerings; the way to the god portal. Always the biggest.
- **Landmarks**: the **Beacon Mast** (watchtower: climb to reveal camps, a fire at the top) and the **Soak Spring** (shrine: a warm pool that heals).
- **Dungeon gate**: the Crypt's mouth, a toothy stone door overgrown with moss and hung with tiny skulls on string.
- **Region gate (north)**: a leaning gate of tree trunks toward the Graveyard lands; at the far end of the map, a **dead fence** where goblin land turns bone-grey.
- **God portal clearing**: the **Hoard Gate**: a ring of rust and gold, a pit behind it that breathes (see section 5). Four **braziers** stand beside it, each made of a different junk (an iron pot, a cart wheel, a helmet, a cracked bell), unlit until their boss falls, then burning in the boss's color.

## 2. Making it feel alive (view-only, never in the sim)

Rule: **everything in this section is drawn by the view** (like `SoundDirector` and the dungeon dressing), driven by the zone seed and the frame count, never by sim state, so it costs nothing in rollback and cannot desync. A cap keeps the web build fast (see section 7).

### Ambient creatures and folk
- **Small animals**: frogs that hop away when a player is near (and croak), dragonflies over the reeds, crows on fences that scatter, rats in the Midden, pigs rooting, the odd lost chicken. Each is a 2 to 4 frame cycle sprite from a small low-poly model.
- **Non-hostile goblins** (civilians, art only, not fighters): children goblins chasing a hoop, a washer at a tub, a drummer, a fisher on a stump, a cook, goblins hauling loot on a rope cart along the paths. They flee into tents when a player comes within 500 px and come back. They cannot be hit (no sim object), so they never count against the fighter cap.
- **Camp life while soldiers sleep**: the soldiers' idle pose varies by camp purpose (sleeping, eating, dicing, hammering, stirring); they stir awake when woken (the existing dormant wake plays as a startled hop).
- **Patrols** carry lanterns by day or torches by night, and whistle when they spot you.

### World motion
- **Wind and weather**: reed sway, pennants flapping, smoke from camp fires, steam from the spring, fireflies at dusk, drifting rain in some seeds (a light overlay), mud bubbles that pop in the flats.
- **Light**: a slow dusk cycle that is per-expedition (seed picks the hour and it drifts a little); torches and fires cast small warm pools (as the dungeon's torches do). No darkness that hides enemies.
- **Foliage and props react**: walking through reeds bends them, camp banners snap when a fight starts, crates shake when a bomb goes off nearby.
- **Sound**: a new music track `scrapmoor` (rambling plucked strings, tin whistles, a drum with a limp) and an ambience bed (frogs, wind, a distant argument in goblin gibberish, a faraway horn when a patrol finds you); stingers when you wake a camp. Goblin barks on events (the existing barks for Grunts can get "Yoink!", "Shinies!", a laugh).

### Animations to make
Using `tools/lowpoly` models rendered by the generators (`create-animation`, `create-sprite`):
1. Goblin civilian set (8 poses: walk, run, flee, sit, stir, drum, wash, haul).
2. Camp idles for soldiers (sleep, eat, dice, hammer, stir, wake-hop).
3. Critters (frog, dragonfly, crow, rat, pig) with 2 to 4 frames each.
4. Props with motion: pennant, cauldron bubble, bellows, drum, windmill of tin cups, hanging skull chimes, spinning cart wheel.
5. Field-boss and god animations (sections 4 and 5).

## 3. Art list (models in `tools/lowpoly/props.py`, world tiles in `terrain.py`)
Terrain: moss turf, mud, shallow water, reed, rock, the Midden's trash floor. Props: tents (patched hide), cauldron, dice barrel, crate towers, wagons, carts, bomb crates, fences made of bones and doors, scarecrow, totem poles of stacked skulls and cutlery, the Beacon Mast, the Soak Spring, the Hoard Gate and its four braziers, the Crypt mouth. Banners (camp purpose icon). Icons for camp banners and bounties.

## 4. The four field bosses (refined from the sketches)
Each has a signature mechanic no other boss has (checked against the 18 dungeon bosses: Gruk, Zhog, Boom do rally, curses, bombs) and each lights one brazier. Levels 1 to 5, so mechanics are **readable first lessons** in boss fights, not punishing.

1. **Snaggle the Pit Queen** (iron-pot brazier, red flame): a pig-riding goblin queen on a mud flat. **Signature: Burrow.** Her boar tunnels underground (a moving hump of earth) and erupts under the player who stood still longest; a bell sound cues the last half second. Teaches *keep moving*. Adds: piglets that explode into mud slow patches.
2. **Old Fenwick Trapwright** (cart-wheel brazier, orange): a tinkerer in a workshop yard. **Signature: Minefield.** He lays trap plates (spikes, nets, bounce pads) that stay for the whole fight; he can only be reached across them. Teaches *read the floor*. Players may trigger traps on him by luring his charges.
3. **Gutrot the Cart Baron** (helmet brazier, green): fat noble on a wheeled throne. **Signature: Siege Charge.** The cart charges in straight lines; sidestep it into the arena posts to jam it and open a damage window; each jam breaks a wheel (3 wheels, then he is stuck). Teaches *use the arena*.
4. **Mazka Flamecaller** (bell brazier, blue): a hexing shaman and Zhog's cousin. **Signature: Snuff the Fires.** Six ritual fires burn in the yard; while lit she is shielded and fast; hitting a fire (it has 3 hits) puts it out; she relights one every 20 s. Teaches *objective over damage*. Her blue flame is the last one lit, and hints at the god.

The Crypt's three dungeon bosses (Gruk, Zhog, Boom) are unchanged and not required for the braziers.

## 5. The goblin god: Skrabba, the Hoard Mother

### Who she is
A god of goblins is not noble, she is **hunger**. Goblins say the world is trash someone else threw away and that **Skrabba** ate the first scrap, grew, and keeps eating; every goblin is a crumb that fell from her mouth and every treasure they steal is an **offering back to her**. They worship by dropping shinies down the Hoard Gate pit. She is **a hundred feet of living midden**: a goblin matriarch shape built from everything ever thrown away: rusted armor plates as scales, a necklace of crowns and kettles, cart wheels for knuckles, a hundred small mouths in her skirts, and a **huge smiling face of cracked porcelain and gold** that is too beautiful for the body under it. She sings (a lullaby in goblin) and is, for a god, almost kind. That makes her frightening.

Colors: rust, gold, bone, moss and a sickly warm yellow light from within her. A goblin's whole culture, answered by something bigger.

### The arena: the Great Midden
A circular pit about 3000 px across, ringed by a goblin-built amphitheater of rotted scaffolds with a crowd of cheering goblin civilians (view-only, they cheer when you hit her, wail when you fall). She rises from the center. The floor is a trash heap of **platforms** (solid rectangles) and **mud** (slows), and its shape changes each phase. It is a zone with its own seeded layout; cap 40 fighters.

### Rules she follows (boss rules)
Never stunned, never moved; slow, telegraphed, heavy. The fight is won by reading, positioning and objectives. Health is scaled by `RaceGod.target_seconds` (Proposed 12 minutes for 4 players, 15 solo).

### The five phases (each about 2 to 3 minutes, a 15 s rest between)
1. **The Offering** (the feeding). Goblin cart trains roll in from three gates carrying treasure and bring it to her mouth; each delivered cart heals her 3% and makes her bigger. Players **intercept carts** (break their wheels) while dodging her hand slams and spit (slow mud blobs). Mechanic: *intercept the supply line*. Ends when she has eaten 5 carts or lost 20% Health.
2. **The Pit Opens** (the floor is a mouth). The arena's mud ring widens and **geysers of slime** erupt on a visible beat; planks form safe paths. Her mouths in the skirts spit **bomb larvae** (Boom's craft) that must be knocked into the pit. Mechanic: *route across a moving floor*.
3. **Many Hands.** Six hands of rust and cart wheel rise from the heap and slam in patterns; each hand has a unique move (sweep, clap, grab-and-drop, flick, press, throw). Destroying a hand (it has a Health bar) removes its pattern and drops a platform. She hums louder as hands fall. Mechanic: *dismantle the pattern*.
4. **The Hoard** (gilding). She covers herself in gold: **plated and untouchable** while gold floats around her. Goblin civilians throw coins onto the field; **walking over coins makes you "Shiny"** (marked: her attacks hunt you, but you also deal +30% damage and break plates). Plates must be broken in order shown by glints on her skirts. Mechanic: *greed as a deliberate risk*, a choice of who carries the shine.
5. **The Heart of the Heap** (the Feast). The arena **shrinks** as the mud rises; she opens her chest to show a **glowing core**, the first thing ever thrown away (a child's toy). The core is vulnerable only while her lullaby plays and she **sings the room into a dream** (a ring of safe light moves around; outside it, you fall asleep as a debuff of heavy slowness). Final damage check; she smiles as she dies and the goblins stop cheering. Mechanic: *all learned lessons together* (intercept, route, dismantle, shine, light-ring).

### Failing and winning
- **Checkpoint:** the whole party falling restarts at the start of the current phase, full Health, up to 3 retries (the limit exists so a run cannot be a 40 minute grind). A tombstone revive works as in dungeons.
- **Win:** the portal closes, the goblins in the amphitheater cheer again and throw you their gold. Rewards (decisions pending): a **trophy Skill** from her moves (Hoard Gate, a mud-trap special), a god chest (Rare gear guaranteed, higher jewel weights), a title ("Hoard Breaker"), and her braziers burn permanently on the character's Hoard Gate.

### Cost reality
She is the single biggest item in the region (a multi-part rig: head, torso, six hands, skirt of mouths, core; about 24 attack animations; five arena layouts). The phase scripts reuse existing machinery (`BossPhase`, summons, projectiles with `burst_radius`, `ward_unit` for the hands). New systems: the cart train (a moving spawn with a destructible wheel), mud/geyser floor zones (extending `trail_action`/areas), the Shiny mark (a status), the dream ring (a moving safe area).

## 6. Rewards of the region
Camps: gold, potions, Uncommon gear, jewels (Upgrade and Shuffle at double weight). Race Fighter camps: a Rare chance. Field bosses: a better chest and a brazier. Skrabba: the god chest and the trophy Skill. Boss uniques stay dungeon-only (the ledger).

## 7. Performance and safety of the "alive" layer
- Ambient entities are a view-side list with a **cap of 60 on screen** and a **Reduced effects** option under Settings > Display (default on for touch and low-end browsers; zero-config rule: nothing to set).
- Particles and weather are capped; the dusk cycle changes a tint, not a shader.
- Civilians and critters are not sim objects: no collision, no targeting, no rollback state.
- The god arena crowd is a pooled sprite sheet, not 100 nodes.
- Check with the F3 `PerfReadout` on a phone-width browser before shipping.

## 8. How it gets built (this region first)

**Built 2026-11-05 (stages 1 and 2, solo):** `WorldRegion` (`data/world/regions/scrapmoor.tres`, its palette too), `WorldGenerator` / `WorldMap` (5 x 5 cells of 1200 px: Rattletown Gate outpost south, leaning gate north, the Crypt's mouth, the Beacon Mast, the Soak Spring, five camps (cook, gambling den, smithy scrap, bomb shed, pig pen with a Race Fighter), sparse fat obstacles, 600 px ground patches, seeded dressing), `WorldRunner` (camps come in asleep within 1500 px and go away after 20 s with nobody within 2200 px; a player within 520 px, or a hit soldier, wakes a camp; cleared camps stay cleared; the Spring heals; a fall stands the party up at the outpost and loses the unopened chests), `WorldLoot` (camp chest: 1 piece of gear (2 at the Fighter's camp), 1 jewel with Upgrade and Shuffle at double weight, a quarter of a dungeon chest's gold), `world.gd` + `scenes/world.tscn` (the outing; minimap; Interact at the chest, waypoint, Mast), `WorldPainter` (low-poly ground, muddy comic props), `WorldAlive` (view-only: frogs, dragonflies, crows, rats, pigs, chickens, goblin civilians who go about their camp's work and hide in their tents, idle glyphs over sleeping soldiers by camp purpose, "!" and barks when a camp wakes, fireflies, rain in some seeds, a drifting dusk; cap 60 things, 24 with **Reduced effects**, which is on by default for touch screens), the `scrapmoor` music track (`tools/audio/music_lib.py`), the gate in the courtyard (open from level 3 or the first loot: `StopReveal`), tests `test_world_generator`, `test_world_run`, `test_world_scene`, shots `tools/world_shots.gd`. **Not built yet from sections 1 and 2:** the Quartermaster and the bounty board (art only), patrols that walk loops with lanterns (needs a waypoint-follow mode in the sim), the Crypt's mouth as a real gate into the dungeon (it only speaks), the region gate north (it only speaks), the shrine camp, a night cycle that darkens (the dusk only warms), and low-poly models for the props (they are drawn shapes for now; `tools/lowpoly/props.py` is the proper home).
1. **Stage 1, the zone slice:** `WorldRegion` for the Scrapmoor, `WorldGenerator`, the zone scene on the live floor, Rattletown Gate, 4 camps with purposes and their dressing, proximity spawning, camp chests, the gate opening it, the `scrapmoor` music, tests. *(Code in the repo.)*
2. **Stage 2, alive:** ambient layer, civilians, critters, weather, dusk, barks, camp idles, landmarks, patrols.
3. **Stage 3, field bosses:** Snaggle, Fenwick, Gutrot, Mazka and the four braziers with the Hoard Gate.
4. **Stage 4, Skrabba:** arena, rig, five phases, checkpoints, rewards.
5. **Stage 5, Online party of 4** for all of the above. **Built 2026-11-05** (Ricardo: "Build the online part as well"): the party standing at the Open World gate in the Online courtyard goes out together (`WorldLink.request_world`, setup `theme` `WorldGame.WORLD_KIND` = 102, `level` 0 the Scrapmoor / 1 the arena); the outing is one rollback game (`WorldGame`: the map, the sim with four seats and the `WorldRunner`; `WorldRunner.save` / `load` and `WorldSnap` copy the camps, patrols and field bosses) played by `PartySession` through the room (`OnlineOuting`, the scene is `world.gd` with `online` set). Camp chests, bounties and the Mast are each player's own (like a dungeon's chests, left out of the saved state); coins on the floor are shared and banked as an equal share; a whole party down wakes at the outpost together (`WorldGame` counts the fall). On the server `WorldKeeper` pays each player's XP, coins and a chest per camp chest opened when they walk out (`WORLD|xp|gold|chests|god`). **One archer per pack (2026-11-06, Ricardo)**: each camp and patrol has exactly one Grunt with the goblins' Scrap Bow (`WorldGenerator.ARCHERS_PER_PACK`, the recipe's `archer` flag, `WorldRunner.stats_for`; the bow does not spawn in dungeons), and the bow's light arrow now has medium poise (70) so a single archer interrupts without stagger-locking. **Late joining built 2026-11-05** (Ricardo: "Late joining"): a player standing at the Open World gate while a party is out on the moor with a seat free is taken to them (`WorldLink.joinable_world_runs`, `request_join`, the host picks the frame, a provider sends the game as text: `WorldGame.pack` / `unpack` rebuild the soldiers' stats from `WorldRunner.recipes` and the bosses' controllers from their saved state, `WorldRunner.packable`, `WorldSnap.plain`; `WorldKeeper.join` seats them for payment). A newcomer does not get the chests of camps cleared before they came (chests are each player's own). Not in yet: the Quartermaster for a party, and the Crypt's mouth (a party goes down through the Gatekeeper); the Hoard Gate walks the party out and the next press at the gate goes to Skrabba's arena.
Each stage is a PR, tested, with screenshots on the Mac for your eyes.

## 9. Open questions for Ricardo
1. **Skrabba**: is the "hunger, hoard, kind mother" godhood right, or do you want a harsher, war-like goblin god?
2. **Tone**: bright, muddy, comic-then-dangerous as above, or darker from the start?
3. **Civilians**: OK as untouchable art (they flee; no killing them, no sim cost)?
4. **Build order**: start with stage 1 and 2 (the world feels alive) before the bosses, as listed?

**Built 2026-11-05 (stage 3, the field bosses, numbers Proposed):** each boss has a yard of its own, one more camp in the map (`WorldRegion.boss_camps`, `boss_radius` 520, `WorldGenerator._make_boss_camp`), a Boss unit written by `tools/gen_field_bosses.py` (`goblin_snaggle`, `goblin_fenwick`, `goblin_gutrot`, `goblin_mazka`, plus the `piglet` and `ritual_fire` helpers) and a signature mechanic that is not data but `FieldBoss` (`scripts/sim/field_boss.gd`, run by `WorldRunner` while the yard is awake; integer math, seeded):
- **Snaggle, Burrow:** every 11 s (7 s under 35% Health) she goes under: nothing can hit her, a hump follows the player who stood still longest (`still` is under 3 px a tick), stops at the bell (the last half second) and erupts for 16% of the player's Health in a 110 px ring, leaving her stunned of intent for 1.5 s. Her phases at 70% and 35% call two piglets each (6 at most); a piglet that falls leaves mud (600 ticks, 90 px) that slows.
- **Fenwick, Minefield:** ten plates (spike 12% Health, net roots, bounce shoves 180 px) in rings round his platform stay all fight and rest 4 s after springing; he is held within 80 px of his platform, so he can only be reached across them. Anything that steps on a plate springs it, the boss and his helpers too (the boss takes 4% from a spike). Not built: luring his charges (he has none yet).
- **Gutrot, Siege Charge:** every 7 s the throne winds up for 1 s (a red lane shows the line, locked half a second before) and charges 900 px at 8, 11 or 14 px a tick by the wheels left, hitting a player in 70 px for 20% Health. A charge into one of the four posts jams him for 4 s (a wheel breaks, he takes +50% damage); with no wheels he never charges again and takes +25% for good.
- **Mazka, Snuff the Fires:** six ritual fires ring her yard (300 px); each feeds her the Ward Barrier (the existing `ward_unit`) and while one burns she moves and acts 30% faster; a fire takes 3 hits to put out (counted from the sim's `hit` events) and one snuffed fire is relit every 20 s.
A yard is won when its boss falls (whatever it called goes down with it, no kill XP for helpers); its chest holds 2 pieces of gear, 2 jewels and half a dungeon chest's gold. A boss beaten once is remembered on the character (`quest_flags` `world_boss_<id>`) and its yard starts quiet in every later outing; its brazier burns at the outpost (four, in an arc round the leaning gate, a flame color each: red, orange, green, blue); four lit braziers open the **Hoard Gate** (a place of its own in the map; until Skrabba is built it only speaks). The yard's floor, hump, plates, mud, fires and braziers are drawn by `WorldPainter`. `tests/test_field_bosses.gd`.

**Built 2026-11-05 (stage 4, Skrabba, numbers Proposed):** the Hoard Gate, once all four braziers burn, starts the god's outing (`WorldRun.god_run`): the **Great Midden** (`data/world/regions/hoard_arena.tres`, `WorldGenerator.generate_arena`: a 3200 px arena, the party at the south end, her at the middle, the zone's landmarks parked far off the map) with `SkrabbaFight` (`scripts/sim/skrabba_fight.gd`, a `FieldBoss`) running the phases from `RaceGod` (`data/world/gods/skrabba.tres`; every number of the fight is there). She is a `goblin_skrabba` Boss (size 320%, her Health solved by `tools/gen_field_bosses.py` from `target_seconds_solo` 900 and an assumed 25 damage a second: tune with a bot sim) and holds an anchor of 150 px; inert helpers (`offering_cart`, `bomb_larva`, `skrabba_hand`, `gold_plate`) are the carts, larvae, hands and plates. She cannot fall below the end of her phase (80, 60, 40, 20%), so the phases come in order; a rest of 15 s between them heals the party.
1. **The Offering:** a cart rolls in from a gate every 8 s (3 at most) at 3 px a tick; one that reaches her mouth heals her 3% and counts; a broken one is intercepted. Ends at 5 eaten or 80%.
2. **The Pit Opens:** every 2.5 s three geysers are marked for 1 s and erupt (14% Health, 90 px), never on the four plank lanes (180 px wide along the axes); two larvae crawl toward the nearest player every 10 s and burst (15%, 100 px) after 6 s unless broken. Ends after 150 s or at 60%.
3. **Many Hands:** six hands on a ring (620 px), each on its own beat, in three patterns: a slam on the nearest player, a sweep of five blows from the hand, a clap on both sides; each blow is marked for 70 ticks (18%, 110 px). A broken hand stops its pattern; all six down ends the phase (or 40%).
4. **The Hoard:** she is untouchable while a plate stands; the plates (six, ring 240 px) are broken in a seeded order, only the glinting one can be hit; coins appear on the floor and one picked up makes you **Shiny** for 10 s (a hit bonus, the `shiny` buff) while her slam lands on every Shiny player every 4 s (16%).
5. **The Heart of the Heap:** the arena shrinks from 1500 to 950 px over 2 minutes; the lullaby plays 12 s and is silent 8 s, she is hurt only while it plays; a 300 px ring of light orbits the middle and a player outside it is slowed and takes 8% a second (the dream).
**Checkpoints:** the whole party falling restarts the phase after a 5 s rest with her Health as it was and everyone at full Health, 3 times (`SkrabbaFight.on_wipe`); with none left the run ends back at the courtyard. **Win:** `god_beaten`: her chest (a full dungeon chest with a boss's gear rolls, so a Rare, the jewels' Upgrade and Shuffle at double weight; `WorldLoot.god_chest`) and the flag `world_boss_skrabba` on the character (the fight can be fought again; a repeat pays again, Proposed). Not built: the trophy Skill and the "Hoard Breaker" title, her own rig, the amphitheater crowd. `tests/test_skrabba.gd`, shots `tools/world_shots.gd god1..god5`.

