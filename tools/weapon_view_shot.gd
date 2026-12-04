extends SceneTree
## Contact sheet of the weapon step's view (docs/content/weapon-step-spec.md, bundle B): two PNGs, the weapon cards
## (a Staff, a Flail, a compare) and the Armory with a weapon that is too heavy.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/weapon_view_shot.gd -- out=/tmp/weapon_view
## writes <out>_cards.png and <out>_armory.png.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")

var _out := "/tmp/weapon_view"
var _frames := 0
var _menu: Control


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	var back := ColorRect.new()
	back.color = STYLE.void_color
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var row := HBoxContainer.new()
	row.theme = UiTheme.build(STYLE)
	row.position = Vector2(20, 20)
	row.add_theme_constant_override("separation", 16)
	root.add_child(row)
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var stats := FighterStats.new()
	for k in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		stats.set(k, 40)
	var staff := _weapon(&"wizard", 2, "staff")
	var staff1 := _weapon(&"wizard", 1, "staff")
	var staff3 := _weapon(&"wizard", 3, "staff")
	var flail := _weapon(&"crusader", 2, "flail")
	stats.weapon = staff1
	var after := stats.duplicate()
	after.weapon = staff3
	for spec in [[staff, null], [flail, null], [staff3, staff1]]:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(390, 0)
		var card := CompareCard.new()
		panel.add_child(card)
		row.add_child(panel)
		if spec[1] == null:
			card.show_plain(spec[0], stats, "", false, rules)
		else:
			card.show_gear(spec[0], spec[1], stats, after, "Too heavy: 31 of 28", true, rules)
	physics_frame.connect(_tick)


func _weapon(archetype: StringName, tier: int, name_part: String) -> WeaponData:
	for w in POOL.entry_of(archetype).weapons:
		if w.tier == tier and name_part in w.display_name.to_lower():
			return w
	for w in POOL.entry_of(archetype).weapons:
		if w.tier == tier:
			return w
	return null


func _tick() -> void:
	_frames += 1
	if _frames == 10:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(_out + "_cards.png")
		for c in root.get_children():
			c.queue_free()
	if _frames == 12:
		_open_armory()
	if _frames == 30:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(_out + "_armory.png")
		quit(0)


func _open_armory() -> void:
	var roster := CharacterRoster.new("user://weapon_view_roster.json")
	var c := CharacterSheet.new()
	c.name = "Brann"
	c.start_as(BARBARIAN)
	for i in 4:
		c.stats[i] = 100
	roster.slots[0] = c
	_menu = preload("res://scripts/game/gear_chest.gd").new()
	_menu.account_path = "user://weapon_view_account.json"
	root.add_child(_menu)
	_menu.open(roster, 0)
	var rules: StatRules = (CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()).duplicate()
	rules.base_carry_capacity += GearBest.carried(c) - rules.carry_capacity(c.fighter_stats())
	_menu.rules = rules
	var heavy := _weapon(&"barbarian", 4, "")
	_menu.account.pieces.clear()
	_menu.account.pieces.append(LootItem.new(heavy, 0, &"barbarian"))
	_menu.wearable_only = false
	_menu.picked = 0
	_menu._refresh(true)
	var item = null
	for it in _menu.get_script().choices(0, c, _menu._armory_copies()):
		if it != null and it.display_name == heavy.display_name:
			item = it
	if item != null:
		_menu._show_choice(0, item, true, false)
