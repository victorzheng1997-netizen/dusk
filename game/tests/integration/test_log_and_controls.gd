extends RefCounted
## The conversation log and the button prompts in the real game.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _harbour() -> Harbour:
	Game.new_game()
	Game.busy = false
	var h: Harbour = load("res://maps/harbour.tscn").instantiate()
	_tree().root.add_child(h)
	for i in 3:
		await _tree().process_frame
	while h.dialogue.is_open():
		h.dialogue.advance()
		if h.dialogue.choice_pending():
			h.dialogue.choose(0)
		await _tree().process_frame
	Game.busy = false
	return h


func _done(h: Harbour) -> void:
	h.free()
	Game.new_game()
	Game.busy = false
	Controls.use(Controls.KEYS)


func _press(action: String) -> void:
	await _tree().process_frame
	Input.action_press(action)
	await _tree().process_frame
	Input.action_release(action)
	await _tree().process_frame


func test_log_opens_while_walking_and_closes_cleanly():
	var h := await _harbour()
	var past := h.dialogue.past
	for way_out in ["log", "cancel", "pause"]:
		await _press("log")
		T.ok(past.is_open() and Game.busy, way_out)
		await _press(way_out)
		T.ok(not past.is_open() and not Game.busy, way_out + " closes it")
		T.ok(not h.pause_menu.is_open(), way_out + " opens nothing else")
	_done(h)


func test_log_opens_from_the_pause_menu():
	var h := await _harbour()
	await _press("pause")
	T.ok(h.pause_menu.is_open())
	h.pause_menu._menu.chosen.emit("Conversation log")
	await _tree().process_frame
	T.ok(not h.pause_menu.is_open())
	T.ok(h.dialogue.past.is_open() and Game.busy)
	await _press("cancel")
	T.ok(not Game.busy)
	_done(h)


func _width(l: Label) -> float:
	return Controls.width(l)


func test_prompts_fit_and_name_the_right_buttons():
	var h := await _harbour()
	for pending in [true, false]:
		Game.state.set_flag("prologue_pending", pending)
		var menu := PauseMenu.new()
		h.add_child(menu)
		menu.open()
		for device in [Controls.PLAYSTATION, Controls.GAMEPAD, Controls.KEYS]:
			Controls.use(device)
			T.ok(_width(menu._keys) <= menu._keys.size.x, "%d: %s" % [_width(menu._keys), menu._keys.text])
			T.ok(menu._keys.text.contains(Controls.fill("{log}   Log")))
		var panel: Control = menu._menu.get_parent()
		T.ok(menu._menu.position.y + menu._menu.get_combined_minimum_size().y <= panel.size.y - 6, "the list fits its panel")
		T.ok(panel.is_visible_in_tree() and not menu._readout.is_visible_in_tree())
		menu._on_chosen("Options")
		T.ok(not panel.is_visible_in_tree() and menu._readout.is_visible_in_tree())
		T.ok(not menu._sections.get_rect().intersects(menu._readout.get_parent().get_rect()))
		for device in [Controls.PLAYSTATION, Controls.GAMEPAD, Controls.KEYS]:
			Controls.use(device)
			T.ok(_width(menu._keys) <= 584, menu._keys.text)
			# Written again on this device, as a menu does when it moves on.
			menu._enter_section(true)
			var row: KeyRow = menu._keys.get_node("Keys")
			T.eq(row.get_child(0).text, Controls.fill("{up_down}"))
			T.eq(row.get_child(0).get_theme_font_size("font_size"), KeyRow.POINTS - 1)
			T.eq(menu._keys.visible_characters, 0, "only the caps and their words show")
			T.ok(_width(menu._keys) <= 584, menu._keys.text)
			menu._enter_section(false)
		menu.close()
		menu.free()
	Controls.use(Controls.PLAYSTATION)
	T.eq(h.cues.key.text, "✕")
	h.case_ui.open()
	T.ok(h.case_ui._hint.text.contains("○  Close"), h.case_ui._hint.text)
	T.ok(_width(h.case_ui._hint) <= h.case_ui._hint.size.x, h.case_ui._hint.text)
	Controls.use(Controls.KEYS)
	T.ok(h.case_ui._hint.text.contains("K  Close"))
	h.case_ui.close()
	_done(h)


