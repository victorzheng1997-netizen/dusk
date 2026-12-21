extends RefCounted
## Controller input, and prompts that name the buttons on whatever Rook is
## being played with.

const DIRECTIONS := ["move_up", "move_down", "move_left", "move_right"]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _button(button: JoyButton, down := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _stick(at: Vector2) -> void:
	_axis(JOY_AXIS_LEFT_X, at.x)
	_axis(JOY_AXIS_LEFT_Y, at.y)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _held() -> Array:
	return DIRECTIONS.filter(func(a): return Input.is_action_pressed(a))


func test_every_button_reaches_its_action():
	var wanted := {
		JOY_BUTTON_A: "confirm", JOY_BUTTON_B: "cancel", JOY_BUTTON_Y: "case_file",
		JOY_BUTTON_X: "run", JOY_BUTTON_START: "pause", JOY_BUTTON_LEFT_SHOULDER: "log",
		JOY_BUTTON_DPAD_UP: "move_up", JOY_BUTTON_DPAD_DOWN: "move_down",
		JOY_BUTTON_DPAD_LEFT: "move_left", JOY_BUTTON_DPAD_RIGHT: "move_right",
	}
	for button in wanted:
		_button(button)
		T.ok(Input.is_action_pressed(wanted[button]), wanted[button])
		_button(button, false)
		T.ok(not Input.is_action_pressed(wanted[button]), wanted[button] + " let go")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	T.ok(Input.is_action_pressed("run"), "R2 runs")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	Controls.use(Controls.KEYS)


func test_a_sloppy_flick_is_one_clean_step():
	# Mostly down with some sideways in it. In the case file a stray
	# sideways press would change the page.
	_stick(Vector2(0.45, 0.85))
	await _tree().process_frame
	await _tree().process_frame
	T.eq(_held(), ["move_down"])
	# Wobbling near the top of the tilt isn't a second press.
	_stick(Vector2(0.4, 0.5))
	await _tree().process_frame
	T.eq(_held(), ["move_down"])
	_stick(Vector2.ZERO)
	T.eq(_held(), [], "let go straight away")
	# Resting thumbs don't press anything.
	_stick(Vector2(0.0, -0.3))
	await _tree().process_frame
	await _tree().process_frame
	T.eq(_held(), [])
	_stick(Vector2.ZERO)
	Controls.use(Controls.KEYS)


func test_a_flick_moves_a_menu_once():
	var menu := MenuList.new()
	_tree().root.add_child(menu)
	menu.set_items(["one", "two", "three"])
	await _tree().process_frame
	_stick(Vector2(0, 1))
	for i in 5:
		await _tree().process_frame
	T.eq(menu.selected(), "two")
	_stick(Vector2.ZERO)
	await _tree().process_frame
	menu.free()
	Controls.use(Controls.KEYS)


func test_the_stick_walks_at_any_angle_and_speed():
	var rook := Walker.new()
	rook.frames_dir = "res://art/world/chars/rook"
	_tree().root.add_child(rook)
	rook.set_physics_process(false)
	_stick(Vector2(0.5, -0.5))
	await _tree().process_frame
	var way := rook._read_input()
	T.ok(way.x > 0.1 and is_equal_approx(way.x, -way.y), "diagonal: %s" % way)
	T.ok(way.length() < 0.9, "half a tilt is a slower walk")
	_stick(Vector2(1, 0))
	T.ok(rook._read_input().is_equal_approx(Vector2.RIGHT))
	_stick(Vector2.ZERO)
	T.eq(rook._read_input(), Vector2.ZERO)
	rook.free()
	Controls.use(Controls.KEYS)


func test_prompts_follow_the_last_thing_touched():
	Controls.use(Controls.KEYS)
	var label := Label.new()
	_tree().root.add_child(label)
	Controls.prompt(label, "{confirm}   Select     {cancel}   Back")
	T.eq(label.text, "J   Select     K   Back")
	_button(JOY_BUTTON_A)
	_button(JOY_BUTTON_A, false)
	T.ok(label.text != "J   Select     K   Back", "a button press changes it")
	_key(KEY_F9)
	T.eq(label.text, "J   Select     K   Back", "and a key changes it back")
	# Drift isn't someone picking up the controller.
	_stick(Vector2(0.1, 0.1))
	T.eq(label.text, "J   Select     K   Back")
	_stick(Vector2.ZERO)
	Controls.use(Controls.PLAYSTATION)
	T.eq(label.text, "✕   Select     ○   Back")
	Controls.use(Controls.GAMEPAD)
	T.eq(label.text, "A   Select     B   Back")
	# Plain words stay put from then on.
	Controls.prompt(label, "Saved.")
	Controls.use(Controls.KEYS)
	T.eq(label.text, "Saved.")
	label.free()


func test_every_action_has_a_name_on_every_device():
	for device in [Controls.KEYS, Controls.PLAYSTATION, Controls.GAMEPAD]:
		Controls.use(device)
		for action in ["move", "up_down", "left_right", "confirm", "cancel", "pause", "case_file", "run", "log"]:
			var said := Controls.fill("{%s}" % action)
			T.ok(said != "" and not said.contains("{"), "%s on %d" % [action, device])
	Controls.use(Controls.KEYS)


func test_knows_a_playstation_controller():
	for known in ["DualSense Wireless Controller", "PS5 Controller", "Sony DualShock 4", "PLAYSTATION(R)3 Controller"]:
		T.ok(Controls.is_playstation(known, {}), known)
	T.ok(Controls.is_playstation("Wireless Controller", {"vendor_id": 0x054C}))
	T.ok(not Controls.is_playstation("Xbox Series X Controller", {"vendor_id": 0x045E}))


func test_controller_is_ignored_behind_another_window():
	T.ok(ProjectSettings.get_setting("input_devices/joypads/ignore_joypad_on_unfocused_application"))


func test_walking_near_a_diagonal_does_not_flicker():
	var rook := Walker.new()
	rook._steer_face(Vector2(0.9, 0.2))
	T.eq(rook.facing, "right")
	rook._steer_face(Vector2(0.69, 0.72))
	T.eq(rook.facing, "right", "a wobble over the diagonal keeps the facing")
	rook._steer_face(Vector2(0.4, 0.9))
	T.eq(rook.facing, "down", "a real turn still turns")
	rook._steer_face(Vector2(-0.69, 0.72))
	rook._steer_face(Vector2(-0.9, -0.1))
	T.eq(rook.facing, "left")
	rook.free()


func test_button_shapes_come_and_go_with_the_controller():
	Controls.use(Controls.KEYS)
	var label := Label.new()
	DialogueBox.style_body(label)
	_tree().root.add_child(label)
	var own := label.get_theme_font("font")
	var circle := "○".unicode_at(0)
	T.ok(not own.has_char(circle))
	# A lone button is written on the label itself. Longer prompts use caps,
	# and each cap is one of these.
	Controls.prompt(label, "{cancel}")
	T.eq(label.get_theme_font("font"), own)
	Controls.use(Controls.PLAYSTATION)
	T.ok(label.get_theme_font("font").has_char(circle))
	T.eq(label.get_theme_font("font").get_font_name(), own.get_font_name(), "the words keep their font")
	Controls.use(Controls.KEYS)
	T.eq(label.get_theme_font("font"), own)
	label.free()


func test_rumble_is_for_whoever_holds_a_controller_and_wants_it():
	var felt := []
	var note := func(kind): felt.append(kind)
	var old := Game.options
	Game.options = Options.new()
	Controls.rumbled.connect(note)
	Controls.use(Controls.KEYS)
	Controls.rumble("heavy")
	T.eq(felt, [], "nothing to shake on a keyboard")
	Controls.use(Controls.PLAYSTATION)
	for kind in Controls.RUMBLES:
		Controls.rumble(kind)
	T.eq(felt, Controls.RUMBLES.keys())
	Game.options.rumble = false
	Controls.rumble("heavy")
	T.eq(felt.size(), Controls.RUMBLES.size(), "switched off")
	var path := "user://test_rumble.cfg"
	T.eq(Game.options.save(path), OK)
	T.ok(not Options.load_from(path).rumble, "and stays off")
	DirAccess.remove_absolute(path)
	Controls.rumbled.disconnect(note)
	Controls.use(Controls.KEYS)
	Game.options = old
