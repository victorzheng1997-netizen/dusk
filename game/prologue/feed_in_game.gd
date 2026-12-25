extends "res://prologue/night_in_game.gd"
## Part 1, from the storm to the five o’clock feed.


func _ready() -> void:
	super()
	part = 1
	# The cottage autosaves just after this. Remember a completed long
	# opening before the new feed replaces it, even if the player quits.
	var history := Game.save_path + ".finished"
	var prior := SaveSystem.load_state(Game.save_path)
	if prior and prior.has_flag("prologue_done") and prior.has_flag("heard_pike"):
		Replay.remember(history, Replay.goodbye_in(prior))
	var before := Replay.recall([history] + SaveSlots.finished())
	if not before.is_empty():
		replay = Replay.new()
		replay.name = "Replay"
		replay.draft = self
		replay.last = before.goodbye
		replay.picked.connect(_skip_with)
		add_child(replay)


func play() -> void:
	await _feed()
	_clear_scene_flags()


func _listen() -> void:
	super()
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
		_clear_scene_flags()
		Game.state.set_flag(LongOpening.FED)


func _clear_memories() -> void:
	for flag in Memories.CHECKPOINTS:
		Game.state.set_flag(flag, false)


func _skip_with(answer: int) -> void:
	_clear_memories()
	_withdraw_skip()
	set_physics_process(false)
	for flag in [LongOpening.FED, "morning_began", "packed_ticket", "heard_pike", Replay.MEMORIES[answer]]:
		Game.state.set_flag(flag)
	LongOpening.finish(Game.state)
	MapPassage.cross(room, "bus_out")
