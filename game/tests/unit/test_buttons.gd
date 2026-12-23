extends RefCounted
## Changing what the keys and controller buttons do.

const PATH := "user://test_buttons.cfg"


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n := 2) -> void:
	for i in n:
		await _tree().process_frame


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(code: int) -> void:
	_key(code, true)
	await _frames()
	_key(code, false)
	await _frames()


func _trigger(value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_TRIGGER_RIGHT
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _pad_button(index: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = index
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _on(action: String) -> Array:
	return InputMap.action_get_events(action).map(Buttons.code_of)


## Options, Gameplay, on the Buttons row.
func _open() -> PauseMenu:
	Game.new_game()
	var menu := PauseMenu.new()
	_tree().root.add_child(menu)
	menu.open()
	menu._on_chosen("Options")
	menu._enter_section(true)
	menu._opt_index = PauseMenu.SETTINGS.find("buttons")
	menu._draw_options()
	await _frames()
	await _tap(KEY_J)
	T.ok(menu._buttons.visible, "confirm opens the page")
	return menu


func _done(menu: PauseMenu) -> void:
	menu.close()
	menu.free()
	Game.options.keys = {}
	Game.options.pad = {}
	Controls.use(Controls.KEYS)
	Controls.use_buttons()
	Game.new_game()


func test_the_usual_buttons_match_the_project():
	for action in Buttons.ACTIONS:
		var codes: Array = ProjectSettings.get_setting("input/" + action).events.map(Buttons.code_of)
		T.ok(Buttons.KEYS[action] in codes, action)
		T.ok(not Buttons.PAD.has(action) or Buttons.PAD[action] in codes, action + " on a controller")
		codes.sort()
		var now := _on(action)
		now.sort()
		T.eq(now, codes, action + ": nothing changes until the player changes it")


func test_a_button_in_use_swaps():
	T.eq(Buttons.give("confirm", KEY_M, false), "town_map")
	Controls.use_buttons()
	T.ok(KEY_M in _on("confirm") and KEY_J not in _on("confirm"))
	T.eq(_on("town_map").count(KEY_J), 1)
	T.ok(KEY_SPACE in _on("confirm"), "the spares stay")
	T.eq(Controls.fill("{confirm} {town_map}"), "M J")
	Buttons.give("confirm", KEY_J, false)
	T.eq(Game.options.keys, {}, "back to usual, so nothing is kept")


func test_a_spare_goes_to_whoever_wants_it():
	Buttons.give("run", KEY_SPACE, false)
	Buttons.give("town_map", KEY_UP, false)
	Buttons.give("log", JOY_BUTTON_X, true)
	Controls.use_buttons()
	T.ok(KEY_SPACE in _on("run") and KEY_SPACE not in _on("confirm"))
	T.ok(KEY_UP in _on("town_map") and KEY_UP not in _on("move_up"))
	T.ok(JOY_BUTTON_X not in _on("run"), "Square stops being a second Run")


func test_changes_are_kept_and_nonsense_is_not():
	var o := Options.new()
	o.keys = {"confirm": KEY_F, "town_map": KEY_COMMA}
	o.pad = {"run": Buttons.TRIGGER + JOY_AXIS_TRIGGER_LEFT}
	o.save(PATH)
	var again := Options.load_from(PATH)
	T.eq(again.keys, o.keys)
	T.eq(again.pad, o.pad)
	for bad in [{"confirm": KEY_K}, {"confirm": "F"}, {"jump": KEY_F}, {"confirm": KEY_CAPSLOCK}, 7]:
		T.eq(Buttons.checked(bad, false), {}, str(bad))
	T.eq(Buttons.checked({"log": JOY_BUTTON_DPAD_UP}, true), {}, "the D-pad always moves")
	DirAccess.remove_absolute(PATH)


func test_prompts_name_the_new_ones():
	for pair in [["move_up", KEY_E], ["move_left", KEY_S], ["move_down", KEY_D], ["move_right", KEY_F]]:
		Buttons.give(pair[0], pair[1], false)
	T.eq(Controls.fill("{move}"), "ESDF")
	T.eq(Controls.fill("{up_down}"), "E / D")
	for pair in [["move_up", KEY_UP], ["move_left", KEY_LEFT], ["move_down", KEY_DOWN], ["move_right", KEY_RIGHT]]:
		Buttons.give(pair[0], pair[1], false)
	T.eq(Controls.fill("{move}"), "Arrows")
	Buttons.give("confirm", JOY_BUTTON_X, true)
	T.eq(Buttons.names(true, true).confirm, "□")
	T.eq(Buttons.names(true, false).confirm, "X")


func test_changing_a_key_on_the_page():
	var menu := await _open()
	var page = menu._buttons
	T.eq(page.rows().size(), Buttons.KEYS.size() + 1)
	page.index = page.rows().find("log")
	await _tap(KEY_J)
	T.ok(page.waiting)
	await _tap(KEY_CAPSLOCK)
	T.ok(page.waiting, "still asking after one it can't have")
	_key(KEY_K, true)
	await _frames()
	T.ok(page.visible and not page.waiting, "Back's own key is heard as the new one, not as Back")
	T.eq(Buttons.of("log", false), KEY_K)
	T.eq(Buttons.of("cancel", false), KEY_L)
	T.ok("Back" in page._help.text, page._help.text)
	_key(KEY_K, false)
	await _frames()
	T.ok(Options.load_from().keys == Game.options.keys, "saved at once")
	T.ok("L" in menu._keys.text, "the prompt follows: " + menu._keys.text)
	await _tap(KEY_L)
	T.ok(not page.visible and menu._settings.visible, "and L goes back now")
	T.eq(PauseMenu.SETTINGS[menu._opt_index], "buttons")
	_done(menu)


func test_a_trigger_can_be_confirm():
	var menu := await _open()
	var page = menu._buttons
	Controls._pad = 0
	Controls.use(Controls.PLAYSTATION)
	T.eq(page.rows().size(), Buttons.PAD.size() + 1, "the controller's own list")
	T.eq(page.index, 0)
	page.waiting = true
	Controls.listener = page._take
	Controls.device = Controls.GAMEPAD
	page._for = Controls.GAMEPAD
	_trigger(0.3)
	T.ok(page.waiting, "a light touch isn't a press")
	_trigger(0.7)
	await _frames()
	T.eq(Buttons.of("confirm", true), Buttons.TRIGGER + JOY_AXIS_TRIGGER_RIGHT)
	T.eq(Buttons.of("run", true), JOY_BUTTON_A)
	_trigger(1.0)
	await _frames()
	T.ok(not page.waiting, "pulling it further doesn't press Confirm")
	_trigger(0.0)
	await _frames()
	_trigger(1.0)
	await _frames()
	T.ok(page.waiting, "the next pull does")
	_trigger(0.0)
	_key(KEY_Q, true)
	await _frames()
	T.ok(not page.waiting and Game.options.keys.is_empty(), "the keyboard takes over without changing anything")
	_key(KEY_Q, false)
	_done(menu)


func test_putting_them_back():
	var menu := await _open()
	var page = menu._buttons
	Buttons.give("run", KEY_CTRL, false)
	Buttons.give("run", JOY_BUTTON_LEFT_STICK, true)
	Controls.use_buttons()
	page.index = page.rows().size() - 1
	await _tap(KEY_J)
	T.eq(Game.options.keys, {})
	T.eq(Game.options.pad.size(), 1, "only the device in hand")
	T.ok(KEY_SHIFT in _on("run"))
	_done(menu)


func test_the_page_and_prompts_fit_the_longest_names():
	var menu := await _open()
	var page = menu._buttons
	var long := [KEY_BACKSPACE, KEY_PAGEDOWN, KEY_PAGEUP, KEY_KP_ENTER, KEY_INSERT, KEY_DELETE, KEY_KP_ADD, KEY_KP_0, KEY_ENTER, KEY_SPACE, KEY_SHIFT]
	for i in long.size():
		Buttons.give(Buttons.KEYS.keys()[i], long[i], false)
	for tv in [false, true]:
		Game.options.tv_mode = tv
		Controls.use_buttons()
		page.open(menu._keys)
		await _frames(4)
		for row: Label in _tree().get_nodes_in_group(&"button_rows"):
			T.ok(row.position.y + row.size.y <= page._list.size.y - 4, "%s ends at %d" % [row.text, row.position.y + row.size.y])
			for cap in row.get_children():
				if cap is Label:
					T.ok(cap.position.x + cap.size.x <= 384, cap.text)
		page.hide()
		for item in ["Back", "Party", "Options"]:
			menu._focus_item(item)
			T.ok(Controls.width(menu._keys) <= 584, "%d: %s" % [Controls.width(menu._keys), menu._keys.text])
		for text in ["{up_down}   Select      {left_right}   Change      {case_file}   Next section      {cancel}   Sections"]:
			Controls.prompt(menu._keys, text)
			T.ok(Controls.width(menu._keys) <= 584, "%d: %s" % [Controls.width(menu._keys), menu._keys.text])
	Game.options.tv_mode = false
	_done(menu)
