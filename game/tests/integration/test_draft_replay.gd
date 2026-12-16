extends RefCounted
## The rehearsal's way straight to the funeral, for players who have been
## there before: who is offered it, the way back, and the save it leaves.

const Replay := preload("res://prologue/replay.gd")
const SAVE := "user://test_draft_replay.json"
const DONE := "user://test_draft_replay_done.json"

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story


func _write(path: String, flags: Array, more := {}) -> void:
	var state := GameStateData.new()
	state.party.append(Creature.create("wick", 12))
	for flag in flags:
		state.set_flag(flag)
	var data := state.to_dict()
	data.merge(more, true)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


## Part 1 up to its first line, with `flags` in an earlier save.
func _start(flags := [], forced := false) -> Node:
	Game.story = old_story.duplicate()
	if not flags.is_empty():
		_write(DONE, flags)
	var draft = load("res://tools/draft/draft.gd").new()
	draft.auto = true
	draft.known = [DONE]
	draft.offer = forced
	tree.root.add_child(draft)
	draft.set_physics_process(false)
	# Auto would press the keys itself, and these tests are about the keys.
	if draft.replay:
		draft.replay.set_process(false)
	for i in 600:
		if draft.room and is_instance_valid(draft.room) and draft.room.dialogue.is_open():
			return draft
		await tree.process_frame
	T.ok(false, "the first scene never started")
	return draft


## As if a person were playing. Only for a few frames, and only once the draft
## has its own save path: nothing here may start a manual draft.
func _press(draft: Node, action: String) -> void:
	draft.auto = false
	draft.replay.set_process(true)
	for i in 2:
		await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	for i in 3:
		await tree.process_frame
	if is_instance_valid(draft):
		draft.auto = true


