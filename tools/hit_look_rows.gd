extends RefCounted
## Shared by tools/hit_look_audit.gd and tests/test_hit_look.gd: the fingerprint of what a Skill's audit row
## was measured on. When the Skill's hit (its shape and frames) or its stage's file changes, the fingerprint
## changes and the test asks for the audit to be run again on that Skill.

const PLAYER: FighterStats = preload("res://data/fighters/player.tres")


static func fingerprint(a: ActionData) -> String:
	var parts := [JSON.stringify(HitShape.of_action(a, PLAYER)), a.startup, a.active, a.recovery,
		a.move_distance, a.move_frames, a.rehit_interval]
	var script: Script = SuperStages.stage_scripts().get(SuperStages.look_of(a))
	parts.append(FileAccess.get_md5(script.resource_path) if script != null else "")
	return str(parts).md5_text().substr(0, 12)
