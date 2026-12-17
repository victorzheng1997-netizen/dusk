extends Place
## The harbour: Kit and Pip, the lad, Gull's boat and the landing steps.

const Pip := preload("res://world/pip.gd")

var gull: GullScene
var _by_steps := false


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = "wick_idle"


func tune(sound: HarbourSound) -> void:
	sound.windy = true
	sound.day_quay = room != null and room.get_meta("paper_time", "") == "day"
	sound.gulls = true


func furnish() -> void:
	var animals := preload("res://world/quay_animals.gd").new()
	animals.name = "QuayAnimals"
	room.add_child(animals)
	room.pip = Pip.new()
	room.pip.name = "Pip"
	room.get_node("Npcs/Kit").add_child(room.pip)


func begin() -> void:
	gull = GullScene.new()
	gull.name = "GullScene"
	room.add_child(gull)


func start() -> void:
	if not Game.state.has_flag("funeral_pending") and not Game.state.has_flag("intro_done") and Game.story.has("intro"):
		room.play_scene("intro")
	else:
		room.arrive()


func arrive() -> void:
	if Game.state.has_flag("funeral_pending"):
		Game.state.set_flag("funeral_pending", false)
		room.play_scene("intro")


func refresh() -> void:
	if gull:
		gull.restore()


func before_dialogue(label: String) -> void:
	_by_steps = label == "deduce_d_sabotage" and room.rook.global_position.distance_to(HarbourLayout.LANDING) < 2.5
	if _by_steps:
		room.rig.frame_story(room.rook.global_position + Vector3(-0.35, -0.08, 0.3), 25.0, 21.0)


func after_dialogue(label: String) -> void:
	gull.finish()
	if _by_steps:
		room.rig.release()
	# Approaching from the east can put Rook inside the area before
	# Gull joins. No second body_entered signal will fire in that case.
	if label == "gull" and Game.state.has_flag("gull_befriended"):
		var steps := room.get_node("Triggers/QuaySteps") as Trigger
		if steps.overlaps_body(room.rook):
			room.step_on.call_deferred(room.rook, steps)


func pose(actor: String, action: String) -> bool:
	match actor:
		"gull" when gull:
			gull.cue(action)
		"pip":
			room.pip.cue(action)
		_:
			return false
	return true
