class_name DeepConfig
extends Resource
## The numbers of the Deep (docs/design/the-deep.md, Proposed 2026-11-11): the climb past the Dragon's Roost. A Deep
## run at Depth D is one boss floor of a theme drawn from the seed, played at monster level `base_level` + D against
## a sand clock. All numbers are Proposed. Integer math only: the sim reads this.

@export_group("Opening")
## The character level the Deep opens at, and the dungeon floor that must be beaten first.
@export var open_level := 30
@export var open_theme: StringName = &"dragons_roost"
@export var open_floor := 3
## The deepest Depth built: the climb goes on past 10 with the same rules (Proposed: 20).
@export var last_depth := 20

@export_group("Depth")
## Depth D plays at monster level `base_level` + D.
@export var base_level := 30
## The floor a Deep run plays: a theme's last floor (its boss floor) when 0, else this floor number.
@export var floor_number := 0
## Enemies of a Deep run may be this level (a boss stands three above the monsters).
@export var max_enemy_level := 55

@export_group("Elite packs")
## From this Depth every pack has an Elite, and one Grunt in `champion_every` of a pack becomes a Champion.
@export var elite_from_depth := 6
@export var champion_every := 3

@export_group("The guardian")
## Every this many Depths the floor ends on the boss and a Race Fighter together.
@export var fighter_every := 5

@export_group("The roaming Fighter")
## From this Depth one Race Fighter (more than the boss room's) walks the floor's main rooms, a loop there and back
## at `roam_speed_px` pixels a tick, and hunts the party once a player is within `roam_sight_px` pixels (Proposed).
@export var roam_from_depth := 8
@export var roam_sight_px := 384
@export var roam_speed_px := 2

@export_group("Curses")
## From this Depth a Depth carries one curse drawn from the seed out of the table below, and from
## `second_curse_from_depth` two different ones (Proposed).
@export var curse_from_depth := 4
@export var second_curse_from_depth := 14
## The table, one entry per curse in the same order: its id, its name, its line (a "%d" takes the percent), its
## icon ("status:<id>", "rank:<rank>", "potion:health" or "glyph:<name>") and its percent: monsters' damage and
## Health in percent of normal, the sand clock's speed (a clock of 100 / percent of its length), 0 for the rest.
@export var curse_ids: Array[StringName] = [&"fury", &"thick_hide", &"dry", &"fast_sand", &"twin_elites"]
@export var curse_names: Array[String] = ["Fury", "Thick hide", "Drought", "Fast sand", "Twin Elites"]
@export var curse_lines: Array[String] = ["Monsters hit %d%% as hard", "Monsters have %d%% Health",
	"No potions drop", "The sand runs %d%% as fast", "Every pack holds two Elites"]
@export var curse_icons: Array[String] = ["status:bleeding", "rank:champion", "potion:health", "glyph:delayed", "rank:elite"]
@export var curse_percents: Array[int] = [125, 150, 0, 150, 0]
## Each curse on a Depth pays this percent more gold (50 = half as much again) and the chest rolls this many
## more jewels per curse.
@export var curse_gold_percent := 25
@export var curse_jewel_rolls := 1

@export_group("This week's Depth")
## The optional weekly run: one seed a week (UTC calendar week, Monday first) at this fixed Depth, which a character
## needs open. Its best time is kept on the character and, in an Online Kingdom, on the Kingdom's board of the
## `board_size` best times of the week (Proposed).
@export var weekly_depth := 5
@export var board_size := 10

@export_group("The clock")
## The sand clock, in ticks (12 minutes at 60 ticks a second).
@export var clock_ticks := 43200
## The sand shows a warning colour in the last this many ticks.
@export var clock_warn_ticks := 7200

@export_group("Pay")
## The Depths whose chest rolls extra jewels, and how many.
@export var jewel_roll_depths: Array[int] = [5, 10, 15, 20]
@export var extra_jewel_rolls := 1
## At a Depth with a Race Fighter (`fighter_every`) the chest also rolls this many Fighter gear and jewel rolls, as
## a Fighter that guards a dungeon floor's chests does (ChestConfig.fighter_*).
@export var fighter_chest_rolls := 1
## Every this many Depths the guardian's unique drops at this percent of its normal chance (200 = double).
@export var unique_every := 5
@export var unique_chance_percent := 200
## A character's first clear of each Depth pays this jewel (a ChestLoot.Jewel) this many times.
@export var first_clear_jewel := 2
@export var first_clear_jewels := 1
## Only the first clears of Depths up to this one pay it (the Depths past it pay no new first-clear jewel).
@export var first_clear_to_depth := 10


## Whether `depth` is a Depth built (1 to last_depth).
func is_built(depth: int) -> bool:
	return depth >= 1 and depth <= last_depth


