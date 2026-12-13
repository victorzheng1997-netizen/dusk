extends Place
## The Drowned Lantern: the taproom, and Room Three upstairs.

const InnLife := preload("res://world/inn_life.gd")

var life: InnLife


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = "wick_lantern"


func tune(sound: HarbourSound) -> void:
	sound.indoors = true
	sound.tavern = room.map_id == "inn"


func begin() -> void:
	life = InnLife.new()
	life.name = "InnLife"
	room.add_child(life)


func arrive() -> void:
	if life.sleeping:
		life.play()


func after_dialogue(label: String) -> void:
	if label == "inn_bed" and Game.state.has_flag("inn_rest_pending"):
		await life.rest()


## Wick keeps her own place on the pillow.
func pose(actor: String, action: String) -> bool:
	if actor != "wick" or not life.sleeping:
		return false
	room.wick.set_pose(action)
	return true
