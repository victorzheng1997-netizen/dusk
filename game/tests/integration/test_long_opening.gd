extends RefCounted
## The default opening through the real title, bus and Laundry Row.

const SAVE := "user://test_long_opening.json"
const MEMORIES := ["miss_kettle", "miss_pups", "miss_ada"]
const YOUNG := "res://art/world/chars/young_rook"

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _begin() -> void:
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()


func _end() -> void:
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	if tree.current_scene:
		tree.current_scene.free()
	for tail in ["", ".tmp", ".prev", ".finished", ".finished.tmp", ".finished.prev"]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy


func _title(item: String) -> Harbour:
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	Game.busy = false
	Game.state = GameStateData.new()
	T.eq(tree.change_scene_to_file("res://ui/title_screen.tscn"), OK)
	await tree.scene_changed
	var title := tree.current_scene
	title.choose(item)
	if item == "New Game" and title._confirming:
		title.choose("Yes")
	await tree.scene_changed
	await tree.process_frame
	return tree.current_scene as Harbour


func _settled(old_id: int) -> Harbour:
	for i in 6000:
		var h := tree.current_scene as Harbour
		if h and h.get_instance_id() != old_id and not tree.root.has_node("MapPassage"):
			return h
		await tree.process_frame
	T.ok(false, "the next place never opened")
	return tree.current_scene as Harbour


## Reads to the end. Returns what was said and the story beats in between.
func _read(h: Harbour, answer := 2) -> Array:
	var said := []
	var pose := func(_actor, what): said.append("@" + what)
	h.dialogue.request_pose.connect(pose)
	for i in 160:
		if not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(answer if h.dialogue._choice_options.size() == 3 else 0)
			continue
		if not h.dialogue.in_beat():
			said.append(h.dialogue._plain)
		h.dialogue.advance()
	T.ok(not h.dialogue.is_open(), "the conversation ends")
	h.dialogue.request_pose.disconnect(pose)
	return said


func _saved() -> GameStateData:
	return SaveSystem.load_state(SAVE)


func _answers(state: GameStateData) -> Array:
	return MEMORIES.filter(func(flag): return state.has_flag(flag))


## The five o'clock feed, if this save still has it to come.
func _feed(h: Harbour) -> Harbour:
	if not h.has_node("Feed"):
		return h
	var id := h.get_instance_id()
	h.get_node("Feed").auto = true
	h.get_node("Feed").fast = true
	return await _settled(id)


## From the kitchen to the bus stop.
func _catch_the_bus(h: Harbour) -> Harbour:
	h = await _feed(h)
	_read(h)
	h.dialogue_requested.emit("morning_ada_tea")
	_read(h)
	var id := h.get_instance_id()
	MapPassage.cross(h, "morning_bus")
	return await _settled(id)


func _check_room(h: Harbour, answer: String, msg: String) -> void:
	T.eq([h.map_id, Game.state.map], ["laundry_row", "laundry_row"], msg)
	T.eq([h.rook.frames_dir, h.wick.visible], [YOUNG, false], msg)
	var saved := _saved()
	T.eq([saved.map, _answers(saved)], ["laundry_row", [answer]], msg)
	for flag in ["long_opening", "prologue_pending", "funeral_pending", "packed_ticket"]:
		T.ok(saved.has_flag(flag), "%s: %s" % [msg, flag])
	T.ok(not saved.has_flag("prologue_done"), msg)


## Plays the first night. `until` stops early.
func _play_night(h: Harbour, until := "") -> Array:
	var night := h.get_node("Night")
	night.auto = true
	night.fast = true
	var heard := []
	h.dialogue.closed.connect(func(label): heard.append(label))
	for i in 9000:
		if not is_instance_valid(h) or tree.current_scene != h or (until != "" and until in heard):
			return heard
		await tree.process_frame
	T.ok(false, "the night never ended, after %s" % [heard])
	return heard


func _check_funeral(h: Harbour, answer: String, msg: String) -> void:
	T.eq(h.map_id, "churchyard", msg)
	T.ok(h.congregation and h.wick.visible and not h.has_node("Prologue") and not h.has_node("Night"), msg)
	T.eq(h.rook.frames_dir, "res://art/world/chars/rook", msg)
	var saved := _saved()
	var flags := saved.flags.keys()
	flags.sort()
	var expected := ["funeral_pending", "long_opening", "morning_began", "packed_ticket", "prologue_done", answer]
	expected.append_array(["fed_litter", "heard_pike"])
	expected.sort()
	T.eq(flags, expected, msg)
	T.eq([saved.map, saved.party.size(), saved.case_file.clues], ["churchyard", 1, []], msg)
	T.ok(not MapPassage.available("quay_road"), msg + ": no way round the funeral")


