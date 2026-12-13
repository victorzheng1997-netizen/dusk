extends SceneTree
## Fresh processes for starting, continuing outside and resuming in the bedrooms, marsh, yard and office.
## Deliberately use no project classes. All game logic must load from the pack.


func _init() -> void:
	_run.call_deferred()


func _ticks(count: int) -> void:
	for i in count:
		await process_frame


func _press(action: String) -> void:
	await process_frame
	Input.action_press(action)
	await process_frame
	Input.action_release(action)
	await process_frame


func _failed(reason: String) -> void:
	printerr("Pack check failed: ", reason)
	quit(1)


func _finish_lines() -> void:
	for i in 60:
		if not current_scene.dialogue.is_open():
			return
		if current_scene.dialogue.choice_pending():
			current_scene.dialogue.choose(0)
		else:
			await _press("confirm")


func _use(at: Vector3, look: Vector3) -> void:
	current_scene.rook.position = at
	current_scene.rook.face_toward(at + look)
	await _press("confirm")
	await _ticks(55)


func _fight(at: Vector3, seed_value: int, move: int) -> void:
	var h := current_scene
	h.battle.autoplay = true
	h.battle.autoplay_move = move
	h.battle.battle_seed = seed_value
	h.battle.text_time = 0
	await _use(at, Vector3.RIGHT)
	for i in 1600:
		if not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(0)
		else:
			h.dialogue.advance()
		await process_frame


