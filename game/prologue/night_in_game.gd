extends "res://prologue/director.gd"
## Part 4, the first night in Laundry Row.


func _ready() -> void:
	process_physics_priority = -2
	part = 4
	room = get_parent()
	_set_up()
	# The passage lifts its own curtain before the scene starts.
	_dress()


func play() -> void:
	await _first_night()
	_clear_scene_flags()


func _dress() -> void:
	room.wick.hide()
	room.wick.set_physics_process(false)
	room.rook.use_frames(YOUNG)
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	room.rig.global_position = room.rig._goal()
