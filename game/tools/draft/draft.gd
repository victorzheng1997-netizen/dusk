extends "res://prologue/director.gd"
## The rehearsal. Rehearses the whole longer prologue on top of the real game
## without changing it. The director stages the scenes. This opens each place
## in turn and keeps what only a rehearsal needs: its own save, the part jumps,
## the reading times, the pictures and the checks on automated runs.

const SAVE := "user://prologue_draft.json"
## Automated runs save here, one file per process.
const AUTO := "user://prologue_auto_%d.json"

## The last finished rehearsal. Playing Part 1 again saves over the rehearsal
## slot, so this is what remembers that it was ever finished.
const FINISHED := "user://prologue_draft_finished.json"

var stills := ""
## Go straight to the funeral with `goodbye`, from whatever is on screen.
var skip := false
## Restart the saved part, or resume Chapter 1 after the last bus.
var resume := false
## Where a finished run is remembered. Automated runs neither ask nor tell.
var finished := ""
var times := {}
var _still_at := 0.0
var _still_n := 0
var _mix: AudioEffectRecord


func _ready() -> void:
	if auto and OS.has_environment("DUSK_MIX_PATH"):
		_mix = AudioEffectRecord.new()
		_mix.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(0, _mix)
		_mix.set_recording_active(true)
	process_physics_priority = -2
	if auto:
		sweep_stale_runs()
	Game.save_path = _auto_path() if auto else SAVE
	# Honour the requested capture resolution without changing saved options.
	Game.options.apply(null if auto and stills != "" else get_tree())
	if _mix:
		OS.low_processor_usage_mode = true
		OS.low_processor_usage_mode_sleep_usec = 8000
		get_tree().create_timer(300.0).timeout.connect(get_tree().quit.bind(1))
	var extra := DlgParser.parse(FileAccess.get_file_as_string("res://prologue/opening.dlg"))
	for e: String in extra.errors:
		# Most "unknown" labels are in the real script.
		if not (e.contains("unknown label") and Game.story.has(e.get_slice("'", 1))):
			push_error("opening.dlg: " + e)
	Game.story.merge(extra.nodes, true)
	_set_up()
	if skip:
		_skip_to_funeral()
		return
	var saved: GameStateData
	if resume:
		saved = SaveSystem.load_state(Game.save_path)
		if saved and saved.has_flag("prologue_done"):
			_carry_on()
			return
		# Rebuild the scene from its first beat. Several rooms share a map
		# id and none of the actors' movements survive in a map save.
		first = 1
		if saved and saved.has_flag("draft"):
			for n in range(2, 8):
				if saved.has_flag("d_part_%d" % n):
					first = n
					break
			if first > 3:
				goodbye = Replay.goodbye_in(saved, goodbye)
		print("Restarting rehearsal at Part %d." % first)
	if not auto:
		finished = FINISHED
		known = [finished, SAVE, "user://save.json"]
	_offer_skip()
	_play_from(first, saved)


func _offer_skip() -> void:
	# This run is about to save over the rehearsal slot.
	var before := Replay.recall(known)
	if first == 1 and not before.is_empty() and finished != "" and not FileAccess.file_exists(finished):
		Replay.remember(finished, before.goodbye)
	super()


## A new node, like a part jump, so nothing from the first scene follows.
func _skip_with(answer: int) -> void:
	var next = load("res://tools/draft/draft.gd").new()
	next.name = "Draft%d" % Time.get_ticks_msec()
	next.skip = true
	next.goodbye = answer
	next.auto = auto
	next.fast = fast
	next.stills = stills
	next.finished = finished
	get_tree().root.add_child(next)
	queue_free()


## Continue, as the title does it, but with the rehearsal's words and save.
func _carry_on() -> void:
	Game.continue_game()
	_forget_rehearsal()
	Game.busy = false
	get_tree().change_scene_to_file(Game.map_path(Game.state.map))
	await get_tree().scene_changed
	await _lift_curtain()
	queue_free()


## What New Game would have saved by now, then the same handoff as Part 7.
func _skip_to_funeral() -> void:
	part = 7
	shade.modulate.a = 0.0
	if get_tree().current_scene:
		get_tree().current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	await _drop_curtain()
	Game.new_game()
	for flag: String in ["morning_began", "packed_ticket", Replay.MEMORIES[goodbye]]:
		Game.state.set_flag(flag)
	await _hand_over()
	_report()