func _run() -> void:
	var home := OS.get_environment("DUSK_CHECK_HOME")
	if home.is_empty() or not OS.get_user_data_dir().begins_with(home + "/"):
		_failed("expected an isolated home")
		return
	var game := root.get_node("Game")
	if not game.story.has_all(["before_we_left", "morning_goodbye", "arrival", "eulogy", "ada_grave", "intro", "kit", "ada_homecoming", "ada_note", "rook_photo",
			"bryony", "lettie", "deduce_d_alibi", "bed_claimed", "marsh_arrival", "wild_tinclaw", "wild_haarmoth",
			"ferris", "gate_win", "deduce_d_shift", "tide_staff", "pike", "ring", "ledger",
			"last_page", "deduce_d_payoff", "doorway"]) or not game.story_errors.is_empty():
		_failed("missing or broken story")
		return
	var item := OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://ui/title_screen.tscn")
	await _ticks(10)
	if item in ["Opening", "Resume"]:
		await _opening(game, item)
		return
	if current_scene.selected_item() != ("Continue" if item in ["Bedroom", "Inn", "Marsh", "Cannery", "Office"] else item):
		_failed("expected " + item)
		return
	await _press("confirm")
	await _ticks(85)
	var h := current_scene
	if not h.has_node("HarbourSound"):
		_failed("title did not open the harbour")
		return
	if item == "New Game":
		await _finish_lines()
		if h.map_id != "cottage" or not game.state.has_flag("morning_began"):
			_failed("morning in the kitchen")
			return
		await _use(Vector3(-4.24,0,2.35), Vector3.FORWARD)
		await _finish_lines()
		if not game.state.has_flag("packed_ticket"):
			_failed("bus ticket")
			return
		await _use(Vector3(0,0,2.79), Vector3.BACK)
		await _finish_lines()
		await _ticks(300)
		h = current_scene
		await _finish_lines()
		if not game.state.has_flag("prologue_done") or not game.state.has_flag("miss_kettle"):
			_failed("morning departure")
			return
		if h.map_id != "churchyard" or not game.state.has_flag("bus_arrived"):
			_failed("bus arrival")
			return
		await _use(Vector3(0,0,-4.4), Vector3.FORWARD)
		await _finish_lines()
		if current_scene.map_id != "chapel" or not game.state.has_flag("service_done"):
			_failed("chapel service")
			return
		await _use(Vector3(0,0,5.06), Vector3.BACK)
		await _use(Vector3(7,0,-0.85), Vector3.FORWARD)
		await _finish_lines()
		if not game.state.has_flag("farewell"):
			_failed("graveside")
			return
		await _use(Vector3(0,0,6.13), Vector3.BACK)
		h = current_scene
		await _finish_lines()
		if not game.state.has_flag("intro_done"):
			_failed("opening dialogue did not end")
			return
		Input.action_press("move_right")
		await _ticks(32)
		Input.action_release("move_right")
		await _ticks(15)
		for action in ["pause", "move_up", "move_up", "confirm", "move_up",
				"move_right", "cancel", "move_up", "confirm"]:
			await _press(action)
		if h.pause_menu._detail.text != "Saved.":
			_failed("manual save")
			return
		await _press("confirm")
		if h.pause_menu._sub != "":
			_failed("one confirm should close the receipt")
			return
		await _press("pause")
	elif h.dialogue.is_open() or not game.state.has_flag("intro_done"):
		_failed("story progress was lost")
		return
	if (item not in ["Inn", "Marsh", "Cannery", "Office"] and h.rook.position.x < 1.0) or game.options.graphics != "balanced":
		_failed("position or graphics preset")
		return
	if item == "Continue":
		# The walking route is exercised in test_cottage. Check the packaged
		# doorway and two interior scenes here, including a fresh process.
		game.state.set_flag("ada_key")
		game.state.set_flag("homecoming")
		h.rook.position = Vector3(8.5, 0, -3.4)
		h.rook.face_toward(Vector3(8.5, 0, -5))
		await _press("confirm")
		await _ticks(55)
		h = current_scene
		if h.map_id != "cottage" or game.busy:
			_failed("the cottage door")
			return
		h.rook.position = Vector3(5, 0, 1.1)
		h.rook.face_toward(Vector3(5, 0, -1))
		await _press("confirm")
		await _ticks(55)
		h = current_scene
	if item in ["Continue", "Bedroom"]:
		if h.map_id != "bedroom" or not game.state.has_flag("ada_key") or h.rook.position.distance_to(Vector3(3.3, 0, 1.55)) > 0.06:
			_failed("upstairs or its saved position")
			return
	if item == "Bedroom":
		await _use(Vector3(3.3, 0, 2.1), Vector3.BACK)
		await _use(Vector3(0, 0, 2.9), Vector3.BACK)
		await _use(Vector3(-9, 0, -2.85), Vector3.FORWARD)
		if current_scene.map_id != "inn" or game.busy:
			_failed("the inn door")
			return
		await _use(Vector3(-1.25, 0, -1.9), Vector3.LEFT)
		await _finish_lines()
		await _use(Vector3(4.72, 0, -1.55), Vector3.LEFT)
		await _finish_lines()
		await _press("case_file")
		for action in ["confirm", "move_down", "confirm", "confirm"]:
			await _press(action)
		if not current_scene.case_ui.card_visible() or not game.state.has_flag("ded_alibi"):
			_failed("inn statements")
			return
		await _press("confirm")
		await _finish_lines()
		game.state.party[0].hp = 1
		await _use(Vector3(6.4, 0, 1.35), Vector3.FORWARD)
		await _ticks(155)
		await _finish_lines()
		await _ticks(130)
		h = current_scene
	if item in ["Bedroom", "Inn"]:
		var member = game.state.party[0]
		if h.map_id != "inn_room" or not game.state.has_flag("bed_claimed") or game.busy \
				or not game.state.has_flag("ded_alibi") or member.hp != member.max_hp():
			_failed("Room Three, rested party or alibi")
			return
	if item == "Inn":
		# Use a quay checkpoint here. The full walk from Gull through the
		# gate runs in test_marsh. Exercise the exported battle resources.
		game.state.set_flag("lad_gone")
		game.state.set_flag("quay_steps_searched")
		game.state.set_flag("homecoming")
		game.state.case_file.add_clue("ada_note")
		if game.travel("harbour", Vector3(23,0,-0.5), Vector2.RIGHT) != OK:
			_failed("quay checkpoint")
			return
		await _ticks(40)
		await _use(Vector3(23,0,-0.5), Vector3.RIGHT)
		await _finish_lines()
		h = current_scene
		if h.map_id != "marsh" or not game.state.has_flag("marsh_arrived"):
			_failed("marsh arrival")
			return
		h.battle.battle_seed = 7
		h.battle.text_time = 0.01
		await _use(Vector3(-12.55,0,3.3), Vector3.RIGHT)
		var turn := 0
		for i in 1000:
			if not h.dialogue.is_open():
				break
			if h.battle.move_pending():
				if turn < 2:
					h.battle.choose_move(1)
				else:
					h.battle.choose_friend(0)
				turn += 1
			elif h.dialogue.choice_pending():
				h.dialogue.choose(0)
			else:
				h.dialogue.advance()
			await process_frame
	if item in ["Inn", "Marsh"]:
		if h.map_id != "marsh" or game.busy or not game.state.has_flag("tinclaw_befriended") \
				or game.state.party.size() != 2 or game.state.party[1].species_id != "tinclaw" \
				or h.find_npc("wild_tinclaw").visible or not h.find_npc("wild_haarmoth").visible:
			_failed("marsh party and remaining encounters")
			return
	if item == "Marsh":
		game.state.set_flag("gate_open")
		game.state.set_flag("ded_sabotage")
		await _use(Vector3(29,0,2), Vector3.RIGHT)
		h = current_scene
	if item in ["Marsh", "Cannery"]:
		if h.map_id != "cannery" or h.rook.position.distance_to(Vector3(-8.4,0,1)) > 0.06 or game.busy:
			_failed("cannery arrival")
			return
	if item == "Cannery":
		# Exercise both exported arenas quickly. test_cannery plays at story levels.
		var wick = game.state.party[0]
		wick.level = 30
		wick.xp = 27000
		wick.heal_full()
		await _fight(Vector3(-1.65,0,1), 4, 0)
		if not game.state.case_file.has_clue("early_report") or not game.state.has_flag("pike_won"):
			_failed("Pike and the carbon copy")
			return
		await _fight(Vector3(4.9,0,-0.52), 7, 1)
		if not game.state.has_flag("ring_won"):
			_failed("Drownbell")
			return
		await _use(Vector3(6,0,-2.04), Vector3.FORWARD)
		h = current_scene
		if h.map_id != "office":
			_failed("office door")
			return
		await _use(Vector3(0,0,0.29), Vector3.FORWARD)
		await _finish_lines()
		h.case_ui.open()
		if h.case_ui.submit_pair("early_report", "ledger") != "d_payoff":
			_failed("ledger deduction")
			return
		h.case_ui.dismiss_card()
		for i in 90:
			if h.dialogue.ending.visible:
				break
			h.dialogue.advance()
			await process_frame
		if not h.dialogue.ending.visible or h.dialogue.ending._reveal.texture == null:
			_failed("doorway painting")
			return
		await _ticks(335)
		await _finish_lines()
	if item in ["Cannery", "Office"]:
		if h.map_id != "office" or game.busy or not game.state.has_flag("chapter1_complete") \
				or not game.state.has_flag("ded_payoff") or h.dialogue.ending.visible:
			_failed("chapter ending or office resume")
			return
	print("Pack check passed: ", item, ", ", game.story.size(), " story nodes, Rook at ", h.rook.position)
	h.queue_free()
	for i in 10:
		OS.delay_msec(10)
		await process_frame
	quit(0)


