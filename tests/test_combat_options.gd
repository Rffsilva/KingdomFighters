extends SceneTree
## Headless tests for the Combat options (docs/design/combat-options.md): the
## mask of automated attack kinds (AutoFlags) travels in the input, each kind
## fires by itself only when named, Defend and the dash are never automated, a
## heal goes off with nobody near, the presets, the saved setting and the page.
##   godot --headless --path . --script res://tests/test_combat_options.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const HAMMER: FighterStats = preload("res://data/presets/barbarian_war_hammer.tres")
const DUMMY: FighterStats = preload("res://data/fighters/brigand.tres")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _duel(gap_px: int, with_target := true) -> CombatSim:
	var c: SimConfig = CONFIG.duplicate()
	c.arena_half_width = 2000
	c.arena_half_height = 2000
	var sim := CombatSim.new(c, 3)
	var p: FighterStats = HAMMER.duplicate()
	p.team = 1
	sim.add_fighter(p, Vector2i.ZERO, 2)
	if with_target:
		var t: FighterStats = DUMMY.duplicate()
		t.ai = null
		t.ai_attack_interval = 1000000
		t.team = 2
		t.max_health = 100000
		t.refill_on_ko = true
		sim.add_fighter(t, Vector2i(gap_px + p.radius() + t.radius(), 0), 6)
	return sim


func _in(flags: int) -> SimInput:
	var i := SimInput.new()
	i.auto_flags = flags
	return i


## The attacks the player (fighter 0) started over `ticks`, by action id.
func _started(sim: CombatSim, ticks: int, flags: int, raw: SimInput = null) -> Dictionary:
	var seen := {}
	var last := -1
	for k in ticks:
		sim.step([raw if raw else _in(flags)] as Array[SimInput])
		var f := sim.fighters[0]
		if f.action != null and f.status == FighterState.Status.ACTION and f.action_serial != last:
			last = f.action_serial
			seen[f.action.id] = true
	return seen


