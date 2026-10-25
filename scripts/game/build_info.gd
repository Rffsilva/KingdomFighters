class_name BuildInfo
extends Resource
## Which release this is: the commit and the UTC time it was built. The committed
## `data/build_info.tres` is the "dev build" default; the deploy workflows rewrite
## it before the export (`tools/stamp_build.sh`). Shown as a small line in the
## Start menus.

const PATH := "res://data/build_info.tres"

## Short commit hash; empty for a dev build.
@export var commit := ""
## Build time as Unix seconds (UTC); 0 for a dev build.
@export var built_unix := 0


static func current() -> BuildInfo:
	var info = load(PATH)
	return info if info is BuildInfo else BuildInfo.new()


## "Release: 2026-10-25 19:36, e70ba7b" in the viewer's local time with the zone
## offset, or "Release: dev build".
func line() -> String:
	if built_unix <= 0:
		return "Release: dev build"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return "Release: %s, %s" % [stamp(built_unix, bias), commit]


## "2026-10-25 19:36 UTC" (or "UTC+2") for `unix` shifted by `bias_seconds`.
static func stamp(unix: int, bias_seconds: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix + bias_seconds)
	var zone := "UTC"
	if bias_seconds != 0:
		var minutes := absi(bias_seconds) / 60
		zone += "%s%d" % ["+" if bias_seconds > 0 else "-", minutes / 60]
		if minutes % 60 != 0:
			zone += ":%02d" % (minutes % 60)
	return "%04d-%02d-%02d %02d:%02d %s" % [d.year, d.month, d.day, d.hour, d.minute, zone]


## A small dim label with the release line, added to `parent`.
static func add_label(parent: Control) -> Label:
	var label := Label.new()
	label.text = current().line()
	label.add_theme_font_size_override("font_size", 13)
	label.modulate = Color(1, 1, 1, 0.55)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label