## Start from the actual title in two fresh processes. The ordinary slot
## already holds the Chapter 1 ending from the preceding checks.
func _opening(game: Node, item: String) -> void:
	var normal := FileAccess.get_sha256("user://save.json")
	var resume := item == "Resume"
	if normal.is_empty() or game.save_path != "user://long_opening.json" \
			or current_scene.selected_item() != ("Continue" if resume else "New Game"):
		_failed("opening slot or title selection")
		return
	await _press("confirm")
	var route := ["cottage", "cottage", "churchyard", "laundry_row", "city_walk", "city_flat", "last_bus", "churchyard"]
	var seen := []
	var previous := 0
	for frame in 23000:
		await process_frame
		var h := current_scene
		if not h or not h.has_node("HarbourSound") or root.has_node("MapPassage"):
			continue
		if previous != h.get_instance_id():
			previous = h.get_instance_id()
			seen.append(h.map_id)
			if seen != (["churchyard"] if resume else route.slice(0, seen.size())):
				_failed("unexpected route %s" % [seen])
				return
			for actor in ["Feed", "Night", "Years"]:
				if h.has_node(actor):
					var part := h.get_node(actor)
					part.auto = true
					part.fast = true
		if not resume and seen.size() in [1, 4, 5, 6, 7]:
			continue
		if h.dialogue.is_open():
			if h.dialogue.choice_pending():
				h.dialogue.choose(0)
			else:
				h.dialogue.advance()
		elif not game.busy:
			if h.map_id == "cottage":
				if game.state.has_flag("packed_ticket"):
					load("res://world/map_passage.gd").cross(h, "morning_bus")
				else:
					h.dialogue_requested.emit("morning_ada_tea")
			elif game.state.has_flag("bus_arrived"):
				break
	var flags: Dictionary = game.state.flags
	if seen != (["churchyard"] if resume else route) or game.busy \
			or not flags.has_all(["long_opening", "fed_litter", "miss_kettle", "heard_pike", "prologue_done", "bus_arrived"]) \
			or flags.has("prologue_pending") or flags.keys().any(func(key): return key.begins_with("d_")) \
			or game.story.has("d5_start") or FileAccess.get_sha256("user://save.json") != normal:
		_failed("opening handoff %s %s" % [seen, flags])
		return
	print("Pack check passed: ", item, ", ", seen)
	current_scene.queue_free()
	await _ticks(10)
	quit(0)