func test_no_prompt_is_stuck_on_the_keyboard():
	# Every label that names a key has to go through Controls.
	var key := RegEx.create_from_string("\"[^\"]*(\\b[JKIL]\\b {2,}|WASD|W / S|A / D|\\bEsc\\b|J or K)[^\"]*\"|text = \"J\"")
	for dir in ["ui", "case", "dialogue", "world", "battle", "prologue"]:
		for file in DirAccess.get_files_at("res://" + dir):
			if file.ends_with(".gd"):
				var found := key.search(FileAccess.get_file_as_string("res://%s/%s" % [dir, file]))
				T.ok(found == null, "%s: %s" % [file, found.get_string() if found else ""])


func test_a_fifth_friend_is_asked_about_once_the_scene_is_over():
	var h := await _harbour()
	var old := Game.save_path
	Game.save_path = "user://test_fifth_friend.json"
	for id in ["gull", "tinclaw"]:
		Game.state.party.append(Creature.create(id, 12))
	Game.state.party.append(Creature.create("drownbell", 12))
	T.eq(Game.handle_battle_end("wild_haarmoth", "befriended"), "haarmoth_join")
	h.play_scene("haarmoth_join")
	T.ok(not h.pause_menu.is_open(), "not over the words")
	for i in 60:
		if not h.dialogue.is_open():
			break
		h.dialogue.advance()
		await _tree().process_frame
	for i in 5:
		await _tree().process_frame
	T.ok(h.pause_menu.is_open() and h.pause_menu._newcomer)
	await _press("confirm")
	T.ok(not h.pause_menu.is_open() and not Game.busy)
	var saved := SaveSystem.load_state(Game.save_path)
	T.eq(saved.party.map(func(c): return c.species_id), ["wick", "haarmoth", "tinclaw", "drownbell"])
	T.eq(saved.resting.map(func(c): return c.species_id), ["gull"])
	DirAccess.remove_absolute(Game.save_path)
	Game.save_path = old
	_done(h)


func test_town_map_shortcut_and_pause_return():
	var h := await _harbour()
	var menu := h.pause_menu
	Game.state.set_flag("prologue_pending")
	await _press("town_map")
	T.ok(not menu.is_open() and not Game.busy)
	Game.state.set_flag("prologue_pending", false)
	Game.state.set_flag("intro_done")
	Game.state.visited["inn"] = true
	await _press("town_map")
	T.ok(menu._map.is_visible_in_tree() and Game.busy)
	await _press("move_right")
	T.eq(menu._map.selected, "inn")
	await _press("confirm")
	T.eq(Game.state.map_pin, "inn")
	await _press("town_map")
	T.ok(not menu.is_open() and not Game.busy)
	await _press("pause")
	await _press("town_map")
	T.ok(menu._map.is_visible_in_tree())
	T.eq(menu._map.selected, "inn")
	await _press("confirm")
	T.eq(Game.state.map_pin, "")
	await _press("cancel")
	T.ok(menu._nav.is_visible_in_tree() and Game.busy)
	await _press("cancel")
	T.ok(not Game.busy)
	_done(h)

func test_a_prompt_puts_each_button_on_a_cap():
	var l := Label.new()
	_tree().root.add_child(l)
	Controls.prompt(l, "Hold {run} to run")
	var said := l.get_node("Keys").get_children().filter(func(c): return c is Label).map(func(c): return c.text)
	T.eq(said, ["Hold", "Shift", "to run"])
	Controls.use(Controls.PLAYSTATION)
	T.eq(l.text, "Hold R2 to run")
	T.ok(l.get_node("Keys").get_children().any(func(c): return c is Label and c.text == "R2"), "the caps change hands too")
	Controls.use(Controls.KEYS)
	Controls.prompt(l, "Saved.")
	T.ok(not l.has_node("Keys") and l.visible_characters == -1, "plain words show again")
	l.free()
