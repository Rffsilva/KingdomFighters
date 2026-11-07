# The Barrowfields (the skeletons' lands) — Proposed, first stage built 2026-11-07

The second region of the Open World ([open-world.md](open-world.md), section 7b; the goblins' is [goblin-lands.md](goblin-lands.md)). Ricardo: "4 new bosses per each race, then a god", bosses that feel **epic and powerful**, and **each boss with its own music**. Numbers are Proposed.

## 1. The region
- **The Barrowfields** (`data/world/regions/barrowfields.tres`): the Graveyard theme's lands, **levels 6 to 10**, the same 6000 px generator, music `graveyard`. "Go" picks it from level 6 (`WorldRun.zone_for`); Scrapmoor stays levels 1 to 5.
- Five camps, skeleton packs (`WorldRegion.packs`): **ossuary** (bone heaps, gravestones), **vigil** (candles, coffins), **gallows** (a gibbet; the Race Fighter's camp), **reliquary** (a crypt door and urns, with an Elite), **charnel** (bone heaps). Set dressing is drawn by `BarrowPainter`; the skeletons' ground is the same kinds recoloured (ashen grass, grave dirt, black pools, headstones, bone drift).
- No goblin civilians (`civilians = false`); the Quartermaster, board and waypoint stand as before.
- The four field bosses light four braziers at the outpost; they open the **Hollow Gate** to Morwen's arena (section 4).

## 2. Rules every boss keeps
Slow, telegraphed, heavy; never stunned or moved; a signature mechanic no other boss has ([boss-uniques.md](boss-uniques.md)). The mechanic is `BarrowBoss` (`scripts/sim/barrow_boss.gd`, a `FieldBoss`), the kit is `tools/gen_barrow_bosses.py`. Health 650 to 720 percent of a skeleton at the monster level + 1.

## 3. The four field bosses

### The Hollow Choir (`skeleton_choir`)
A choirmaster of bone before four singing skulls on pillars (iron, arrows, runes, light). **Signature: the song names a kind of hit.** One skull sings at a time (10 s, 7 s under 35% Health; the next skull's eyes glow 1.5 s early). A hit of any other kind (Melee, Ranged, Magic, Holy, from the Skill's own type or else the attacker's main hand) is "sung back": the Choir heals 85% of what it did. Reading the skulls and switching Skill or weapon is the fight. Zero config: every weapon has a kind and every class has a Skill of each, so a player with a single weapon waits out three songs of four and hits during theirs.
- **Music brief:** a drowned boys' choir singing a plainchant in an empty cathedral; low drones, bowed glass, a bass voice; each skull's song changes the key and the lead voice (iron: bass men, arrows: high thin voices, runes: whispers, light: a clean organ). Menace through stillness. Under 35% the chant doubles in speed.

### Knell the Gravedigger (`skeleton_knell`)
A gravedigger who never finished. **Signature: graves.** Every 7 s (5 s under 35%) he digs an open grave near a player; hit it 3 times to fill it, or when its bell rings (8 s) a Champion climbs out (4 alive at most). Open graves count for nothing; Champions give normal XP.
- **Music brief:** a funeral march: a tolling bell, a muffled drum, a shovel scraping in rhythm, low brass and a cracked church organ; the bell speeds up as a grave nears its ring. Mood: grim, patient, weary.

### Sir Marrow-and-Wren (`skeleton_marrow`)
A duellist with a wren on his shoulder; the fastest field boss, still telegraphed. **Signature: the plume.** He wears the plume of the last kind of hit that landed from each player (Combo, Unique, Special, Super). The same kind again from the same player, after a pause longer than a combo chain (50 ticks), is parried and ripostes (14% Health) and the damage is healed back. Variety is the lesson; a Combo going on is never punished, so a player with only Combo and Unique alternates the two.
- **Music brief:** a lonely harpsichord and a plucked cello in a minor waltz, a tapping rapier on the floor, a wren's whistle as the parry cue; courtly and cruel. The waltz stumbles on a riposte.

### The Bone Cartographer (`skeleton_cartographer`)
A mapmaker who redraws the floor. **Signature: the map.** The yard floor is a 5 by 5 map; some tiles are ink and burn (4% Health every half second). Seven patterns (checkers, rows, columns, ring, cross, diagonals) change every 5 s (3.7 s under half Health) and the next pattern flickers 1.2 s before it flips. His tile is always white.
- **Music brief:** a ticking clock and scratching quill as percussion, a bowed saw and a detuned music box; the harmony changes each beat as a new pattern is drawn; calm, precise, unsettling.

## 4. Morwen, the Hollow Queen (built 2026-11-07)
The skeletons' god, forty feet of bone in a ring of hollow light (`skeleton_morwen`, 300% size, Health solved for 900 s solo). The four braziers open the **Hollow Gate**; it leads to the **Hollow Court** (`hollow_arena.tres`, `MorwenFight` on `GodFight`, numbers in `data/world/gods/morwen.tres` and the constants of the class). **Death and rebirth:** every phase ends with her death (she falls to a heap of bones during the rest, everyone healed) and she rises with a rule changed. Checkpoints, rests and the Health floor are the shared frame (3 retries, restart at the phase).
1. **The Clock:** a giant hand turns an hour every 2.5 s and lays six blows along where it points (telegraphed 1.2 s). Read the hand, step through the gaps.
2. **The Court:** she raises two Champions every 10 s (6 at most); while any stands, her bones turn your blows aside (90% healed back). Put the Court down, then hit her.
3. **The Black Veil:** the court goes dark under three drifting lanterns; whoever is out of the light is slowed and hurt (6% a second).
4. **The Weeping:** ash rains in telegraphed blasts, one on each player and more as it goes on (4 to 9).
5. **The Hollow Crown:** the court shrinks; two clock hands sweep, one lantern drifts, and the Court rises again.
- **Music brief:** a requiem for a queen who will not stay dead. A slow choir and a pipe organ, a heartbeat drum, a tolling clock bell. One new voice joins at each rebirth (strings, then children's voices in the Veil, then rain-like glass, then everything at once with the clock bell doubling). Between phases the music falls to the heartbeat alone. Hook: `boss_morwen`.

## 5. Music hooks
`WorldRegion.boss_music` names each boss's track (`boss_choir`, `boss_knell`, `boss_marrow`, `boss_cartographer`, `boss_morwen`). **All five tracks are built** (sound thread, #817 and #818; `audio/music/boss_choir.ogg` and the others, composed in `tools/audio/music_lib.py`). Left: the briefs' Health-driven changes (a voice more at each rebirth, the chant doubling under 35%) need music layers the game can switch.

## 6. Camps, board and Health tuning (built 2026-11-07)
The camps are called by their own names in the messages and on the board (`purpose_names`: the ossuary, the vigil, the gallows, the reliquary, the charnel pit; `WorldBounties._camp_label`, a boss bounty names the unit), and a sleeping soldier shows bone dust, a candle flame or a swaying rope instead of "zzz". Trophy Skills for all five bosses came with #810. Morwen's Health comes from the bot sim (`tools/god_sim.gd region=hollow_arena`, 2026-11-07): the level 10 Greatmaul bot took 3:26 on the first number (146 damage a second over the fight), so `ASSUMED_DPS` in `gen_barrow_bosses.py` is 140 now (about 158k Health) and the bot wins in 14:18 against the 15 minute target; a player who dodges is slower. Beating her earns the title **Hollow-Crowned** (`RaceGod.title`); the board is the Gravewatch bounty board and names the four bosses.

## 7. Models (built 2026-11-07)
Each of the five wears a head piece and a body piece of its own (`tools/lowpoly/barrow_boss_armor.py`: the Choir's hood and surplice with four skull charms, Knell's hat and bell coat, Marrow's plumed hat and blue doublet with the wren, the Cartographer's lens cap and ink coat with a compass, Morwen's ring of hollow light and boned gown with an ash train) and carries a weapon of its own (`barrow_boss_weapons.py`: the baton with a bone tuning fork, the spade with a lantern, the rapier, the compass staff, the clock-hand sceptre). Gloves and legs are theirs too (`choir_cuffs`, `knell_boots` ...: one small recipe each). `python3 tools/gen_lowpoly_art.py choir knell marrow cartographer morwen weapons`.

## 8. Not built yet
Online play test of the Barrowfields beyond the shared plumbing (no pad or second client in the cloud), sounds of their own, gating by the Graveyard's boss.

## 9. Skeleton folk (built 2026-11-07)
The camps and the outpost have civilians of their own, skeletons (`WorldRegion.civilian_figure = skeleton`, children `skeleton_kid`, cry "Clatter!", figures in `data/kingdom/npc_cast.json`), view only like the Scrapmoor's goblins (`WorldAlive._make_civilians`): they sort bones (sit), dig graves (dig), keep a candle at the vigil and reliquary (pray), build the gallows (hammer), and at the outpost two children chase a hoop, one washes and one drums. They run for their tents when a player comes within 500 px. `tests/test_barrow_bosses.gd`.
