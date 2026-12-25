extends RefCounted
## The skip panel in the first scene of New Game.

const Replay := preload("res://prologue/replay.gd")
const DONE := "user://test_opening_replay_done.json"
var tree := Engine.get_main_loop() as SceneTree
var rig := preload("res://tests/integration/test_long_opening.gd").new()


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


func _start(flags := []) -> Node:
	rig._begin()
	if not flags.is_empty():
		rig._write(flags + ["long_opening", "heard_pike"], "churchyard")
	var h := await rig._title("New Game")
	for i in 600:
		if h.dialogue.is_open():
			break
		await tree.process_frame
	T.ok(h.dialogue.is_open())
	return h.get_node("Feed")


func _press(action: String) -> void:
	for i in 2:
		await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	for i in 3:
		await tree.process_frame


func _finish() -> void:
	rig._end()
	for path in [DONE, DONE + SaveSystem.PREV, DONE + ".unreadable"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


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
	var feed := await _start()
	T.ok(feed.replay == null)
	T.ok(not feed.has_node("Replay"))
	T.eq(feed.room.dialogue._plain, "Greyhallow. Rook is six. It's been a year since they came to live with Aunt Ada.")
	_finish()
	feed = await _start(["morning_began", "packed_ticket", "miss_pups"])
	T.ok(feed.replay == null, "an unfinished prologue is not a finished one")
	_finish()


func test_back_opens_it_and_every_way_back_returns_to_the_same_line():
	var feed := await _start(["prologue_done", "miss_pups"])
	var box: DialogueBox = feed.room.dialogue
	var r = feed.replay
	T.ok(not r.is_open(), "nothing asks by itself")
	box._text.visible_characters = -1
	var before: Dictionary = Game.state.to_dict()
	var saved := FileAccess.get_file_as_string(Game.save_path)
	for back in ["cancel", "pause", "confirm"]:
		await _press("cancel")
		T.ok(r.is_open() and r._root.visible, "open before " + back)
		T.eq(r._menu.items, Replay.answers() + ["Keep playing"])
		T.eq([r._menu.index, r._tag.visible], [1, true], "last time's answer")
		T.ok(box.process_mode == Node.PROCESS_MODE_DISABLED and Game.busy)
		if back == "confirm":
			r._menu.index = 3
		await _press(back)
		T.ok(not r.is_open() and not r._root.visible, "closed by " + back)
		T.eq(box._plain, "Greyhallow. Rook is six. It's been a year since they came to live with Aunt Ada.", "still on the first line after " + back)
		T.ok(box.is_open() and box.process_mode == Node.PROCESS_MODE_INHERIT and Game.busy)
		T.ok(not feed.room.pause_menu.is_open())
	T.eq(Game.state.to_dict(), before)
	T.eq(FileAccess.get_file_as_string(Game.save_path), saved)
	# And the scene carries on from there.
	box.advance()
	T.eq(box._plain, "Rook? Did the thunder wake you? Mind the last step. I've left my boots there again.")
	_finish()


func test_closing_the_log_does_not_offer_the_skip():
	var feed := await _start(["prologue_done"])
	var box: DialogueBox = feed.room.dialogue
	await _press("log")
	T.ok(box.past.is_open())
	await _press("cancel")
	T.ok(not box.past.is_open() and not feed.replay.is_open(), "one Back closes the log and no more")
	await _press("cancel")
	T.ok(feed.replay.is_open())
	await _press("log")
	T.ok(not box.past.is_open(), "no log behind the skip menu")
	_finish()


func test_it_also_waits_for_a_free_rook_and_stays_out_of_the_pause_menu():
	var feed := await _start(["prologue_done"])
	var r = feed.replay
	T.eq(r.last, -1)
	for i in 20:
		if feed.room.dialogue.choice_pending():
			feed.room.dialogue.choose(0)
		elif feed.room.dialogue.is_open():
			feed.room.dialogue.advance()
	await tree.process_frame
	T.ok(not Game.busy and r.can_open())
	T.ok(feed.room.pause_menu.open())
	T.ok(not r.can_open())
	await _press("cancel")
	T.ok(not feed.room.pause_menu.is_open() and not r.is_open(), "one Back closes the pause menu and no more")
	await _press("cancel")
	T.ok(r.is_open() and Game.busy)
	T.eq([r._menu.index, r._tag.visible], [0, false], "no answer to remember")
	await _press("cancel")
	T.ok(not r.is_open() and not Game.busy, "Rook can walk again")
	Game.busy = true
	T.ok(not r.can_open(), "not while the scene is moving someone")
	Game.busy = false
	feed._withdraw_skip()
	await tree.process_frame
	T.ok(not feed.has_node("Replay"), "gone by the end of the scene")
	_finish()


## The whole first scene at reading speed, asking on every frame.
func test_it_never_opens_in_the_middle_of_a_move():
	var feed := await _start(["prologue_done"])
	var r = feed.replay
	r.set_process(false) # Auto advances the scene without choosing Skip.
	feed.auto = true
	var open_to := {}
	var held := {"beat": 0, "lift": 0, "stairs": 0, "litter": 0, "slide": 0}
	for i in 54000:
		if not is_instance_valid(feed) or not feed.replay:
			break
		var room: Harbour = feed.room
		var litter := room.get_children().filter(func(n): return n.has_method("call_in"))
		var why := ""
		if room.dialogue.in_beat():
			why = "beat"
		if feed._gesture and feed._gesture.is_running():
			why = "lift" if feed.props.has("Bundle") else "beat"
		elif feed._exit and feed._exit.is_running():
			why = "stairs"
		elif feed._sliding and feed._sliding.is_running():
			why = "slide"
		elif not litter.is_empty() and litter[0].is_moving() and feed.ended == "d1_bottles" and not room.dialogue.is_open():
			why = "litter"
		if why != "":
			held[why] += 1
			if r.can_open():
				T.ok(false, "it opens during a " + why)
				break
		elif r.can_open():
			open_to[feed.ended] = true
		await tree.process_frame
	for why: String in held:
		T.ok(held[why] > 0, "the scene has a %s to wait for" % why)
	for label in ["", "d1_storm", "d1_summer", "d1_search", "d1_evening", "d1_chair", "d1_basket", "d1_coat", "d1_packing", "d1_start", "d1_bottles", "d1_count", "d1_table"]:
		T.ok(open_to.has(label), "it opens after '%s'" % label)
	_finish()


func test_the_sitting_tip_makes_way_for_the_panel():
	var feed := await _start(["prologue_done"])
	feed.hint.modulate.a = 1.0
	await _press("cancel")
	T.ok(feed.replay.is_open() and not feed.hint.visible)
	await _press("cancel")
	T.ok(feed.hint.visible)
	# Held down, or pressed again at once, Back never bounces it back open.
	Input.action_press("cancel")
	for i in 3:
		await tree.process_frame
	T.ok(feed.replay.is_open())
	Input.action_release("cancel")
	await tree.process_frame
	Input.action_press("cancel")
	for i in 30:
		await tree.process_frame
		T.ok(i < 2 or not feed.replay.is_open(), "held")
	Input.action_release("cancel")
	_finish()


func test_prior_saves_are_read_and_never_written():
	var cases := [
		[["prologue_done", "miss_kettle"], {}, {"goodbye": 0}],
		[["morning_began", "packed_ticket"], {}, {}],
		[["prologue_done", "miss_ada"], {"version": 99}, {}],
		[["prologue_done", "miss_ada"], {"party": []}, {}],
	]
	for c: Array in cases:
		_write(DONE, c[0], c[1])
		var before := FileAccess.get_file_as_bytes(DONE)
		T.eq(Replay.recall(["", "user://no_such_save.json", DONE]), c[2], str(c))
		T.eq(FileAccess.get_file_as_bytes(DONE), before, "untouched")
	var f := FileAccess.open(DONE, FileAccess.WRITE)
	f.store_string("{not a save")
	f.close()
	T.eq(Replay.recall([DONE]), {})
	# The skip menu's memory is an ordinary save.
	for goodbye in [-1, 0, 1, 2]:
		Replay.remember(DONE, goodbye)
		T.eq(Replay.recall([DONE]), {"goodbye": goodbye})
	_finish()
