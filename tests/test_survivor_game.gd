extends SceneTree
## Headless tests for the online Survivors party game (SurvivorGame): two seats
## play the same game twice and agree, a saved state loads back (rollback) and
## replays to the same end, the game packs to text and a fresh game reads it, a
## run level deals a hand that a card pick in the input spends, and a party
## brings a bigger horde. Run with:
##   godot --headless --path . --script res://tests/test_survivor_game.gd

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _game(seed_value := 5, seats := 2) -> SurvivorGame:
	var sheets: Array = []
	var kinds := [&"barbarian", &"wizard", &"ranger", &"cleric"]
	for k in seats:
		sheets.append(SurvivorCards.sample_character(kinds[k], 10))
	return SurvivorGame.new(sheets, seed_value)


func _inputs(tick: int, seats := 4) -> Array[SimInput]:
	var out: Array[SimInput] = []
	for k in seats:
		var i := SimInput.new()
		i.move_dir = (tick / 40 + k) % 8
		out.append(i)
	return out


## Inputs that press things and pick cards; `wrong` is a bad guess of them.
func _picking_inputs(tick: int, wrong: bool) -> Array[SimInput]:
	var out: Array[SimInput] = []
	for k in 4:
		var i := SimInput.new()
		var h: int = (tick * 2654435761 + k * 40503 + 17) & 0x7fffffff
		i.move_dir = ((tick / 20) * 7 + k * 3) % 9 - 1
		if wrong:
			i.move_dir = (i.move_dir + 3) % 8
		i.normal = h % 11 == 0
		i.special_1 = h % 47 == 3
		i.pick = (h / 7) % 3 + 1 if h % 13 == 5 else 0
		out.append(i)
	return out


func _play(g: SurvivorGame, from: int, to: int) -> void:
	for t in range(from, to):
		g.step(_inputs(t))


func _run() -> void:
	var a := _game()
	var b := _game()
	_play(a, 0, 600)
	_play(b, 0, 600)
	_check(a.checksum() == b.checksum(), "two games of the same setup agree")
	_check(a.sim.fighters.size() > 8, "the horde came (%d fighters)" % a.sim.fighters.size())

	# A bigger party brings a bigger horde than one player.
	var solo := _game(5, 1)
	_play(solo, 0, 600)
	_check(a.sim.fighters.size() >= solo.sim.fighters.size(), "two players meet at least as many monsters as one")

	# Rollback: a saved state loads back and replays to the same end.
	var saved := a.save()
	var tick_saved := a.sim.tick
	_play(a, 600, 900)
	var end_sum := a.checksum()
	a.load(saved)
	_check(a.sim.tick == tick_saved, "load goes back to the saved tick")
	_play(a, 600, 900)
	_check(a.checksum() == end_sum, "replaying after a load reaches the same state")

	# A late joiner gets the game as text.
	var text := b.pack(b.save())
	var late := _game(5, 1)
	_check(late.unpack(text), "a fresh game reads the packed text")
	_check(late.sim.fighters.size() == b.sim.fighters.size(), "the horde is made again from the recipes")
	_check(late.checksum() == b.checksum(), "the joiner's game equals the party's")
	_play(late, 600, 700)
	_play(b, 600, 700)
	_check(late.checksum() == b.checksum(), "and they stay equal")

	# A run level deals a hand; a pick in the input spends it.
	var c := _game(7, 2)
	_play(c, 0, 5)
	c.run.waiting[0] = 1
	_play(c, 5, 6)
	_check(c.hands[0].size() == 3, "a run level deals a hand of 3")
	var before_pick := c.save()
	var pick := _inputs(6)
	pick[0].pick = 2
	c.step(pick)
	var after_pick := c.checksum()
	c.load(before_pick)
	_check(c.hands[0].size() == 3 and c.run.waiting[0] == 1, "going back to before the pick gives the hand back")
	c.step(pick)
	_check(c.checksum() == after_pick, "picking the same card again lands in the same state")
	var packed := c.pack(c.save())
	var joined := _game(7, 1)
	_check(joined.unpack(packed) and joined.checksum() == c.checksum(), "a game after a pick packs and unpacks alike")
	_check(c.hands[0].is_empty() and c.run.waiting[0] == 0, "a pick spends the hand and the level")
	_check(c.hands[1].is_empty(), "the other seat is not asked")

	# Rollbacks in the middle of play (wrong guesses played, then the right
	# frames) leave the game exactly where straight play does, cards picked and all.
	var straight := _game(11, 2)
	var rolled := _game(11, 2)
	var mismatch := -1
	for t in 1500:
		straight.step(_picking_inputs(t, false))
		if t % 50 == 10:
			var snap := rolled.save()
			for w in 4:
				rolled.step(_picking_inputs(t + w, true))
			rolled.load(snap)
		rolled.step(_picking_inputs(t, false))
		if mismatch < 0 and straight.checksum() != rolled.checksum():
			mismatch = t
	_check(mismatch < 0, "rollbacks keep the game in step (first difference at tick %d)" % mismatch)
	_check(straight.run.run_level >= 2, "and cards were picked on the way (run level %d)" % straight.run.run_level)

	# A seat can be left and taken again at a given tick.
	var d := _game(9, 1)
	d.sit_at(30, 1, SurvivorCards.sample_character(&"ranger", 8))
	_play(d, 0, 40)
	_check(d.is_seated(1) and d.cards[1] != null, "a joiner sits down at its tick")
	d.get_up_at(50, 1)
	_play(d, 40, 60)
	_check(not d.is_seated(1), "and gets up at theirs")

	_test_pause()
	_test_nav()

	if _failures.is_empty():
		print("test_survivor_game: all passed")
	else:
		for f in _failures:
			print("FAIL: %s" % f)
	quit(1 if not _failures.is_empty() else 0)


