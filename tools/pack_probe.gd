extends Node2D
## Web probe of the content packs (docs/tech.md, "Content packs"): what a dungeon entry does, without the menus.
## Open the built game with `?dev=1&kf_scene=res://tools/pack_probe.tscn&probe=crypt` (a dungeon theme id). It asks for
## the dungeon's packs behind the loading bar, then draws the first boss, plays the area track and writes what
## happened to `window.__probe` (a list of lines) for a Playwright run to read.

const RIG: SpriteRig = preload("res://art/human/rig.tres")

var _lines: Array[String] = []
var _painter: CharacterPainter
var _boss_tex: Texture2D
var _theme: DungeonTheme


func _say(text: String) -> void:
	_lines.append("%d ms %s" % [Time.get_ticks_msec(), text])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__probe = %s" % JSON.stringify(_lines), true)


func _ready() -> void:
	var id := "crypt"
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('probe') || 'crypt')", true)
		id = str(raw)
	_theme = load("res://data/dungeons/themes/%s.tres" % id) as DungeonTheme
	var packs := ContentPacks.the()
	var ids := packs.packs_for_dungeon(_theme)
	_say("enabled=%s need=%s bytes=%d" % [packs.enabled(), ids, packs.bytes_left(ids)])
	var boss := String(_theme.bosses[0])
	var body := "res://art/human/%s/body_E.png" % boss
	_say("before: boss art exists=%s" % ResourceLoader.exists(body))
	var ok := await PackLoadingBar.wait_for(get_tree(), ids)
	_say("after wait ok=%s boss art exists=%s" % [ok, ResourceLoader.exists(body)])
	_painter = CharacterPainter.new(RIG)
	_boss_tex = _painter.call("_texture", body)
	_say("boss texture=%s" % [_boss_tex.get_size() if _boss_tex else null])
	SoundPlayer.music(StringName(String(_theme.id)))
	await get_tree().create_timer(2.5).timeout
	var sp := SoundPlayer.instance()
	_say("music=%s playing=%s" % [sp.current_music if sp else "-", sp._music.playing if sp and sp._music else false])
	queue_redraw()
	_say("DONE")


func _draw() -> void:
	if _boss_tex:
		draw_texture(_boss_tex, Vector2(540, 200))