func _finish(draft: Node = null) -> void:
	if draft and is_instance_valid(draft):
		draft.free()
	for node in tree.root.get_children():
		if node.name.begins_with("Draft"):
			node.free()
	if tree.current_scene:
		tree.current_scene.free()
	for path in [SAVE, SAVE + SaveSystem.PREV, DONE, DONE + SaveSystem.PREV, DONE + ".v1", DONE + ".unreadable"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


func test_the_panel_lists_the_answers_the_bus_stop_gives():
	var said := Replay.answers()
	T.eq(said.size(), 3)
	T.ok(said[0].begins_with("The kettle") and said[1].begins_with("All those paws") and said[2] == "You.")
	for op: Dictionary in Game.story.morning_goodbye:
		if op.op != "choice":
			continue
		for i in 3:
			var runner := DlgRunner.new(Game.story, GameStateData.new())
			T.ok(runner.start(op.options[i].label))
			runner.next()
			T.eq(Replay.goodbye_in(runner._state), i, "the same order as the flags")


func test_a_first_player_is_never_told_about_the_funeral():
	var draft := await _start()
	T.ok(draft.replay == null)
	T.ok(not draft.has_node("Replay"))
	T.eq(draft.room.dialogue._plain, "Greyhallow. Rook is six. It's been a year since they came to live with Aunt Ada.")
	_finish(draft)
	draft = await _start(["morning_began", "packed_ticket", "miss_pups"])
	T.ok(draft.replay == null, "an unfinished prologue is not a finished one")
	_finish(draft)
	draft = await _start([], true)
	T.ok(draft.replay != null and draft.replay.last == -1, "--replay offers it anyway")
	_finish(draft)


func test_x_opens_it_and_every_way_back_returns_to_the_same_line():
	var draft := await _start(["prologue_done", "miss_pups"])
	var box: DialogueBox = draft.room.dialogue
	var r = draft.replay
	T.ok(not r.is_open(), "nothing asks by itself")
	box._text.visible_characters = -1
	var before: Dictionary = Game.state.to_dict()
	var saved := FileAccess.get_file_as_string(Game.save_path)
	for back in ["cancel", "pause", "confirm"]:
		await _press(draft, "cancel")
		T.ok(r.is_open() and r._root.visible, "open before " + back)
		T.eq(r._menu.items, Replay.answers() + ["Keep playing"])
		T.eq([r._menu.index, r._tag.visible], [1, true], "last time's answer")
		T.ok(box.process_mode == Node.PROCESS_MODE_DISABLED and Game.busy)
		if back == "confirm":
			r._menu.index = 3
		await _press(draft, back)
		T.ok(not r.is_open() and not r._root.visible, "closed by " + back)
		T.eq(box._plain, "Greyhallow. Rook is six. It's been a year since they came to live with Aunt Ada.", "still on the first line after " + back)
		T.ok(box.is_open() and box.process_mode == Node.PROCESS_MODE_INHERIT and Game.busy)
		T.ok(not draft.room.pause_menu.is_open())
	T.eq(Game.state.to_dict(), before)
	T.eq(FileAccess.get_file_as_string(Game.save_path), saved)
	# And the scene carries on from there.
	box.advance()
	T.eq(box._plain, "Rook? Did the thunder wake you? Mind the last step. I've left my boots there again.")
	_finish(draft)


func test_closing_the_log_does_not_offer_the_skip():
	var draft := await _start(["prologue_done"])
	var box: DialogueBox = draft.room.dialogue
	await _press(draft, "log")
	T.ok(box.past.is_open())
	await _press(draft, "cancel")
	T.ok(not box.past.is_open() and not draft.replay.is_open(), "one X closes the log and no more")
	await _press(draft, "cancel")
	T.ok(draft.replay.is_open())
	await _press(draft, "log")
	T.ok(not box.past.is_open(), "no log behind the skip menu")
	_finish(draft)


func test_it_also_waits_for_a_free_rook_and_stays_out_of_the_pause_menu():
	var draft := await _start(["prologue_done"])
	var r = draft.replay
	T.eq(r.last, -1)
	for i in 20:
		if draft.room.dialogue.choice_pending():
			draft.room.dialogue.choose(0)
		elif draft.room.dialogue.is_open():
			draft.room.dialogue.advance()
	await tree.process_frame
	T.ok(not Game.busy and r.can_open())
	T.ok(draft.room.pause_menu.open())
	T.ok(not r.can_open())
	await _press(draft, "cancel")
	T.ok(not draft.room.pause_menu.is_open() and not r.is_open(), "one X closes the pause menu and no more")
	await _press(draft, "cancel")
	T.ok(r.is_open() and Game.busy)
	T.eq([r._menu.index, r._tag.visible], [0, false], "no answer to remember")
	await _press(draft, "cancel")
	T.ok(not r.is_open() and not Game.busy, "Rook can walk again")
	Game.busy = true
	T.ok(not r.can_open(), "not while the scene is moving someone")
	Game.busy = false
	draft._withdraw_skip()
	await tree.process_frame
	T.ok(not draft.has_node("Replay"), "gone by the end of the scene")
	_finish(draft)


## The whole first scene at reading speed, asking on every frame.
func test_it_never_opens_in_the_middle_of_a_move():
	var draft := await _start(["prologue_done"])
	var r = draft.replay
	draft.set_physics_process(true)
	var open_to := {}
	var held := {"beat": 0, "lift": 0, "stairs": 0, "litter": 0, "slide": 0}
	for i in 54000:
		if draft.part != 1 or not draft.replay:
			break
		var room: Harbour = draft.room
		var litter := room.get_children().filter(func(n): return n.has_method("call_in"))
		var why := ""
		if room.dialogue.in_beat():
			why = "beat"
		if draft._gesture and draft._gesture.is_running():
			why = "lift" if draft.props.has("Bundle") else "beat"
		elif draft._exit and draft._exit.is_running():
			why = "stairs"
		elif draft._sliding and draft._sliding.is_running():
			why = "slide"
		elif not litter.is_empty() and litter[0].is_moving() and draft.ended == "d1_bottles" and not room.dialogue.is_open():
			why = "litter"
		if why != "":
			held[why] += 1
			if r.can_open():
				T.ok(false, "it opens during a " + why)
				break
		elif r.can_open():
			open_to[draft.ended] = true
		await tree.process_frame
	for why: String in held:
		T.ok(held[why] > 0, "the scene has a %s to wait for" % why)
	for label in ["", "d1_storm", "d1_summer", "d1_search", "d1_evening", "d1_chair", "d1_basket", "d1_coat", "d1_packing", "d1_start", "d1_bottles", "d1_count", "d1_table"]:
		T.ok(open_to.has(label), "it opens after '%s'" % label)
	_finish(draft)


func test_the_sitting_tip_makes_way_for_the_panel():
	var draft := await _start(["prologue_done"])
	draft.hint.modulate.a = 1.0
	await _press(draft, "cancel")
	T.ok(draft.replay.is_open() and not draft.hint.visible)
	await _press(draft, "cancel")
	T.ok(draft.hint.visible)
	# Held down, or pressed again at once, X never bounces it back open.
	draft.auto = false
	Input.action_press("cancel")
	for i in 3:
		await tree.process_frame
	T.ok(draft.replay.is_open())
	Input.action_release("cancel")
	await tree.process_frame
	Input.action_press("cancel")
	for i in 30:
		await tree.process_frame
		T.ok(i < 2 or not draft.replay.is_open(), "held")
	Input.action_release("cancel")
	draft.auto = true
	_finish(draft)


func _next_map(old_id: int) -> Harbour:
	for i in 900:
		var h := tree.current_scene as Harbour
		if h and h.get_instance_id() != old_id and h.is_node_ready() and not tree.root.has_node("MapPassage"):
			return h
		await tree.process_frame
	T.ok(false, "the funeral never opened")
	return null


func _saved(path: String) -> Dictionary:
	var data := SaveSystem.load_state(path).to_dict()
	data.flags.sort()
	# What Rook looked at on the way, which a skip rightly has none of.
	data.erase("looked")
	return data


## The funeral save the unchanged New Game makes.
func _new_game(goodbye: int) -> Dictionary:
	Game.story = old_story
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()
	for flag in ["prologue_pending", "funeral_pending", "morning_began", "packed_ticket"]:
		Game.state.set_flag(flag)
	T.eq(Game.travel("churchyard", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	var old_id := h.get_instance_id()
	for i in 96:
		if not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(goodbye if h.dialogue._choice_options.size() == 3 else 0)
		else:
			h.dialogue.advance()
	await _next_map(old_id)
	var out := _saved(SAVE)
	_finish()
	return out


func test_all_three_answers_leave_the_save_new_game_leaves():
	for goodbye in 3:
		var normal := await _new_game(goodbye)
		T.ok(Replay.MEMORIES[goodbye] in normal.flags and "prologue_done" in normal.flags)
		# A different answer last time must not survive this one.
		var draft := await _start(["prologue_done", Replay.MEMORIES[(goodbye + 1) % 3], "d_auto_low", "draft"])
		var old_id: int = draft.room.get_instance_id()
		draft.finished = DONE
		T.ok(draft.replay.open())
		draft.replay._menu.index = goodbye
		draft.replay._chosen(draft.replay._menu.selected())
		var next: Node = tree.root.get_child(-1)
		T.ok(next != draft and next.skip and next.auto)
		var h := await _next_map(old_id)
		T.eq(h.map_id, "churchyard")
		T.ok(not h.has_node("Prologue") and h.congregation and h.wick.visible)
		T.eq(h.rook.frames_dir, "res://art/world/chars/rook")
		T.ok(not is_instance_valid(draft), "the first scene is gone")
		var save := _saved(Game.save_path)
		T.eq(save.log, [], "nobody heard the scenes that were skipped")
		T.ok(not normal.log.is_empty())
		save.log = normal.log
		T.eq(save, normal)
		for flag: String in save.flags:
			T.ok(not (flag == "draft" or flag == "prologue_pending" or flag.begins_with("d_")), flag)
		T.eq(Replay.recall([DONE]), {"goodbye": goodbye}, "remembered for next time")
		# Continue reads it like any other save.
		T.ok(Game.continue_game())
		T.eq([Game.state.map, Replay.goodbye_in(Game.state)], ["churchyard", goodbye])
		_finish(next)


func _hear(label: String) -> String:
	var runner := DlgRunner.new(Game.story, Game.state)
	T.ok(runner.start(label), label)
	var lines := []
	for i in 64:
		var event := runner.next()
		match event.t:
			"end": return "\n".join(lines)
			"choice": runner.choose(0)
			"line", "narr": lines.append(event.text)
	T.ok(false, "unclosed " + label)
	return ""


func test_the_skipped_save_gets_its_own_callbacks_at_home():
	var steps := ["rattle from the kitchen", "scramble of paws", "leaving room for one more"]
	var tea := ["twist of paper", "Four flights in the city", "She'd remembered her joke"]
	for goodbye in 3:
		Game.story = old_story.duplicate()
		var next = load("res://tools/draft/draft.gd").new()
		next.auto = true
		next.skip = true
		next.goodbye = goodbye
		var old_id := tree.current_scene.get_instance_id() if tree.current_scene else 0
		tree.root.add_child(next)
		next.set_physics_process(false)
		await _next_map(old_id)
		T.ok(Game.continue_game())
		for label in ["ada_grave", "intro"]:
			_hear(label)
		var home := _hear("ada_homecoming")
		var kettle := _hear("ada_tea")
		for i in 3:
			T.eq(steps[i] in home, i == goodbye, steps[i])
			T.eq(tea[i] in kettle, i == goodbye, tea[i])
		_finish(next)


func test_old_saves_are_read_and_never_written():
	var cases := [
		# From before the goodbye was remembered.
		[["prologue_done", "funeral_pending"], {}, {"goodbye": -1}],
		# From before there was a prologue at all.
		[["intro_done", "wick_bus_ride"], {}, {}],
		[["prologue_done", "miss_kettle"], {"version": 1, "cell": [3, 4]}, {"goodbye": 0}],
		# An early rehearsal, which kept its own flags.
		[["prologue_done", "miss_pups", "d_auto_low", "d_auto_d5_tell"], {}, {"goodbye": 1}],
		[["prologue_done", "miss_ada"], {"version": 99}, {}],
		[["prologue_done", "miss_ada"], {"party": []}, {}],
	]
	for c: Array in cases:
		_write(DONE, c[0], c[1])
		var before := FileAccess.get_file_as_bytes(DONE)
		T.eq(Replay.recall(["", "user://no_such_save.json", DONE]), c[2], str(c))
		T.eq(FileAccess.get_file_as_bytes(DONE), before, "untouched")
		T.ok(not FileAccess.file_exists(DONE + ".v1"))
	var f := FileAccess.open(DONE, FileAccess.WRITE)
	f.store_string("{not a save")
	f.close()
	T.eq(Replay.recall([DONE]), {})
	# The rehearsal's own memory is an ordinary save.
	for goodbye in [-1, 0, 1, 2]:
		Replay.remember(DONE, goodbye)
		T.eq(Replay.recall([DONE]), {"goodbye": goodbye})
	_finish()


func test_automated_runs_neither_ask_nor_tell_the_players_saves():
	var draft = load("res://tools/draft/draft.gd").new()
	T.eq([draft.known, draft.finished, draft.offer, draft.skip], [[], "", false, false])
	# This instance never enters the tree. Parent its UI and audio before freeing it.
	draft._set_up()
	draft.free()
