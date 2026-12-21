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


func _fight(at: Vector3, seed_value: int) -> void:
	var h := current_scene
	h.battle.autoplay = "win"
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
			"last_page", "deduce_d_payoff", "doorway", "light_offer", "light_check", "light_home", "light_finish"]) or not game.story_errors.is_empty():
		_failed("missing or broken story")
		return
	var item := OS.get_cmdline_user_args()[0]
	if item == "Home":
		game.new_game()
		game.state.map = "harbour"
		game.state.position = Vector3(8.5, 0, -3.38)
		for flag in ["intro_done", "fund_request", "paper_walkable", "paper_morning", "chapter_two_done",
				"chapter_three_done", "fire_started", "trust_signed", "chapter_five_done", "chapter_six_done",
				"cost_started", "cost_caught", "chapter_seven_done", "light_started", "light_vote",
				"chapter_eight_done", "home_kit", "home_memorial", "home_walk", "home_path"]:
			game.state.set_flag(flag)
		if game.save_now() != OK:
			_failed("final walk fixture")
			return
	# Resume a pre-switch ticket hunt in a separate, empty test home.
	if item == "Legacy":
		game.new_game()
		game.state.map = "cottage"
		for flag in ["prologue_pending", "funeral_pending", "morning_began"]:
			game.state.set_flag(flag)
		if game.save_now() != OK:
			_failed("legacy fixture")
			return
	change_scene_to_file("res://ui/title_screen.tscn")
	await _ticks(10)
	if item in ROUTES:
		if not await _opening(game, item):
			return
		if item != "New Game":
			print("Pack check passed: ", item, ", ", ROUTES[item])
			current_scene.queue_free()
			await _ticks(10)
			quit(0)
			return
	else:
		if current_scene.selected_item() != "Continue":
			_failed("expected Continue for " + item)
			return
		await _press("confirm")
		await _ticks(85)
	var h := current_scene
	if not h.has_node("HarbourSound"):
		_failed("title did not open the harbour")
		return
	if item == "Home":
		if h.map_id != "harbour" or h.dialogue.is_open() or not game.state.has_flag("home_path"):
			_failed("resume on the quay")
			return
		h.rook.position = Vector3(-3.3, 0, 0.5)
		await _ticks(4)
		await _finish_lines()
		if not game.state.has_flag("home_done") or game.busy or absf(h.rook.position.x + 2.93) > 0.3:
			_failed("finish the walk")
			return
	elif item == "Legacy":
		if h.has_node("Feed") or game.state.has_flag("long_opening"):
			_failed("legacy save changed openings")
			return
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
		if game.state.has_flag("heard_pike") or game.story.has("d5_start"):
			_failed("legacy save saw the city")
			return
	if item in ["New Game", "Legacy"]:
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
		await _press("pause")
		await _choose(h.pause_menu, "Music credits")
		if h.pause_menu._sub != "credits" or not h.pause_menu._detail.text.contains("Scott Buckley"):
			_failed("music credits")
			return
		await _press("cancel")
		await _choose(h.pause_menu, "Options")
		# Up to Display, in, up to Graphics, change it, and back out twice.
		for action in ["move_up", "confirm", "move_up", "move_right", "cancel", "cancel"]:
			await _press(action)
		await _choose(h.pause_menu, "Save")
		if h.pause_menu._detail.text != "Saved in slot 1.":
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
	if (item not in ["Inn", "Marsh", "Cannery", "Office", "Home"] and h.rook.position.x < 1.0) or game.options.graphics != "balanced":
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
		for i in 4000:
			if not h.dialogue.is_open():
				break
			if h.battle.pending():
				# Wear it down, then offer it food.
				var foe = h.battle.rules.units.e0
				if foe.hp * 2 <= foe.top or foe.open > 0:
					h.battle.choose("rook", "befriend", "offer")
				elif not h.battle.choose("p0", "lunge", "e0"):
					h.battle.end_turn()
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
		await _fight(Vector3(-1.65,0,1), 4)
		if not game.state.case_file.has_clue("early_report") or not game.state.has_flag("pike_won"):
			_failed("Pike and the carbon copy")
			return
		await _fight(Vector3(4.9,0,-0.52), 7)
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
	if item == "Office":
		# The Paper Trail on foot: the ledger, then each step where the
		# chapter says it happens (ChapterTwo.step), to the closing card.
		await _use(Vector3(0,0,0.29), Vector3.FORWARD)
		var chapter = load("res://world/chapter_two.gd")
		var prefer := ["open_paper", "paper_matched", "paper_wire", "paper_door_wound", "paper_supported",
				"paper_marsh_plan", "paper_papers"]
		for i in 30000:
			h = current_scene
			if h == null or not h.is_node_ready():
				await process_frame
				continue
			if game.busy or h.dialogue.is_open():
				if h.dialogue.is_open() and h.dialogue.choice_pending():
					var choice := 0
					var options: Array = h.dialogue._choice_options
					for j in options.size():
						if options[j].label in prefer:
							choice = j
					h.dialogue.choose(choice)
				elif h.dialogue.is_open():
					h.dialogue.advance()
				await process_frame
				continue
			var step: Dictionary = chapter.step(game.state)
			if step.is_empty():
				if game.state.has_flag("chapter_two_done") or i > 600:
					break
				await process_frame
				continue
			if h.map_id != step.map:
				if game.travel(step.map, Vector3.INF, Vector2.DOWN) != OK:
					_failed("Chapter 2 map " + step.map)
					return
				await _ticks(20)
				continue
			h.play_scene(step.scene)
			await _ticks(2)
		h = current_scene
		if game.busy or not game.state.has_flag("chapter_two_done") or not game.state.case_file.has_clue("friday_sale") \
				or not game.state.case_file.has_clue("council_pickup") or not (h.map_id in ["cottage", "cannery"]):
			_failed("Chapter 2 on foot to the closing")
			return
	print("Pack check passed: ", item, ", ", game.story.size(), " story nodes, Rook at ", h.rook.position)
	h.queue_free()
	for i in 10:
		OS.delay_msec(10)
		await process_frame
	quit(0)


