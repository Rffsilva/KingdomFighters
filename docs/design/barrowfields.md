# The Barrowfields (the skeletons' lands) — Proposed, first stage built 2026-11-07

The second region of the Open World ([open-world.md](open-world.md), section 7b; the goblins' is [goblin-lands.md](goblin-lands.md)). Ricardo: "4 new bosses per each race, then a god", bosses that feel **epic and powerful**, and **each boss with its own music**. Numbers are Proposed.

## 1. The region
- **The Barrowfields** (`data/world/regions/barrowfields.tres`): the Graveyard theme's lands, **levels 6 to 10**, the same 6000 px generator, music `graveyard`. "Go" picks it from level 6 (`WorldRun.zone_for`); Scrapmoor stays levels 1 to 5.
- Five camps, skeleton packs (`WorldRegion.packs`): **ossuary** (bone heaps, gravestones), **vigil** (candles, coffins), **gallows** (a gibbet; the Race Fighter's camp), **reliquary** (a crypt door and urns, with an Elite), **charnel** (bone heaps). Set dressing is drawn by `BarrowPainter`; the skeletons' ground is the same kinds recoloured (ashen grass, grave dirt, black pools, headstones, bone drift).
- No goblin civilians (`civilians = false`); the Quartermaster, board and waypoint stand as before.
- The four field bosses light four braziers at the outpost; they open the **Hollow Gate** to Morwen's arena (PR 2; until then the gate is sealed and says so).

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

## 4. Morwen, the Hollow Queen (next PR)
Death and rebirth: she "dies" at each of five phases and returns with a rule changed. Designed with her PR.
- **Music brief (placeholder):** a slow requiem for a queen: choir and organ, a heartbeat drum, a new instrument joins at each rebirth.

## 5. Music hooks
`WorldRegion.boss_music` names each boss's track (`boss_choir`, `boss_knell`, `boss_marrow`, `boss_cartographer`, `boss_morwen`). The sound thread composes them in the Dread style ([sound-bible](../../.claude/skills/sound-bible/SKILL.md)); until a track exists the zone's music plays.

## 6. Not built yet
Online for the Barrowfields beyond the shared plumbing, models of their own for the four (they wear borrowed Graveyard helms), their trophy Skills and quests, boss chests tuned, sounds of their own, gating by the Graveyard boss, Morwen.