## The fight waits for every hand; a hand left alone picks its first card after
## PICK_TICKS; the frame count (not the tick) carries on.
func _test_pause() -> void:
	var g := _game(7, 2)
	_play(g, 0, 5)
	g.run.waiting[0] = 1
	_play(g, 5, 6)
	_check(g.waiting_for_cards(), "a hand pauses the fight")
	var tick := g.sim.tick
	var run_tick := g.run.tick
	_play(g, 6, 106)
	_check(g.sim.tick == tick and g.run.tick == run_tick, "the sim and the run stand still while the cards are up")
	_check(g.frame >= 106, "the frame count carries on")
	g.run.waiting[1] = 1
	_play(g, 106, 107)
	_check(g.hands[1].size() == 3, "a level earned meanwhile deals its hand at once, both choose together")
	# Seat 0 picks; the fight goes on, and seat 1 is dealt its own hand.
	var pick := _inputs(107)
	pick[0].pick = 1
	g.step(pick)
	_check(g.hands[0].is_empty(), "the pick spends the hand")
	_play(g, 108, 110)
	_check(g.hands[1].size() == 3 and g.waiting_for_cards(), "the other player's hand still pauses the fight")
	# Nobody answers: the first card is picked after PICK_TICKS.
	_play(g, 110, 110 + SurvivorGame.PICK_TICKS + 2)
	_check(g.hands[1].is_empty() and g.run.waiting[1] == 0, "a hand left alone picks by itself after 15 seconds")
	_check(not g.waiting_for_cards(), "and the fight goes on")
	_play(g, 1100, 1110)
	_check(g.sim.tick > tick, "the sim runs again")
	# Rollback and joining through the pause.
	var h := _game(7, 2)
	_play(h, 0, 5)
	h.run.waiting[0] = 1
	_play(h, 5, 50)
	var snap := h.save()
	_play(h, 50, 80)
	var end_sum := h.checksum()
	h.load(snap)
	_play(h, 50, 80)
	_check(h.checksum() == end_sum and h.pick_left[0] == snap.pick_left[0] - 30, "a rollback inside the pause lands alike")
	var late := _game(7, 1)
	_check(late.unpack(h.pack(h.save())) and late.frame == h.frame and late.pick_left[0] == h.pick_left[0],
			"a joiner reads the frame and the timers")
	# A seat arrives on the frame even while the cards stand.
	var j := _game(9, 1)
	j.sit_at(30, 1, SurvivorCards.sample_character(&"ranger", 8))
	j.run.waiting[0] = 1
	_play(j, 0, 5)
	_play(j, 5, 40)
	_check(j.is_seated(1), "a joiner sits down on its frame while paused")


func _state(left := false, right := false, interact := false) -> Dictionary:
	var out := {}
	for name in ["move_left", "move_right", "interact", "move_up", "move_down"]:
		out[name] = {"held": false, "pressed": false}
	out.move_left.pressed = left
	out.move_right.pressed = right
	out.interact.pressed = interact
	return out


func _test_nav() -> void:
	var b := InputBindings.new()
	var nav := CardNav.new()
	for t in CardNav.LOCKOUT_TICKS:
		_check(not nav.update(b, _state(false, false, true), 3), "no pick in the lockout")
	nav.update(b, _state(false, true), 3)
	_check(nav.index == 1, "right moves the highlight")
	nav.update(b, _state(false, true), 3)
	nav.update(b, _state(false, true), 3)
	_check(nav.index == 0, "right wraps around")
	nav.update(b, _state(true), 3)
	_check(nav.index == 2, "left wraps the other way")
	_check(nav.update(b, _state(false, false, true), 3), "Interact picks")
	_check(nav.index == 2, "the highlighted card is the pick")
	nav.reset()
	_check(nav.index == 0 and not nav.update(b, _state(false, false, true), 3), "a new hand starts at the first card, locked")
