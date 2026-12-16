extends "res://prologue/night_in_game.gd"
## The rehearsal's Part 1 inside the real game. Prologue owns the save and
## the way on to the ticket hunt. This only performs the scene.


func _ready() -> void:
	super()
	first = 1
	through = 1
	part = 1
	# The cottage autosaves just after this. Remember a completed long
	# opening before the new feed replaces it, even if the player quits.
	var history := Game.save_path + ".finished"
	var prior := SaveSystem.load_state(Game.save_path)
	if prior and prior.has_flag("prologue_done") and prior.has_flag("heard_pike"):
		Replay.remember(history, Replay.goodbye_in(prior))
	known = [history] + SaveSlots.finished()
	_offer_skip()


func play() -> void:
	await _feed()
	_forget_rehearsal()


func _open(place: String, young: bool, fit := true, pending := false) -> void:
	await super(place, young, fit, pending)
	# A save can leave Rook anywhere in the kitchen. Start the camera on the
	# mark _feed uses, so it doesn't slide across as the curtain lifts.
	room.rook.position = Vector3(3.2, 0, 1.6)
	room.rook.reset_physics_interpolation()
	room.rig.global_position = room.rig._goal()
	room.rig.reset_physics_interpolation()


## Harbour saves when the boots line closes, before the footstep and fade.
func _dialogue_closed(label: String) -> void:
	super(label)
	match label:
		"d1_string": Game.state.set_flag(Memories.STORM)
		"d1_supper": Game.state.set_flag(Memories.SUMMER)
		"d1_posters": Game.state.set_flag(Memories.SEARCH)
	if label == "d1_boots":
		_clear_memories()
		_forget_rehearsal()
		Game.state.set_flag(LongOpening.FED)


func _clear_memories() -> void:
	for flag in Memories.CHECKPOINTS:
		Game.state.set_flag(flag, false)


func _skip_with(answer: int) -> void:
	_clear_memories()
	# Leave this scene through the normal curtain. The rehearsal's skip
	# would start another director and write to the wrong save slot.
	_withdraw_skip()
	set_physics_process(false)
	_forget_rehearsal()
	for flag in [LongOpening.FED, "morning_began", "packed_ticket", "heard_pike", Replay.MEMORIES[answer]]:
		Game.state.set_flag(flag)
	LongOpening.finish(Game.state)
	MapPassage.cross(room, "bus_out")
