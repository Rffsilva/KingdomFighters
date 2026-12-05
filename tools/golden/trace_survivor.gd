extends SceneTree
## Golden trace of SurvivorCards (the run-level cards of Survivor mode) for the TypeScript port.
##   godot --headless --path . --script res://tools/golden/trace_survivor.gd -- <out.json>
## One scenario per archetype: a sample character, then ROUNDS draws; each draw's hand (card_to_dict), the card taken (the first
## card, or one picked with a seeded rng of its own), whether apply took it, the fighter stats() summary and the saved state
## (without the rng numbers: the TypeScript side holds them as BigInt) are recorded. A save and load in the middle checks
## that the generator restarts where it was.

const RUN_CONFIG: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const ROUNDS := 24

var archetypes: Array[ArchetypeData] = []


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_survivor.json"
	for f in DirAccess.get_files_at("res://data/archetypes"):
		if f.ends_with(".tres") and f != "all.tres":
			archetypes.append(load("res://data/archetypes/" + f))
	archetypes.sort_custom(func(a, b): return str(a.id) < str(b.id))
	var scenarios: Array = []
	for i in archetypes.size():
		scenarios.append(_scenario(7000 + i, archetypes[i], [5, 12, 20, 30][i % 4]))
	GoldenCodec.write(out_path, {"scenarios": scenarios})
	quit(0)


static func summarize(r: Variant) -> Variant:
	return TraceSheetSummary.of(r)


func _scenario(seed_value: int, arch: ArchetypeData, level: int) -> Dictionary:
	var sheet := SurvivorCards.sample_character(arch.id, level)
	var sheet_dict := sheet.to_dict(true)
	var cards := SurvivorCards.new(sheet, RUN_CONFIG, seed_value)
	var picker := RandomNumberGenerator.new()
	picker.seed = seed_value + 1
	var rounds: Array = []
	for r in ROUNDS:
		var hand := cards.draw(picker.randi_range(0, 120), picker.randi_range(0, 100))
		var hand_d: Array = hand.map(func(c): return SurvivorCards.card_to_dict(c))
		var taken := -1
		var ok := false
		if not hand.is_empty():
			taken = picker.randi_range(0, hand.size() - 1)
			ok = cards.apply(hand[taken])
		var saved := cards.save()
		var save_view := {"carried": saved.carried, "empowered": saved.empowered, "boons": saved.boons, "evolved": saved.evolved, "trained": saved.trained}
		if r == ROUNDS / 2:
			cards.load(saved)
		rounds.append({"hand": hand_d, "taken": taken, "ok": ok, "save": save_view, "sheet": cards.sheet.to_dict(true),
			"stats": TraceSheetSummary.of(cards.stats())})
	return {"seed": seed_value, "arch": str(arch.id), "level": level, "sheet": sheet_dict, "rounds": rounds}
