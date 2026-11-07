class_name WorldCues
extends RefCounted
## The warnings of the Open World's boss mechanics, heard before they land (2026-11-07, the sound thread):
## the runner's events (`WorldRunner.events`, plus `strike_warn` from the god fights) turn into sounds the
## view plays. The sim only reports; nothing here changes a rule. A telegraphed move of an ordinary fight is
## cued by the startup rule in SoundDirector; these are the mechanics that are not actions.
##
## Each entry is event type -> [sound, volume, pitch]. A kind of god strike (`strike_warn`) is looked up in
## STRIKES. Warnings not near the player are quieter (`falloff`).

## Farther than this many pixels from the player a warning is at its quietest (a fifth of its volume).
const HEARING_PX := 1400.0
const MIN_SHARE := 0.2

## The field bosses' and the lands' mechanics.
const EVENTS := {
	# Snaggle's Burrow: the ground trembles, the bell is the bait.
	&"burrow_start": [&"cue_earth", 1.0, 1.0],
	&"burrow_bell": [&"cue_bell", 0.9, 1.0],
	&"burrow_erupt": [&"strike_thorns", 0.9, 0.7],
	# Old Fenwick's Minefield: a plate clicks under a foot.
	&"plate": [&"cue_plate", 0.9, 1.0],
	# Gutrot's Siege Charge.
	&"charge_aim": [&"cue_timber", 1.0, 1.0],
	&"charge_end": [&"ground_fissure", 0.8, 0.7],
	&"jam": [&"cue_timber", 0.7, 0.8],
	# Mazka's Snuff the Fires.
	&"fire_out": [&"cue_snuff", 0.9, 1.0],
	&"fires_out": [&"cue_snuff", 1.0, 0.75],
	&"fire_relit": [&"cue_flame", 0.7, 1.1],
	# The Barrowfields.
	&"song_warn": [&"cue_bell", 0.7, 1.2],
	&"grave_bell": [&"cue_bell", 0.8, 0.9],
	&"ink_warn": [&"cue_breath", 0.7, 1.2],
	# The Bloodfields.
	&"chant_slam_start": [&"cue_drum", 1.0, 1.0],
	&"chant_beat": [&"cue_drum", 0.5, 1.15],
	&"bond_start": [&"cue_breath", 0.8, 0.9],
	# The Ember Marches.
	&"contract_named": [&"cue_gavel", 0.9, 1.0],
	&"tide_warn": [&"cue_flame", 1.0, 0.9],
	&"verdict_read": [&"cue_gavel", 1.0, 0.85],
	&"anvil_rings": [&"cue_bell", 0.9, 1.5],
	# The Cinder Spine.
	&"drake_rise": [&"cue_breath", 1.0, 0.75],
	&"shadows": [&"cue_earth", 0.8, 1.2],
	&"breath_aim": [&"cue_breath", 1.0, 1.0],
	&"egg_hatch": [&"cue_earth", 0.6, 1.4],
	# The Deepmoss.
	&"cavein_warn": [&"cue_earth", 1.0, 0.9],
	&"vent": [&"cue_flame", 0.6, 0.8],
	&"boulder_land": [&"ground_fissure", 0.7, 0.8],
}

## A god's telegraphed blows by kind (`strike_warn`): the longer the blow, the longer the wind-up.
const STRIKES := {
	# Skrabba's hands.
	&"slam": [&"windup_l", 1.0, 0.85],
	&"sweep": [&"windup_m", 1.0, 0.8],
	&"clap": [&"windup_m", 1.0, 1.15],
	&"hunt": [&"windup_s", 0.9, 0.9],
	# Morwen, Gor'Thak, Ulgrim, Aurelion.
	&"hand": [&"windup_m", 0.9, 0.9],
	&"rain": [&"windup_s", 0.7, 0.8],
	&"pike": [&"windup_s", 0.8, 1.0],
	&"boulder": [&"cue_timber", 0.9, 1.1],
	&"quake": [&"cue_earth", 1.0, 1.0],
	&"fall": [&"cue_earth", 0.9, 1.3],
	&"bolt": [&"windup_s", 0.9, 1.3],
	&"meteor": [&"cue_flame", 0.9, 0.8],
}


## The cue for one runner event as {sound, volume, pitch}, or an empty dictionary when it has none.
## `listener` and the event's `pos` are in pixels (the world's events are); an event without a position is heard in full.
static func cue(e: Dictionary, listener := Vector2i.ZERO) -> Dictionary:
	var entry: Array = []
	if e.type == &"strike_warn" or e.type == "strike_warn":
		entry = STRIKES.get(StringName(e.kind), [])
	else:
		entry = EVENTS.get(StringName(e.type), [])
	if entry.is_empty():
		return {}
	var share := 1.0
	if e.has("pos"):
		share = falloff(Vector2(e.pos - listener))
	return {"sound": entry[0], "volume": float(entry[1]) * share, "pitch": float(entry[2])}


## 1 beside the listener, fading to MIN_SHARE at HEARING_PX pixels away.
static func falloff(offset_px: Vector2) -> float:
	return lerpf(1.0, MIN_SHARE, clampf(offset_px.length() / HEARING_PX, 0.0, 1.0))
