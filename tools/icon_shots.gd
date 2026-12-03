extends SceneTree
## Screenshots of menus that show item icons. Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/icon_shots.gd -- <chest|chest_armor|chest_skills|chest_book|chest_diff|form|sheet|skills|loot|smith_upgrade|kingdom_bank|status|menu|archetype|slots|gate|world_gate|gambler|glossary|dropdown|training|hud|drops|pickers|card> out.png [archetype=barbarian] [stats=30] [level=<upgrade level>, smith_upgrade]
## training: the Training Room's menu on the Character tab (tab=Presets for the presets);
## chest: the courtyard's gear chest on the Equipment tab with a character
## that owns a mix of gear (every tier of its archetype, a few with attributes);
## chest_armor: the same on its Chest slot; chest_skills: the Skills tab with
## every Skill of the archetype's preset learned; chest_book: the Skill book
## tab, every theme halfway to its first Skill (slot=<theme page>); sheet: every weapon and
## armor icon in its frame, as a contact sheet; skills: every Skill's icon
## (add kind=supers for the others; default specials); hud: the
## Training Room's fight view with its Skill bar;
## loot: every jewel, potion, the gold coin and status
## effect in its frame; smith_upgrade: the Celestial
## Blacksmith for a character with gear and jewels in the pouch;
## status: the Training Room's fight view with the player burning; menu: the
## main menu; archetype: the creator's archetype page; slots: the Kingdom
## slots with two characters; gate: the Gatekeeper with a party; glossary: the
## status effects paragraph (part=races: the races and unit types); dropdown: the Training Room's Special choice open;
## drops: potions and coins on the floor; pickers: the Characters screen's
## weapon (page=weapons), armor or Skill pickers; card: a tutorial card
## (lesson=<number, 1 based>); creator: the character creator (step=archetype|face|hair|outfit|name,
## sex=1, hair=3, markings=3, jewelry=7, custom=hair_color:40a0c0, modal=1 (the color picker), facing=1, edit=1 for a character already made).

const GearChest := preload("res://scripts/game/gear_chest.gd")
const SkillStand := preload("res://scripts/game/skill_stand.gd")
const GearMenu := preload("res://scripts/game/gear_menu.gd")
const ACCOUNT := "user://shots_account.json"
const SAVE := "user://shots_roster.json"
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")