## The monsters' level at `depth`.
func monster_level(depth: int) -> int:
	return base_level + depth


## The Depth a monster level means (0 for a level of a normal dungeon, which never passes `base_level`).
func depth_of(monster_level: int) -> int:
	return maxi(monster_level - base_level, 0)


## Whether Depth `depth` has Elite packs.
func elite_packs(depth: int) -> bool:
	return depth >= elite_from_depth


## Whether Depth `depth` ends on the boss and a Race Fighter together.
func fighter_depth(depth: int) -> bool:
	return depth > 0 and fighter_every > 0 and depth % fighter_every == 0


## The Fighters the chest of `depth` counts as beaten (the Race Fighter of a fifth Depth).
func fighters_beaten(depth: int) -> int:
	return fighter_chest_rolls if fighter_depth(depth) else 0


## Whether a Race Fighter roams the floor of `depth`.
func roams(depth: int) -> bool:
	return roam_from_depth > 0 and depth >= roam_from_depth


## Whether a first clear of `depth` pays the first-clear jewel.
func first_clear_pays(depth: int) -> bool:
	return first_clear_jewels > 0 and depth >= 1 and depth <= first_clear_to_depth


## Extra jewel rolls the chest of `depth` adds.
func jewel_rolls(depth: int) -> int:
	return extra_jewel_rolls if depth in jewel_roll_depths else 0


## The percent the guardian's unique chance is multiplied by at `depth` (100 is normal).
func unique_percent(depth: int) -> int:
	return unique_chance_percent if depth > 0 and unique_every > 0 and depth % unique_every == 0 else 100


## How many curses Depth `depth` carries.
func curse_count(depth: int) -> int:
	if curse_from_depth <= 0 or depth < curse_from_depth:
		return 0
	return 2 if second_curse_from_depth > 0 and depth >= second_curse_from_depth else 1


## The curses (ids) of Depth `depth` in a run with `seed_value`: drawn from the seed, all different, the same on
## every machine. Empty on a Depth with none (and in a normal dungeon, Depth 0).
func curses(depth: int, seed_value: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var n := mini(curse_count(depth), curse_ids.size())
	if n <= 0:
		return out
	var order := DungeonRng.new(seed_value * 64 + depth * 131 + 7000003).shuffled(range(curse_ids.size()))
	for k in n:
		out.append(curse_ids[order[k]])
	return out


## The percent of curse `id` (0 when it has none or is not in the table).
func curse_percent(id: StringName) -> int:
	var k := curse_ids.find(id)
	return curse_percents[k] if k >= 0 and k < curse_percents.size() else 0


## The name of curse `id`.
func curse_name(id: StringName) -> String:
	var k := curse_ids.find(id)
	return curse_names[k] if k >= 0 and k < curse_names.size() else ""


## The one line that says what curse `id` does.
func curse_line(id: StringName) -> String:
	var k := curse_ids.find(id)
	if k < 0 or k >= curse_lines.size():
		return ""
	return curse_lines[k] % curse_percent(id) if "%d" in curse_lines[k] else curse_lines[k]


## The icon spec of curse `id` ("status:bleeding").
func curse_icon(id: StringName) -> String:
	var k := curse_ids.find(id)
	return curse_icons[k] if k >= 0 and k < curse_icons.size() else ""


## The percent a stat curse stacks to over `list` (the curses of a run): 100 with none.
func stacked_percent(list: Array, id: StringName) -> int:
	return curse_percent(id) if list.has(id) and curse_percent(id) > 0 else 100


## The sand clock's length at `depth` in a run with `seed_value`: the clock, shortened by Fast sand.
func clock_for(depth: int, seed_value: int) -> int:
	return clock_ticks * 100 / stacked_percent(curses(depth, seed_value), &"fast_sand")


## The gold of a chest at `depth`, `gold` normally, in percent: `curse_gold_percent` more per curse.
func gold_percent(depth: int) -> int:
	return 100 + curse_gold_percent * curse_count(depth)


## The calendar week (weeks since Monday 1969-12-29, UTC) of `unix` seconds.
func week_of(unix: int) -> int:
	return (unix / 86400 + 3) / 7


## The seed of `week`: 1 to 999999, the same for everyone that week.
func weekly_seed(week: int) -> int:
	return (week * 104729 + 7919) * 2654435 % 999983 + 1


## Whether a run at `depth` with `seed_value` is this `week`'s Depth.
func is_weekly(depth: int, seed_value: int, week: int) -> bool:
	return depth == weekly_depth and seed_value == weekly_seed(week)


## The theme index (in DungeonRun.THEMES) a Deep run with `seed_value` plays: drawn from the seed.
func theme_index(seed_value: int, theme_count: int) -> int:
	return DungeonRng.new(seed_value * 64 + 9000011).range_int(0, theme_count - 1)
