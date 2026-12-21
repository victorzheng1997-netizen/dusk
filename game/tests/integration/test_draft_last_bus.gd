extends RefCounted
## Part 7 of the rehearsal: the same seat nine years on, the save it hands to
## the funeral, and what Chapter 1 says afterwards to each goodbye.

const FLAGS := ["miss_kettle", "miss_pups", "miss_ada"]
const SAVE := "user://test_draft_last_bus.json"

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story


## The rehearsal's words over a copy of the real story.
func _words() -> void:
	Game.story = old_story.duplicate()
	var extra := DlgParser.parse(FileAccess.get_file_as_string("res://prologue/opening.dlg"))
	Game.story.merge(extra.nodes, true)


func _start(goodbye := 2) -> Node:
	Game.story = old_story.duplicate()
	var draft = load("res://tools/draft/draft.gd").new()
	draft.auto = true
	draft.first = 7
	draft.goodbye = goodbye
	tree.root.add_child(draft)
	draft.set_physics_process(false)
	for i in 600:
		if draft.room and is_instance_valid(draft.room) and draft.room.dialogue.is_open():
			return draft
		await tree.process_frame
	T.ok(false, "the last bus never started")
	return draft


func _finish(draft: Node = null) -> void:
	# Before its report, which would quit the test run.
	if draft:
		draft.free()
	if tree.current_scene:
		tree.current_scene.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


func test_the_last_bus_opens_on_the_seat_the_first_one_left():
	var draft := await _start()
	var h: Harbour = draft.room
	var memory: Node = h.get_node("Memory")
	T.ok(draft.shade.modulate.a < 0.01, "the curtain is up before the words")
	T.ok(Game.busy)
	T.eq([h.rook.frames_dir, h.rook.pose], ["res://art/world/chars/rook", "kneel"])
	T.eq(h.rook.position, memory.RIDE)
	T.ok(h.wick.visible and not memory.basket.visible)
	T.ok(memory.ride.get_node("Lamp").visible and not memory.ride.get_node("Daylight").visible, "night")
	T.ok(absf(memory._shade.modulate.a) < 0.01)
	# The lap gesture leaves the camera here in part 3.
	T.ok(h.rig.global_position.distance_to(memory._stage(0.5)) < 0.01, "the same framing")
	T.ok(absf((h.rig.get_node("Camera") as Camera3D).fov - 14.5) < 0.01)
	_finish(draft)


func test_rapid_confirm_hands_every_goodbye_to_an_untouched_funeral():
	for goodbye in 3:
		var draft := await _start(goodbye)
		var before: Harbour = draft.room
		var old_id := before.get_instance_id()
		var read := []
		for i in 12:
			if not before.dialogue.is_open():
				break
			if not before.dialogue.in_beat():
				read.append(before.dialogue._plain)
			before.dialogue.advance()
		T.ok("The last bus back to Greyhallow." in read)
		T.eq(before.wick.pose, "chin")
		T.ok(is_equal_approx(before.wick.position.x - before.rook.position.x, WorldScale.px(57)), "chin on the knee before the fade")
		for i in 200:
			if tree.current_scene and tree.current_scene.get_instance_id() != old_id:
				break
			await tree.process_frame
		var h := tree.current_scene as Harbour
		T.eq(h.map_id, "churchyard")
		T.ok(not h.has_node("Memory") and not h.has_node("Prologue"))
		T.ok(h.get_node("World/Bus").visible and h.wick.visible and h.congregation)
		T.eq(h.rook.frames_dir, "res://art/world/chars/rook")
		T.ok(Game.busy and not h.dialogue.is_open(), "the arrival shot has the controls")
		var saved := SaveSystem.load_state(Game.save_path)
		var flags := saved.flags.keys()
		flags.sort()
		var expected := ["funeral_pending", "packed_ticket", "prologue_done", FLAGS[goodbye]]
		expected.sort()
		T.eq(flags, expected)
		T.eq([saved.case_file.clues, saved.party.size(), saved.party[0].species_id], [[], 1, "wick"])
		_finish(draft)


func _hear(label: String, choice := 0) -> Array:
	var runner := DlgRunner.new(Game.story, Game.state)
	T.ok(runner.start(label), label)
	var lines := []
	for i in 64:
		var event := runner.next()
		match event.t:
			"end": return lines
			"choice": runner.choose(choice)
			"line", "narr": lines.append(event.text)
	T.ok(false, "unclosed " + label)
	return lines


func _has(lines: Array, words: String) -> bool:
	return lines.any(func(l): return words in l)


func test_chapter_one_answers_each_goodbye_and_the_silence():
	_words()
	var steps := ["rattle from the kitchen", "scramble of paws", "leaving room for one more"]
	var tea := ["twist of paper", "Four flights in the city", "She'd remembered her joke"]
	for goodbye in 3:
		for quiet in 2:
			Game.new_game()
			for flag in ["packed_ticket", "prologue_done", "funeral_pending", "bus_arrived", "service_done", FLAGS[goodbye]]:
				Game.state.set_flag(flag)
			var grave := _hear("ada_grave", quiet)
			T.ok(_has(grave, "I never told you what Wick did last Sunday."))
			T.eq(_has(grave, "straight to the front door"), quiet == 0)
			T.eq(_has(grave, "three descending notes"), quiet == 1)
			T.eq(Game.state.has_flag("told_ada"), quiet == 0)
			T.eq(Game.state.has_flag("sat_with_wick"), quiet == 1, "saying nothing is remembered too")
			T.ok(Game.state.has_flag("farewell"))
			var quay := _hear("intro")
			T.ok(_has(quay, "I don't remember hanging up."))
			T.ok(not _has(quay, "4:10"), "the player has already heard the call")
			T.ok(Game.state.has_flag("intro_done"))
			# Later scenes follow what Rook said at the grave.
			var gull := _hear("gull_trust")
			T.eq([_has(gull, "Like me at the front door."), _has(gull, "Ada's three notes")], [quiet == 0, quiet == 1])
			var home := _hear("ada_homecoming")
			var kettle := _hear("ada_tea")
			for i in 3:
				T.eq(_has(home, steps[i]), i == goodbye, steps[i])
				T.eq(_has(kettle, tea[i]), i == goodbye, tea[i])
	_finish()


## The rewritten grave on the real hill, read as fast as Confirm allows.
func test_the_grave_plays_both_replies_on_the_hill():
	for quiet in 2:
		_words()
		Game.busy = false
		Game.save_path = SAVE
		Game.new_game()
		for flag in ["packed_ticket", "prologue_done", "funeral_pending", "bus_arrived", "service_done", "miss_ada"]:
			Game.state.set_flag(flag)
		T.eq(Game.travel("churchyard", Vector3(5, 0, 1), Vector2.UP), OK)
		await tree.scene_changed
		var h := tree.current_scene as Harbour
		T.ok(not h.dialogue.is_open())
		h.dialogue_requested.emit("ada_grave")
		T.ok(h.dialogue.is_open())
		for i in 60:
			if not h.dialogue.is_open():
				break
			if h.dialogue.choice_pending():
				h.dialogue.choose(quiet)
			else:
				h.dialogue.advance()
		T.ok(not h.dialogue.is_open() and not Game.busy)
		T.ok(MapPassage.available("quay_road"), "the road down opens")
		var saved := SaveSystem.load_state(SAVE)
		T.eq([saved.has_flag("told_ada"), saved.has_flag("sat_with_wick")], [quiet == 0, quiet == 1])
		T.ok(saved.has_flag("farewell") and saved.has_flag("miss_ada"))
		_finish()
