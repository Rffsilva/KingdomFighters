class_name VaultConflicts
extends CanvasLayer
## The page that opens when signing in finds the device and the account
## holding a different character in the same slot (or a different chest): both
## are shown, the newer one picked, and the player confirms or changes each
## pick. Built by VaultSync from a VaultMerge plan; the picks go back to it.

## slot number or "chest" -> "device" or "account"
var _choices := {}
var _done: Callable


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_plan(plan: Dictionary, done: Callable) -> void:
	_done = done
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build(preload("res://art/style/kingdom.tres"))
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	ViewFit.attach(panel)
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Your device and your account differ"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var intro := Label.new()
	intro.text = "This device and your account each hold a different copy of the same character or chest (for example after playing offline, or on another device). Pick the copy to keep for each one: the newer is picked for you, so you can just press Keep. What you leave out of your account stays on this device."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(intro)

	var first: Control = null
	for row in plan.slots:
		match row.kind:
			"conflict":
				var buttons := _conflict_row(box, "Slot %d" % (row.slot + 1), row.slot, row, VaultMerge.describe(row.device),
						VaultMerge.describe(row.account), VaultMerge.when(row.device), VaultMerge.when(row.account))
				first = first if first else buttons
			"device_only":
				box.add_child(_note("Slot %d: %s comes along from this device." % [row.slot + 1, VaultMerge.describe(row.device)]))
	var chest: Dictionary = plan.chest
	if chest.kind == "conflict":
		var buttons := _conflict_row(box, "Chest", "chest", chest, VaultMerge.describe_chest(chest.device),
				VaultMerge.describe_chest(chest.account), VaultMerge.when(chest.device), VaultMerge.when(chest.account))
		first = first if first else buttons
	elif chest.kind == "device_only":
		box.add_child(_note("The chest comes along from this device."))

	var keep := Button.new()
	keep.text = "Keep these choices"
	keep.custom_minimum_size = Vector2(0, 44)
	keep.pressed.connect(func(): _done.call(_choices))
	box.add_child(keep)
	(first if first else keep).grab_focus.call_deferred()


## Two toggle buttons, the device's and the account's, the newer one down.
func _conflict_row(box: Control, label: String, key: Variant, row: Dictionary, device_text: String, account_text: String,
		device_when: String, account_when: String) -> Button:
	var newer: String = row.newer
	_choices[key] = newer
	var heading := Label.new()
	heading.text = label
	heading.add_theme_font_size_override("font_size", 20)
	box.add_child(heading)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	box.add_child(line)
	var group := ButtonGroup.new()
	var device_button := _pick(line, group, "This device", "%s\n%s%s" % [device_text, device_when, " (newer)" if newer == "device" else ""],
			newer == "device", func(): _choices[key] = "device")
	_pick(line, group, "Your account", "%s\n%s%s" % [account_text, account_when, " (newer)" if newer == "account" else ""],
			newer == "account", func(): _choices[key] = "account")
	if key is String and key == "chest":
		var both := VaultMerge.combine_chests(row.device, row.account)
		_pick(line, group, "Both", "Every piece from both, the most gold and jewels.\n%s%s" % [
				VaultMerge.describe_chest(both.chest),
				", %d stay on this device" % both.left_out if both.left_out > 0 else ""],
				false, func(): _choices[key] = VaultMerge.COMBINE)
	return device_button


func _pick(into: Control, group: ButtonGroup, title: String, text: String, pressed: bool, on_pick: Callable) -> Button:
	var b := Button.new()
	var mark := func(on: bool): b.text = ("[x] Keep: " if on else "[ ] ") + title + "\n" + text
	mark.call(pressed)
	b.toggle_mode = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.button_group = group
	b.button_pressed = pressed
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 110)
	b.toggled.connect(func(on: bool):
		mark.call(on)
		if on:
			on_pick.call())
	into.add_child(b)
	return b


func _note(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