func _ride_home(h: Harbour, answer: String, choice: int) -> Harbour:
	for id in [LongOpening.CITY, LongOpening.FLAT, LongOpening.BUS]:
		T.eq(h.map_id, id)
		if not h.has_node("Years"):
			return h
		var saved := _saved()
		T.eq([saved.map, _answers(saved)], [id, [answer]])
		T.eq(saved.has_flag("heard_pike"), id == LongOpening.BUS)
		T.ok(saved.has_flag("prologue_pending") and not saved.has_flag("prologue_done"))
		var sound := h.get_node("HarbourSound") as HarbourSound
		if id == LongOpening.CITY:
			for at in [Vector3(4, 0, 3), Vector3(-7, 0, 7), Vector3(-15, 0, 12)]:
				T.eq(sound.boot_cue(at), "step_stone", "city cobbles at %s" % at)
			T.eq((h.get_node("Lights/Moon") as DirectionalLight3D).light_color, CityDawn.SUN, "part 5 opens at dawn")
			T.eq(sound.water.stream.resource_name, "city_street", "the city sounds like a city")
		elif id == LongOpening.FLAT:
			T.eq(sound.boot_cue(Vector3.ZERO), "step_wood")
		else:
			T.eq(sound.boot_cue(Vector3(-7, 0, 7)), "", "churchyard grass")
		var years := h.get_node("Years")
		if id == LongOpening.BUS:
			for frame in 300:
				if h.dialogue.is_open():
					break
				await tree.process_frame
			var memory := h.get_node("Memory")
			T.ok(years.shade.modulate.a < 0.01 and Game.busy)
			T.eq([h.rook.frames_dir, h.rook.pose], ["res://art/world/chars/rook", "kneel"])
			T.eq(h.rook.position, memory.RIDE)
			T.ok(h.wick.visible and not memory.basket.visible)
			T.ok(memory.ride.get_node("Lamp").visible and not memory.ride.get_node("Daylight").visible)
			T.ok(absf(memory._shade.modulate.a) < 0.01)
			T.ok(h.rig.global_position.distance_to(memory._stage(0.5)) < 0.01)
			T.ok(absf((h.rig.get_node("Camera") as Camera3D).fov - 14.5) < 0.01)
		years.auto = true
		years.fast = true
		years.pick = choice
		var old_id := h.get_instance_id()
		for frame in 7200:
			if not is_instance_valid(h) or tree.current_scene != h:
				break
			await tree.process_frame
		if is_instance_valid(h) and tree.current_scene == h:
			T.ok(false, "stuck in " + id)
			return h
		h = await _settled(old_id)
	return h


func test_every_goodbye_rides_to_laundry_row_and_on_to_the_funeral():
	var calls := ["What's that rattling?", "What's that thumping?", "I remembered my joke."]
	for goodbye in 3:
		var msg: String = MEMORIES[goodbye]
		_begin()
		var h := await _title("New Game")
		T.ok(Game.state.has_flag("long_opening"))
		h = await _catch_the_bus(h)
		T.ok(h.has_node("Prologue") and h.dialogue.is_open(), "the real goodbye")
		var stop := h.get_instance_id()
		var said := _read(h, goodbye)
		for part in ["@show_tickets", "@reach_in", "@paw_up", "You are.", "Want up?"]:
			T.ok(part in said, "%s: %s" % [msg, part])
		T.ok(not said.any(func(line): return "Nine years later" in line), "the years wait for the last bus")
		h = await _settled(stop)
		_check_room(h, msg, msg)
		var lines := []
		h.dialogue.closed.connect(func(label): lines.append(label))
		var room := h.get_instance_id()
		var heard := {}
		var night := h.get_node("Night")
		night.auto = true
		night.fast = true
		for i in 9000:
			if not is_instance_valid(h) or tree.current_scene != h:
				break
			if h.dialogue.is_open():
				heard[h.dialogue._plain] = true
			await tree.process_frame
		T.eq(lines.slice(-3), ["d4_lift", "d4_lift_again", "d4_call"], msg)
		for i in 3:
			T.eq(heard.has(calls[i]), i == goodbye, "%s on the phone: %s" % [msg, calls[i]])
		h = await _settled(room)
		h = await _ride_home(h, msg, goodbye)
		_check_funeral(h, msg, msg)
		T.ok(Game.story.ada_grave.any(func(op): return op.get("text", "") == "I never told you what Wick did last Sunday."))
		T.ok(Game.story.phone_memory.any(func(op): return op.get("text", "") == "I don't remember hanging up."))
		_end()


