extends "res://prologue/night_in_game.gd"
## Reuse the same stage directions as the rehearsal. The game has already
## loaded the right map and will open the next one when play returns.

func _dress() -> void:
	part = {LongOpening.CITY: 5, LongOpening.FLAT: 6, LongOpening.BUS: 7}[room.map_id]
	first = part
	through = part
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	room.rig.global_position = room.rig._goal()


func play() -> void:
	match part:
		5: await _slippers()
		6: await _telephone()
		7: await _last_bus()
	_forget_rehearsal()


func _dialogue_closed(label: String) -> void:
	super(label)
	if label == "d6_lead":
		Game.state.set_flag("postponed_visit")
	elif label == "d6_case":
		Game.state.set_flag("postponed_visit", false)
