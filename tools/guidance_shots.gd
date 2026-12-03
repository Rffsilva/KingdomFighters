extends SceneTree
## Screenshots of the guidance elements (docs/design/guidance.md): the guide arrow
## and "Next:" line, a tip plate, the button legend, the "?" popup, the run's
## lesson line, and the lessons of the Duel Pit and Versus.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/guidance_shots.gd -- <mode> out=<file.png> [tip=<id>]
## Modes: courtyard (arrow, Next line, quest note; `at=x,y` stands the character
## there), arena (tip plate and legend; `tip` is a Tips id), help (the "?" popup,
## `topic=<id>`), loot (the loot summary with a lesson), versus_end (Versus'
## end-of-match menu with the lesson), conflicts (the vault conflict page).
## For a phone run the window at 844x390 (`--resolution 844x390`, screen 844x390x24).

const Courtyard := preload("res://scripts/game/courtyard.gd")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const SAVE := "user://guidance_shots_roster.json"

var args := {}


func _initialize() -> void:
	var mode := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 1 and mode == "":
			mode = a
		else:
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	args["mode"] = mode
	_run.call_deferred()


func _run() -> void:
	ViewSettings.set_hints(true, "user://guidance_shots_view.cfg")
	var frames := 12
	match str(args.mode):
		"courtyard":
			var roster := CharacterRoster.new(SAVE)
			var c := CharacterSheet.new()
			c.name = "Ivo"
			c.start_as(Screen.ARCHETYPES.find(&"barbarian"))
			roster.slots[0] = c
			roster.save()
			Screen.courtyard_slot = 0
			KingdomTour.mark_offered()
			AutoSettings.mark_asked()
			Courtyard.roster_path = SAVE
			var yard = load("res://scenes/courtyard.tscn").instantiate()
			root.add_child(yard)
			for k in 8:
				await process_frame
			if args.has("at"):
				var xy := str(args.at).split(",")
				yard.sim.fighters[0].pos = Vector2i(int(xy[0]), int(xy[1])) * CombatSim.UNITS_PER_PX
				yard.view.center_on(yard.sim.fighters[0].pos)
			if args.has("say"):
				yard._say(Tips.TEXTS[StringName(args.say)])
			frames = 40
		"arena":
			var view := ArenaView.new()
			view.bindings = InputBindings.new()
			view.tips.enabled = true
			view.tips.legend = args.has("legend")
			var sim := CombatSim.new(CONFIG, 1)
			var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
			sim.add_fighter(catalog.presets[0], Vector2i(-200, 0), 1)
			sim.add_fighter(catalog.presets[1], Vector2i(200, 0), -1)
			view.sim = sim
			root.add_child(view)
			if args.has("tip"):
				view.tips.show(Tips.TEXTS[StringName(args.tip)])
			frames = 20
		"help":
			var holder := Control.new()
			holder.set_anchors_preset(Control.PRESET_FULL_RECT)
			root.add_child(holder)
			var back := Button.new()
			holder.add_child(back)
			HelpPopup.show_topic(back, StringName(args.get("topic", "attributes")))
		"loot":
			var summary: Node = preload("res://scripts/game/chest_reveal.gd").new()
			root.add_child(summary)
			var loot := ChestLoot.new()
			loot.jewels = [2, 1, 0]
			loot.gold = 120
			summary.show_loot(loot, {"stored": [], "sold": [], "gold": 120}, 100, 0, "",
					"You took 12 hits and never blocked. Hold Defend as a hit lands: a block costs less than the damage, and a Perfect parry stuns the attacker.")
		"versus_end":
			var versus = load("res://scenes/versus.tscn").instantiate()
			root.add_child(versus)
			await process_frame
			versus._start_fight()
			versus.view.coach.ticks = RunCoach.MIN_TICKS
			versus.view.coach.hits_taken = 12
			versus.view.coach.hits_while_acting = 3
			versus.wins = [2, 0] as Array[int]
			versus.setup.controllers = [0] as Array[int]
			versus.setup.side_of = {0: 0}
			versus.view.banner = "P1 wins  2 - 0"
			versus._open_menu()
		"conflicts":
			var sword := {"path": "res://data/weapons/hammer/war_hammer.tres", "rarity": 0, "archetype": "barbarian", "attributes": [], "level": 0}
			var chest_a := AccountChest.new()
			chest_a.gold = 120
			var chest_b := AccountChest.new()
			chest_b.gold = 300
			var dev := AccountStore.to_dict(chest_a)
			dev.pieces = [sword]
			dev["saved_at"] = 200
			var acc := AccountStore.to_dict(chest_b)
			acc["saved_at"] = 100
			var plan := VaultMerge.plan({"slots": []}, {"slots": []}, dev, acc)
			var page := VaultConflicts.new()
			root.add_child(page)
			page.show_plan(plan, func(_c): pass)
		_:
			push_error("unknown mode %s" % args.mode)
			quit(1)
			return
	for k in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args.get("out", "user://guidance_shot.png"))
	quit()
