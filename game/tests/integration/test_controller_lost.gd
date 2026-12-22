extends RefCounted
## Losing the controller mid-game holds everything until the player is ready.

const Rig := preload("res://tests/integration/test_paper_trail.gd")

var tree := Engine.get_main_loop() as SceneTree


func _press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _steps(n: int) -> void:
	for i in n:
		await tree.physics_frame
		await tree.process_frame


func _lose() -> void:
	Controls.use(Controls.PLAYSTATION)
	Controls._pad = 3
	Controls._on_connection(3, false)


func _words() -> String:
	return " ".join(Controls._lost.find_children("*", "Label", true, false).map(func(l): return l.text))


func test_a_lost_controller_holds_the_game():
	var rig := Rig.new()
	rig._start([])
	var room := await rig._enter("harbour", Vector3(4, 0, 0.3), Vector2.LEFT)
	room.play_scene("keeper")
	await _steps(3)
	var box := room.dialogue
	T.ok(box.is_open())
	_lose()
	await _steps(2)
	T.ok(tree.paused and "disconnected" in _words() and "J   Continue" in _words(), _words())
	var shown: int = box._text.visible_characters
	await _steps(20)
	T.eq(box._text.visible_characters, shown, "the line waits too")
	var line: String = box._plain
	_press(KEY_J)
	await _steps(4)
	T.ok(not tree.paused and not is_instance_valid(Controls._lost), "Confirm goes on")
	T.eq(box._plain, line, "and doesn't turn the page underneath")
	rig._done()


func test_it_waits_for_the_player_even_once_it_is_back():
	var rig := Rig.new()
	rig._start([])
	await rig._enter("harbour", Vector3(4, 0, 0.3), Vector2.LEFT)
	_lose()
	await _steps(2)
	Controls._on_connection(3, true)
	await _steps(4)
	T.ok(tree.paused and "Controller connected" in _words(), _words())
	Controls._on_connection(3, false)
	await _steps(2)
	T.ok("disconnected" in _words(), "lost again")
	_press(KEY_J)
	await _steps(4)
	T.ok(not tree.paused)
	Controls.use(Controls.KEYS)
	rig._done()


func test_a_spare_controller_or_the_title_holds_nothing():
	var rig := Rig.new()
	rig._start([])
	await rig._enter("harbour")
	Controls.use(Controls.KEYS)
	Controls._pad = 3
	Controls._on_connection(3, false)
	T.ok(not tree.paused, "playing on the keyboard")
	rig._done()
	tree.change_scene_to_file("res://ui/title_screen.tscn")
	await tree.scene_changed
	_lose()
	T.ok(not tree.paused, "the title")
	T.eq(Controls.device, Controls.KEYS)
	tree.current_scene.free()


func test_steps_taken_in_code_wait_as_well():
	var seen := [false]
	var step := func():
		await Controls.next_step()
		seen[0] = true
	tree.paused = true
	step.call()
	await _steps(5)
	T.ok(not seen[0])
	tree.paused = false
	await _steps(2)
	T.ok(seen[0])