func _play_from(n: int, saved: GameStateData = null) -> void:
	Game.new_game()
	Game.state.set_flag("draft")
	if n > 3:
		Game.state.set_flag(["miss_kettle", "miss_pups", "miss_ada"][goodbye])
	if n > 2:
		if saved:
			Game.state.set_flag("morning_began", saved.has_flag("morning_began"))
			Game.state.looked = saved.looked.duplicate()
		Game.state.set_flag("packed_ticket")
	var parts := [_feed, _tickets, _bus_stop, _first_night, _slippers, _telephone, _last_bus]
	var last := maxi(n, through) if auto else parts.size()
	for i in range(n, last + 1):
		part = i
		Game.state.set_flag("d_part_%d" % (i - 1), false)
		Game.state.set_flag("d_part_%d" % i)
		# The other parts save as their map opens. The ticket hunt has
		# already opened the bus stop before Part 3 takes control.
		if i == 3 and n < 3 and Game.save_now() != OK:
			push_warning("Could not save the bus stop checkpoint")
		var began := _clock
		await parts[i - 1].call()
		times[i] = _clock - began
		print("PART %d: %.0f s" % [i, times[i]])
	_report()


func _report() -> void:
	var total := 0.0
	var lines := PackedStringArray()
	for i in times:
		total += times[i]
		lines.append("Part %d: %d:%02d" % [i, int(times[i]) / 60, int(times[i]) % 60])
	lines.append("All: %d:%02d" % [int(total) / 60, int(total) % 60])
	print("\n".join(lines))
	if auto:
		set_physics_process(false)
		var result := 0
		if part == 7:
			result = _check_handoff()
			if result == 0:
				result = await _check_arrival()
		else:
			await get_tree().create_timer(2.0).timeout
		if _mix:
			_mix.set_recording_active(false)
			var clip := _mix.get_recording()
			if clip == null or clip.save_to_wav(OS.get_environment("DUSK_MIX_PATH")) != OK:
				push_error("Could not write the prologue mix")
				result = 1
		get_tree().unload_current_scene()
		rumble.stop()
		tune.stop()
		# Let the audio thread retire the bus and harbour streams before exit.
		await get_tree().process_frame
		OS.delay_msec(100)
		var tree := get_tree()
		tree.process_frame.connect(tree.quit.bind(result), CONNECT_ONE_SHOT)
		queue_free()
	else:
		# A skipped run has no reading times to report.
		var f := FileAccess.open("user://prologue_draft_times.txt", FileAccess.WRITE) if not skip else null
		if f:
			f.store_string("\n".join(lines) + "\n")
		queue_free()  # The real Chapter 1 carries on.


# Automated runs must leave both the player and rehearsal slots alone.
func _auto_path() -> String:
	return AUTO % OS.get_process_id()


func _exit_tree() -> void:
	if auto:
		clear_run(_auto_path())


## An automated run's save and everything saving leaves beside it.
static func clear_run(path: String) -> void:
	for tail in ["", ".tmp", SaveSystem.PREV]:
		if FileAccess.file_exists(path + tail):
			DirAccess.remove_absolute(path + tail)


## A run that was cut short (a capture's frame limit, a timeout) never
## reached _exit_tree. Clear the saves of runs that are no longer going.
static func sweep_stale_runs() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	for file in dir.get_files():
		var m := RegEx.create_from_string("^prologue_auto_(\\d+)\\.json$").search(file)
		if m and not run_alive(int(m.get_string(1))):
			clear_run("user://" + file)


## Whether a process is still going. Godot's own check only knows its children.
static func run_alive(pid: int) -> bool:
	return pid == OS.get_process_id() or OS.execute("/bin/kill", ["-0", str(pid)]) == 0


## The timer ends on the cut. Keep checking until Chapter 1 gives
## control back, including the bus departure and the chapel directions.
func _check_arrival() -> int:
	var yard := get_tree().current_scene as Harbour
	for frame in 360:
		if yard.dialogue.is_open():
			break
		await get_tree().physics_frame
	if not yard.dialogue.is_open() or yard.dialogue._label != "arrival" or yard.get_node("World/Bus").visible:
		push_error("The last bus did not leave before the arrival dialogue")
		return 1
	for frame in 120:
		if yard.dialogue.is_open():
			yard.dialogue.advance()
		await get_tree().physics_frame
		if not Game.busy and not yard.dialogue.is_open() and yard.rig.is_physics_processing():
			var saved := SaveSystem.load_state(_auto_path())
			if saved and saved.has_flag("bus_arrived") and saved.has_flag("funeral_pending"):
				print("PASS chapel approach")
				return 0
	push_error("Chapter 1 did not return control after the bus left")
	return 1