var _mode := "chest"
var _out := "shot.png"
var _args := {}
var _chest: Control
var _smith: Control
var _roster: CharacterRoster
var _room: Node
var _screen: Control
var _frames := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	if OS.has_environment("KF_SCALE"):
		get_root().content_scale_factor = float(OS.get_environment("KF_SCALE"))
	_mode = user[0] if user.size() > 0 else "chest"
	_out = user[1] if user.size() > 1 else "shot.png"
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1]
	get_root().size = Vector2i(1280, 720)
	if _mode == "creator":
		var screen: Control = load("res://scripts/game/characters_screen.gd").new()
		var roster := CharacterRoster.new(SAVE)
		if _args.get("edit", "") == "1":
			var hero := CharacterSheet.new()
			hero.name = "Brann"
			hero.start_as(ARCHETYPES.archetypes[int(_args.get("archetype", "0"))])
			roster.slots[0] = hero
		roster.save()
		screen.roster = roster
		get_root().add_child(screen)
		_screen = screen
		return
	if _mode == "menu":
		get_root().add_child(load("res://scenes/main_menu.tscn").instantiate())
		return
	if _mode == "glossary":
		var bg := ColorRect.new()
		bg.color = Color("120f16")
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		get_root().add_child(bg)
		var text := RichTextLabel.new()
		text.bbcode_enabled = true
		text.set_anchors_preset(Control.PRESET_FULL_RECT)
		text.offset_left = 80
		text.offset_right = -80
		text.offset_top = 40
		var glossary := load("res://scripts/game/glossary.gd")
		text.text = glossary._races(Color("d9b04c")) if _args.get("part", "") == "races" \
			else glossary._poise(load("res://data/sim_config.tres"), Color("d9b04c"))
		get_root().add_child(text)
		return
	if _mode == "card":
		var tutorial: Node2D = load("res://scenes/tutorial.tscn").instantiate()
		get_root().add_child(tutorial)
		_room = tutorial
		return
	if _mode == "pickers":
		var screen: Control = load("res://scripts/game/characters_screen.gd").new()
		var roster := CharacterRoster.new(SAVE)
		var hero := CharacterSheet.new()
		hero.name = "Brann"
		hero.start_as(ARCHETYPES.archetypes[0])
		roster.slots[0] = hero
		screen.roster = roster
		get_root().add_child(screen)
		_screen = screen
		return
	if _mode.begins_with("online_"):
		var online := KingdomsScreen.new("")
		get_root().add_child(online)
		_screen = online
		return
	if _mode == "world_gate":
		# The Open World gate's land picker (level=<character level>, default 17).
		var picker := WorldGate.new()
		get_root().add_child(picker)
		var walker := CharacterSheet.new()
		walker.name = "Brann"
		walker.start_as(ARCHETYPES.archetypes[0])
		walker.level = int(_args.get("level", "17"))
		var lands := WorldRun.zones_by_level()
		for id in lands[0].boss_camps:
			walker.note_quest(WorldRun.boss_flag(id))
		walker.note_quest(WorldRun.boss_flag(lands[0].arena.god.id))
		walker.note_quest(WorldRun.boss_flag(lands[1].boss_camps[0]))
		picker.open(walker)
		return
	if _mode == "gambler":
		# The Gambler's page after one gamble (level=<character level>, default 17; gold=<the account's gold>).
		var dice := Gambler.new()
		dice.account_path = "user://shots_gambler_account.json"
		var rich := AccountChest.new()
		rich.gold = int(_args.get("gold", "9000"))
		AccountStore.save(rich, dice.account_path)
		get_root().add_child(dice)
		var player := CharacterSheet.new()
		player.name = "Brann"
		player.start_as(ARCHETYPES.archetypes[0])
		player.level = int(_args.get("level", "17"))
		dice.open(player)
		if rich.gold >= dice.price():
			dice.gamble(ChestRoller.Gamble.HELM, 11)
		return
	if _mode == "gate":
		var gate: Control = load("res://scripts/game/dungeon_gate.gd").new()
		var hero := CharacterSheet.new()
		hero.name = "Brann"
		hero.start_as(ARCHETYPES.archetypes[0])
		if _args.has("floors"):
			# floors=<n>: the Crypt's first n floors cleared, so the Gatekeeper preselects the next (3: the boss room).
			hero.dungeon_floors["crypt"] = int(_args.floors)
		gate.sheet = hero
		get_root().add_child(gate)
		_screen = gate
		return
	if _mode == "archetype" or _mode == "slots":
		var screen: Control = load("res://scripts/game/characters_screen.gd").new()
		var roster := CharacterRoster.new(SAVE)
		for k in 2:
			var hero := CharacterSheet.new()
			hero.name = ["Brann", "Isolde"][k]
			hero.start_as(ARCHETYPES.archetypes[[0, 8][k]])
			roster.slots[k] = hero
		screen.roster = roster
		get_root().add_child(screen)
		_screen = screen
		return
	if _mode == "sheet" or _mode == "skills" or _mode == "loot":
		_sheet()
		return
	if _mode == "training" or _mode == "hud" or _mode == "status" or _mode == "dropdown" or _mode == "drops" or _mode == "form":
		_room = load("res://scenes/training_room.tscn").instantiate()
		get_root().add_child(_room)
		return
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Brann"
	var id := StringName(_args.get("archetype", "barbarian"))
	for a in ARCHETYPES.archetypes:
		if a.id == id:
			c.start_as(a)
	var preset: FighterStats = load(_preset_path(id))
	for a in [preset.specials]:
		for skill in a:
			if skill and skill not in c.learned(CharacterSheet.Kind.SPECIAL):
				c.learned(CharacterSheet.Kind.SPECIAL).append(skill)
	for a in [preset.supers]:
		for skill in a:
			if skill and skill not in c.learned(CharacterSheet.Kind.SUPER):
				c.learned(CharacterSheet.Kind.SUPER).append(skill)
	c.pick_skills_from(preset)
	c.skills_chosen = true
	var entry := GEAR_POOL.entry_of(id)
	var n := 0
	for item in entry.weapons + entry.armor:
		var copy: Resource = item
		if n % 5 == 2:
			copy = GearInstance.make(item, 2 if n % 2 == 0 else 1, [], 3 + n % 9)
		c.owned.append(copy)
		n += 1
	var level := int(_args.get("stats", "30"))
	for k in c.stats.size():
		c.stats[k] = level
	if _mode == "chest_book":
		# Each ladder's free Skill learned and `done=` more of its steps (1 by
		# default), then halfway through the next one, for the progress bars.
		c.level = int(_args.get("char_level", "1"))
		SkillQuests.learn_earned(c)
		for _done in int(_args.get("done", "1")):
			for t in SkillQuests.visible_themes(c):
				var step := SkillQuests.next_step(c, t)
				if not step.is_empty() and step.has("counter"):
					SkillQuests.add(c, str(step.counter), int(step.count))
			SkillQuests.learn_earned(c)
		for t in SkillQuests.visible_themes(c):
			var step := SkillQuests.next_step(c, t)
			if not step.is_empty() and step.has("counter"):
				SkillQuests.add(c, str(step.counter), int(step.count) / 2)
	roster.slots[0] = c
	roster.save()
	_roster = roster
	if _mode.begins_with("smith") or _mode == "kingdom_bank":
		DirAccess.remove_absolute(ACCOUNT)
		_smith = (load("res://scripts/game/celestial_blacksmith.gd") if _mode == "smith_upgrade" else
			load("res://scripts/game/kingdom_bank.gd") if _mode == "kingdom_bank" else GearMenu).new()
		_smith.account_path = ACCOUNT
		get_root().add_child(_smith)
		return
	# The Skills pages live on the Skill book stand (2026-12-03), the rest on the Armory.
	_chest = SkillStand.new() if _mode in ["chest_skills", "chest_book"] else GearChest.new()
	get_root().add_child(_chest)


