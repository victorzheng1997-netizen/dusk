extends RefCounted
## The conversation log: what it remembers, and getting in and out of it.

const SCRIPT := """
=== talk
wick(happy): You came *back*.
rook: I found {a ticket}.
> Wick sniffs it.
* Show her -> show
* Put it away -> away
=== show
gull: Gull tilts its head.
=== away
rook: Later.
=== fight
> Before.
@battle lad_quay
> After.
=== wait
rook: Before.
@beat 5000
rook: After.
"""


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _box() -> DialogueBox:
	Game.new_game()
	Game.busy = false
	Game.story = DlgParser.parse(SCRIPT).nodes
	var b: DialogueBox = load("res://dialogue/dialogue_box.tscn").instantiate()
	_tree().root.add_child(b)
	return b


func _done(b: Node) -> void:
	b.free()
	Game.new_game()
	Game.load_story()
	Game.busy = false


func _press(action: String) -> void:
	await _tree().process_frame
	Input.action_press(action)
	await _tree().process_frame
	Input.action_release(action)
	await _tree().process_frame


func _turn(b: DialogueBox) -> void:
	b.advance()  # finish typing
	b.advance()


func _words() -> Array:
	return Game.state.log.filter(func(e): return e.kind != "break").map(func(e): return e.text)


func test_remembers_who_said_what_and_the_answer_given():
	var b := _box()
	b.begin("talk")
	_turn(b)
	_turn(b)
	_turn(b)
	b.choose(0)
	var rows: Array = Game.state.log.filter(func(e): return e.kind != "break")
	T.eq(rows, [
		{"kind": "line", "who": "Wick", "text": "You came *back*."},
		{"kind": "line", "who": "Rook", "text": "I found {a ticket}."},
		{"kind": "narr", "who": "", "text": "Wick sniffs it."},
		{"kind": "choice", "who": "", "text": "Show her"},
		# Creatures act under a portrait. Nobody says that line.
		{"kind": "narr", "who": "", "text": "Gull tilts its head."},
	])
	_done(b)


func test_conversations_are_kept_apart():
	var b := _box()
	for i in 2:
		b.begin("away")
		_turn(b)
	T.eq(Game.state.log.map(func(e): return e.kind), ["break", "line", "break", "line"])
	_done(b)


func test_keeps_only_the_latest():
	var s := GameStateData.new()
	for i in GameStateData.LOG_MAX + 30:
		s.remember("line", "Line %d" % i, "Rook")
	T.eq(s.log.size(), GameStateData.LOG_MAX)
	T.eq(s.log[-1].text, "Line %d" % (GameStateData.LOG_MAX + 29))


func test_survives_a_save():
	var s := GameStateData.new()
	s.remember("line", "Mind the {spine}, \"Rook\".", "Ada")
	s.remember("choice", "Read it")
	var back := GameStateData.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	T.eq(back.log, s.log)


func test_old_and_damaged_saves_still_load():
	T.eq(GameStateData.from_dict({}).log, [])
	T.eq(GameStateData.from_dict({"log": "no"}).log, [])
	var mixed := [1, {}, {"kind": "line", "text": 4}, {"kind": "dance", "text": "no"}, {"kind": "narr", "text": "Rain."}]
	T.eq(GameStateData.from_dict({"log": mixed}).log, [{"kind": "narr", "who": "", "text": "Rain."}])


func test_looking_at_things_from_afar_is_not_a_conversation():
	var b := _box()
	DlgRunner.preview(Game.story, Game.state, "talk")
	T.eq(Game.state.log, [])
	_done(b)


func test_opens_mid_line_and_gives_the_same_line_back():
	var b := _box()
	b.begin("talk")
	_turn(b)
	b.advance()
	await _tree().process_frame
	await _press("log")
	T.ok(b.past.is_open())
	T.ok(b.past.words().contains("You came back."), "markup is drawn, not shown")
	await _press("confirm")
	T.eq(b.visible_text(), "I found a ticket.", "confirm doesn't turn the page underneath")
	await _press("cancel")
	T.ok(not b.past.is_open())
	T.ok(b.is_open() and Game.busy)
	T.eq(b.visible_text(), "I found a ticket.")
	await _press("confirm")
	T.eq(b.speaker_name(), "", "and the talk goes on")
	_done(b)


func test_opens_over_a_choice_without_moving_it():
	var b := _box()
	b.begin("talk")
	for i in 3:
		_turn(b)
	T.ok(b.choice_pending())
	await _press("log")
	T.ok(b.past.is_open())
	await _press("move_down")
	await _press("log")
	T.ok(not b.past.is_open())
	T.ok(b.choice_pending())
	T.eq(b._choice_index, 0)
	_done(b)


func test_stays_shut_during_a_gesture_and_a_fight():
	var b := _box()
	b.begin("wait")
	_turn(b)
	T.ok(b.in_beat())
	T.ok(not b.open_log())
	b.advance()
	_done(b)
	b = _box()
	b.begin("fight")
	_turn(b)
	T.ok(b.waiting_for_battle())
	T.ok(not b.open_log())
	_done(b)


func test_opens_while_walking_and_hands_control_back():
	var b := _box()
	T.ok(b.open_log(), "even with nothing in it yet")
	T.ok(Game.busy)
	T.ok(b.past.words() != "")
	await _press("pause")
	T.ok(not b.past.is_open() and not Game.busy)
	Game.busy = true  # some other menu is up
	T.ok(not b.open_log())
	_done(b)


func test_starts_at_the_newest_line_and_scrolls():
	var b := _box()
	for i in 60:
		Game.state.remember("line", "Line number %d, long enough to fill a little of the row." % i, "Rook")
	b.open_log()
	for i in 3:
		await _tree().process_frame
	var bar := b.past.bar()
	var bottom := bar.max_value - bar.page
	T.ok(bottom > 500.0, "there is more than one screen")
	T.ok(absf(bar.value - bottom) < 2.0, "opens at the end: %s of %s" % [bar.value, bottom])
	await _press("move_up")
	var one := bar.value
	T.ok(one < bottom, "up goes back")
	await _press("move_left")
	T.ok(bar.value < one - 100.0, "left goes back a page")
	await _press("move_right")
	await _press("move_right")
	T.ok(absf(bar.value - bottom) < 2.0)
	b.past.close()
	_done(b)


func test_controls_line_fits_on_every_device():
	var b := _box()
	b.open_log()
	for device in [Controls.PLAYSTATION, Controls.GAMEPAD, Controls.KEYS]:
		Controls.use(device)
		var l: Label = b.past.keys
		T.ok(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= l.size.x, l.text)
	b.past.close()
	_done(b)