func _check_handoff() -> int:
	var saved := SaveSystem.load_state(_auto_path())
	if (saved == null or saved.map != "churchyard" or not saved.has_flag("prologue_done")
			or not saved.has_flag("funeral_pending")):
		push_error("Draft did not save the handoff to the funeral")
		return 1
	var memories := ["miss_kettle", "miss_pups", "miss_ada"]
	# Everything New Game knows by now, and nothing from the rehearsal or from
	# further into the funeral.
	for flag: String in saved.flags:
		if flag not in ["morning_began", "packed_ticket", "prologue_done", "funeral_pending"] and flag not in memories:
			push_error("Unexpected flag in the funeral save: " + flag)
			return 1
	for i in memories.size():
		if saved.has_flag(memories[i]) != (i == goodbye):
			push_error("Wrong goodbye in the funeral save")
			return 1
	print("PASS funeral save ", memories[goodbye])
	return 0


# ---------------------------------------------------------------- parts

## 2. The real ticket hunt. Ends when Rook opens the front door.
func _tickets() -> void:
	await _open("cottage", true, false, true)
	# Rook is wearing Ada's boots after the feed.
	room.get_node("World/Boots").hide()
	# The suitcase is where it was at five o'clock.
	_luggage("case_upright", Vector3(0.95, 0, 2.95))
	# The scene starts itself, and its first line is the only one that tells
	# every player where the bus goes. Hold it until it can be read.
	room.dialogue.process_mode = Node.PROCESS_MODE_DISABLED
	await _lift_curtain()
	room.dialogue.process_mode = Node.PROCESS_MODE_INHERIT
	while not get_tree().root.has_node("MapPassage"):
		if auto:
			_auto_tickets()
		await ticked
	_auto_stop()
	# The next place must not start the old version by itself.
	Game.state.set_flag("prologue_pending", false)
	while shade.modulate.a < 1.0:
		shade.modulate.a = minf(1.0, shade.modulate.a + 0.08)
		await get_tree().physics_frame
	while get_tree().root.has_node("MapPassage"):
		await get_tree().process_frame


## 3. The real goodbye, played by the real scene.
func _bus_stop() -> void:
	# A part jump can start here with an older stop still on screen.
	if first == 3:
		await _open("churchyard", true)
	var mem := await _memory()
	# The stop only keeps a bus for the funeral or the short prologue.
	room.get_node("World/Bus").show()
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	var beats := []
	room.dialogue.request_pose.connect(func(_who, what): beats.append(what))
	# Ada puts the basket down in the first second. Let the player see it.
	Game.busy = true
	await _lift_curtain()
	await room.dialogue.run("morning_goodbye")
	if auto:
		_check_bus(mem, beats)
	await _drop_curtain()
	mem.queue_free()


func _check_bus(mem: Node, beats: Array) -> void:
	var answer: String = ["kettle", "four", "fuss"][goodbye]
	var offered := beats.has("paw")
	print("BUS goodbye=%s hand=%s" % [answer, offered])
	for other in ["kettle", "four", "fuss"]:
		if beats.has(other) != (other == answer):
			push_error("The goodbye played %s instead of %s" % [beats, answer])
	if not Game.state.has_flag(["miss_kettle", "miss_pups", "miss_ada"][goodbye]):
		push_error("The goodbye was not remembered")
	if offered != (pick != 0):
		push_error("Rook gave the wrong invitation")
	if room.get_node("World/Bus").position.x > -20.0 or room.rook.pose != "tap" or mem.pup.get_meta("frame") != "sleep":
		push_error("The ride did not end with her asleep in Rook's lap")


## The end of the prologue, played or skipped: clear the rehearsal out of the
## story and let the real funeral begin.
func _hand_over() -> void:
	if finished != "":
		Replay.remember(finished, Replay.goodbye_in(Game.state))
	Game.state.set_flag("prologue_pending", false)
	Game.state.set_flag("prologue_done")
	Game.state.set_flag("funeral_pending")
	_forget_rehearsal()
	Game.busy = false
	Game.travel("churchyard", Vector3.INF, Vector2.DOWN)
	await get_tree().scene_changed
	# The curtain goes when this node does, so let it finish.
	await _lift_curtain()


# ---------------------------------------------------------------- stage

