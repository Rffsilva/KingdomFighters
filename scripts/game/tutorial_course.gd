class_name TutorialCourse
extends Resource
## The tutorial's lessons, in order (data/tutorial/course.tres): the First fight
## lessons, then the More moves ones, then the Advanced ones.

const LEVEL_NAMES := ["First fight", "More moves", "Advanced"]
## What each level is for, and where to go when it's done. The first level's card also shows the three roles
## (see ROLE_LINES).
const LEVEL_BLURBS := [
	"You can move, attack, dodge a painted attack, cast and block. In a party, everyone plays one of three roles:",
	"The Combo chain, dodge charges, your first Specials, casting and projectiles. The Specials here belong to a ready-made fighter: in the real game you earn your own as your character levels up.",
	"Supers, poise, status effects, Barrier and a final fight.",
]
const LEVEL_NEXT := [
	"Next: the courtyard. The Helper there teaches more whenever you want.",
	"Next: Advanced. In the Training Room's Presets tab you can try ready-made fighters.",
	"You've learned the basics. Next: pick Kingdom in the main menu to create your character and explore its castle, or duel a friend at the Duel Pit.",
]
## The First fight's closing card: one line per role, in PartyRole order (Damage, Tank, Healer).
const ROLE_LINES := [
	"Damage: hit hard and fast.",
	"Tank: hold the monsters with a shield.",
	"Healer: keep your friends on their feet.",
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