func test_quitting_in_laundry_row_starts_the_night_again_with_the_same_goodbye():
	for until in ["", "d4_start", "d4_bed", "d4_lift_again"]:
		var msg: String = "quit after " + until
		_begin()
		var h := await _title("New Game")
		h = await _catch_the_bus(h)
		var stop := h.get_instance_id()
		_read(h, 1)
		h = await _settled(stop)
		if until != "":
			await _play_night(h, until)
			await tree.process_frame
		T.eq(_saved().map, "laundry_row", msg)
		h = await _title("Continue")
		for i in 200:
			if h.dialogue.is_open():
				break
			await tree.process_frame
		_check_room(h, "miss_pups", msg)
		T.eq(h.dialogue._plain, "6 Laundry Row. Four flights up.", msg)
		T.ok(h.rook.position.distance_to(Vector3(2.7, 0, 1.2)) < 0.05, msg + ": back at the door")
		T.ok(not Game.state.flags.keys().any(func(flag): return flag.begins_with("d_s")), msg)
		T.ok(not MapPassage.available("go_down") or h.triggers().is_empty(), msg + ": no other way out")
		var room := h.get_instance_id()
		await _play_night(h)
		h = await _settled(room)
		T.eq([h.map_id, _answers(_saved())], [LongOpening.CITY, ["miss_pups"]])
		_end()


func test_quitting_at_the_stop_asks_again_and_keeps_the_longer_road():
	_begin()
	var h := await _title("New Game")
	h = await _catch_the_bus(h)
	for i in 80:
		if h.dialogue.choice_pending():
			break
		h.dialogue.advance()
	h.dialogue.choose(0)
	h.dialogue.advance()
	h = await _title("Continue")
	T.eq(_answers(Game.state), [])
	var stop := h.get_instance_id()
	_read(h, 2)
	h = await _settled(stop)
	_check_room(h, "miss_ada", "second try")
	_end()


func test_laundry_row_uses_the_builders_room():
	T.ok(not Game.MAPS.has("laundry_row") and Game.has_map("laundry_row"))
	T.eq(Game.map_path("laundry_row"), LongOpening.ROOM)
	# One source: the builder's room with nothing changed but its id.
	var scene := FileAccess.get_file_as_string(LongOpening.ROOM)
	T.ok('path="res://prologue/laundry.tscn"' in scene)
	T.eq([scene.count("[node "), scene.count("[sub_resource"), scene.count("[ext_resource")], [1, 0, 1])
	T.ok(Harbour.PLACES.has("laundry_row"))


func _write(flags: Array, map: String) -> void:
	var state := GameStateData.new()
	state.party.append(Creature.create("wick", 12))
	for flag in flags:
		state.set_flag(flag)
	state.map = map
	state.position = Vector3(1, 0, 1)
	T.eq(SaveSystem.save(state, SAVE), OK)


