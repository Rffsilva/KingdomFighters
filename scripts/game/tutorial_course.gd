class_name TutorialCourse
extends Resource
## The tutorial's lessons, in order (data/tutorial/course.tres): the Beginner
## lessons, then the Intermediate ones, then the Advanced ones.

const LEVEL_NAMES := ["Beginner", "Intermediate", "Advanced"]
## What each level is for, and where to go when it's done.
const LEVEL_BLURBS := [
	"Moving, the Combo and Unique attacks and the combo chain, dodge charges, the dodge, the shield Block, the Perfect Block and the counter.",
	"Dash attacks and cancels, walls, the shield block and guard counter, weapons in the off hand, your first Specials and casting. The Specials here belong to a ready-made fighter: in the real game you earn your own as your character levels up.",
	"Supers, poise, status effects, Barrier and a final fight.",
]
const LEVEL_NEXT := [
	"Next: Intermediate. Want to practise? Open the Training Room from the main menu to fight a computer opponent.",
	"Next: Advanced. In the Training Room's Presets tab you can try ready-made fighters.",
	"You've learned the basics. Next: pick Kingdom in the main menu to create your character and explore its castle, or duel a friend at the Duel Pit.",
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
