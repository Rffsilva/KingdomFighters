class_name TrainingCatalog
extends Resource
## Everything the Training Room's Character tab can put on the player. Each
## content skill adds its new content here (data/training_catalog.tres).

@export var weapons: Array[WeaponData] = []
@export var armor: Array[ArmorData] = []
@export var specials: Array[ActionData] = []
@export var supers: Array[ActionData] = []
@export var ultimates: Array[ActionData] = []
