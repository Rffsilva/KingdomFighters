class_name TutorialCourse
extends Resource
## The tutorial's lessons, in order (data/tutorial/course.tres): the Beginner
## lessons, then the Intermediate ones, then the Advanced ones.

const LEVEL_NAMES := ["Beginner", "Intermediate", "Advanced"]
## What each level is for, and where to go when it's done.
const LEVEL_BLURBS := [
	"Moving, the three attacks, Stamina, gatling combos, the dodge, the parry (the defense button blocks instead when you hold a shield) and the shield block.",
	"Links, walls, dash attacks, counters, the guard counter and your first Specials. The Skills here belong to ready-made fighters: yours come from your character's level-ups and the courtyard's gear chest.",
	"Supers, the Ultimate, weapon sets, poise, status effects and a final fight.",
]
const LEVEL_NEXT := [
	"Next: Intermediate. Or try what you learned against the AI in the Training Room. To play for real, pick Kingdom and make a character: in its courtyard the Helper replays any lesson and the Dungeon door starts a run.",
	"Next: Advanced. The Training Room's Presets tab has a ready-made fighter for each archetype.",
	"That is the whole combat. Next: make a character in Kingdom (the Trainer there picks your levels and the Dungeon door starts a run), or duel a friend in Versus.",
]

@export var lessons: Array[LessonData] = []


## The indexes of a level's lessons, in order.
func indices_of(level: int) -> Array[int]:
	var out: Array[int] = []
	for k in lessons.size():
		if lessons[k].level == level:
			out.append(k)
	return out


func first_of(level: int) -> int:
	var found := indices_of(level)
	return found[0] if not found.is_empty() else 0


## The index of the level's last lesson.
func last_of(level: int) -> int:
	var found := indices_of(level)
	return found[-1] if not found.is_empty() else 0