func _run() -> void:
	# The presets.
	_check(AutoFlags.preset_name(AutoFlags.MANUAL) == "Manual", "0 is Manual")
	_check(AutoFlags.preset_name(AutoFlags.SURVIVOR) == "Survivor", "Combo, Unique and Specials is the Survivor preset")
	_check(AutoFlags.SURVIVOR & AutoFlags.SUPERS == 0, "Survivor leaves the Super manual")
	_check(AutoFlags.KINDS.size() == 4 and AutoFlags.ALL == 15, "four kinds since the Ultimates were retired")
	_check(AutoFlags.preset_name(31) == "Fully", "an old Fully mask (with the Ultimates bit) is still Fully")
	_check(AutoFlags.preset_name(AutoFlags.FULLY) == "Fully", "all four kinds is Fully")
	_check(AutoFlags.preset_name(AutoFlags.COMBO) == "Custom", "any other mix is Custom")

	# The mask travels in the input, and a prediction keeps it.
	for mask in [0, 1, 7, 15, 10]:
		var i := _in(mask)
		i.move_dir = 3
		i.pick = 2
		var back := NetInput.unpack(NetInput.pack(i))
		_check(back.auto_flags == mask and back.move_dir == 3 and back.pick == 2, "NetInput carries the mask %d" % mask)
		_check(NetInput.unpack(NetInput.predict(NetInput.pack(i))).auto_flags == mask, "a prediction keeps the mask %d" % mask)

	# Manual: nothing goes off by itself.
	var manual := _duel(20)
	_check(_started(manual, 90, 0).is_empty(), "Manual: no attack by itself")

	# Combo only: the Combo goes off, the Unique does not.
	var combo := _duel(20)
	var seen := _started(combo, 200, AutoFlags.COMBO)
	var w := combo.weapon_of(combo.fighters[0])
	_check(not seen.is_empty() and not seen.has(w.unique.id), "Combo only: it swings the Combo, not the Unique")

	# Unique only: the Unique goes off, the Combo does not.
	var unique := _duel(20)
	seen = _started(unique, 200, AutoFlags.UNIQUE)
	_check(seen.has(w.unique.id) and not seen.has(w.light_attack.id), "Unique only: the Unique, never the Combo")

	# An automated kind ignores its button; a manual one still works.
	var press := _duel(20)
	var tap := _in(AutoFlags.UNIQUE | AutoFlags.COMBO)
	tap.normal = true
	_started(press, 1, 0, tap)
	var manual_press := _duel(300)
	var tap2 := _in(AutoFlags.UNIQUE)
	tap2.normal = true
	seen = _started(manual_press, 3, 0, tap2)
	_check(not seen.is_empty(), "a kind that is not automated still answers its button")

	# Defend and the dash are never automated: a held guard stays a guard.
	var guard := _duel(20)
	var block := _in(AutoFlags.FULLY)
	block.defense = true
	block.defense_held = true
	guard.step([block] as Array[SimInput])
	_check(guard.fighters[0].action == null or guard.fighters[0].action.kind != ActionData.Kind.ATTACK,
		"Fully: a pressed Defend is not replaced by an attack")
	var dodge := _in(AutoFlags.FULLY)
	dodge.dodge = true
	var dash := _duel(300)
	dash.step([dodge] as Array[SimInput])
	_check(dash.fighters[0].action != null and dash.fighters[0].action.kind == ActionData.Kind.DODGE, "Fully: the dash stays manual")

	# Nobody near: nothing fires, whatever is automated.
	var alone := _duel(900)
	_check(_started(alone, 60, AutoFlags.FULLY).is_empty(), "Fully with no enemy in range: nothing fires")

	# Supers by themselves: only when automated and the gauge holds the cost.
	var sup := _duel(20)
	sup.fighters[0].super_milli = 10000000
	var sup_seen := _started(sup, 20, AutoFlags.SUPERS)
	var u: ActionData = sup.fighters[0].supers()[0]
	_check(u != null and sup_seen.has(u.id), "Supers automated: the Super fires with the gauge full")
	var no_sup := _duel(20)
	no_sup.fighters[0].super_milli = 10000000
	_check(not _started(no_sup, 20, AutoFlags.COMBO).has(u.id), "Supers manual: it does not fire")

	# A heal goes off when it would heal, with nobody near; not at full Health.
	var prayer: ActionData = load("res://data/specials/iron_saint.tres")
	var healer := _duel(900, false)
	healer.fighters[0].stats.specials = [prayer]
	healer.fighters[0].mana_milli = 100000
	healer.fighters[0].health_milli = healer.fighters[0].max_health() * 300
	var healed := _started(healer, 20, AutoFlags.SPECIALS)
	_check(healed.has(prayer.id) or healer.fighters[0].status == FighterState.Status.ACTION, "a hurt fighter's heal goes off with no enemy near")
	var full := _duel(900, false)
	full.fighters[0].stats.specials = [prayer]
	full.fighters[0].mana_milli = 100000
	_check(_started(full, 20, AutoFlags.SPECIALS).is_empty(), "a heal does not go off at full Health")

	# The AI is never touched by the mask.
	var ai_sim := _duel(20)
	_check(not AutoCombat.applies(ai_sim.fighters[1]), "the dummy is never automated")

	# The saved setting (per account) and the page.
	var before := AutoSettings.flags()
	AutoSettings.set_flags(AutoFlags.SURVIVOR)
	_check(AutoSettings.flags() == AutoFlags.SURVIVOR and AutoSettings.preset_name() == "Survivor", "the setting is saved")
	var bindings := InputBindings.new()
	_check(bindings.sim_input(bindings.poll()).auto_flags == AutoFlags.SURVIVOR, "the game's input carries the setting")
	var page := CombatOptionsPage.new()
	root.add_child(page)
	page.apply_preset(AutoFlags.FULLY)
	_check(AutoSettings.flags() == AutoFlags.FULLY and page.kind_checks[AutoFlags.SUPERS].button_pressed, "Fully ticks every box")
	page.kind_checks[AutoFlags.COMBO].button_pressed = false
	_check(AutoSettings.preset_name() == "Custom" and page.custom_label.modulate.a > 0.9, "unticking a box makes it Custom")
	page.apply_preset(AutoFlags.MANUAL)
	_check(AutoSettings.flags() == 0 and not page.kind_checks[AutoFlags.COMBO].button_pressed, "Manual unticks every box")
	_check(not page.kind_checks.has(0) and page.kind_checks.size() == 4, "no box for Defend")
	AutoSettings.set_flags(before)

	# Deterministic.
	var a := _duel(120)
	var b := _duel(120)
	_started(a, 300, AutoFlags.FULLY)
	_started(b, 300, AutoFlags.FULLY)
	_check(a.fighters[0].snapshot() == b.fighters[0].snapshot(), "deterministic")

	if _failures.is_empty():
		print("test_combat_options: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