func test_c_never_opens_a_case_file_that_cannot_close():
	_begin()
	for flag in ["long_opening", "prologue_pending", "funeral_pending", "miss_ada"]:
		Game.state.set_flag(flag)
	T.eq(Game.travel("laundry_row", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	Game.busy = false
	T.ok(not h.case_ui.open() and not Game.busy)
	_end()


## Write the beta 2 fields directly. A change to today's writer must not
## change the input to this test. Each Continue plays into the next part.
func test_beta_2_continue_in_each_part_of_the_opening():
	var base := ["long_opening", "prologue_pending", "funeral_pending"]
	var hunt := base + ["fed_litter", "morning_began"]
	var stop := hunt + ["packed_ticket"]
	var city := stop + ["miss_pups"]
	for row in [
		["cottage", base + ["home_storm_done", "home_summer_done"], "d1_search", "Feed", "cottage"],
		["cottage", hunt, "", "", "churchyard"],
		["churchyard", stop, "morning_goodbye", "", "laundry_row"],
		["laundry_row", city + ["d_sitting"], "d4_start", "Night", "city_walk"],
		["city_walk", city + ["d_jean_away"], "d5_start", "Years", "city_flat"],
		["city_flat", city + ["postponed_visit"], "d6_start", "Years", "last_bus"],
		["last_bus", city + ["heard_pike"], "d7_bus", "Years", "churchyard"],
	]:
		_begin()
		var file := FileAccess.open(SAVE, FileAccess.WRITE)
		file.store_string(JSON.stringify({
			"version": 2, "map": row[0], "flags": row[1], "position": [-1.95, 0, -1.6], "facing": [0, -1],
			"party": [{"species_id": "wick", "level": 12, "xp": 1728, "hp": 35,
				"moves": ["lunge", "ember_flick", "low_growl", "black_flame"],
				"known": ["lunge", "ember_flick", "low_growl", "black_flame"], "trait": "low_light", "unseen": []}],
			"case_file": {"clues": [], "deductions": []},
		}))
		file.close()
		var h := await _title("Continue")
		T.eq(h.map_id, row[0])
		var id := h.get_instance_id()
		if row[2] == "":
			T.ok(not h.dialogue.is_open() and not Game.busy)
			T.ok(h.rook.position.distance_to(Vector3(-1.95, 0, -1.6)) < 0.1)
			h.dialogue_requested.emit("morning_ada_tea")
			_read(h)
			T.ok(MapPassage.available("morning_bus"))
			MapPassage.cross(h, "morning_bus")
		else:
			for frame in 600:
				if h.dialogue.is_open():
					break
				await tree.process_frame
			T.eq(h.dialogue._label, row[2], row[0])
			T.ok(not Game.state.has_flag("d_jean_away") and not Game.state.has_flag("d_sitting"))
			if row[3] == "":
				_read(h, 1)
			else:
				var director := h.get_node(row[3])
				director.auto = true
				director.fast = true
		h = await _settled(id)
		T.eq([h.map_id, _saved().map], [row[4], row[4]], row[0])
		T.ok(_saved().has_flag("fed_litter"))
		T.eq(_answers(_saved()), [] if row[0] == "cottage" else ["miss_pups"])
		T.eq(_saved().has_flag("prologue_done"), row[0] == "last_bus")
		_end()


func test_replay_from_the_title_remembers_the_last_goodbye_after_a_restart():
	for choice in 3:
		_begin()
		_write(["prologue_done", "long_opening", "heard_pike", "miss_pups"], "churchyard")
		var h := await _title("New Game")
		T.ok(h.get_node("Feed").replay != null)
		h = await _title("Continue")
		var feed := h.get_node("Feed")
		T.eq(feed.replay.last, 1)
		for frame in 120:
			if feed.replay.can_open():
				break
			await tree.process_frame
		T.ok(feed.replay.open())
		var id := h.get_instance_id()
		feed.replay.picked.emit(choice)
		h = await _settled(id)
		_check_funeral(h, MEMORIES[choice], "title skip")
		T.ok(Game.story.phone_memory.any(func(op): return op.get("text", "") == "I don't remember hanging up."))
		_end()


func test_postponed_visit_resumes_on_sunday_without_repeating_friday():
	_begin()
	_write(["long_opening", "prologue_pending", "funeral_pending", "miss_ada", "packed_ticket"], LongOpening.FLAT)
	var h := await _title("Continue")
	var years := h.get_node("Years")
	years.auto = true
	years.fast = true
	var heard := []
	h.dialogue.closed.connect(func(label): heard.append(label))
	for frame in 1800:
		if "d6_lead" in heard:
			break
		await tree.process_frame
	T.ok("d6_friday" in heard and "d6_lead" in heard)
	T.ok(_saved().has_flag("postponed_visit"))
	h = await _title("Continue")
	for frame in 300:
		if h.dialogue.is_open():
			break
		await tree.process_frame
	T.eq(h.dialogue._label, "d6_start")
	T.ok(h.get_node("World/Letter").visible and not h.has_node("Case"))
	T.eq(_answers(Game.state), ["miss_ada"])
	_end()


func test_chat_before_pikes_call_keeps_wick_on_the_bed():
	_begin()
	_write(["long_opening", "prologue_pending", "funeral_pending", "miss_ada", "packed_ticket", "postponed_visit"], LongOpening.FLAT)
	var h := await _title("Continue")
	var years := h.get_node("Years")
	years.auto = true
	years.fast = true
	for frame in 3000:
		if years.spots.has("d6_pike"):
			break
		await tree.process_frame
	years.auto = false
	years._auto_stop()
	T.ok(years.spots.has("d6_pike"))
	var bed := h.wick.position
	h.dialogue_requested.emit("wick_idle")
	T.ok("It's not Sunday." in _read(h))
	h.dialogue_requested.emit("d6_pike")
	T.eq(h.dialogue._label, "d6_pike")
	h.dialogue.advance()
	T.eq([h.wick.position, h.wick.pose], [bed, "alert"])
	_end()


func test_puppy_light_turns_with_her_on_the_first_night():
	_begin()
	_write(["long_opening", "prologue_pending", "funeral_pending", "miss_ada", "packed_ticket"], LongOpening.LAUNDRY)
	var h := await _title("Continue")
	var night := h.get_node("Night")
	night.auto = true
	night.fast = true
	for frame in 1800:
		if night.pup and night.pup.flip_h:
			break
		await tree.process_frame
	T.ok(night.pup.flip_h)
	var light := night.pup.get_node("TailLight") as OmniLight3D
	T.eq(light.position, Vector3(WorldScale.px(16), WorldScale.px(21), 0.1))
	_end()
