extends SceneTree
## Headless tests for the in-world combat feedback (the Barrier shell, armor
## sparks, screen shake and their sounds). It is all view side: nothing here
## may change the sim. Run with:
##   godot --headless --path . --script res://tests/test_combat_feedback.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator_colosseum_halberd.tres")
const WIZARD: FighterStats = preload("res://data/presets/wizard_wand.tres")

var _failures: Array[String] = []


func _init() -> void:
	var bank := SoundBank.load_file()
	for n in ["barrier_hit", "barrier_break", "armor_clang", "thorns_hit", "jingle_hard_wave"]:
		_check(bank.has(n), "%s is in the sound bank" % n)

	# The sounds follow the hit's defense.
	var sim := _sim(WIZARD)
	var target := sim.fighters[1]
	_check(target.barrier() > 0, "the Wizard starts with a Barrier")
	var seen := _sounds(sim, _hit(5, 3))
	_check(&"barrier_hit" in seen and not &"barrier_break" in seen, "a Barrier hit rings: %s" % [seen])
	target.barrier_milli = 0
	seen = _sounds(sim, _hit(5, 3))
	_check(&"barrier_break" in seen, "a Barrier that is gone breaks: %s" % [seen])
	sim = _sim(GLADIATOR)
	seen = _sounds(sim, _hit(5, 0))
	_check(&"armor_clang" in seen, "armor clangs: %s" % [seen])
	sim = _sim(PLAYER)
	seen = _sounds(sim, _hit(5, 0))
	_check(not &"armor_clang" in seen and not &"barrier_hit" in seen, "a bare fighter has neither: %s" % [seen])

	# Thorns damage rings on whoever hit the wearer.
	seen = _sounds(sim, {"type": "thorns", "attacker": 0, "target": 1, "damage": 4})
	_check(&"thorns_hit" in seen, "Thorns damage has a sting: %s" % [seen])

	# The view: sparks on armor, a shattering Barrier, a shake for heavy blows.
	sim = _sim(GLADIATOR)
	var view = _view(sim)
	view.on_step([_hit(5, 0)] as Array[Dictionary])
	_check(view._sparks.size() == 1, "an armored fighter sparks")
	_check(view._shake_offset() == Vector2.ZERO, "a light hit doesn't shake")
	for i in ArenaView.SPARK_LIFE:
		view.on_step([] as Array[Dictionary])
	_check(view._sparks.is_empty(), "the sparks die out")
	var big := int(sim.fighters[1].max_health() * 0.5)
	var hp_before := sim.fighters[1].health_milli
	# A heavy blow the followed fighter takes shakes by its Health share (its own blows shake by rung, 2026-11-11).
	view.on_step([_taken(big)] as Array[Dictionary])
	sim.tick = 1
	_check(view._shake_offset() != Vector2.ZERO, "a heavy blow on the followed fighter shakes the screen")
	_check(sim.fighters[1].health_milli == hp_before, "and the view never changes the sim")
	for i in ArenaView.SHAKE_TICKS:
		view.on_step([] as Array[Dictionary])
	_check(view._shake_offset() == Vector2.ZERO, "the shake ends")
	view.hard_wave_ticks = ArenaView.HARD_WAVE_TICKS
	view.on_step([] as Array[Dictionary])
	_check(view.hard_wave_ticks == ArenaView.HARD_WAVE_TICKS - 1, "the hard wave's pulse counts down")

	# Delayed damage ticking in sparks violet; a boss calling soldiers pulses.
	view.clear_popups()
	view.on_step([{"type": "stagger", "target": 1, "damage": 3}] as Array[Dictionary])
	_check(view._sparks.size() == 1 and view._sparks[0].has("color"), "Delayed damage sparks")
	sim.fighters[1].action = CONFIG.default_weapon.light_attack
	var summon := {"type": "summon", "fighter": 1, "unit": &"grunt", "count": 2, "action": &"none"}
	view.on_step([summon] as Array[Dictionary])
	_check(view.hard_wave_ticks == 0, "a soldier's call is no hard wave")
	sim.fighters[1].stats = sim.fighters[1].stats.duplicate()
	sim.fighters[1].stats.unit = load("res://data/units/goblin_warlord.tres")
	view.on_step([summon] as Array[Dictionary])
	_check(view.hard_wave_ticks == ArenaView.HARD_WAVE_TICKS, "a boss calling soldiers is a hard wave")

	# A popup never covers a Health bar: it slides aside, toward the middle.
	view.show_hud = true
	var bars: Array = view.health_bar_rects()
	_check(bars.size() >= 1, "the HUD's Health bars are known to the popups")
	for bar in bars:
		var on_bar: Vector2 = bar.get_center() + Vector2(16, 60)
		var moved: Vector2 = view._popup_clear_of_bars(on_bar, "PERFECT")
		var width: float = ThemeDB.fallback_font.get_string_size("PERFECT", HORIZONTAL_ALIGNMENT_LEFT, -1, ArenaView.POPUP_TEXT_SIZE).x
		var box := Rect2(moved - Vector2(0, ArenaView.POPUP_TEXT_SIZE), Vector2(width, ArenaView.POPUP_TEXT_SIZE + 4))
		_check(not bar.intersects(box), "a PERFECT popup over the bar at %s is moved off it" % bar.position)
	# ...and off the Health bar over a head: it rises above it.
	for bar in view._head_bar_rects():
		var on_head: Vector2 = bar.get_center() + Vector2(0, 14)
		var risen: Vector2 = view._popup_clear_of_bars(on_head, "PERFECT")
		var text_box := Rect2(risen - Vector2(0, ArenaView.POPUP_TEXT_SIZE), Vector2(60, ArenaView.POPUP_TEXT_SIZE + 4))
		_check(risen.y < on_head.y and not bar.intersects(text_box), "a popup over a head's Health bar rises above it")
	_check(view._popup_clear_of_bars(Vector2(600, 400), "PERFECT") == Vector2(600, 400), "a popup in the open stays put")

	# The screen shake switch (Settings > Screen shake).
	var cfg := "user://test_view.cfg"
	ViewSettings.set_screen_shake(false, cfg)
	view.clear_popups()
	view.on_step([_taken(big)] as Array[Dictionary])
	sim.tick = 1
	_check(view._shake_offset() == Vector2.ZERO, "with the shake off, a heavy blow doesn't shake")
	ViewSettings.screen_shake = false
	ViewSettings.load_settings(cfg)
	_check(not ViewSettings.screen_shake, "the switch is saved")
	ViewSettings.set_screen_shake(true, cfg)
	# The quiet HUD (2026-11-02): extra gauges show only while they hold a value, unless forced on.
	_check(not ViewSettings.all_gauges, "the quiet HUD is the default")
	ViewSettings.set_all_gauges(true, cfg)
	ViewSettings.all_gauges = false
	ViewSettings.load_settings(cfg)
	_check(ViewSettings.all_gauges, "the show every gauge switch is saved")
	ViewSettings.set_all_gauges(false, cfg)
	DirAccess.remove_absolute(cfg)

	# The Barrier shell grows with a big fighter (Troll 140%) and shrinks with a small one (Goblin 80%).
	sim = _sim(WIZARD)
	view = _view(sim)
	var base: Vector2 = view._shell_radii(sim.fighters[1])
	for pair in [["troll", 1.0], ["goblin", 1.0]]:
		sim.fighters[1].stats = sim.fighters[1].stats.duplicate()
		sim.fighters[1].stats.race = load("res://data/races/%s.tres" % pair[0])
		var r: Vector2 = view._shell_radii(sim.fighters[1])
		if pair[0] == "troll":
			_check(r.x > base.x * 1.2 and r.y > base.y * 1.2, "a Troll's shell is bigger: %s vs %s" % [r, base])
		else:
			_check(r.x < base.x * 0.9 and r.y < base.y * 0.9, "a Goblin's shell is smaller: %s vs %s" % [r, base])
	sim.fighters[1].stats.race = null
	view.free()

	sim = _sim(WIZARD)
	view = _view(sim)
	sim.fighters[1].barrier_milli = 0
	view.on_step([_hit(5, 3)] as Array[Dictionary])
	_check(view._shards.size() == 1 and view._sparks.is_empty(), "a broken Barrier shatters")
	view.clear_popups()
	_check(view._shards.is_empty() and view._barrier_flash.is_empty(), "clearing forgets the effects")
	view.free()

	# The melee timing overlay (Settings > Attack timing): view side only.
	sim = _sim(PLAYER)
	view = _view(sim)
	var tcfg := "user://test_timing.cfg"
	var T := ViewSettings.Timing
	_check(ViewSettings.timing_overlay == T.BOSSES, "the overlay defaults to Bosses on")
	ViewSettings.set_timing_overlay(T.MINE, tcfg)
	_check(view._timing_shown(0) and not view._timing_shown(1), "mine only draws the followed fighter")
	ViewSettings.set_timing_overlay(T.FIGHTERS, tcfg)
	_check(not view._timing_shown(0) and view._timing_shown(1), "the Fighters box draws the opponent")
	ViewSettings.set_timing_kind(T.MINE, true, tcfg)
	_check(view._timing_shown(0) and view._timing_shown(1), "boxes combine")
	var other := sim.fighters[1]
	other.stats.team = 1
	sim.fighters[0].stats.team = 1
	_check(not view._timing_shown(1), "a teammate needs the Allies box")
	ViewSettings.set_timing_kind(T.ALLIES, true, tcfg)
	_check(view._timing_shown(1), "the Allies box draws a teammate")
	sim.fighters[0].stats.team = 0
	other.stats.team = 0
	var boss := UnitData.new()
	boss.category = UnitData.Category.BOSS
	other.stats.unit = boss
	_check(not view._timing_shown(1), "a boss needs the Bosses box")
	ViewSettings.set_timing_kind(T.BOSSES, true, tcfg)
	_check(view._timing_shown(1), "the Bosses box draws a boss")
	other.stats.unit = null
	ViewSettings.set_timing_overlay(0, tcfg)
	_check(not view._timing_shown(0) and not view._timing_shown(1), "off draws none")
	ViewSettings.set_timing_overlay(T.SOLDIERS | T.BOSSES, tcfg)
	ViewSettings.timing_overlay = T.MINE
	ViewSettings.load_settings(tcfg)
	_check(ViewSettings.timing_overlay == (T.SOLDIERS | T.BOSSES), "the boxes are saved")
	# A save from before the new default gains Bosses once; a later Off is kept.
	var old_cfg := ConfigFile.new()
	old_cfg.set_value("view", "timing_kinds", T.MINE)
	old_cfg.save(tcfg)
	ViewSettings.load_settings(tcfg)
	_check(ViewSettings.timing_overlay == (T.MINE | T.BOSSES), "an old save gains Bosses")
	ViewSettings.set_timing_overlay(0, tcfg)
	ViewSettings.load_settings(tcfg)
	_check(ViewSettings.timing_overlay == 0, "a later Off is kept")
	DirAccess.remove_absolute(tcfg)
	ViewSettings.timing_overlay = ViewSettings.Timing.MINE
	view.hud_fighter = 0
	var fighter := sim.fighters[0]
	fighter.status = FighterState.Status.ACTION
	fighter.action = CONFIG.default_weapon.light_attack
	_check(view._timing_move(fighter), "a weapon attack is drawn by the overlay")
	var before := sim.fighters[1].health_milli
	var half: PackedVector2Array = view._cone_points(fighter, 0.5)
	var full: PackedVector2Array = view._cone_points(fighter, 1.0)
	_check(half.size() == full.size(), "a growing cone keeps its shape")
	_check(sim.fighters[1].health_milli == before, "and the overlay never changes the sim")
	view.free()

	# The corner bars fade while a fighter stands behind them.
	sim = _sim(PLAYER)
	var hv = _view(sim)
	hv.plain_hud = true
	sim.fighters[0].pos = Vector2i(0, 0)
	sim.fighters[1].pos = Vector2i(0, 0)
	_check(not hv._hud_covered(), "a fighter in the middle is not behind the bars")
	sim.fighters[1].pos = Vector2i((20 + 100 - 640) * CombatSim.UNITS_PER_PX, int((60.0 - 390.0) / ArenaView.Y_SCALE * CombatSim.UNITS_PER_PX))
	_check(hv._hud_covered(), "a fighter at the top left is behind the bars")
	sim.fighters[0].pos = sim.fighters[1].pos
	sim.fighters[1].pos = Vector2i(0, 0)
	_check(not hv._hud_covered(), "the player behind its own bars does not fade them")
	hv.free()

	# The timing overlay of a projectile move sits where the projectile goes,
	# not on the caster's feet (UNITS_PER_PX / Facing.SCALE was integer 0).
	sim = _sim(PLAYER)
	var caster := sim.fighters[0]
	caster.facing = 0
	caster.action = preload("res://data/bosses/bomb_king/bomb_line.tres")
	var bomb: ProjectileData = caster.action.projectile
	var at := ArenaView.timing_projectile_points(caster)
	var want: Vector2i = caster.pos + Facing.VECTORS[0] * CombatSim.spawn_distance_of(caster.stats, bomb) * CombatSim.UNITS_PER_PX / Facing.SCALE
	_check(bomb.burst_radius > 0 and bomb.speed == 0, "the Bomb Line is a standing bomb")
	_check(at.burst == want and at.burst != caster.pos, "the bomb's ring is where it lands: %s, want %s" % [at.burst, want])
	caster.action = preload("res://data/specials/fireball.tres")
	at = ArenaView.timing_projectile_points(caster)
	_check(not caster.action.has_melee_hitbox(), "the Fireball is a pure projectile move")
	_check((at.tip - caster.pos).length() > (at.start - caster.pos).length() and at.start != caster.pos,
		"the Fireball's lane runs away from the caster: %s to %s" % [at.start, at.tip])
	_check(at.offset != Vector2i.ZERO, "and has a width: %s" % at.offset)
	_check((at.tip - caster.pos).length() > 100 * CombatSim.UNITS_PER_PX, "and reaches past 100 px: %s" % at.tip)

	if _failures.is_empty():
		print("test_combat_feedback: all passed")
		quit(0)
	else:
		for m in _failures:
			print("FAILED: ", m)
		quit(1)


## Fighter 0 (the player) and fighter 1 wearing `stats`.
func _sim(stats: FighterStats) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(stats.duplicate(), Vector2i(50, 0), 4)
	return sim


func _view(sim: CombatSim):
	var view := ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	return view


## Player's hit on fighter 1 as the sim reports it; `barrier` is what the Barrier took.
func _hit(damage: int, barrier: int) -> Dictionary:
	return {"type": "hit", "attacker": 0, "target": 1, "action": &"fists_light", "poise": 0,
		"gauge": false, "damage": damage, "lightning": false, "barrier": barrier}


## A hit the followed fighter (0) takes.
func _taken(damage: int) -> Dictionary:
	return {"type": "hit", "attacker": 1, "target": 0, "action": &"fists_light", "poise": 0,
		"gauge": false, "damage": damage, "lightning": false, "barrier": 0}


func _sounds(sim: CombatSim, event: Dictionary) -> Array:
	sim.tick += 1
	return SoundDirector.new().cues(sim, [event] as Array[Dictionary]).map(func(c): return c.sound)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
