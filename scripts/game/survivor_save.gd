class_name SurvivorSave
extends RefCounted
## A solo Survivor mode run kept on the device so closing the game (or the tab)
## mid run does not lose it: the main menu's Continue and the Warden's door put
## the player back in it (docs/design/survivors.md, "Continue"). One run at a
## time, kept in `user://survivor_run.dat` (not the account's vault). The text
## is a `StateCodec` blob of the sim, the run director and the cards, the same
## pieces an Online party's checkpoint holds (`SurvivorGame`).

const PATH := "user://survivor_run.dat"
## Ticks between two saves while the run goes on (10 seconds).
const AUTOSAVE_TICKS := 600
const VERSION := 1

## Overrides PATH (tests).
static var path_override := ""
## Set by the main menu's Continue: the Survivors scene resumes the kept run.
static var resume_next := false


static func file_path() -> String:
	return path_override if path_override != "" else PATH


## The run as text: `slot` is the roster slot of the character who plays it.
static func pack(slot: int, character_name: String, sim: CombatSim, run: SurvivorRun, cards: SurvivorCards,
		run_seed: int) -> String:
	return StateCodec.pack({"version": VERSION, "slot": slot, "name": character_name, "seed": run_seed,
		"sim": sim.save_state(), "run": run.save(), "cards": cards.save()})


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
	if blob.is_empty() or blob.get("version", 0) != VERSION or not blob.has("sim") or not blob.has("run"):
		return {}
	return blob


## Whether a run is kept (for the menu), and the slot of its character.
static func exists() -> bool:
	return not read().is_empty()


static func slot_of_saved() -> int:
	return int(read().get("slot", -1))


## Whether the kept run belongs to `character` at `slot`.
static func fits(slot: int, character_name: String) -> bool:
	var blob := read()
	return not blob.is_empty() and int(blob.slot) == slot and blob.name == character_name


## Puts the kept run into `sim` (built from the run's config and seed, holding
## the player only), `run` and `cards`. Returns false when it doesn't fit; the
## horde is made again from the run's recipes.
static func restore(blob: Dictionary, sim: CombatSim, run: SurvivorRun, cards: SurvivorCards) -> bool:
	var saved: Dictionary = blob.sim
	run.load(StateCodec.fill(blob.run, sim.rules, null))
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		if not run.recipes.has(i):
			return false
		sim.add_fighter(run.stats_for(run.recipes[i]), Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	var data: Dictionary = StateCodec.fill(blob.cards, sim.rules, null)
	cards.load(data)
	sim.tick = saved.tick
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		var own: FighterStats = sim.fighters[i].stats
		if i == 0:
			own = cards.stats()
			sim.fighters[0].stats = own
		StateCodec.write(sim.fighters[i], StateCodec.fill(saved.fighters[i], sim.rules, own))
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
