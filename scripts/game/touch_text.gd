extends Node
## On a phone (UiTheme.small_screen), no menu text is drawn smaller than
## UiTheme.touch_min_text(): every Label, RichTextLabel and button that enters
## the tree with a smaller size of its own is raised to it. One lever for every
## menu (art director pass 2026-11-06: body text in the Info, Weapon Master,
## Gatekeeper and Quest log screens was about 7 real pixels on a 844 x 390
## phone). Nothing changes on a desktop.


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is Label or node is RichTextLabel or node is BaseButton:
		# Deferred: menus set a node's size after adding it.
		_raise.call_deferred(node)


func _raise(node: Node) -> void:
	if not is_instance_valid(node) or not UiTheme.small_screen():
		return
	var least := UiTheme.touch_min_text()
	if node is RichTextLabel:
		for key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
			if node.get_theme_font_size(key) < least:
				node.add_theme_font_size_override(key, least)
	elif node.get_theme_font_size("font_size") < least:
		node.add_theme_font_size_override("font_size", least)
