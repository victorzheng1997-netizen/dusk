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
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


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
		T.ok(not panel.get_rect().intersects(menu._readout.get_parent().get_rect()))
		menu.close()
		menu.free()
	Controls.use(Controls.PLAYSTATION)
	T.eq(h.cues.key.text, "✕")
	h.case_ui.open()
	T.ok(h.case_ui._hint.text.contains("○  Close"), h.case_ui._hint.text)
	T.ok(_width(h.case_ui._hint) <= h.case_ui._hint.size.x, h.case_ui._hint.text)
	Controls.use(Controls.KEYS)
	T.ok(h.case_ui._hint.text.contains("X  Close"))
	h.case_ui.close()
	_done(h)


func test_no_prompt_is_stuck_on_the_keyboard():
	# Every label that names a key has to go through Controls.
	var key := RegEx.create_from_string("\"[^\"]*(\\b[ZXCL]\\b {2,}|WASD|W / S|A / D|\\bEsc\\b|Z or X)[^\"]*\"|text = \"Z\"")
	for dir in ["ui", "case", "dialogue", "world", "battle", "prologue"]:
		for file in DirAccess.get_files_at("res://" + dir):
			if file.ends_with(".gd"):
				var found := key.search(FileAccess.get_file_as_string("res://%s/%s" % [dir, file]))
				T.ok(found == null, "%s: %s" % [file, found.get_string() if found else ""])