func _sheet() -> void:
	var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
	var grid := GridContainer.new()
	grid.columns = 16
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var bg := ColorRect.new()
	bg.color = Color("120f16")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(bg)
	get_root().add_child(grid)
	if _mode == "loot":
		grid.columns = 8
		for k in ChestLoot.Jewel.size():
			grid.add_child(ItemTile.of_jewel(k, 3, "", 64))
		for kind in [PickupState.Kind.HEALTH_POTION, PickupState.Kind.RECALL_POTION]:
			var t := ItemTile.new(64)
			t.icon_view.set_texture(ItemIcons.potion_texture(kind))
			grid.add_child(t)
		var coin := ItemTile.new(64)
		coin.icon_view.set_texture(ItemIcons.gold_texture())
		grid.add_child(coin)
		for status in DirAccess.get_files_at("res://data/statuses"):
			var t := ItemTile.new(64)
			t.icon_view.set_status(StringName(status.get_basename()))
			grid.add_child(t)
		return
	if _mode == "skills":
		var list: Array = {"supers": catalog.supers}.get(_args.get("kind", ""), catalog.specials)
		grid.columns = 18
		for a in list:
			grid.add_child(ItemTile.of_skill(a, "", 64))
		return
	for item in catalog.weapons + catalog.armor:
		var tile := ItemTile.of(item, 0, "", 64)
		grid.add_child(tile)


