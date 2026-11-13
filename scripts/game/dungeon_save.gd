class_name DungeonSave
extends RefCounted
## A solo dungeon run kept on the device so a crash or a closed tab does not cost
## it (docs/design/dungeons.md, "Continue, solo"): the Gatekeeper offers Continue.
## One run at a time, in `user://dungeon_run.dat`. The text is a `StateCodec` blob of
## the same two pieces an Online party's checkpoint holds (`DungeonGame.checkpoint`:
## the sim and the runner), with the run's setup. It is deleted the moment the
## character falls (before the result shows), when the run is won, and when the
## player leaves; so it can never undo a death.

const PATH := "user://dungeon_run.dat"
## Ticks between two saves while the run goes on (10 seconds, Proposed).
const AUTOSAVE_TICKS := 600
const VERSION := 1

## Overrides PATH (tests).
static var path_override := ""


static func file_path() -> String:
	return path_override if path_override != "" else PATH


## The run as text: `slot` is the roster slot of the character who plays it.
static func pack(slot: int, character_name: String, run: DungeonRun, sim: CombatSim, runner: DungeonRunner) -> String:
	return StateCodec.pack({"version": VERSION, "slot": slot, "name": character_name,
		"setup": {"seed": run.seed_value, "theme": DungeonRun.THEMES.find(run.theme), "level": run.level,
			"monster_level": run.monster_level, "mode": run.mode},
		"sim": sim.save_state(), "runner": runner.save()})


static func store(text: String) -> void:
	var file := FileAccess.open(file_path(), FileAccess.WRITE)
	if file:
		file.store_string(text)


static func clear() -> void:
	if FileAccess.file_exists(file_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path()))


## The kept run's blob, or {} (none, or one this build can't read).
static func read() -> Dictionary:
	if not FileAccess.file_exists(file_path()):
		return {}
	var blob := StateCodec.unpack(FileAccess.get_file_as_string(file_path()))
	if blob.is_empty() or blob.get("version", 0) != VERSION or not blob.has("sim") or not blob.has("runner") \
			or not blob.has("setup") or int(blob.setup.theme) < 0 or int(blob.setup.theme) >= DungeonRun.THEMES.size():
		return {}
	return blob


## Whether the kept run belongs to `character` at `slot`.
static func fits(slot: int, character_name: String) -> bool:
	var blob := read()
	return not blob.is_empty() and int(blob.slot) == slot and blob.name == character_name


## The Gatekeeper's line for the kept run, or "".
static func line(blob: Dictionary) -> String:
	if blob.is_empty():
		return ""
	var theme: DungeonTheme = DungeonRun.THEMES[int(blob.setup.theme)]
	return "Continue your dungeon: %s, level %d" % [theme.name, int(blob.setup.level)]


## The run of the blob `blob` for the party `members`, carrying the blob to restore.
static func make_run(blob: Dictionary, members: Array[Dictionary]) -> DungeonRun:
	var setup: Dictionary = blob.setup
	var run := DungeonRun.new(DungeonRun.THEMES[int(setup.theme)], int(setup.level), int(setup.seed), members, int(setup.monster_level))
	run.mode = int(setup.mode)
	run.kept = blob
	return run


## Puts the kept run into `sim` and `runner` (built from the run's seed, holding the
## player only): the fighters a dungeon adds as it goes (ambushes, a boss's soldiers)
## are made again from the runner's recipes. Returns false when it doesn't fit.
static func restore(blob: Dictionary, run: DungeonRun, sim: CombatSim, runner: DungeonRunner) -> bool:
	var saved: Dictionary = blob.sim
	runner.load(StateCodec.fill(blob.runner, sim.rules, null))
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		var recipe: Dictionary = runner._spawn_of.get(i, runner._made.get(i, {}))
		if recipe.is_empty():
			return false
		sim.add_fighter(DungeonRunner.monster_stats(run.theme, recipe), Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	sim.tick = saved.tick
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		StateCodec.write(sim.fighters[i], StateCodec.fill(saved.fighters[i], sim.rules, sim.fighters[i].stats))
	sim.projectiles.clear()
	for entry in saved.projectiles:
		var p := ProjectileState.new()
		StateCodec.write(p, StateCodec.fill(entry, sim.rules, null))
		sim.projectiles.append(p)
	sim.pickups.clear()
	for entry in saved.pickups:
		var p := PickupState.new()
		StateCodec.write(p, StateCodec.fill(entry, sim.rules, null))
		sim.pickups.append(p)
	sim.gold = saved.gold
	sim.events.clear()
	return true
