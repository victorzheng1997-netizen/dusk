extends RefCounted
## Skipping scenes the player has read before.

const ReadLines := preload("res://core/read_lines.gd")
const FILE := "user://test_read_lines.dat"
const SCRIPT := """
=== old
rook: One.
wick: Two.
@beat 5000
@pose wick lean
> Three.
rook: Four.
* Yes -> new
* No -> bye
=== new
rook: Five.
=== bye
> Six.
=== fight
rook: Before.
@battle lad_quay
rook: After.
=== end_card
rook: Last.
@card The end
"""

var _old_read
var _old_story: Dictionary


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _box() -> DialogueBox:
	_old_read = Game.read
	_old_story = Game.story
	Game.read = ReadLines.new()
	Game.new_game()
	Game.busy = false
	Game.story = DlgParser.parse(SCRIPT).nodes
	var b: DialogueBox = load("res://dialogue/dialogue_box.tscn").instantiate()
	_tree().root.add_child(b)
	return b


func _done(b: Node) -> void:
	Input.action_release("run")
	b.free()
	Game.read = _old_read
	Game.story = _old_story
	Game.busy = false


func _frames(n: int) -> void:
	for i in n:
		await _tree().process_frame


## Reads a scene through by hand, picking `pick` at any choice.
func _read(b: DialogueBox, label: String, pick := 1) -> void:
	b.begin(label)
	for i in 60:
		if not b.is_open():
			return
		if b.waiting_for_battle():
			b.resume()
		elif b.choice_pending():
			b.choose(pick)
		elif b.in_beat():
			b._next()
		else:
			b.advance()


func test_kept_between_games_and_by_scene():
	var r := ReadLines.new()
	r.path = FILE
	var line := ReadLines.key("old", "rook", "One.")
	T.ok(not r.mark(line))
	T.ok(r.mark(line))
	T.ok(ReadLines.key("new", "rook", "One.") != line, "the same words elsewhere are new")
	r.save_file()
	var back := ReadLines.new()
	back.path = FILE
	back.load_file()
	T.ok(back.mark(line))
	T.eq(back.size(), 1)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("odd")
	f.close()
	back = ReadLines.new()
	back.path = FILE
	back.load_file()
	T.eq(back.size(), 0, "a damaged file is just forgotten")
	DirAccess.remove_absolute(FILE)


func test_only_the_players_own_games_write_it():
	var old_read = Game.read
	var old_save := Game.save_path
	var old_slots := Game.slots
	Game.read = ReadLines.new()
	Game.read.path = FILE
	Game.new_game()
	Game.read.mark(1)
	Game.save_path = "user://test_read_save.json"
	Game.save_now()
	T.ok(not FileAccess.file_exists(FILE), "a recording leaves it alone")
	Game.slots = ["user://test_read_save.json"]
	Game.save_now()
	T.ok(FileAccess.file_exists(FILE))
	for p in [FILE, Game.save_path, Game.save_path + SaveSystem.PREV]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Game.read = old_read
	Game.save_path = old_save
	Game.slots = old_slots


func test_run_never_skips_a_new_line():
	var b := _box()
	b.begin("old")
	await _frames(2)
	Input.action_press("run")
	await _frames(60)
	T.ok("One." in b._plain, b._plain)
	_done(b)


func test_run_skips_read_lines_and_gestures_and_stops_at_the_choice():
	var b := _box()
	_read(b, "old")
	T.ok(not b.is_open())
	b.begin("old")
	await _frames(2)
	Input.action_press("run")
	await _frames(4)
	T.ok(b._skip_note.visible and b._skip_note.text == "Skipping")
	await _frames(60)
	T.ok(b.choice_pending(), "stopped at the choice")
	T.eq(b.visible_text(), "Four.", "with the question still there")
	T.ok(b._root.visible and not b._skip_note.visible)
	await _frames(30)
	T.ok(b._root.modulate.a > 0.9)
	T.eq(Game.state.log.filter(func(e): return e.text == "Two.").size(), 2, "skipped lines are in the log")
	b.choose(0)
	await _frames(30)
	T.eq(b._plain, "Five.", "stops at a line not read before")
	T.ok(b.is_open() and b._root.modulate.a > 0.9)
	_done(b)


func test_running_into_a_scene_or_out_of_a_fight_does_not_skip():
	var b := _box()
	_read(b, "fight")
	Input.action_press("run")
	b.begin("fight")
	await _frames(40)
	T.eq(b._plain, "Before.", "Run was already down")
	Input.action_release("run")
	await _frames(2)
	Input.action_press("run")
	await _frames(20)
	T.ok(b.waiting_for_battle(), "the fight still happens")
	T.ok(not b._skip_note.visible)
	b.resume()
	await _frames(40)
	T.eq(b._plain, "After.", "and Run held through it speeds the fight, not the talk")
	_done(b)


func test_ending_cards_wait_and_the_hint_needs_a_scene():
	var b := _box()
	_read(b, "end_card")
	_read(b, "old")
	b.begin("end_card")
	await _frames(3)
	T.ok(not b._skip_note.visible, "one old line isn't worth a hint")
	Input.action_press("run")
	await _frames(40)
	T.ok(b.is_open() and b.ending.visible, "the card stays up")
	Input.action_release("run")
	b._next()
	b.begin("old")
	await _frames(3)
	b.advance()
	b.advance()
	await _frames(3)
	T.ok(b._skip_note.visible)
	T.eq(b._skip_note.text, "Hold Shift to skip")
	_done(b)