## The Online account pages with made-up answers, for screenshots.
func _online_page() -> void:
	var online: KingdomsScreen = _screen
	online.account = {"id": 1, "name": "Brann", "owner": true, "mail": true, "confirmed": false}
	var members := [{"id": 1, "name": "Brann", "role": "admin", "owner": true, "online": true},
		{"id": 2, "name": "Isolde", "role": "admin", "owner": false, "online": true},
		{"id": 3, "name": "Tomas the Long-Named", "role": "player", "owner": false, "online": false}]
	match _mode:
		"online_sign_in":
			online._sign_in_page()
		"online_register":
			online._access = "x"
			online._show_register()
		"online_forgot":
			online._show_forgot()
		"online_password":
			online._show_password()
		"online_list":
			online.notice = "Your password is changed."
			online._list_page([{"name": "Friends of the Keep", "owner": true, "role": "admin", "members": 4},
				{"name": "Goblin Hunters", "owner": false, "role": "player", "members": 12}])
		"online_kingdom":
			online.kingdom = {"code": "ABC", "name": "Friends of the Keep", "owner": true, "role": "admin"}
			online._members = members
			online._invite_code = "ABCD1234EFGH"
			online._kingdom_page()
		"online_access":
			online._access_page([{"token": "abcdef123456"}, {"token": "fedcba654321"}],
				[{"id": 1, "name": "Brann", "email": "brann@example.com", "owner": true, "disabled": false},
				{"id": 2, "name": "Isolde", "email": "isolde.longer-address@example.com", "owner": false, "disabled": false},
				{"id": 3, "name": "Tomas", "email": "tomas@example.com", "owner": false, "disabled": true}])


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 4 and _screen and _mode.begins_with("online_"):
		_screen.size = get_root().get_visible_rect().size
		_online_page()
		return false
	if _frames == 4 and _screen and _mode == "gate":
		var party: Array[Dictionary] = [{"name": "Brann", "level": 8, "archetype": &"barbarian"},
			{"name": "Isolde", "level": 6, "archetype": &"wizard"}, {"name": "Tomas", "level": 7, "archetype": &"ranger"}]
		_screen.open(party)
		return false
	if _frames == 4 and _screen and _mode == "creator":
		# Not in a scene here, so fill the window by hand.
		_screen.size = get_root().get_visible_rect().size
		_screen._show_creator(0)
		return false
	if _frames == 6 and _screen and _mode == "creator":
		var creator: CharacterCreator = _screen._creator
		if _args.has("archetype") and _args.get("edit", "") != "1":
			creator.choose_archetype(ARCHETYPES.archetypes[int(_args["archetype"])])
		for part in ["sex", "face", "hair", "skin", "eye_color", "markings", "hair_color", "facial_hair", "armor_dye", "clothes_color", "marking_color", "jewelry", "jewelry_color"]:
			if _args.has(part):
				creator.pick(part, int(_args[part]))
		if _args.has("custom"):
			# custom=<color part>:<hex>, like hair_color:40a0c0
			var pair: PackedStringArray = _args["custom"].split(":")
			creator.look.set_custom(pair[0], Color("#" + pair[1]), creator.RIG.skin_tones.size())
		if _args.has("facing"):
			creator.facing = int(_args["facing"])
		if _args.get("modal", "") == "1":
			ColorPrompt.ask(creator, "Custom color", Color("#40a0c0"), func(_c, _ok): pass)
		creator.go_to({"archetype": 0, "face": 1, "hair": 2, "outfit": 3, "name": 4}[_args.get("step", "face")])
		creator._zoom_to(1.0 if creator.step in [1, 2] else 0.0, false)
		creator._redraw_preview()
		return false
	if _frames == 4 and _screen and _mode == "archetype":
		_screen._new_name = "Rex"
		_screen._show_archetype(2)
		return false
	if _frames == 3 and _smith:
		_smith.open(_roster, 0)
		var acc: AccountChest = _smith.account
		acc.gold = int(_args.get("gold", "1840"))
		acc.jewels = [14, 3, 1]
		for piece in GEAR_POOL.entry_of(&"barbarian").weapons.slice(0, 6) + GEAR_POOL.entry_of(&"barbarian").armor.slice(0, 5):
			var lo := LootItem.new(piece, 1 + acc.pieces.size() % 2, &"barbarian")
			lo.gear_level = acc.pieces.size() % 4 * 3
			acc.pieces.append(lo)
		if _mode == "kingdom_bank":
			# A well-stocked dump box: the Armory's pieces and a pile of the pool's gear.
			var pool: Array = GEAR_POOL.entry_of(&"barbarian").weapons + GEAR_POOL.entry_of(&"barbarian").armor
			for k in 41:
				var lo := LootItem.new(pool[k % pool.size()], k % 3, &"barbarian")
				lo.gear_level = k % 5 * 2
				acc.kingdom.append(lo)
		if _mode == "kingdom_bank" and int(_args.get("tab", "0")) == 1:
			# The Treasury page: Renown toward level 6, a reward waiting, gold given by three members.
			var kc: KingdomConfig = load("res://data/kingdom/kingdom_config.tres")
			acc.realm.renown = kc.renown_per_level * 15 + 20000
			acc.realm.claimed[KingdomDues.LOCAL_MEMBER] = 3
			for line in [["Ivo", 1000], ["Brann", 100], ["Mira", 10000], ["Ivo", 100], ["Brann", 1000]]:
				acc.realm.give(line[0], line[1], 1762800000 + acc.realm.ledger.size() * 3600, kc)
			acc.realm.earn("tribute", 250, 1762830000, kc)
		var tab: int = {"smith_upgrade": 0,
			"kingdom_bank": int(_args.get("tab", "0"))}[_mode]
		_smith.show_tab(tab)
		if tab == GearMenu.Tab.GEAR:
			_smith._select(_smith.pieces()[0])
		if _mode == "smith_upgrade":
			var picked = _smith.all_pieces()[int(_args.get("piece", "1"))]
			if _args.has("level"):
				picked.gear_level = int(_args["level"])
			_smith._select(picked)
	if _frames == 4 and _screen and _mode == "pickers":
		_screen._draft = _screen.roster.slots[0]
		match _args.get("page", "weapons"):
			"armor":
				_screen._show_armor()
			"skills":
				_screen._auto_skills = true
				_screen._show_skills()
			_:
				_screen._show_weapons()
	if _frames == 4 and _room and _mode == "card":
		_room.start_lesson(int(_args.get("lesson", "18")) - 1)
		var step := int(_args.get("step", "1")) - 1
		if step > 0:
			_room.start_step(step)
	if _frames == 6 and _room and _mode == "drops":
		_room.dummy_drops = _room.DropMode.values()[1]
		_room.reset()
	if _frames == 8 and _room and _mode == "drops":
		var sim: CombatSim = _room.sim
		var origin := Vector2i(-60, 40)
		for k in 7:
			var kind: PickupState.Kind = [PickupState.Kind.GOLD, PickupState.Kind.HEALTH_POTION, PickupState.Kind.RECALL_POTION][k % 3]
			sim._add_pickup(kind, origin * CombatSim.UNITS_PER_PX, 5, 150, 1, 0)
	if _frames == 8 and _room and _mode == "form":
		# A transformation's look (BuffData.form_moves): form=<id>, default jotun_wrath.
		var p: FighterState = _room.sim.fighters[0]
		p.buff = load("res://data/supers/forms/%s_buff.tres" % _args.get("form", "jotun_wrath"))
		p.buff_ticks = 600
	if _frames == 8 and _room and _mode == "status":
		var p: FighterState = _room.sim.fighters[0]
		p.status_effect = load("res://data/statuses/burning.tres")
		p.status_ticks = 150
		_room.sim.gold = 245
	if _frames == 8 and _room and _mode == "dropdown":
		_room.menu.open()
		var tab: String = _args.get("tab", "Character")
		_room.menu._tabs.current_tab = _room.menu._tabs.get_tab_idx_from_control(_room.menu._tabs.get_node(tab))
	if _frames == 14 and _room and _mode == "dropdown":
		for n in _room.menu.find_children("*", "OptionButton", true, false):
			var ob: OptionButton = n
			if ob.item_count > 100:
				ob.show_popup()
				break
	if _frames == 5 and _room and _mode == "training":
		_room.menu.open()
		var tab: String = _args.get("tab", "Character")
		_room.menu._tabs.current_tab = _room.menu._tabs.get_tab_idx_from_control(_room.menu._tabs.get_node(tab))
	if _frames == 3 and _chest:
		_chest.open(_roster, 0)
		if _mode == "chest_skills":
			_chest.show_tab(SkillStand.Tab.EQUIPPED, int(_args.get("slot", "1")))
		if _mode == "chest_book":
			# slot=-1 is the last page (the Ascension), -2 the one before.
			var page := int(_args.get("slot", "0"))
			if page < 0:
				page = SkillQuests.visible_themes(_chest.sheet).size() + page
			_chest.show_tab(SkillStand.Tab.QUESTS, page)
		if _mode == "chest_armor":
			_chest.show_tab(GearChest.Tab.EQUIPMENT, GearChest.HANDS + ArmorData.Slot.CHEST)
		if _mode == "chest_diff":
			# The Character panel's before / after for the first other weapon that can be worn.
			for item in GearChest.choices(0, _chest.sheet, _chest._armory_copies()):
				if item != null and item != _chest.sheet.weapons[0] and _chest.meets(item):
					_chest._show_stats(0, item)
					break
	if _frames == (60 if _mode == "hud" or _mode == "status" or _mode == "form" else 36 if _mode == "dropdown" else 30):
		get_root().get_texture().get_image().save_png(_out)
		_report_offscreen()
		quit(0)
	return false


## Buttons outside a scroll area that reach past the 1280 x 720 view can't be
## pressed on a phone (a Close button there cannot close the menu). Printed as
## OFFSCREEN lines; run with --resolution 844x390 for the phone's boosted sizes.
func _report_offscreen() -> void:
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720)).grow(1.0)
	for c in get_root().find_children("*", "BaseButton", true, false):
		if not c.is_visible_in_tree() or c.size.x <= 0:
			continue
		var scrolled := false
		var p: Node = c.get_parent()
		while p:
			if p is ScrollContainer:
				scrolled = true
			p = p.get_parent()
		var r: Rect2 = c.get_global_rect()
		if not scrolled and not view.encloses(r):
			print("OFFSCREEN %s '%s' at %d,%d %dx%d" % [c.get_class(), str(c.get("text")), r.position.x, r.position.y, r.size.x, r.size.y])


## The first preset of an archetype (data/presets/<archetype>_<weapon>.tres).
func _preset_path(archetype) -> String:
	for f in DirAccess.get_files_at("res://data/presets"):
		if f.begins_with(str(archetype) + "_") and f.ends_with(".tres"):
			return "res://data/presets/" + f
	return ""
