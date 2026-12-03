class_name WorldRegion
extends Resource
## One region of the Open World (docs/design/open-world.md, goblin-lands.md): the
## race that lives there, its level band, the size of its map and which camps
## stand in it. The map is made from this and a seed by WorldGenerator
## (data/world/regions/<id>.tres). Numbers Proposed.

@export var id := &"scrapmoor"
@export var name := "The Scrapmoor"
## The dungeon theme the region belongs to (its race, soldiers and bosses).
@export var theme: StringName = &"crypt"
## The character levels the region suits (min, max); the monster level is
## clamped into this band.
@export var levels := Vector2i(1, 5)
## Half the map's width and height, pixels (a 6000 x 6000 map).
@export var half_px := 3000
## The map is a lattice of cells this wide and tall (cell = 2 * half / cells).
@export var cells := 5
## Non zero: the land's layout (WorldGenerator) comes from this seed, the same land every outing; 0: from the outing's seed.
@export var layout_seed := 0
## The purposes of the camps, one camp each, in the order they are placed. A
## purpose decides a camp's look, its soldiers' idle and its pack (WorldGenerator.PACKS).
@export var camp_purposes: Array[StringName] = [&"cook", &"gambling", &"smithy", &"bomb_shed", &"pig_pen"]
## The camp (purpose) a named Race Fighter leads, and the rank of the others.
@export var fighter_camp: StringName = &"pig_pen"
## Music track played in the zone.
@export var music: StringName = &"scrapmoor"
## The pixels a camp's soldiers come into the world within (a player this
## close), and stay for; further than `despawn_px` for `despawn_ticks` and an
## uncleared camp resets and sleeps (it stays cleared once cleared).
@export var spawn_px := 1500
@export var despawn_px := 2200
@export var despawn_ticks := 1200
## A player this close to a camp's heart wakes it.
@export var wake_px := 520
## How close a player stands to use a chest, the castle gate or a landmark.
@export var use_px := 110
## The Soak Spring heals this share of max Health a second (percent) to
## whoever stands in it; the Beacon Mast reveals every camp on the map.
@export var spring_heal_percent := 8
@export var spring_radius := 150
## Camp chest: gold share of a dungeon chest (percent), gear pieces, jewels,
## and how much heavier Upgrade and Shuffle weigh (percent of their weight).
@export var chest_gold_percent := 25
## The loot depth (ChestConfig, 1 to 4) of a camp's chest, a field boss's and the god's: it sets their rarity and
## jewel odds, as a dungeon's level does. The gear's tier follows the monsters' level.
@export var chest_depth := 2
@export var boss_chest_depth := 3
@export var god_chest_depth := 4
@export var chest_gear := 1
@export var chest_jewels := 1
@export var fighter_chest_gear := 2
@export var jewel_boost_percent := 200
@export_group("Patrols, the Quartermaster and the board")
## Patrols: groups that walk a loop between camps and hunt a player who comes within `patrol_sight_px` (or hits one).
@export var patrol_count := 4
@export var patrol_sight_px := 420
## Pixels a tick a patrol walks.
@export var patrol_speed := 2
## The Quartermaster's restock (Health and Specials to full) costs this much gold a monster level.
@export var quartermaster_gold_per_level := 6
## The board: how many bounties stand at once, and the gold of one a monster level (a jewel too).
@export var bounty_count := 3
@export var bounty_gold_per_level := 30
@export_group("Hard camps and the ambush")
## Hard camps (open-world.md section 4): this many ordinary camps of a map wear a red banner; their soldiers are
## `hard_level_bonus` levels higher and their chest is `hard_chest_depth_bonus` deeper with `hard_chest_gear_bonus`
## more pieces. A hard camp is only woken by walking up to it (it is on the minimap and the banner from afar).
@export var hard_camps := 2
@export var hard_level_bonus := 2
@export var hard_chest_depth_bonus := 1
@export var hard_chest_gear_bonus := 1
## The wandering ambush: one Race Fighter finds the party `ambush_after_ticks` into the outing (once the party is
## out of the outpost's ring), `ambush_distance_px` away. It is a Fighter of the region's race, at the monsters' level.
@export var ambush_after_ticks := 14400
@export var ambush_distance_px := 700
@export_group("God arena")
## A region that is one god's arena (the Great Midden): its RaceGod, empty for a zone.
@export var god: RaceGod
## A zone's god arena (the region the gate of the braziers opens), empty for an arena.
@export var arena: WorldRegion
## The script of this region's field bosses (a FieldBoss; empty is the Scrapmoor's goblins).
@export var boss_script: Script
## What a boss's unit id starts with (data/units/<prefix><boss>.tres).
@export var unit_prefix := "goblin_"
## The words of the places that are named in the scene: the gate of the braziers, and the dungeon's mouth.
@export var gate_name := "Hoard Gate"
## What a camp of each purpose is called in the messages (purpose -> "The cook").
@export var purpose_names := {}
## The outpost's board (its title) and the post it stands in.
@export var board_name := "Rattletown bounty board"
@export var dungeon_name := "Crypt"
## Field boss id -> full name, for the bounty board ("Beat Cinderwick the Contractor"); empty falls back to the Scrapmoor's.
@export var boss_names := {}
@export_group("Per region looks")
## A region's own ground weights (kind -> weight); empty means the Scrapmoor's tables (WorldGenerator). Its camp packs and decor are `packs` and `decor` below.
@export var ground_weights := {}
@export_group("Field bosses")
## The soldiers of a camp by purpose, rank to count (over WorldGenerator.PACKS), and the set dressing round a camp's
## heart by purpose, [kind, offset] pairs (over WorldGenerator.CAMP_DECOR): a region adds its own, in its data.
@export var packs := {}
@export var decor := {}
## The region's helper units (they count for nothing: no kill, no XP), over WorldRunner.HELPERS.
@export var helper_units: Array[StringName] = []
## Whether civilians live round the outpost and the camps (view only, `WorldAlive`).
@export var civilians := true
## The civilians' figure in `data/kingdom/npc_cast.json` (their children are `<id>_kid`) and what they cry when a
## player comes near.
@export var civilian_figure := &"goblin"
@export var civilian_cry := "Eek!"
## Each field boss's own music track by id (docs/design/barrowfields.md has the briefs); none plays the region's music.
@export var boss_music := {}
## The field bosses' yards, one camp each (WorldGenerator): the ids FieldBoss knows. Each lights one brazier at the
## outpost; all of them open the Hoard Gate.
@export var boss_camps: Array[StringName] = [&"snaggle", &"fenwick", &"gutrot", &"mazka"]
## A boss yard's radius in pixels, and its level above the monster level.
@export var boss_radius := 520
@export var boss_level_offset := 1
## What a boss's chest holds: gear pieces and jewels (the gold is the camp chest's share, doubled).
@export var boss_chest_gear := 2
@export var boss_chest_jewels := 2
@export var boss_gold_percent := 50

## The region's colors by name (the ground kinds, the goblins' skin, fire, gold,
## hide, rust, bone, the pennants, the void and the dusk): art lives in data, the
## painters ask for a name (WorldPainter, WorldAlive).
@export var palette := {}


func color(key: StringName, fallback := Color.MAGENTA) -> Color:
	return palette.get(key, fallback)