## New Game plays straight through in the ordinary slot. The old preview
## slot also exercises quitting after the bakery and replaying the opening.
const ROUTES := {
	"New Game": ["cottage", "cottage", "churchyard", "laundry_row", "city_walk", "city_flat", "last_bus", "churchyard"],
	"Opening": ["cottage", "cottage", "churchyard", "laundry_row", "city_walk"],
	"City": ["city_walk", "city_flat", "last_bus", "churchyard"],
	"Resume": ["churchyard"],
	"Replay": ["cottage", "churchyard"],
}


func _opening(game: Node, item: String) -> bool:
	var preview := item != "New Game"
	var normal := FileAccess.get_sha256("user://save.json") if preview else ""
	var route: Array = ROUTES[item]
	var expected_slot := "user://long_opening.json" if preview else "user://save.json"
	var starting := item in ["New Game", "Opening"]
	if (preview and normal.is_empty()) or game.save_path != expected_slot \
			or current_scene.selected_item() != ("New Game" if starting else "Continue"):
		_failed("opening slot or title selection")
		return false
	if item == "Replay":
		await _press("move_up")
		await _press("confirm")
		if not current_scene.confirming() or current_scene.selected_item() != "No":
			_failed("replace save prompt")
			return false
		await _press("move_down")
	await _press("confirm")
	var seen := []
	var previous := 0
	var finished := false
	for frame in 23000:
		await process_frame
		var h := current_scene
		if not h or not h.has_node("HarbourSound") or root.has_node("MapPassage"):
			continue
		if previous != h.get_instance_id():
			previous = h.get_instance_id()
			seen.append(h.map_id)
			if seen != route.slice(0, seen.size()):
				_failed("unexpected route %s" % [seen])
				return false
			if item == "Replay" and h.has_node("Feed"):
				if not await _skip_feed(h.get_node("Feed")):
					_failed("replay menu or remembered answer")
					return false
				continue
			for actor in ["Feed", "Night", "Years"]:
				if h.has_node(actor):
					var part := h.get_node(actor)
					part.auto = true
					part.fast = true
		if item == "Opening" and h.map_id == "city_walk" and h.get_node("Years").ended == "d5_good":
			# Close after buying bread. Continue should restage the walk from its start.
			finished = true
			break
		if h.has_node("Feed") or h.has_node("Night") or h.has_node("Years"):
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
				finished = true
				break
	var flags: Dictionary = game.state.flags
	var answers := ["miss_kettle", "miss_pups", "miss_ada"].filter(func(key): return flags.has(key))
	var valid := flags.has_all(["long_opening", "fed_litter", "packed_ticket"])
	if item == "Opening":
		valid = valid and flags.has("prologue_pending") and not flags.has("prologue_done")
	else:
		valid = valid and not game.busy and flags.has_all(["heard_pike", "prologue_done", "bus_arrived"]) \
				and not flags.has("prologue_pending") and not flags.keys().any(func(key): return key.begins_with("d_")) \
				and not game.story.has("d5_start")
	if not finished or not valid or seen != route or (preview and FileAccess.get_sha256("user://save.json") != normal) \
			or answers != (["miss_pups"] if item == "Replay" else ["miss_kettle"]):
		_failed("opening handoff %s %s" % [seen, flags])
		return false
	return true


## Moves the pause menu's cursor to a row by name and selects it.
func _choose(menu: Node, row: String) -> void:
	for i in menu._menu.items.size():
		if menu._menu.selected() == row:
			break
		await _press("move_up")
	await _press("confirm")


## Use the same keys as a returning player. Back out once, then change the goodbye.
func _skip_feed(feed: Node) -> bool:
	var menu: Node = feed.replay
	if not menu or menu.last != 0:
		return false
	for frame in 600:
		if menu.can_open():
			break
		await process_frame
	await _ticks(3)
	await _press("cancel")
	if not menu.is_open():
		return false
	await _press("cancel")
	if menu.is_open():
		return false
	await _ticks(3)
	await _press("cancel")
	if not menu.is_open():
		return false
	await _press("move_down")
	await _press("confirm")
	return true
