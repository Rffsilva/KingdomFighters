class_name EffectLooks
extends Resource
## What each action's effects look like, as data: its element (which sets
## the colors, from the ArtStyle) and the shape of its projectile, ground
## strike or area. Art only: the sim never reads this. Data in
## art/style/effects.tres, see docs/design/art-style.md.

## Shapes a projectile can be drawn as. Flying ones travel at chest height
## (ground ones hug the floor); a projectile with speed 0 is a strike that
## comes down on, or rises from, a spot.
const FLYING_SHAPES := [&"orb", &"fireball", &"beam", &"arrow", &"knife", &"axe", &"boulder", &"shard",
	&"missile", &"spark", &"crescent", &"cloud", &"vine", &"chain", &"spear", &"glyph", &"tornado",
	&"palm", &"ki", &"roar", &"bolt", &"shuriken", &"chakram", &"twin_knife"]
const GROUND_SHAPES := [&"roots", &"fissure", &"stampede", &"crawl_rune"]
const STRIKE_SHAPES := [&"pillar", &"rune", &"arrow_rain", &"meteor", &"lightning", &"flames", &"thorns",
	&"clap"]
## Shapes an area attack (area_radius) can be drawn as, around its user.
const AREA_SHAPES := [&"shockwave", &"quake", &"spin", &"nova", &"vortex", &"frost", &"flames", &"thorns",
	&"bloom", &"holy_light", &"rune_ring", &"sky_bolts", &"meteor_shower", &"sky_lightning", &"clock",
	&"roar", &"sweep", &"chi", &"gale"]
## Shapes a melee hit can flash in front of its user through AF (body
## Skills: a fist, an open palm, a kick's arc, a rising knee, a crashing
## head or shoulder) and the spells of tomes and scrolls at close range (a
## rune flaring, a burst of glowing verses) and a kris's frosted lunge (a
## wavy ribbon of frost along the thrust).
const MELEE_SHAPES := [&"fist", &"palm", &"kick", &"knee", &"crash", &"sigil", &"verse", &"frost_stab"]
## Shapes a weapon move can draw out to the far end of its hit box when the weapon is shorter than the box
## (a Weapon Master move whose drawn weapon cannot reach it): a hook (a pulling tendril that drags back), a
## wave (a ghost arc of mana across the box's end) and a lance (a thrust lance), see SkillStaging.draw_reach.
const REACH_SHAPES := [&"hook", &"wave", &"lance"]
## Shapes a parry or a block can be drawn as: plain (the ring, or the arc on
## the ground), the improved parry's yellow flash, the magic parry's purple
## bubble, the holy block's golden ward.
const DEFENSE_SHAPES := [&"plain", &"flash", &"bubble", &"holy"]

## Damage type of each action, by action id: blunt, slash, pierce, arcane,
## holy, fire, nature, ice, sacred or lightning (keys of the ArtStyle's
## element_colors).
@export var elements := {}
## Shape of each action's projectile, by action id (see the shape lists above).
@export var projectile_shapes := {}
## Shape of each area attack, by action id.
@export var area_shapes := {}
## Shape of each melee hit's flash, by action id (see MELEE_SHAPES). Actions
## not listed show none (their swing smear is enough).
@export var melee_shapes := {}
## Shape of each weapon move's reach effect, by action id (see REACH_SHAPES). Actions not listed draw none.
@export var reach_shapes := {}
## Shape of each parry and block, by action id (see DEFENSE_SHAPES). Actions
## not listed are plain.
@export var defense_shapes := {}
## Aura of each buff, by buff id: an element or a buff color of the
## ArtStyle. A buff not listed takes the element of the Skill of the same
## id, else Rage's.
@export var buff_types := {}
## Look of each status effect, by status id: an element or a buff color.
@export var status_types := {}
## The few Supers restaged in full (skill look pass 2026-11-12, requirement 7), by action id, follow-ups
## included: their named look (SuperStages.LOOKS), which draws their whole before, peak and after in
## place of the generic area or strike shape. Only these Supers have a look of their own; every other
## Skill is sized by its rung.
@export var super_stages := {}


func element(action_id: StringName) -> StringName:
	return elements.get(action_id, &"blunt")


## Shape of a projectile: its own, else an orb (or a pillar for a strike).
func projectile_shape(action_id: StringName, speed: int) -> StringName:
	return projectile_shapes.get(action_id, &"orb" if speed > 0 else &"pillar")


func area_shape(action_id: StringName) -> StringName:
	return area_shapes.get(action_id, &"shockwave")


## Shape of a melee hit's flash, or &"" for none.
func melee_shape(action_id: StringName) -> StringName:
	return melee_shapes.get(action_id, &"")


## Shape of a weapon move's reach effect, or &"" for none.
func reach_shape(action_id: StringName) -> StringName:
	return reach_shapes.get(action_id, &"")


func defense_shape(action_id: StringName) -> StringName:
	return defense_shapes.get(action_id, &"plain")


func buff_type(buff_id: StringName) -> StringName:
	return buff_types.get(buff_id, elements.get(buff_id, &"rage"))


## The named look of a restaged Super (or one of its follow-ups), or &"" for none.
func super_stage(action_id: StringName) -> StringName:
	return super_stages.get(action_id, &"")


func status_type(status_id: StringName) -> StringName:
	return status_types.get(status_id, &"rage")