func _open(place: String, young: bool, dress := true, pending := false) -> void:
	await _drop_curtain()
	leading = false
	_ringing = false
	star = null
	goal = null
	spots.clear()
	props.clear()
	_shake = 0.0
	rumble.stop()
	tune.stop()
	_next_ring = 0.0
	ended = ""
	Game.busy = false
	Game.state.set_flag("prologue_pending", pending)
	Game.state.position = Vector3.INF
	Game.state.facing = Vector2.DOWN
	var path := place if place.begins_with("res://") else Game.map_path(place)
	Game.state.map = "bedroom" if place.begins_with("res://") else place
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	_adopt()
	if dress:
		room.wick.hide()
		room.wick.set_physics_process(false)
		if young:
			room.rook.use_frames(YOUNG)
		else:
			room.wick.set_physics_process(true)
		# Tells the dialogue box which Rook to show.
		Game.state.set_flag("prologue_pending", young)
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	room.rig.global_position = room.rig._goal()


func _adopt() -> void:
	if auto:
		var checkpoint := SaveSystem.load_state(Game.save_path)
		if not checkpoint or not checkpoint.has_flag("d_part_%d" % part):
			push_error("Missing rehearsal checkpoint for Part %d" % part)
	super()


func _dialogue_closed(label: String) -> void:
	if auto and part == 2 and label == "morning_ada_tea":
		print("TICKETS after=", ended)
		if not Game.state.has_flag("packed_ticket") or room.get_node("World/Boots").visible or room.rook.frames_dir != YOUNG:
			push_error("Expected both tickets in Rook's pocket and Ada's boots on Rook.")
	super(label)


# ---------------------------------------------------------------- every tick

func _physics_process(delta: float) -> void:
	super(delta)
	if auto and room and is_instance_valid(room) and not (replay and replay.is_open()) and fmod(_clock, 20.0) < delta:
		print("  %.0fs part %d rook %s goal %s busy %s open %s ended %s leading %s" % [_clock, part, room.rook.position.snappedf(0.1), goal.trigger_id if is_instance_valid(goal) and goal else "-", Game.busy, room.dialogue.is_open(), ended, leading])
	var interval := 0.4 if first == through else 2.5
	if stills != "" and _clock - _still_at > interval and shade.modulate.a < 0.1:
		_still_at = _clock
		_photograph()


func _low_view() -> void:
	if stills == "":
		return
	var t := _begin_gesture()
	t.tween_interval(1.4)
	t.tween_callback(func():
		if not _skipping:
			_photograph()
	)


func _photograph() -> void:
	# A covered macOS window may go several seconds without a fresh frame.
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	_still_n += 1
	DirAccess.make_dir_recursive_absolute(stills)
	get_viewport().get_texture().get_image().save_png("%s/p%d_%03d.png" % [stills, part, _still_n])


## A part jump would switch an automated run to the manual save. While a door
## is opening, it would leave two scene changes racing each other.
func _can_jump() -> bool:
	return not auto and not get_tree().root.has_node("MapPassage")


## Number keys jump to a part, so nobody has to replay the whole thing.
func _unhandled_key_input(event: InputEvent) -> void:
	if not _can_jump():
		return
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo or key.keycode < KEY_1 or key.keycode > KEY_7:
		return
	var next = load("res://tools/draft/draft.gd").new()
	next.name = "Draft%d" % Time.get_ticks_msec()
	next.first = key.keycode - KEY_0
	# Later parts answer to the goodbye they gave, if they got that far.
	next.goodbye = Replay.goodbye_in(Game.state, goodbye)
	Game.busy = false
	get_tree().root.add_child(next)
	queue_free()


# ---------------------------------------------------------------- self-play

var _errand := 0


## Try the door early or check the bottles before finding the tickets.
func _auto_tickets() -> void:
	if Game.busy or shade.modulate.a > 0.5:
		_auto_stop()
		return
	var r := room.rook
	var path := [Vector3(-2.6, 0, 2.35), Vector3(-4.24, 0, 2.35)]
	var face := Vector3(-4.5, 0, 1)
	if Game.state.has_flag("packed_ticket") or (pick == 1 and ended != "morning_bus"):
		path = [Vector3(0, 0, 2.6)]
		face = Vector3(0, 0, 4)
	elif pick == 2:
		if ended == "morning_ada_cups":
			path.push_front(Vector3(-2.6, 0, -0.65))
		else:
			path = [Vector3(-2.6, 0, -0.65), Vector3(-5, 0, -1.95)]
			face = Vector3(-5, 0, -2.83)
	if _errand < path.size():
		_toward(path[_errand], 0.2)
		if Vector2(path[_errand].x - r.position.x, path[_errand].z - r.position.z).length() < 0.25:
			_errand += 1
		return
	_auto_stop()
	r.face_toward(face)
	if room.interact():
		_errand = 0
