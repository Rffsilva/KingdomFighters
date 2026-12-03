extends SceneTree
## Calibration table of the trinity rework's stats step (docs/content/trinity-stats-calibration.md): for every
## level 30 preset and every level 1 archetype starter, the Combo's first hit and the strongest Skill's hit
## (damage x1000 before armor, `hit_damage_milli`), one line each: `kind<TAB>name<TAB>combo<TAB>skill id<TAB>skill`.
## Run with: godot --headless --path . --script res://tools/trinity_calibration.gd > out.tsv

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")


func _init() -> void:
	for p in CATALOG.presets:
		var f: FighterStats = PLAYER.duplicate()
		FighterLoadout.dress(f, p)
		_line("L30", p.display_name, f)
	var dir := DirAccess.open("res://data/archetypes")
	for file in dir.get_files():
		if not file.ends_with(".tres") or file == "all.tres":
			continue
		var a: ArchetypeData = load("res://data/archetypes/" + file)
		var c := CharacterSheet.new()
		c.start_as(a)
		c.start_fixed_kit(a)
		_line("L1", a.display_name, c.to_preset(CATALOG.presets, PLAYER))
	quit(0)


func _line(kind: String, label: String, f: FighterStats) -> void:
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(f, Vector2i.ZERO, 0)
	var st: FighterState = sim.fighters[0]
	var w: WeaponData = sim.weapon_of(st)
	var combo := sim.hit_damage_milli(st, w.light_attack, true) if w and w.light_attack else 0
	var best := 0
	var best_id := ""
	for a in f.specials + f.supers:
		if a == null:
			continue
		var d := sim.hit_damage_milli(st, a, true)
		if d > best:
			best = d
			best_id = str(a.id)
	print("%s\t%s\t%d\t%s\t%d" % [kind, label, combo, best_id, best])
