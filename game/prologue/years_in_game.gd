extends "res://prologue/night_in_game.gd"
## Parts 5 through 7, from the bakery to the last bus.


func _dress() -> void:
	part = {LongOpening.CITY: 5, LongOpening.FLAT: 6, LongOpening.BUS: 7}[room.map_id]
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	room.rig.global_position = room.rig._goal()


func play() -> void:
	match part:
		5: await _slippers()
		6: await _telephone()
		7: await _last_bus()
	_clear_scene_flags()


func _dialogue_closed(label: String) -> void:
	super(label)
	if label == "d6_lead":
		Game.state.set_flag("postponed_visit")
	elif label == "d6_case":
		Game.state.set_flag("postponed_visit", false)
