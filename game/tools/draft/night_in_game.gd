extends "res://tools/draft/draft.gd"
## The rehearsal's Part 4 inside the real game. LaundryRow owns the map, the
## save and where the story goes next. This only performs the scene.


func _ready() -> void:
	process_physics_priority = -2
	first = 4
	through = 4
	part = 4
	room = get_parent()
	_set_up()
	# The passage lifts its own curtain before the scene starts.
	_dress()


func play() -> void:
	await _first_night()
	_forget_rehearsal()


## The map is already open, and changing it is the passage's job.
func _open(_place: String, _young: bool, _fit := true, _pending := false) -> void:
	_forget_rehearsal()
	room.dialogue.request_pose.connect(_on_pose)
	room.dialogue.beat_finished.connect(_finish_gesture)
	room.dialogue.request_sound.connect(_on_sound)
	room.dialogue.closed.connect(_dialogue_closed)


func _dress() -> void:
	room.wick.hide()
	room.wick.set_physics_process(false)
	room.rook.use_frames(YOUNG)
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	room.rig.global_position = room.rig._goal()


## The number keys only jump between parts in the rehearsal.
func _can_jump() -> bool:
	return false
