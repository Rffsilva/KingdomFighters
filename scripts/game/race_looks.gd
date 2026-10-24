class_name RaceLooks
extends Resource
## The looks of the races (art/style/races.tres), by RaceData.id.

@export var looks: Array[RaceLook] = []


## The look of `race`, or null for the humans (and any race without one).
func look_of(race: RaceData) -> RaceLook:
	if race == null:
		return null
	for look in looks:
		if look.race_id == race.id:
			return look
	return null
